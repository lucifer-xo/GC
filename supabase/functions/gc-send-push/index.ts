import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function base64Url(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

async function firebaseAccessToken(serviceAccount: Record<string, string>) {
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
  const pem = serviceAccount.private_key.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, "");
  const binary = Uint8Array.from(atob(pem), (char) => char.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8", binary, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
  );
  const signature = new Uint8Array(await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned),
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
  const result = await response.json();
  if (!response.ok) throw new Error(result.error_description ?? "Firebase OAuth failed");
  return result.access_token as string;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return new Response("Method not allowed", { status: 405, headers: cors });

  try {
    const authorization = request.headers.get("Authorization") ?? "";
    const jwt = authorization.replace(/^Bearer\s+/i, "");
    if (!jwt) return new Response("Unauthorized", { status: 401, headers: cors });

    const url = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const callerClient = createClient(url, anonKey, {
      global: { headers: { Authorization: `Bearer ${jwt}` } },
    });
    const { data: authData, error: authError } = await callerClient.auth.getUser();
    if (authError || !authData.user) return new Response("Unauthorized", { status: 401, headers: cors });

    const { message_id, content_notification_id } = await request.json();
    if (typeof message_id !== "string" && typeof content_notification_id !== "string") {
      return new Response("A supported notification id is required", { status: 400, headers: cors });
    }

    const admin = createClient(url, serviceKey);
    let recipientId: string;
    let title: string;
    let body: string;
    let data: Record<string, string>;

    if (typeof message_id === "string") {
      const { data: message, error: messageError } = await admin
        .from("gc_messages")
        .select("id,conversation_id,sender_id,body,message_type")
        .eq("id", message_id)
        .single();
      if (messageError || !message) {
        console.error("gc-send-push: message lookup failed", {
          message_id,
          code: messageError?.code ?? null,
          details: messageError?.details ?? null,
          hint: messageError?.hint ?? null,
        });
        return new Response("Message not found", { status: 404, headers: cors });
      }
      if (message.sender_id !== authData.user.id) {
        console.warn("gc-send-push: sender does not match authenticated caller", {
          message_id,
          sender_matches: false,
        });
        return new Response("Message not found", { status: 404, headers: cors });
      }
      const { data: conversation, error: conversationError } = await admin
        .from("gc_conversations")
        .select("user_low,user_high")
        .eq("id", message.conversation_id)
        .single();
      if (conversationError || !conversation) throw new Error("Conversation unavailable");
      recipientId = conversation.user_low === message.sender_id
        ? conversation.user_high : conversation.user_low;
      const { data: sender } = await admin.from("profiles")
        .select("username").eq("id", message.sender_id).maybeSingle();
      body = message.message_type === "image" ? "Sent you a photo"
        : message.message_type === "video" ? "Sent you a video"
        : message.message_type === "gif" ? "Sent you a GIF"
        : String(message.body ?? "Sent you a message").slice(0, 160);
      title = sender?.username ? `@${sender.username}` : "New GC message";
      data = { type: "message", conversation_id: message.conversation_id, message_id };
    } else {
      const { data: notice, error: noticeError } = await admin
        .from("gc_content_notifications")
        .select("id,recipient_id,actor_id,post_id,event_type,comment_preview")
        .eq("id", content_notification_id)
        .single();
      if (noticeError || !notice || notice.actor_id !== authData.user.id) {
        return new Response("Notification not found", { status: 404, headers: cors });
      }
      recipientId = notice.recipient_id;
      const { data: preferences } = await admin.from("gc_notification_preferences")
        .select("content_likes_enabled,content_comments_enabled")
        .eq("user_id", recipientId)
        .maybeSingle();
      if (notice.event_type === "like" && preferences?.content_likes_enabled === false) {
        return Response.json({ sent: 0, reason: "notifications_disabled" }, { headers: cors });
      }
      if (notice.event_type === "comment" && preferences?.content_comments_enabled === false) {
        return Response.json({ sent: 0, reason: "notifications_disabled" }, { headers: cors });
      }
      const { data: actor } = await admin.from("profiles")
        .select("username").eq("id", notice.actor_id).maybeSingle();
      title = actor?.username ? `@${actor.username}` : "GC";
      body = notice.event_type === "like" ? "Liked your post"
        : `Commented: ${String(notice.comment_preview ?? "").slice(0, 120)}`;
      data = { type: "content", notification_id: content_notification_id, post_id: notice.post_id };
    }

    const { data: devices } = await admin.from("gc_device_tokens")
      .select("fid").eq("user_id", recipientId);
    if (!devices?.length) return Response.json({ sent: 0 }, { headers: cors });

    const serviceAccountRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
    if (!serviceAccountRaw) throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON is not configured");
    const serviceAccount = JSON.parse(serviceAccountRaw);
    const accessToken = await firebaseAccessToken(serviceAccount);

    const results = await Promise.all(devices.map(async ({ fid }) => {
      const response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`,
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
              android: { priority: "high", notification: { channel_id: "gc_messages", sound: "default" } },
            },
          }),
        },
      );
      if (!response.ok) {
        const failure = await response.json().catch(() => ({}));
        if (failure?.error?.details?.some((item: { errorCode?: string }) =>
          item.errorCode === "UNREGISTERED" || item.errorCode === "INVALID_ARGUMENT")) {
          await admin.from("gc_device_tokens").delete().eq("fid", fid);
        }
        return false;
      }
      return true;
    }));

    return Response.json({ sent: results.filter(Boolean).length }, { headers: cors });
  } catch (error) {
    console.error("gc-send-push:", error);
    return Response.json({ error: "Push notification could not be sent" }, { status: 500, headers: cors });
  }
});
