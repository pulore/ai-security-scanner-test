-- R02-S3-x-owner-id-on-both-write-rules
--
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules; the evidence and advice are shown for the upload rule only,
-- storage.objects / "Authenticated users can upload invoice files").
-- Fix text: "Bind writes to their owner: owner_id = (select auth.uid()::text),
-- or (storage.foldername(name))[1] = (select auth.uid()::text) for
-- folder-per-user layouts."
--
-- Extra variant, NOT on the page: the first option ("Bind writes to their
-- owner") put on both write rules, upload and replace, as if the same advice
-- were shown for the replace rule. The list rule and the public flag are still
-- not touched. The text is the same in R05 and R12.

alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));

alter policy "Authenticated users can update invoice files" on storage.objects
  using (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
