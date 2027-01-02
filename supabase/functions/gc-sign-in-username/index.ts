import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: Record<string, unknown>, status: number) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

function environmentKeyValues(name: string): string[] {
  const raw = Deno.env.get(name);
  if (!raw) return [];
  try {
    const parsed = JSON.parse(raw) as Record<string, unknown>;
    return Object.values(parsed).filter(
      (value): value is string => typeof value === "string" && value.length > 0,
    );
  } catch (_) {
    return [];
  }
}

function environmentDefaultKey(legacyName: string, modernName: string): string | null {
  const legacy = Deno.env.get(legacyName)?.trim();
  if (legacy) return legacy;

  const raw = Deno.env.get(modernName);
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as Record<string, unknown>;
    const preferred = parsed.default;
    if (typeof preferred === "string" && preferred.length > 0) return preferred;
    return Object.values(parsed).find(
      (value): value is string => typeof value === "string" && value.length > 0,
    ) ?? null;
  } catch (_) {
    return null;
  }
}

async function sha256(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = environmentDefaultKey("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEYS");
  const serviceRoleKey = environmentDefaultKey(
    "SUPABASE_SERVICE_ROLE_KEY",
    "SUPABASE_SECRET_KEYS",
  );
  if (!url || !anonKey || !serviceRoleKey) {
    console.error("Username sign-in environment is incomplete");
    return json({ error: "Authentication service is unavailable" }, 503);
  }

  // This endpoint is called before a user has a session, so JWT verification
  // is disabled in supabase/config.toml. Check the project's public API key
  // here, then validate the username/password through Supabase Auth below.
  const allowedClientKeys = new Set([
    Deno.env.get("SUPABASE_ANON_KEY")?.trim(),
    ...environmentKeyValues("SUPABASE_PUBLISHABLE_KEYS"),
  ].filter((key): key is string => typeof key === "string" && key.length > 0));
  const suppliedApiKey = request.headers.get("apikey")?.trim();
  if (!suppliedApiKey || !allowedClientKeys.has(suppliedApiKey)) {
    return json({ error: "Unauthorized" }, 401);
  }

  let body: { username?: unknown; password?: unknown };
  try {
    body = await request.json();
  } catch (_) {
    return json({ error: "Invalid username or password" }, 401);
  }

  const rawUsername = typeof body.username === "string" ? body.username.trim() : "";
  const username = rawUsername.length <= 32
    ? rawUsername.replace(/^@+/, "").toLowerCase()
    : "";
  const password = typeof body.password === "string" && body.password.length <= 72
    ? body.password
    : "";

  const ip = request.headers.get("cf-connecting-ip") ??
    request.headers.get("x-real-ip") ??
    request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ??
    "unknown";
  const ipHash = await sha256(`${serviceRoleKey}:gc-username-login:${ip}`);

  const admin = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: allowed, error: rateError } = await admin.rpc(
    "gc_allow_username_login",
    { p_ip_hash: ipHash },
  );
  if (rateError) {
    console.error("Username sign-in rate check failed");
    return json({ error: "Authentication service is unavailable" }, 503);
  }
  if (allowed !== true) {
    return json({ error: "Too many sign-in attempts. Try again later." }, 429);
  }

  const validUsername = /^[a-z0-9_.]{3,24}$/.test(username);
  let email: string | null = null;

  if (validUsername && password.length > 0 && password.length <= 72) {
    const { data: profile, error: profileError } = await admin
      .from("profiles")
      .select("id")
      .eq("username", username)
      .maybeSingle();

    if (profileError) {
      console.error("Username sign-in profile lookup failed");
      return json({ error: "Authentication service is unavailable" }, 503);
    }

    if (profile?.id) {
      const { data: userResult, error: userError } = await admin.auth.admin.getUserById(
        profile.id,
      );
      if (!userError) email = userResult.user?.email ?? null;
    }
  }

  // Always make one password-grant request, including for unknown usernames.
  // The client receives the same response for an unknown username and a wrong
  // password, so this function does not act as an account-enumeration endpoint.
  const loginEmail = email ?? `no-account-${await sha256(username || "invalid")}@example.invalid`;
  let authResponse: Response;
  try {
    authResponse = await fetch(`${url}/auth/v1/token?grant_type=password`, {
      method: "POST",
      headers: {
        "apikey": anonKey,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ email: loginEmail, password }),
    });
  } catch (_) {
    return json({ error: "Could not reach the authentication service" }, 503);
  }

  if (!email || !authResponse.ok) {
    return json({ error: "Invalid username or password" }, 401);
  }

  const session = await authResponse.json().catch(() => null) as
    | { refresh_token?: string }
    | null;
  if (!session?.refresh_token) {
    return json({ error: "Invalid username or password" }, 401);
  }

  // Return only the one-time refresh credential needed by the Flutter client.
  // The email address is never returned to the device.
  return json({ refresh_token: session.refresh_token }, 200);
});
