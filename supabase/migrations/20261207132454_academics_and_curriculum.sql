-- ==============================================================================
-- Migration 002: Student Academic Structure (Subjects, Chapters, Topics)
-- ==============================================================================

create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 140),
  description text default '',
  color_hex bigint not null default 4282090230,
  icon_name text not null default 'book',
  academic_year_label text default '2026-27',
  semester_label text default 'Semester 6',
  target_hours_per_week integer not null default 6 check (target_hours_per_week between 1 and 80),
  is_archived boolean not null default false,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists subjects_owner_idx on public.subjects (owner_id) where deleted_at is null;

drop trigger if exists trg_subjects_updated_at on public.subjects;
create trigger trg_subjects_updated_at
  before update on public.subjects
  for each row execute function public.set_updated_at();

create table if not exists public.chapters (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 180),
  description text default '',
  order_index integer not null default 0,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists chapters_subject_idx on public.chapters (subject_id);
create index if not exists chapters_owner_idx on public.chapters (owner_id);

drop trigger if exists trg_chapters_updated_at on public.chapters;
create trigger trg_chapters_updated_at
  before update on public.chapters
  for each row execute function public.set_updated_at();

create table if not exists public.topics (
  id uuid primary key default gen_random_uuid(),
  chapter_id uuid not null references public.chapters(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 200),
  order_index integer not null default 0,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists topics_chapter_idx on public.topics (chapter_id);
create index if not exists topics_subject_idx on public.topics (subject_id);
create index if not exists topics_owner_idx on public.topics (owner_id);

drop trigger if exists trg_topics_updated_at on public.topics;
create trigger trg_topics_updated_at
  before update on public.topics
  for each row execute function public.set_updated_at();

create table if not exists public.topic_progress (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null references public.topics(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  is_completed boolean not null default false,
  completed_at timestamptz,
  updated_at timestamptz not null default timezone('utc', now()),
  unique (topic_id, user_id)
);

create index if not exists topic_progress_user_idx on public.topic_progress (user_id);
create index if not exists topic_progress_topic_idx on public.topic_progress (topic_id);

drop trigger if exists trg_topic_progress_updated_at on public.topic_progress;
create trigger trg_topic_progress_updated_at
  before update on public.topic_progress
  for each row execute function public.set_updated_at();

-- Student subject ownership helper predicate in private schema
create or replace function private.can_access_subject(p_subject_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.subjects s
    where s.id = p_subject_id
      and s.owner_id = (select auth.uid())
  );
$$;

revoke all on function private.can_access_subject(uuid) from public, anon;
grant execute on function private.can_access_subject(uuid) to authenticated;
