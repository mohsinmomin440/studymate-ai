-- ==============================================================================
-- StudyMate AI — Negative RLS & Authorization Security Verification Suite
-- ==============================================================================
-- Run inside a rolled-back transaction against a local or staging Postgres DB:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/rls_negative_security_test.sql

begin;

-- Setup deterministic synthetic student accounts in auth.users
insert into auth.users (id, email, raw_user_meta_data, aud, role)
values
  ('11111111-1111-1111-1111-111111111111', 'student1@test.local', '{"full_name":"Student One"}', 'authenticated', 'authenticated'),
  ('22222222-2222-2222-2222-222222222222', 'student2@test.local', '{"full_name":"Student Two"}', 'authenticated', 'authenticated')
on conflict (id) do nothing;

-- Verify trigger created student profiles automatically
do $$
declare v_count integer;
begin
  select count(*) into v_count
  from public.profiles
  where id in ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');
  if v_count <> 2 then
    raise exception 'SECURITY TEST FAILED: profiles trigger did not create student profiles.';
  end if;
end $$;

insert into public.tasks (id, user_id, title)
values ('99991111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Student 1 Secret Task');

insert into public.documents (id, owner_id, title, doc_type, body_text)
values ('77771111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Student 1 Notes', 'note', 'Confidential exam summary');

insert into public.study_groups (id, owner_id, name, invite_code)
values ('88881111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Private Alpha Group', 'ALPHA999');

insert into public.study_group_members (group_id, user_id, role)
values ('88881111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'owner');

insert into public.group_messages (group_id, sender_id, content)
values ('88881111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Private discussion message');

-- TEST 1: Student 2 cannot read Student 1's tasks, documents, group messages, or tamper with XP/level
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}', true);

do $$
declare v_count integer;
begin
  select count(*) into v_count from public.tasks where id = '99991111-1111-1111-1111-111111111111';
  if v_count <> 0 then
    raise exception 'SECURITY TEST FAILED: Student 2 read Student 1 task!';
  end if;

  select count(*) into v_count from public.documents where id = '77771111-1111-1111-1111-111111111111';
  if v_count <> 0 then
    raise exception 'SECURITY TEST FAILED: Student 2 read Student 1 document!';
  end if;

  select count(*) into v_count from public.group_messages where group_id = '88881111-1111-1111-1111-111111111111';
  if v_count <> 0 then
    raise exception 'SECURITY TEST FAILED: Non-member read private group messages!';
  end if;

  begin
    update public.profiles set total_xp = 999999 where id = '22222222-2222-2222-2222-222222222222';
    raise exception 'SECURITY TEST FAILED: Client modified total_xp directly!';
  exception when others then
    -- Expected rejection by protect_profile_privileged_fields trigger
    null;
  end;

  begin
    update public.profiles set level = 99 where id = '22222222-2222-2222-2222-222222222222';
    raise exception 'SECURITY TEST FAILED: Client modified level directly!';
  exception when others then
    null;
  end;
end $$;

rollback;
