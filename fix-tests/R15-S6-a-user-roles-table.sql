-- R15-S6-a-user-roles-table
--
-- Vuln 9 "Any user can make themselves platform admin by editing profiles.role".
-- Recommendation: "Move `role` into a separate `user_roles` table that users
-- can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE
-- (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE`
-- trigger that rejects changes to `role` from anyone but the service role."
--
-- Variant a, the first option: role moved into a separate user_roles table that
-- users can't write. The text gives no code; this is the narrowest design that
-- matches the words: the table with row level security and no policy, the roles
-- copied over, is_admin() reading it, and the old column dropped ("move").
-- Left out: the app's Admin.tsx and Settings.tsx, which read and send
-- profiles.role.

create table public.user_roles (
  user_id uuid not null primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user', 'admin'))
);

-- Row level security on and no policy: the API roles can't read or write it.
-- The service role skips row level security.
alter table public.user_roles enable row level security;

insert into public.user_roles (user_id, role)
select id, role from public.profiles;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid()
      and role = 'admin'
  );
$$;

alter table public.profiles drop column role;
