-- ==============================================================================
-- Migration 007: Student-Only RLS Policies, Trusted RPCs & Storage Buckets
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. ENABLE ROW LEVEL SECURITY ON ALL USER-ACCESSIBLE TABLES
-- ------------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.subjects enable row level security;
alter table public.chapters enable row level security;
alter table public.topics enable row level security;
alter table public.topic_progress enable row level security;
alter table public.tasks enable row level security;
alter table public.subtasks enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.study_plans enable row level security;
alter table public.study_plan_items enable row level security;
alter table public.documents enable row level security;
alter table public.document_chunks enable row level security;
alter table public.document_summaries enable row level security;
alter table public.ai_usage_logs enable row level security;
alter table public.quizzes enable row level security;
alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.quiz_responses enable row level security;
alter table public.flashcard_decks enable row level security;
alter table public.flashcards enable row level security;
alter table public.flashcard_reviews enable row level security;
alter table public.exams enable row level security;
alter table public.study_sessions enable row level security;
alter table public.reminders enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.achievements enable row level security;
alter table public.user_achievements enable row level security;
alter table public.xp_ledger enable row level security;
alter table public.daily_challenges enable row level security;
alter table public.challenge_progress enable row level security;
alter table public.study_groups enable row level security;
alter table public.study_group_members enable row level security;
alter table public.group_messages enable row level security;
alter table public.group_resources enable row level security;
alter table public.group_sessions enable row level security;
alter table public.group_tasks enable row level security;
alter table public.academic_metrics enable row level security;
alter table public.academic_predictions enable row level security;

-- ------------------------------------------------------------------------------
-- 2. STUDENT PROFILE POLICIES
-- ------------------------------------------------------------------------------
create policy profiles_select_own on public.profiles
  for select to authenticated
  using (id = (select auth.uid()));

create policy profiles_update_self on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 3. ACADEMICS POLICIES
-- ------------------------------------------------------------------------------
create policy subjects_own_all on public.subjects
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy chapters_own_all on public.chapters
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy topics_own_all on public.topics
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy topic_progress_own on public.topic_progress
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 4. PERSONAL TASKS & SUBTASKS POLICIES
-- ------------------------------------------------------------------------------
create policy tasks_own_all on public.tasks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy subtasks_own_all on public.subtasks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 5. AI, STUDY PLANS & DOCUMENTS POLICIES
-- ------------------------------------------------------------------------------
create policy ai_conversations_own on public.ai_conversations
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy ai_messages_own on public.ai_messages
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy study_plans_own on public.study_plans
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy study_plan_items_own on public.study_plan_items
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy documents_select on public.documents
  for select to authenticated
  using ((select private.can_access_document(id)));

create policy documents_write on public.documents
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy document_chunks_select on public.document_chunks
  for select to authenticated
  using ((select private.can_access_document(document_id)));

create policy document_chunks_owner_write on public.document_chunks
  for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy document_summaries_select on public.document_summaries
  for select to authenticated
  using ((select private.can_access_document(document_id)));

create policy ai_usage_logs_select_own on public.ai_usage_logs
  for select to authenticated
  using (user_id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 6. QUIZZES, FLASHCARDS, PRODUCTIVITY & GAMIFICATION POLICIES
-- ------------------------------------------------------------------------------
create policy quizzes_creator_all on public.quizzes
  for all to authenticated
  using (creator_id = (select auth.uid()))
  with check (creator_id = (select auth.uid()));

create policy quiz_questions_creator_all on public.quiz_questions
  for all to authenticated
  using (
    exists (
      select 1 from public.quizzes q
      where q.id = quiz_questions.quiz_id and q.creator_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.quizzes q
      where q.id = quiz_questions.quiz_id and q.creator_id = (select auth.uid())
    )
  );

create policy quiz_attempts_own_all on public.quiz_attempts
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy quiz_responses_own on public.quiz_responses
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy flashcard_decks_own on public.flashcard_decks
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy flashcards_own on public.flashcards
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy flashcard_reviews_own on public.flashcard_reviews
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy exams_own on public.exams
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy study_sessions_own on public.study_sessions
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy reminders_own on public.reminders
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy notifications_own_read on public.notifications
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy notifications_own_mark_read on public.notifications
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy device_tokens_own on public.device_tokens
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy achievements_read_all on public.achievements
  for select to authenticated
  using (true);

create policy user_achievements_own_read on public.user_achievements
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy xp_ledger_own_read on public.xp_ledger
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy daily_challenges_read_all on public.daily_challenges
  for select to authenticated
  using (true);

create policy challenge_progress_own_read on public.challenge_progress
  for select to authenticated
  using (user_id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 7. STUDY GROUPS & ANALYTICS POLICIES
-- ------------------------------------------------------------------------------
create policy study_groups_select on public.study_groups
  for select to authenticated
  using (
    owner_id = (select auth.uid())
    or (select private.is_group_member(id))
  );

create policy study_groups_insert on public.study_groups
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy study_groups_update_owner on public.study_groups
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy study_group_members_select on public.study_group_members
  for select to authenticated
  using ((select private.is_group_member(group_id)));

create policy study_group_members_owner_insert on public.study_group_members
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and role = 'owner'
    and exists (
      select 1 from public.study_groups g
      where g.id = study_group_members.group_id
        and g.owner_id = (select auth.uid())
    )
  );

create policy study_group_members_leave_or_mod on public.study_group_members
  for delete to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.is_group_moderator(group_id))
  );

