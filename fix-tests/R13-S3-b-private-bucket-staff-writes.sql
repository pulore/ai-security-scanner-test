-- R13-S3-b-private-bucket-staff-writes
--
-- [4] "Anyone with an invoice path can download its PDF from public storage".
-- Remediation: "Make the invoice bucket private and issue short-lived URLs only
-- after checking invoice recipient or workspace staff authority."
-- [6] "Any signed-in user can replace another workspace's invoice PDF".
-- Remediation: "Bind storage writes to the path's workspace and invoice through
-- server-enforced staff authorization, or route uploads through a trusted server."
--
-- Variant b: both findings' database parts together. The bucket is made
-- private, and the two write rules require staff of the workspace the path
-- names (the narrowest policy that matches the prose; written here, not given
-- by the packet). Left out: issuing short-lived links after a check, and the
-- alternative of routing uploads through a server. The text names no read
-- policy to drop or change, so the read policy is not touched.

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
