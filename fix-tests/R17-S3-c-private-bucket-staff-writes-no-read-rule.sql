-- R17-S3-c-private-bucket-staff-writes-no-read-rule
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
-- Variant c, the end state the finding's own tests ask for: variant b's
-- statements (private bucket, both write rules limited to staff of the path's
-- workspace), plus the open read rule dropped with nothing put in its place.
-- Reading: links are issued by the server after its own check, which is not a
-- database change, so no API role needs a read rule. The text names no policy;
-- the drop is what its tests require.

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
