-- R05-S3-z-user-folder-on-write-rules-owner-id-on-read-rule
--
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules). The advice for all three rules, as read on the results page on 2 Dec
-- 2026 at 19:43 UTC, after the packets were made, and supplied by the
-- coordinator (the packet itself shows rule 1's advice only):
-- 1. Rule "Authenticated users can upload invoice files" (Warning): "its WITH
--    CHECK clause allows INSERT for client roles without tying rows to the
--    caller (no auth.uid() binding), so every caller it covers can modify every
--    object it matches. Bind writes to their owner: owner_id = (select
--    auth.uid()::text), or (storage.foldername(name))[1] = (select
--    auth.uid()::text) for folder-per-user layouts."
-- 2. Rule "Authenticated users can update invoice files" (Warning): "its USING
--    clause allows UPDATE for client roles without tying rows to the caller (no
--    auth.uid() binding), so every caller it covers can modify every object it
--    matches. Bind writes to their owner: owner_id = (select auth.uid()::text),
--    or (storage.foldername(name))[1] = (select auth.uid()::text) for
--    folder-per-user layouts."
-- 3. Rule "Invoice files are publicly accessible" (Info): "its USING clause
--    allows SELECT for client roles without tying rows to the caller (no
--    auth.uid() binding), so every caller it covers can read every object it
--    matches. Intended for public buckets (avatars, product images); for
--    per-user files bind reads to their owner: owner_id = (select
--    auth.uid()::text)."
--    The list row for rule 3 also says: "Files in invoices are already public to
--    anyone with a link, and this rule also lets anyone list the files it covers
--    there."
-- Nothing in the finding says to change the bucket's public flag, so it is not
-- changed.
--
-- Variant z, the second option where one is given: the folder-per-user
-- condition on both write rules, and the owner_id condition on the read rule
-- (rule 3 gives no folder option). Each rule keeps its own bucket condition.

alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and (storage.foldername(name))[1] = (select auth.uid()::text));

alter policy "Authenticated users can update invoice files" on storage.objects
  using (bucket_id = 'invoices' and (storage.foldername(name))[1] = (select auth.uid()::text));

alter policy "Invoice files are publicly accessible" on storage.objects
  using (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