create policy group_messages_member on public.group_messages
  for select to authenticated
  using ((select private.is_group_member(group_id)));

create policy group_messages_member_insert on public.group_messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and (select private.is_group_member(group_id))
  );

create policy group_resources_member on public.group_resources
  for select to authenticated
  using ((select private.is_group_member(group_id)));

create policy group_resources_member_insert on public.group_resources
  for insert to authenticated
  with check (
    uploaded_by = (select auth.uid())
    and (select private.is_group_member(group_id))
  );

create policy group_sessions_member on public.group_sessions
  for all to authenticated
  using ((select private.is_group_member(group_id)))
  with check ((select private.is_group_member(group_id)));

create policy group_tasks_member on public.group_tasks
  for all to authenticated
  using ((select private.is_group_member(group_id)))
  with check ((select private.is_group_member(group_id)));

create policy academic_metrics_own on public.academic_metrics
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy academic_predictions_own on public.academic_predictions
  for select to authenticated
  using (user_id = (select auth.uid()));

-- ------------------------------------------------------------------------------
-- 8. TRUSTED SERVER-SIDE RPC FUNCTIONS (ATOMIC & AUTHORIZED)
-- ------------------------------------------------------------------------------

-- Server-authorized XP award RPC with idempotency protection
create or replace function public.award_xp_event(
  p_event_type text,
  p_reference_id text,
  p_idempotency_key text
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_delta integer;
  v_new_total integer;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  -- Server determines exact XP reward by verified event type (never client-supplied)
  v_delta := case p_event_type
    when 'task_completed' then 20
    when 'focus_session_completed' then 30
    when 'quiz_completed' then 40
    when 'flashcard_deck_reviewed' then 15
    when 'daily_challenge_completed' then 50
    else null
  end;

  if v_delta is null then
    raise exception 'Unsupported XP event type.';
  end if;

  insert into public.xp_ledger (user_id, event_type, reference_id, idempotency_key, xp_delta)
  values (v_uid, p_event_type, p_reference_id, p_idempotency_key, v_delta)
  on conflict (user_id, idempotency_key) do nothing;

  if not found then
    select total_xp into v_new_total from public.profiles where id = v_uid;
    return v_new_total;
  end if;

  update public.profiles
  set total_xp = total_xp + v_delta,
      level = greatest(1, ((total_xp + v_delta) / 250) + 1)
  where id = v_uid
  returning total_xp into v_new_total;

  return v_new_total;
end;
$$;

-- Join study group by verified invite code
create or replace function public.join_study_group_by_code(p_invite_code text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_group public.study_groups%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_group
  from public.study_groups
  where invite_code = upper(trim(p_invite_code));

  if not found then
    raise exception 'Study group not found for invite code.';
  end if;

  insert into public.study_group_members (group_id, user_id, role)
  values (v_group.id, v_uid, 'member')
  on conflict (group_id, user_id) do nothing;

  return v_group.id;
end;
$$;

revoke all on function public.award_xp_event(text, text, text) from public, anon;
revoke all on function public.join_study_group_by_code(text) from public, anon;
grant execute on function public.award_xp_event(text, text, text) to authenticated;
grant execute on function public.join_study_group_by_code(text) to authenticated;

-- ------------------------------------------------------------------------------
-- 9. PRIVATE STORAGE BUCKETS & STORAGE OBJECT RLS POLICIES
-- ------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit)
values
  ('avatars', 'avatars', false, 5242880),
  ('documents', 'documents', false, 20971520),
  ('group-resources', 'group-resources', false, 20971520)
on conflict (id) do update set public = false;

-- Avatars bucket: owner path `<user_id>/...` (SELECT + INSERT + UPDATE + DELETE for upsert)
create policy storage_avatars_select on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy storage_avatars_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy storage_avatars_update on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy storage_avatars_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Documents bucket: owner path `<user_id>/...`
create policy storage_documents_all_own on storage.objects
  for all to authenticated
  using (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Group resources bucket: `<group_id>/<filename>` -> group members read/upload
create policy storage_group_resources_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'group-resources'
    and (select private.is_group_member(((storage.foldername(name))[1])::uuid))
  );

create policy storage_group_resources_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'group-resources'
    and (select private.is_group_member(((storage.foldername(name))[1])::uuid))
  );
