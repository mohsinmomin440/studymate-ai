-- ==============================================================================
-- Migration 010: Allow Peer Name Visibility Within Shared Study Groups
-- ==============================================================================

create or replace function private.shares_study_group(p_other_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.study_group_members gm_me
    join public.study_group_members gm_other
      on gm_other.group_id = gm_me.group_id
    where gm_me.user_id = (select auth.uid())
      and gm_other.user_id = p_other_user_id
  );
$$;

revoke all on function private.shares_study_group(uuid) from public, anon;
grant execute on function private.shares_study_group(uuid) to authenticated;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated
  using (
    id = (select auth.uid())
    or (select private.shares_study_group(id))
  );
