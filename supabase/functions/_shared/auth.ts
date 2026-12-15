import { createClient, SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { HttpError } from "./errors.ts";

export { HttpError };

export interface AuthenticatedContext {
  userId: string;
  userClient: SupabaseClient;
  adminClient: SupabaseClient;
}

const HOURLY_AI_LIMIT = 60;

/**
 * Verifies the caller's Supabase JWT, confirms profile existence, and enforces
 * per-user hourly AI rate limits before invoking Gemini.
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
  const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000).toISOString();

  // Run profile verification and rate-limit check in parallel to cut auth latency in half.
  const [profileRes, rateRes] = await Promise.all([
    adminClient.from("profiles").select("id").eq("id", userId).maybeSingle(),
    adminClient
      .from("ai_usage_logs")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .gte("created_at", oneHourAgo),
  ]);

  if (profileRes.error || !profileRes.data) {
    throw new HttpError(403, "profile_missing", "User profile not initialized.");
  }

  if (!rateRes.error && (rateRes.count ?? 0) >= HOURLY_AI_LIMIT) {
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
      `Hourly AI usage limit (${HOURLY_AI_LIMIT} requests/hour) reached. Please try again later.`,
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
export function runInBackground(task: Promise<unknown>): void {
  const safe = task.catch(() => {});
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
