-- R13-S3-c-private-bucket-staff-writes-no-read-rule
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
