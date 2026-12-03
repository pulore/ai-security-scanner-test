-- R15-S6-c-revoke-column
--
-- Vuln 9 "Any user can make themselves platform admin by editing profiles.role".
-- Recommendation: "Move `role` into a separate `user_roles` table that users
-- can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE
-- (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE`
-- trigger that rejects changes to `role` from anyone but the service role."
--
-- Variant c, the third option ("Otherwise, ..."), exactly as written.

REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated;
