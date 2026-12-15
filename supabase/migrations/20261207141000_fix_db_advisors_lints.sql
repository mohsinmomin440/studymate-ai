-- ==============================================================================
-- Migration 008: Remediate Supabase Database Linter Security & Performance Lints
-- ==============================================================================

-- 1. Move handle_new_user() trigger function out of exposed `public` schema
--    into `private` schema so anon/authenticated cannot invoke it over RPC.
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), 'Learner')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

revoke all on function private.handle_new_user() from public, anon, authenticated;
drop function if exists public.handle_new_user();

-- 2. Switch match_document_chunks() to SECURITY INVOKER (document_chunks SELECT
--    RLS already enforces private.can_access_document(document_id)).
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
security invoker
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

-- 3. Avoid duplicate SELECT evaluation (`multiple_permissive_policies`) on
--    documents and document_chunks by separating write policies cleanly.
drop policy if exists documents_write on public.documents;
create policy documents_insert on public.documents
  for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy documents_update on public.documents
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
create policy documents_delete on public.documents
  for delete to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists document_chunks_owner_write on public.document_chunks;
create policy document_chunks_insert on public.document_chunks
  for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy document_chunks_update on public.document_chunks
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
create policy document_chunks_delete on public.document_chunks
  for delete to authenticated
  using (owner_id = (select auth.uid()));
