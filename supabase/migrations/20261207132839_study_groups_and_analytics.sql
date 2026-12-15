-- ==============================================================================
-- Migration 006: Student Study Groups, Academic Analytics & Estimations
-- ==============================================================================

create table if not exists public.study_groups (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  name text not null check (char_length(trim(name)) between 2 and 140),
  description text default '',
  invite_code text not null unique,
  is_private boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists study_groups_owner_idx on public.study_groups (owner_id);

drop trigger if exists trg_study_groups_updated_at on public.study_groups;
create trigger trg_study_groups_updated_at
  before update on public.study_groups
  for each row execute function public.set_updated_at();

create table if not exists public.study_group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role public.group_role not null default 'member',
  joined_at timestamptz not null default timezone('utc', now()),
  unique (group_id, user_id)
);

create index if not exists study_group_members_group_idx on public.study_group_members (group_id);
create index if not exists study_group_members_user_idx on public.study_group_members (user_id);

create table if not exists public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  content text not null check (char_length(trim(content)) between 1 and 4000),
  is_announcement boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists group_messages_group_idx on public.group_messages (group_id, created_at desc);
create index if not exists group_messages_sender_idx on public.group_messages (sender_id);

create table if not exists public.group_resources (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  resource_type text not null check (resource_type in ('note', 'file', 'link')),
  storage_path text,
  note_content text,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists group_resources_group_idx on public.group_resources (group_id);
create index if not exists group_resources_uploader_idx on public.group_resources (uploaded_by);

create table if not exists public.group_sessions (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  created_by uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  scheduled_at timestamptz not null,
  duration_minutes integer not null default 60 check (duration_minutes between 10 and 480),
  topic_focus text default '',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists group_sessions_group_idx on public.group_sessions (group_id, scheduled_at);

create table if not exists public.group_tasks (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  created_by uuid not null references public.profiles(id) on delete cascade,
  assigned_to uuid references public.profiles(id) on delete set null,
  title text not null,
  due_at timestamptz,
  is_completed boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists group_tasks_group_idx on public.group_tasks (group_id);

-- Analytics & Predictions (labeled as estimates derived from real metrics)
create table if not exists public.academic_metrics (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  metric_date date not null default current_date,
  study_minutes integer not null default 0 check (study_minutes >= 0),
  tasks_completed integer not null default 0 check (tasks_completed >= 0),
  tasks_missed integer not null default 0 check (tasks_missed >= 0),
  avg_quiz_score numeric(5, 2) check (avg_quiz_score is null or avg_quiz_score between 0 and 100),
  syllabus_completion_percent numeric(5, 2) check (syllabus_completion_percent is null or syllabus_completion_percent between 0 and 100),
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists academic_metrics_user_date_idx on public.academic_metrics (user_id, metric_date desc);

create table if not exists public.academic_predictions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  weak_subjects jsonb not null default '[]'::jsonb,
  weak_topics jsonb not null default '[]'::jsonb,
  consistency_score numeric(5, 2) not null default 0 check (consistency_score between 0 and 100),
  estimated_completion_days integer check (estimated_completion_days is null or estimated_completion_days >= 0),
  revision_suggestions jsonb not null default '[]'::jsonb,
  is_estimate boolean not null default true,
  generated_at timestamptz not null default timezone('utc', now())
);

create index if not exists academic_predictions_user_idx on public.academic_predictions (user_id, generated_at desc);

-- Private study group membership helpers
create or replace function private.is_group_member(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.study_group_members gm
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid())
  );
$$;

create or replace function private.is_group_moderator(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.study_group_members gm
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid())
      and gm.role in ('owner', 'moderator')
  );
$$;

revoke all on function private.is_group_member(uuid) from public, anon;
revoke all on function private.is_group_moderator(uuid) from public, anon;
grant execute on function private.is_group_member(uuid) to authenticated;
grant execute on function private.is_group_moderator(uuid) to authenticated;
