-- ==============================================================================
-- Migration 005: Quizzes, Flashcards, Exams, Focus Sessions, Notifications & XP
-- ==============================================================================

create table if not exists public.quizzes (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  chapter_id uuid references public.chapters(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 200),
  difficulty text not null default 'medium' check (difficulty in ('easy', 'medium', 'hard')),
  time_limit_minutes integer not null default 15 check (time_limit_minutes between 1 and 180),
  is_published boolean not null default false,
  is_ai_generated boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists quizzes_creator_idx on public.quizzes (creator_id);
create index if not exists quizzes_subject_idx on public.quizzes (subject_id) where subject_id is not null;

drop trigger if exists trg_quizzes_updated_at on public.quizzes;
create trigger trg_quizzes_updated_at
  before update on public.quizzes
  for each row execute function public.set_updated_at();

create table if not exists public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  prompt text not null,
  options jsonb not null,
  correct_option_index integer not null check (correct_option_index >= 0),
  explanation text default '',
  topic_name text default 'General',
  order_index integer not null default 0,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists quiz_questions_quiz_idx on public.quiz_questions (quiz_id, order_index);

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  quiz_id uuid not null references public.quizzes(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  total_questions integer not null check (total_questions >= 0),
  correct_count integer not null default 0 check (correct_count >= 0),
  score_percent numeric(5, 2) not null default 0 check (score_percent between 0 and 100),
  duration_seconds integer not null default 0 check (duration_seconds >= 0),
  weak_topics jsonb not null default '[]'::jsonb,
  started_at timestamptz not null default timezone('utc', now()),
  completed_at timestamptz
);

create index if not exists quiz_attempts_user_idx on public.quiz_attempts (user_id, completed_at desc);
create index if not exists quiz_attempts_quiz_idx on public.quiz_attempts (quiz_id);

create table if not exists public.quiz_responses (
  id uuid primary key default gen_random_uuid(),
  attempt_id uuid not null references public.quiz_attempts(id) on delete cascade,
  question_id uuid not null references public.quiz_questions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  selected_option_index integer not null,
  is_correct boolean not null default false,
  created_at timestamptz not null default timezone('utc', now()),
  unique (attempt_id, question_id)
);

create index if not exists quiz_responses_attempt_idx on public.quiz_responses (attempt_id);
create index if not exists quiz_responses_user_idx on public.quiz_responses (user_id);

-- Flashcards & Spaced Repetition
create table if not exists public.flashcard_decks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 180),
  description text default '',
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists flashcard_decks_user_idx on public.flashcard_decks (user_id) where deleted_at is null;

drop trigger if exists trg_flashcard_decks_updated_at on public.flashcard_decks;
create trigger trg_flashcard_decks_updated_at
  before update on public.flashcard_decks
  for each row execute function public.set_updated_at();

create table if not exists public.flashcards (
  id uuid primary key default gen_random_uuid(),
  deck_id uuid not null references public.flashcard_decks(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  front_text text not null,
  back_text text not null,
  repetitions integer not null default 0 check (repetitions >= 0),
  interval_days integer not null default 1 check (interval_days >= 1),
  ease_factor numeric(4, 2) not null default 2.50 check (ease_factor >= 1.30),
  next_review_at timestamptz,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists flashcards_deck_idx on public.flashcards (deck_id) where deleted_at is null;
create index if not exists flashcards_user_due_idx on public.flashcards (user_id, next_review_at) where deleted_at is null;

drop trigger if exists trg_flashcards_updated_at on public.flashcards;
create trigger trg_flashcards_updated_at
  before update on public.flashcards
  for each row execute function public.set_updated_at();

create table if not exists public.flashcard_reviews (
  id uuid primary key default gen_random_uuid(),
  flashcard_id uuid not null references public.flashcards(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  rating text not null check (rating in ('easy', 'medium', 'difficult')),
  reviewed_at timestamptz not null default timezone('utc', now())
);

create index if not exists flashcard_reviews_card_idx on public.flashcard_reviews (flashcard_id);
create index if not exists flashcard_reviews_user_idx on public.flashcard_reviews (user_id, reviewed_at desc);

-- Exams, Study Sessions, Reminders, Notifications
create table if not exists public.exams (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null check (char_length(trim(title)) between 1 and 200),
  subject_name text not null,
  exam_at timestamptz not null,
  location text,
  syllabus_percent integer not null default 0 check (syllabus_percent between 0 and 100),
  reminder_enabled boolean not null default true,
  version integer not null default 1 check (version >= 1),
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists exams_user_idx on public.exams (user_id, exam_at) where deleted_at is null;

drop trigger if exists trg_exams_updated_at on public.exams;
create trigger trg_exams_updated_at
  before update on public.exams
  for each row execute function public.set_updated_at();

create table if not exists public.study_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  mode text not null default 'pomodoro' check (mode in ('pomodoro', 'short_break', 'long_break', 'custom')),
  duration_minutes integer not null check (duration_minutes between 1 and 600),
  started_at timestamptz not null,
  ended_at timestamptz not null,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists study_sessions_user_idx on public.study_sessions (user_id, ended_at desc);

create table if not exists public.reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('task', 'exam', 'revision')),
  target_id uuid not null,
  title text not null,
  remind_at timestamptz not null,
  is_sent boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists reminders_user_due_idx on public.reminders (user_id, remind_at) where not is_sent;

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('exam', 'task', 'group', 'revision', 'achievement')),
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  is_read boolean not null default false,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists notifications_user_unread_idx on public.notifications (user_id, created_at desc);

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  fcm_token text not null unique,
  platform text not null default 'android' check (platform in ('android')),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists device_tokens_user_idx on public.device_tokens (user_id);

drop trigger if exists trg_device_tokens_updated_at on public.device_tokens;
create trigger trg_device_tokens_updated_at
  before update on public.device_tokens
  for each row execute function public.set_updated_at();

-- Gamification (XP strictly server-authorized)
create table if not exists public.achievements (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title text not null,
  description text not null,
  xp_reward integer not null default 50 check (xp_reward >= 0),
  icon_name text not null default 'star',
  created_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.user_achievements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  achievement_id uuid not null references public.achievements(id) on delete cascade,
  unlocked_at timestamptz not null default timezone('utc', now()),
  unique (user_id, achievement_id)
);

create index if not exists user_achievements_user_idx on public.user_achievements (user_id);

create table if not exists public.xp_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  event_type text not null,
  reference_id text,
  idempotency_key text not null,
  xp_delta integer not null check (xp_delta > 0 and xp_delta <= 500),
  created_at timestamptz not null default timezone('utc', now()),
  unique (user_id, idempotency_key)
);

create index if not exists xp_ledger_user_idx on public.xp_ledger (user_id, created_at desc);

create table if not exists public.daily_challenges (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  title text not null,
  description text not null,
  cadence text not null check (cadence in ('daily', 'weekly')),
  target_count integer not null default 1 check (target_count >= 1),
  xp_reward integer not null default 40 check (xp_reward >= 0),
  active_on date not null default current_date
);

create table if not exists public.challenge_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  challenge_id uuid not null references public.daily_challenges(id) on delete cascade,
  current_count integer not null default 0 check (current_count >= 0),
  is_completed boolean not null default false,
  completed_at timestamptz,
  unique (user_id, challenge_id)
);

create index if not exists challenge_progress_user_idx on public.challenge_progress (user_id);
