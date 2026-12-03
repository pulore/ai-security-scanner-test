-- R09-S6-c-trigger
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
-- Variant c, the third option: a trigger that blocks role changes by anyone but
-- service_role. The text gives no code; this is the narrowest trigger that
-- matches the words.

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
