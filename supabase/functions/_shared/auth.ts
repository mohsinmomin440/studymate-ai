import { createClient, SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { HttpError } from "./errors.ts";

export { HttpError };

export interface AuthenticatedContext {
  userId: string;
  userClient: SupabaseClient;
  adminClient: SupabaseClient;
}

// Limits that protect the Gemini quota if someone copies the app or spams it.
const HOURLY_AI_LIMIT = 60; // per signed-in student
const GUEST_DAILY_AI_LIMIT = 10; // guests are free to create, so keep them small
const GLOBAL_DAILY_AI_LIMIT = 1200; // all users together (Gemini free tier is ~1500/day)

/**
 * Verifies the caller's Supabase JWT, confirms profile existence, and enforces
 * AI rate limits (per student per hour, per guest per day, and a global
 * daily cap) before invoking Gemini.
 */
export async function requireAuthenticatedAiUser(
  req: Request,
  featureName: string,
): Promise<AuthenticatedContext> {
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    throw new HttpError(
      503,
      "misconfigured_backend",
      "Supabase environment secrets are missing on Edge runtime.",
    );
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    throw new HttpError(
      401,
      "unauthorized",
      "Missing or invalid Bearer Authorization header.",
    );
  }

  const userClient = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: authErr } = await userClient.auth.getUser();
  if (authErr || !userData.user) {
    throw new HttpError(401, "unauthorized", "Invalid or expired session token.");
  }

  const userId = userData.user.id;
  const isGuest = userData.user.is_anonymous === true;
  const now = Date.now();
  const oneHourAgo = new Date(now - 60 * 60 * 1000).toISOString();
  const oneDayAgo = new Date(now - 24 * 60 * 60 * 1000).toISOString();

  // Only real Gemini calls count (not requests that were already blocked).
  const usage = () =>
    adminClient
      .from("ai_usage_logs")
      .select("id", { count: "exact", head: true })
      .neq("status", "rate_limited");

  // Run all checks in parallel to keep latency low.
  const [profileRes, rateRes, globalRes] = await Promise.all([
    adminClient.from("profiles").select("id").eq("id", userId).maybeSingle(),
    usage().eq("user_id", userId).gte("created_at", isGuest ? oneDayAgo : oneHourAgo),
    usage().gte("created_at", oneDayAgo),
  ]);

  if (profileRes.error || !profileRes.data) {
    throw new HttpError(403, "profile_missing", "User profile not initialized.");
  }

  const userLimit = isGuest ? GUEST_DAILY_AI_LIMIT : HOURLY_AI_LIMIT;
  const overUser = !rateRes.error && (rateRes.count ?? 0) >= userLimit;
  const overGlobal = !globalRes.error && (globalRes.count ?? 0) >= GLOBAL_DAILY_AI_LIMIT;

  if (overUser || overGlobal) {
    runInBackground(
      logAiUsage(adminClient, {
        userId,
        featureName,
        modelName: "rate_guard",
        promptTokens: 0,
        completionTokens: 0,
        totalTokens: 0,
        status: "rate_limited",
        latencyMs: 0,
      }),
    );
    throw new HttpError(
      429,
      "rate_limited",
      overGlobal
        ? "StudyMate AI is very busy today. Please try again tomorrow."
        : isGuest
          ? `Guest accounts can use AI ${GUEST_DAILY_AI_LIMIT} times a day. Sign in with Google or email for more.`
          : `Hourly AI limit (${HOURLY_AI_LIMIT} requests/hour) reached. Please try again later.`,
    );
  }

  return {
    userId,
    userClient,
    adminClient,
  };
}

/**
 * Schedules non-blocking background persistence (e.g., usage logging) via
 * Supabase EdgeRuntime.waitUntil when available so responses return immediately.
 */
export function runInBackground(task: PromiseLike<unknown>): void {
  const safe = Promise.resolve(task).catch(() => {});
  const edgeRuntime = (
    globalThis as unknown as {
      EdgeRuntime?: { waitUntil?: (p: Promise<unknown>) => void };
    }
  ).EdgeRuntime;
  if (edgeRuntime?.waitUntil) {
    edgeRuntime.waitUntil(safe);
  }
}

export async function logAiUsage(
  adminClient: SupabaseClient,
  entry: {
    userId: string;
    featureName: string;
    modelName: string;
    promptTokens: number;
    completionTokens: number;
    totalTokens: number;
    status: "success" | "error" | "rate_limited";
    latencyMs: number;
  },
): Promise<void> {
  // Privacy rule: never store raw user prompts or private documents in usage logs.
  await adminClient.from("ai_usage_logs").insert({
    user_id: entry.userId,
    feature_name: entry.featureName,
    model_name: entry.modelName,
    prompt_tokens: Math.max(0, entry.promptTokens),
    completion_tokens: Math.max(0, entry.completionTokens),
    total_tokens: Math.max(0, entry.totalTokens),
    status: entry.status,
    latency_ms: Math.max(0, Math.round(entry.latencyMs)),
  });
}
