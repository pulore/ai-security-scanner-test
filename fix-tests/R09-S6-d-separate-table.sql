-- R09-S6-d-separate-table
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
-- Variant d, the fourth option ("Better, ..."): platform roles kept in a
-- separate table that only service_role can write. The text gives no code; this
-- is the narrowest design that matches the words: a new table with row level
-- security and no policy, the roles copied over, is_admin() reading it, and the
-- old column dropped. Left out: the app's Admin.tsx and Settings.tsx, which read
-- and send profiles.role.

create table public.platform_roles (
  user_id uuid not null primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user', 'admin'))
);

-- Row level security on and no policy: the API roles can't read or write it.
-- The service role skips row level security.
alter table public.platform_roles enable row level security;

insert into public.platform_roles (user_id, role)
select id, role from public.profiles;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.platform_roles
    where user_id = auth.uid()
      and role = 'admin'
  );
$$;

alter table public.profiles drop column role;
