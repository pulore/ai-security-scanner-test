-- R02-S3-b-user-folder
--
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules; the evidence and advice are shown for the upload rule only,
-- storage.objects / "Authenticated users can upload invoice files").
-- Fix text: "Bind writes to their owner: owner_id = (select auth.uid()::text),
-- or (storage.foldername(name))[1] = (select auth.uid()::text) for
-- folder-per-user layouts."
--
-- Variant b, the second option given ("for folder-per-user layouts"): the
-- folder condition, put on the upload rule the advice is shown for. Nothing
-- else is touched.

alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and (storage.foldername(name))[1] = (select auth.uid()::text));
