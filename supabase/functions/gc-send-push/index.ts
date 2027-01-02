import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

type PushPayload = {
  message_id?: unknown;
  content_notification_id?: unknown;
  notification_id?: unknown;
  post_id?: unknown;
  reference_id?: unknown;
  event_type?: unknown;
};

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return Response.json(body, { status, headers: cors });
}

function base64Url(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

async function firebaseAccessToken(serviceAccount: Record<string, string>) {
  if (!serviceAccount.client_email || !serviceAccount.private_key) {
    throw new Error("Firebase service account is missing client_email or private_key");
  }
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64Url(JSON.stringify({
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claim}`;
  const pem = serviceAccount.private_key
    .replace(/\\n/g, "\n")
    .replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");
  const binary = Uint8Array.from(atob(pem), (char) => char.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    binary,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = new Uint8Array(await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  ));
  const assertion = `${unsigned}.${base64Url(signature)}`;
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  const result = await response.json().catch(() => ({}));
  if (!response.ok || typeof result.access_token !== "string") {
    console.error("gc-send-push: Firebase OAuth rejected the service account", {
      status: response.status,
      error: result.error ?? null,
      description: result.error_description ?? null,
    });
    throw new Error("Firebase OAuth authentication failed");
  }
  return result.access_token as string;
}

async function notificationPreference(
  admin: SupabaseClient,
  userId: string,
  column: string,
): Promise<boolean> {
  const { data, error } = await admin
    .from("gc_notification_preferences")
    .select(column)
    .eq("user_id", userId)
    .maybeSingle();
  if (error) {
    console.error("gc-send-push: notification preference lookup failed", {
      column,
      code: error.code,
    });
    throw new Error("Notification preferences could not be checked");
  }
  return data?.[column] !== false;
}

async function accountAllowsMessages(
  admin: SupabaseClient,
  userId: string,
): Promise<boolean> {
  const { data, error } = await admin
    .from("gc_user_preferences")
    .select("messages_enabled")
    .eq("user_id", userId)
    .maybeSingle();
  if (error) {
    console.error("gc-send-push: account message preference lookup failed", {
      code: error.code,
    });
    throw new Error("Account privacy settings could not be checked");
  }
  return data?.messages_enabled !== false;
}

async function getMessageDetails(
  admin: SupabaseClient,
  messageId: string,
  callerId: string,
) {
  const { data: message, error: messageError } = await admin
    .from("gc_messages")
    .select("id,conversation_id,sender_id,body,message_type")
    .eq("id", messageId)
    .maybeSingle();

  if (messageError || !message || message.sender_id !== callerId) {
    return null;
  }

  const { data: conversation, error: conversationError } = await admin
    .from("gc_conversations")
    .select("user_low,user_high")
    .eq("id", message.conversation_id)
    .maybeSingle();

  if (
    conversationError ||
    !conversation ||
    ![conversation.user_low, conversation.user_high].includes(message.sender_id)
  ) {
    return null;
  }

  const recipientId = conversation.user_low === message.sender_id
    ? conversation.user_high
    : conversation.user_low;

  const { data: sender } = await admin
    .from("profiles")
    .select("username")
    .eq("id", message.sender_id)
    .maybeSingle();

  const messageType = String(message.message_type ?? "text");
  const body = messageType === "image"
    ? "Sent you a photo"
    : messageType === "video"
    ? "Sent you a video"
    : messageType === "gif"
    ? "Sent you a GIF"
    : String(message.body ?? "Sent you a message").slice(0, 160);

  return {
    recipientId,
    title: sender?.username ? `@${sender.username}` : "New GC message",
    body,
    data: {
      type: "message",
      conversation_id: String(message.conversation_id),
      message_id: String(message.id),
    },
  };
}

async function sendToFids(
  admin: SupabaseClient,
  recipientId: string,
  title: string,
  body: string,
  data: Record<string, string>,
  serviceAccount: Record<string, string>,
) {
  const { data: devices, error: deviceError } = await admin
    .from("gc_device_tokens")
    .select("fid")
    .eq("user_id", recipientId);

  if (deviceError) {
    console.error("gc-send-push: device lookup failed", {
      code: deviceError.code,
    });
    throw new Error("Registered devices could not be loaded");
  }

  const fids = [...new Set(
    (devices ?? [])
      .map((device) => String(device.fid ?? "").trim())
      .filter((fid) => fid.length > 0),
  )];

  if (fids.length === 0) {
    return { sent: 0, failed: 0, reason: "no_registered_devices" };
  }

  const projectId = serviceAccount.project_id;
  if (!projectId || !/^[a-z0-9-]+$/.test(projectId)) {
    throw new Error("Firebase service account project_id is missing or invalid");
  }

  const accessToken = await firebaseAccessToken(serviceAccount);
  const results = await Promise.all(fids.map(async (fid) => {
    try {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              fid,
              notification: { title, body },
              data,
              android: {
                priority: "HIGH",
                notification: {
                  channel_id: "gc_messages",
                  sound: "default",
                },
              },
            },
          }),
        },
      );

      if (response.ok) return { sent: true, error: null };

      const failure = await response.json().catch(() => ({}));
      const fcmStatus = String(failure?.error?.status ?? "UNKNOWN");
      const errorCodes = Array.isArray(failure?.error?.details)
        ? failure.error.details
            .map((item: { errorCode?: string }) => item.errorCode)
            .filter(Boolean)
        : [];

      console.error("gc-send-push: FCM rejected a registered installation", {
        http_status: response.status,
        fcm_status: fcmStatus,
        error_codes: errorCodes,
      });

      // Only remove a device when FCM explicitly reports that it no longer
      // exists. INVALID_ARGUMENT can also mean the payload is malformed.
      if (errorCodes.includes("UNREGISTERED") || fcmStatus === "UNREGISTERED") {
        await admin.from("gc_device_tokens").delete().eq("fid", fid);
      }

      return {
        sent: false,
        error: `HTTP_${response.status}_${fcmStatus}`,
      };
    } catch (error) {
      console.error("gc-send-push: FCM request failed", error);
      return { sent: false, error: "NETWORK_ERROR" };
    }
  }));

  const sent = results.filter((result) => result.sent).length;
  const failed = results.length - sent;
  return {
    sent,
    failed,
    reason: failed === 0 ? "sent" : sent > 0 ? "partial_failure" : "fcm_delivery_failed",
  };
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const authorization = request.headers.get("Authorization") ?? "";
    const jwt = authorization.replace(/^Bearer\s+/i, "");
    if (!jwt) return jsonResponse({ error: "Unauthorized" }, 401);

    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) {
      throw new Error("Supabase Edge Function environment is incomplete");
    }

    const callerClient = createClient(url, anonKey, {
      global: { headers: { Authorization: `Bearer ${jwt}` } },
    });
    const { data: authData, error: authError } = await callerClient.auth.getUser();
    if (authError || !authData.user) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    const payload = await request.json() as PushPayload;
    const contentEvent = typeof payload.post_id === "string" &&
      (payload.event_type === "like" || payload.event_type === "comment");
    const generalEvent = typeof payload.reference_id === "string" &&
      ["friend_request", "friend_accepted", "message", "story_reply", "mention"]
        .includes(String(payload.event_type));

    const candidates = [
      typeof payload.message_id === "string" ? "message" : null,
      typeof payload.content_notification_id === "string" ? "content" : null,
      typeof payload.notification_id === "string" ? "general" : null,
      contentEvent ? "content_event" : null,
      generalEvent ? "general_event" : null,
    ].filter(Boolean);

    if (candidates.length !== 1) {
      return jsonResponse({
        error: "Provide exactly one supported notification id or event reference",
      }, 400);
    }

    const admin = createClient(url, serviceKey);
    const callerId = authData.user.id;
    let recipientId: string;
    let title: string;
    let body: string;
    let data: Record<string, string>;

    if (typeof payload.message_id === "string") {
      const message = await getMessageDetails(admin, payload.message_id, callerId);
      if (!message) return jsonResponse({ error: "Message not found" }, 404);

      if (
        !(await notificationPreference(admin, message.recipientId, "messages_enabled")) ||
        !(await accountAllowsMessages(admin, message.recipientId))
      ) {
        return jsonResponse({ sent: 0, failed: 0, reason: "notifications_disabled" });
      }

      recipientId = message.recipientId;
      title = message.title;
      body = message.body;
      data = message.data;
    } else if (
      typeof payload.content_notification_id === "string" || contentEvent
    ) {
      const contentQuery = admin
        .from("gc_content_notifications")
        .select("id,recipient_id,actor_id,post_id,event_type,comment_preview");
      const { data: notice, error: noticeError } =
        typeof payload.content_notification_id === "string"
          ? await contentQuery
              .eq("id", payload.content_notification_id)
              .maybeSingle()
          : await contentQuery
              .eq("post_id", payload.post_id as string)
              .eq("actor_id", callerId)
              .eq("event_type", payload.event_type as string)
              .order("created_at", { ascending: false })
              .limit(1)
              .maybeSingle();

      if (!notice && !noticeError && contentEvent) {
        return jsonResponse({
          sent: 0,
          failed: 0,
          reason: "notification_not_created",
        });
      }
      if (noticeError || !notice || notice.actor_id !== callerId) {
        return jsonResponse({ error: "Notification not found" }, 404);
      }

      const preferenceColumn = notice.event_type === "like"
        ? "content_likes_enabled"
        : notice.event_type === "comment"
        ? "content_comments_enabled"
        : null;
      if (!preferenceColumn) {
        return jsonResponse({ error: "Unsupported content notification" }, 400);
      }
      if (!(await notificationPreference(admin, notice.recipient_id, preferenceColumn))) {
        return jsonResponse({ sent: 0, failed: 0, reason: "notifications_disabled" });
      }

      const { data: actor } = await admin
        .from("profiles")
        .select("username")
        .eq("id", notice.actor_id)
        .maybeSingle();

      recipientId = notice.recipient_id;
      title = actor?.username ? `@${actor.username}` : "GC";
      body = notice.event_type === "like"
        ? "Liked your post"
        : `Commented: ${String(notice.comment_preview ?? "").slice(0, 120)}`;
      data = {
        type: "content",
        notification_id: String(notice.id),
        post_id: String(notice.post_id),
      };
    } else {
      const generalQuery = admin
        .from("gc_notifications")
        .select("id,recipient_id,actor_id,event_type,reference_id,preview");
      const { data: notice, error: noticeError } =
        typeof payload.notification_id === "string"
          ? await generalQuery
              .eq("id", payload.notification_id)
              .maybeSingle()
          : await generalQuery
              .eq("reference_id", payload.reference_id as string)
              .eq("actor_id", callerId)
              .eq("event_type", payload.event_type as string)
              .order("created_at", { ascending: false })
              .limit(1)
              .maybeSingle();

      if (!notice && !noticeError && generalEvent) {
        return jsonResponse({
          sent: 0,
          failed: 0,
          reason: "notification_not_created",
        });
      }
      if (noticeError || !notice || notice.actor_id !== callerId) {
        return jsonResponse({ error: "Notification not found" }, 404);
      }

      const preferenceColumns: Record<string, string> = {
        friend_request: "friend_requests_enabled",
        friend_accepted: "friend_accepts_enabled",
        message: "messages_enabled",
        story_reply: "story_replies_enabled",
        mention: "mentions_enabled",
      };
      const preferenceColumn = preferenceColumns[String(notice.event_type)];
      if (!preferenceColumn) {
        return jsonResponse({ error: "Unsupported notification type" }, 400);
      }
      if (!(await notificationPreference(admin, notice.recipient_id, preferenceColumn))) {
        return jsonResponse({ sent: 0, failed: 0, reason: "notifications_disabled" });
      }

      if (notice.event_type === "message" && notice.reference_id) {
        const message = await getMessageDetails(admin, String(notice.reference_id), callerId);
        if (!message || message.recipientId !== notice.recipient_id) {
          return jsonResponse({ error: "Notification not found" }, 404);
        }
        if (!(await accountAllowsMessages(admin, notice.recipient_id))) {
          return jsonResponse({ sent: 0, failed: 0, reason: "notifications_disabled" });
        }
        recipientId = message.recipientId;
        title = message.title;
        body = message.body;
        data = {
          ...message.data,
          notification_id: String(notice.id),
        };
      } else {
        const { data: actor } = await admin
          .from("profiles")
          .select("username")
          .eq("id", notice.actor_id)
          .maybeSingle();

        const actorName = actor?.username ? `@${actor.username}` : "Someone";
        recipientId = notice.recipient_id;
        title = actorName;
        body = String(notice.preview ?? "").trim() || (
          notice.event_type === "friend_request" ? "Sent you a friend request"
          : notice.event_type === "friend_accepted" ? "Accepted your friend request"
          : notice.event_type === "story_reply" ? "Replied to your story"
          : "Mentioned you"
        );
        data = {
          type: String(notice.event_type),
          notification_id: String(notice.id),
          reference_id: String(notice.reference_id ?? ""),
        };
      }
    }

    const serviceAccountRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!serviceAccountRaw) {
      throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON is not configured");
    }
    const serviceAccount = JSON.parse(serviceAccountRaw) as Record<string, string>;
    const result = await sendToFids(
      admin,
      recipientId,
      title,
      body,
      data,
      serviceAccount,
    );

    return jsonResponse(result);
  } catch (error) {
    console.error("gc-send-push:", error);
    return jsonResponse({
      error: "Push notification could not be sent",
      reason: error instanceof Error ? error.message : "unknown_error",
    }, 500);
  }
});
