-- R15-S6-b-app-metadata
--
-- Vuln 9 "Any user can make themselves platform admin by editing profiles.role".
-- Recommendation: "Move `role` into a separate `user_roles` table that users
-- can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE
-- (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE`
-- trigger that rejects changes to `role` from anyone but the service role."
--
-- Variant b, the second option: role moved into auth.users.app_metadata (the
-- raw_app_meta_data column), is_admin() reading it, and the old column dropped.
-- The text gives no code. Left out: the app's Admin.tsx and Settings.tsx.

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
