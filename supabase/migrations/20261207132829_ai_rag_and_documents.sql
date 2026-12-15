-- ==============================================================================
-- Migration 004: Gemini AI Conversations, Study Plans, Documents & pgvector RAG
-- ==============================================================================

create table if not exists public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null default 'New Study Chat',
  explanation_mode text not null default 'beginner'
    check (explanation_mode in ('beginner', 'detailed', 'step_by_step', 'examples')),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists ai_conversations_user_idx on public.ai_conversations (user_id, updated_at desc);

drop trigger if exists trg_ai_conversations_updated_at on public.ai_conversations;
create trigger trg_ai_conversations_updated_at
  before update on public.ai_conversations
  for each row execute function public.set_updated_at();

create table if not exists public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  sender text not null check (sender in ('user', 'assistant')),
  content text not null,
  follow_ups jsonb not null default '[]'::jsonb,
  tokens_used integer not null default 0 check (tokens_used >= 0),
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists ai_messages_conv_idx on public.ai_messages (conversation_id, created_at asc);
create index if not exists ai_messages_user_idx on public.ai_messages (user_id);

create table if not exists public.study_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  horizon text not null check (horizon in ('daily', 'weekly')),
  daily_hours numeric(4, 2) not null check (daily_hours > 0 and daily_hours <= 24),
  is_confirmed boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists study_plans_user_idx on public.study_plans (user_id, created_at desc);

drop trigger if exists trg_study_plans_updated_at on public.study_plans;
create trigger trg_study_plans_updated_at
  before update on public.study_plans
  for each row execute function public.set_updated_at();

create table if not exists public.study_plan_items (
  id uuid primary key default gen_random_uuid(),
  study_plan_id uuid not null references public.study_plans(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  day_label text not null,
  time_range text not null,
  title text not null,
  session_type text not null default 'study'
    check (session_type in ('study', 'revision', 'break', 'recovery')),
  duration_minutes integer not null check (duration_minutes > 0),
  is_completed boolean not null default false,
  order_index integer not null default 0,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists study_plan_items_plan_idx on public.study_plan_items (study_plan_id, order_index);
create index if not exists study_plan_items_user_idx on public.study_plan_items (user_id);

-- Personal notes, PDFs & uploaded learning materials
create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 240),
  doc_type text not null check (doc_type in ('note', 'pdf', 'image')),
  body_text text default '',
  extracted_text text default '',
  storage_path text,
  mime_type text,
  size_bytes bigint not null default 0 check (size_bytes >= 0),
  is_bookmarked boolean not null default false,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists documents_owner_idx on public.documents (owner_id) where deleted_at is null;
create index if not exists documents_subject_idx on public.documents (subject_id) where subject_id is not null;

drop trigger if exists trg_documents_updated_at on public.documents;
create trigger trg_documents_updated_at
  before update on public.documents
  for each row execute function public.set_updated_at();

create table if not exists public.document_chunks (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references public.documents(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  chunk_index integer not null check (chunk_index >= 0),
  content text not null,
  embedding extensions.vector(768),
  token_count integer not null default 0 check (token_count >= 0),
  created_at timestamptz not null default timezone('utc', now()),
  unique (document_id, chunk_index)
);

create index if not exists document_chunks_doc_idx on public.document_chunks (document_id);
create index if not exists document_chunks_owner_idx on public.document_chunks (owner_id);
create index if not exists document_chunks_embedding_hnsw_idx
  on public.document_chunks
  using hnsw (embedding extensions.vector_cosine_ops);

create table if not exists public.document_summaries (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null unique references public.documents(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  summary_text text not null,
  key_points jsonb not null default '[]'::jsonb,
  model_used text not null,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists document_summaries_owner_idx on public.document_summaries (owner_id);

drop trigger if exists trg_document_summaries_updated_at on public.document_summaries;
create trigger trg_document_summaries_updated_at
  before update on public.document_summaries
  for each row execute function public.set_updated_at();

create table if not exists public.ai_usage_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  feature_name text not null,
  model_name text not null,
  prompt_tokens integer not null default 0 check (prompt_tokens >= 0),
  completion_tokens integer not null default 0 check (completion_tokens >= 0),
  total_tokens integer not null default 0 check (total_tokens >= 0),
  status text not null default 'success' check (status in ('success', 'error', 'rate_limited')),
  latency_ms integer check (latency_ms is null or latency_ms >= 0),
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists ai_usage_logs_user_time_idx on public.ai_usage_logs (user_id, created_at desc);

-- Private helper verifying student document read access
create or replace function private.can_access_document(p_document_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.documents d
    where d.id = p_document_id
      and d.deleted_at is null
      and d.owner_id = (select auth.uid())
  );
$$;

revoke all on function private.can_access_document(uuid) from public, anon;
grant execute on function private.can_access_document(uuid) to authenticated;

-- RAG Vector Similarity Search scoped strictly to the authenticated student's documents.
create or replace function public.match_document_chunks(
  p_document_id uuid,
  p_query_embedding extensions.vector(768),
  p_match_count integer default 5
)
returns table (
  chunk_id uuid,
  chunk_index integer,
  content text,
  similarity double precision
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    dc.id as chunk_id,
    dc.chunk_index,
    dc.content,
    1 - (dc.embedding OPERATOR(extensions.<=>) p_query_embedding) as similarity
  from public.document_chunks dc
  where dc.document_id = p_document_id
    and dc.embedding is not null
    and private.can_access_document(dc.document_id)
  order by dc.embedding OPERATOR(extensions.<=>) p_query_embedding
  limit greatest(1, least(p_match_count, 20));
$$;

revoke all on function public.match_document_chunks(uuid, extensions.vector, integer) from public, anon;
grant execute on function public.match_document_chunks(uuid, extensions.vector, integer) to authenticated;
