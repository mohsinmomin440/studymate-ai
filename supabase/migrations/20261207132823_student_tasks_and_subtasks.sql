-- ==============================================================================
-- Migration 003: Personal Student Tasks & Subtasks
-- ==============================================================================

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 220),
  description text default '',
  priority public.task_priority not null default 'medium',
  due_at timestamptz,
  is_completed boolean not null default false,
  completed_at timestamptz,
  recurrence_rule text not null default 'none' check (recurrence_rule in ('none', 'daily', 'weekly')),
  reminder_enabled boolean not null default false,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists tasks_user_idx on public.tasks (user_id) where deleted_at is null;
create index if not exists tasks_subject_idx on public.tasks (subject_id) where subject_id is not null;
create index if not exists tasks_due_idx on public.tasks (user_id, due_at) where deleted_at is null;

drop trigger if exists trg_tasks_updated_at on public.tasks;
create trigger trg_tasks_updated_at
  before update on public.tasks
  for each row execute function public.set_updated_at();

create table if not exists public.subtasks (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 180),
  is_completed boolean not null default false,
  order_index integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists subtasks_task_idx on public.subtasks (task_id);
create index if not exists subtasks_user_idx on public.subtasks (user_id);

drop trigger if exists trg_subtasks_updated_at on public.subtasks;
create trigger trg_subtasks_updated_at
  before update on public.subtasks
  for each row execute function public.set_updated_at();
