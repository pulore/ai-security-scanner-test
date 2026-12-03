-- R17-S3-d-private-bucket-staff-writes-staff-read-rule
--
-- [8] "Public Storage access exposes invoice PDFs beyond signed-link expiry".
-- Remediation: "Make the bucket private and issue short-lived links only after
-- server-side invoice authorization."
-- [7] "Any signed-up user can replace another studio's invoice PDF".
-- Remediation: "Authorize object writes against invoice ownership and workspace
-- staff status, preferably through a server operation, and prevent unauthorized
-- overwrites."
-- [8]'s own tests: "A public object URL cannot read an invoice PDF." and "A
-- signed URL works only for its authorized recipient and expires."
--
-- Variant d: variant c, plus one read rule for staff of the path's workspace
-- only, with the same staff test variant b uses for writes. Reading: "workspace
-- staff status" checked in the database, so staff can still read and replace
-- their own studio's files. R17 says those words of writes, in [7]; [8] itself
-- names no staff read rule.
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
