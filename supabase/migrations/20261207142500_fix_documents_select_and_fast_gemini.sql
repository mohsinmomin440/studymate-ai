-- ==============================================================================
-- Migration 009: Fix documents/document_chunks SELECT policy for INSERT RETURNING
-- ==============================================================================
-- Avoids self-referential SECURITY DEFINER snapshot visibility mismatch during
-- PostgREST `INSERT ... RETURNING *` (`Prefer: return=representation`) while
-- preserving strict student owner isolation.

drop policy if exists documents_select on public.documents;
create policy documents_select on public.documents
  for select to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists document_chunks_select on public.document_chunks;
create policy document_chunks_select on public.document_chunks
  for select to authenticated
  using (owner_id = (select auth.uid()));
