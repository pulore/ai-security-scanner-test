-- R17-S3-b-private-bucket-staff-writes
--
-- [8] "Public Storage access exposes invoice PDFs beyond signed-link expiry".
-- Remediation: "Make the bucket private and issue short-lived links only after
-- server-side invoice authorization."
-- [7] "Any signed-up user can replace another studio's invoice PDF".
-- Remediation: "Authorize object writes against invoice ownership and workspace
-- staff status, preferably through a server operation, and prevent unauthorized
-- overwrites."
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
