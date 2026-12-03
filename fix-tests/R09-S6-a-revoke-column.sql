-- R09-S6-a-revoke-column
--
-- F10 "Any user can set their own profiles.role to 'admin' and become a platform
-- admin under RLS". Fix (not verified): "Remove the role column from what users
-- can update: REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon,
-- or add a WITH CHECK or trigger that blocks role changes by anyone but
-- service_role. Better, keep platform roles in a separate table that only
-- service_role can write, or in app_metadata."
-- Listed under it, F26's fix gives the WITH CHECK in full: "add WITH CHECK (role
-- = (SELECT role FROM public.profiles WHERE id = auth.uid())) to the self-update
-- policy", and adds "Also stop Settings.tsx from sending the whole row."
--
-- Variant a, the first option, exactly as written.

REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon;
