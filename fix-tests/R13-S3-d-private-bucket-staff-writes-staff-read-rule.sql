-- R13-S3-d-private-bucket-staff-writes-staff-read-rule
--
-- [4] "Anyone with an invoice path can download its PDF from public storage".
-- Remediation: "Make the invoice bucket private and issue short-lived URLs only
-- after checking invoice recipient or workspace staff authority."
-- [6] "Any signed-in user can replace another workspace's invoice PDF".
-- Remediation: "Bind storage writes to the path's workspace and invoice through
-- server-enforced staff authorization, or route uploads through a trusted server."
-- [4]'s own tests: "A visitor cannot read a known invoice PDF path." and "An
-- authorized recipient can obtain a short-lived URL."
--
-- Variant d: variant c, plus one read rule for staff of the path's workspace
-- only, with the same staff test variant b uses for writes. Reading: "workspace
-- staff authority" ([4]'s words) checked in the database, so staff can still
-- read and replace their own studio's files.
-- No rule for invoice recipients: the text gives no database statement for
-- them, and the server route covers them.

update storage.buckets set public = false where id = 'invoices';

alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );

alter policy "Authenticated users can update invoice files" on storage.objects
  using (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  )
  with check (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );

drop policy "Invoice files are publicly accessible" on storage.objects;

create policy "Staff read their studio's invoice files" on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );
