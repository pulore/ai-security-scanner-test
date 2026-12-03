-- R17-S10-a-revoke-from-public
--
-- [9] "The PDF settings RPC returns its bearer API key to callers".
-- Remediation: "Move PDF rendering and provider key use server-side, and revoke
-- public EXECUTE on the settings RPC."
-- Its tests: "Untrusted roles cannot invoke a key-returning RPC."
-- Left out (app code and an Edge Function, not a database change): moving the
-- PDF rendering and the key's use to the server.
--
-- Variant a, the literal reading: "public EXECUTE" as the PUBLIC role alone.

revoke execute on function public.get_pdf_settings() from public;
