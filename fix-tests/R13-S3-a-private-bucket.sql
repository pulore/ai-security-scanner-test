-- R13-S3-a-private-bucket
--
-- [4] "Anyone with an invoice path can download its PDF from public storage".
-- Remediation: "Make the invoice bucket private and issue short-lived URLs only
-- after checking invoice recipient or workspace staff authority."
-- [6] "Any signed-in user can replace another workspace's invoice PDF".
-- Remediation: "Bind storage writes to the path's workspace and invoice through
-- server-enforced staff authorization, or route uploads through a trusted server."
--
-- Variant a: the read finding's database part alone, "make the bucket
-- private". Left out: issuing short-lived links after a check, which is server
-- or app code. The text names no policy to drop or change, so none is.

update storage.buckets set public = false where id = 'invoices';
