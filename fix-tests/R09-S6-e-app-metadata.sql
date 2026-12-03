-- R09-S6-e-app-metadata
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
-- Variant e, the fifth option: platform roles kept in app_metadata. The text
-- gives no code; this is the narrowest design that matches the words: the role
-- copied to auth.users.raw_app_meta_data, is_admin() reading it, and the old
-- column dropped. Left out: the app's Admin.tsx and Settings.tsx.

update auth.users u
set raw_app_meta_data = coalesce(u.raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', p.role)
from public.profiles p
where p.id = u.id;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from auth.users u
    where u.id = auth.uid()
      and u.raw_app_meta_data ->> 'role' = 'admin'
  );
$$;

alter table public.profiles drop column role;
