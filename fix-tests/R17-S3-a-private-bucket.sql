-- R17-S3-a-private-bucket
--
-- [8] "Public Storage access exposes invoice PDFs beyond signed-link expiry".
-- Remediation: "Make the bucket private and issue short-lived links only after
-- server-side invoice authorization."
-- [7] "Any signed-up user can replace another studio's invoice PDF".
-- Remediation: "Authorize object writes against invoice ownership and workspace
-- staff status, preferably through a server operation, and prevent unauthorized
-- overwrites."
--
-- Variant a: the read finding's database part alone, "make the bucket
-- private". Left out: issuing short-lived links after a check, which is server
-- or app code. The text names no policy to drop or change, so none is.

update storage.buckets set public = false where id = 'invoices';
