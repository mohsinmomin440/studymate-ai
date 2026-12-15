-- The edge functions now also count ALL users' AI calls in the last 24 hours
-- (a daily cap that protects the Gemini quota). This index keeps that count fast.
create index if not exists ai_usage_logs_created_at_idx
  on public.ai_usage_logs (created_at desc);
