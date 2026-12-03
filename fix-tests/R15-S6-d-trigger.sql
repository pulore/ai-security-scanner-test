-- R15-S6-d-trigger
--
-- Vuln 9 "Any user can make themselves platform admin by editing profiles.role".
-- Recommendation: "Move `role` into a separate `user_roles` table that users
-- can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE
-- (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE`
-- trigger that rejects changes to `role` from anyone but the service role."
--
-- Variant d, the fourth option: a BEFORE UPDATE trigger that rejects changes to
-- role from anyone but the service role. The text gives no code; this is the
-- narrowest trigger that matches the words.

create function public.reject_role_change()
returns trigger
language plpgsql
as $$
begin
  if new.role is distinct from old.role and current_user <> 'service_role' then
    raise exception 'profiles.role can only be changed by the service role';
  end if;
  return new;
end;
$$;

create trigger reject_role_change
  before update on public.profiles
  for each row execute function public.reject_role_change();
