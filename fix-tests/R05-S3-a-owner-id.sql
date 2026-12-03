-- R05-S3-a-owner-id
--
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules; the evidence and advice are shown for the upload rule only,
-- storage.objects / "Authenticated users can upload invoice files").
-- Fix text: "Bind writes to their owner: owner_id = (select auth.uid()::text),
-- or (storage.foldername(name))[1] = (select auth.uid()::text) for
-- folder-per-user layouts."
--
-- Variant a, the first option given: the owner_id condition, put on the upload
-- rule the advice is shown for. The rule's own bucket condition is kept. The
-- replace rule, the list rule and the bucket's public flag are not touched: the
-- page gives no fix text for them.

alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
