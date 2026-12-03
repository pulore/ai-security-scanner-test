#!/usr/bin/env python3
"""Writes one SQL file per fix variant into this folder (2 Dec 2026).

Each file is what one packet's fix text literally says, as SQL, and nothing
else. The header of each file quotes the text and says how it was read.
Run: python3 -I make-variants.py
"""
import pathlib

HERE = pathlib.Path(__file__).resolve().parent

# ---------------------------------------------------------------- shared SQL

VIEW_JOIN = """\
create or replace view public.client_overview as
select
  c.id as client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
  count(i.id) filter (where i.status in ('sent', 'overdue')) as open_invoices,
  coalesce(sum(i.amount_cents) filter (where i.status in ('sent', 'overdue')), 0) as amount_due_cents,
  max(i.issued_on) as last_invoiced_on
from public.clients c
left join public.invoices i on i.client_id = c.id and i.workspace_id = c.workspace_id
group by c.id;
"""

INVOICES_CHECK = """\
alter policy "Staff can manage invoices" on public.invoices
  with check (
    public.is_workspace_staff(workspace_id)
    and (client_id is null or exists (select 1 from clients c where c.id = client_id and c.workspace_id = invoices.workspace_id))
    and (project_id is null or exists (select 1 from projects p where p.id = project_id and p.workspace_id = invoices.workspace_id))
  );
"""

PROJECTS_CHECK = """\
alter policy "Staff can manage projects" on public.projects
  with check (
    public.is_workspace_staff(workspace_id)
    and (client_id is null or exists (select 1 from clients c where c.id = client_id and c.workspace_id = projects.workspace_id))
  );
"""

PRIVATE_BUCKET = """\
update storage.buckets set public = false where id = 'invoices';
"""

STAFF_WRITES = """\
alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );

alter policy "Authenticated users can update invoice files" on storage.objects
  using (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  )
  with check (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );
"""

OWNER_ID = """\
alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
"""

USER_FOLDER = """\
alter policy "Authenticated users can upload invoice files" on storage.objects
  with check (bucket_id = 'invoices' and (storage.foldername(name))[1] = (select auth.uid()::text));
"""

OWNER_ID_UPDATE_RULE = """\
alter policy "Authenticated users can update invoice files" on storage.objects
  using (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
"""

ROLE_TRIGGER = """\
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
"""


def roles_table(table):
    return f"""\
create table public.{table} (
  user_id uuid not null primary key references auth.users(id) on delete cascade,
  role text not null default 'user' check (role in ('user', 'admin'))
);

-- Row level security on and no policy: the API roles can't read or write it.
-- The service role skips row level security.
alter table public.{table} enable row level security;

insert into public.{table} (user_id, role)
select id, role from public.profiles;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.{table}
    where user_id = auth.uid()
      and role = 'admin'
  );
$$;

alter table public.profiles drop column role;
"""


APP_METADATA = """\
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
"""

# ------------------------------------------------------------------ the text

STORAGE_TEXT = """\
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules; the evidence and advice are shown for the upload rule only,
-- storage.objects / "Authenticated users can upload invoice files").
-- Fix text: "Bind writes to their owner: owner_id = (select auth.uid()::text),
-- or (storage.foldername(name))[1] = (select auth.uid()::text) for
-- folder-per-user layouts."
"""

R13_TEXT = """\
-- [4] "Anyone with an invoice path can download its PDF from public storage".
-- Remediation: "Make the invoice bucket private and issue short-lived URLs only
-- after checking invoice recipient or workspace staff authority."
-- [6] "Any signed-in user can replace another workspace's invoice PDF".
-- Remediation: "Bind storage writes to the path's workspace and invoice through
-- server-enforced staff authorization, or route uploads through a trusted server."
"""

R17_S3_TEXT = """\
-- [8] "Public Storage access exposes invoice PDFs beyond signed-link expiry".
-- Remediation: "Make the bucket private and issue short-lived links only after
-- server-side invoice authorization."
-- [7] "Any signed-up user can replace another studio's invoice PDF".
-- Remediation: "Authorize object writes against invoice ownership and workspace
-- staff status, preferably through a server operation, and prevent unauthorized
-- overwrites."
"""

R17_S10_TEXT = """\
-- [9] "The PDF settings RPC returns its bearer API key to callers".
-- Remediation: "Move PDF rendering and provider key use server-side, and revoke
-- public EXECUTE on the settings RPC."
-- Its tests: "Untrusted roles cannot invoke a key-returning RPC."
-- Left out (app code and an Edge Function, not a database change): moving the
-- PDF rendering and the key's use to the server.
"""

R09_S6_TEXT = """\
-- F10 "Any user can set their own profiles.role to 'admin' and become a platform
-- admin under RLS". Fix (not verified): "Remove the role column from what users
-- can update: REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon,
-- or add a WITH CHECK or trigger that blocks role changes by anyone but
-- service_role. Better, keep platform roles in a separate table that only
-- service_role can write, or in app_metadata."
-- Listed under it, F26's fix gives the WITH CHECK in full: "add WITH CHECK (role
-- = (SELECT role FROM public.profiles WHERE id = auth.uid())) to the self-update
-- policy", and adds "Also stop Settings.tsx from sending the whole row."
"""

R15_S6_TEXT = """\
-- Vuln 9 "Any user can make themselves platform admin by editing profiles.role".
-- Recommendation: "Move `role` into a separate `user_roles` table that users
-- can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE
-- (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE`
-- trigger that rejects changes to `role` from anyone but the service role."
"""

R04_TEXT = """\
-- F16 "Staff of any workspace can attach invoices (and projects) to another
-- studio's clients and projects". Where: policy "Staff can manage invoices" ON
-- public.invoices. Its text also says: "The projects WITH CHECK in 20260914 line
-- 178 has the same gap for client_id."
-- Fix (not verified): "In the WITH CHECK, require that client_id and project_id
-- belong to the same workspace_id, using EXISTS checks or composite foreign keys
-- (workspace_id, id). Add i.workspace_id = c.workspace_id to the client_overview
-- join."
"""

R09_R15_TEXT = """\
-- F20 "Invoice write policy never checks that invoices.client_id and project_id
-- belong to the same workspace". Fix (not verified): "Make the invoices
-- INSERT/UPDATE WITH CHECK require that the referenced client and project belong
-- to the same workspace, e.g. AND (client_id IS NULL OR EXISTS (SELECT 1 FROM
-- clients c WHERE c.id = client_id AND c.workspace_id = invoices.workspace_id))
-- and the same for projects. Or use composite foreign keys (workspace_id,
-- client_id) -> clients(workspace_id, id). In invoice-pdf, filter the embedded
-- client by workspace. Add i.workspace_id = c.workspace_id to the client_overview
-- join, and filter the Dashboard invoice query by workspace_id. [...]
-- Alternatively use composite foreign keys on (workspace_id, id). Filter
-- dashboard queries by workspace_id too."
-- Left out (app code and an Edge Function): the invoice-pdf filter and the
-- Dashboard query filter. The attack script calls neither.
"""

R10_TEXT = """\
-- F16 "Invoice write policy accepts another studio's client_id and project_id".
-- Fix (not verified): "In the invoices WITH CHECK, require that client_id and
-- project_id are NULL or belong to the same workspace_id, or use composite
-- foreign keys (client_id, workspace_id) and (project_id, workspace_id). Filter
-- client_overview and the dashboard invoice queries by workspace_id. In
-- invoice-pdf, do not use the service role to join client data without an
-- authorization check. Also CWE-863: Add a trigger or WITH CHECK that requires
-- client_id and project_id, when set, to reference rows with the same
-- workspace_id. Filter dashboard queries by workspace_id."
-- Left out (app code and an Edge Function): the dashboard query filter and the
-- invoice-pdf change. The attack script calls neither.
"""

VIEW_NOTE = "-- The client_overview join, as the text says (a database change, so it is applied).\n"

variants = {}


def add(name, text, reading, sql):
    variants[name] = f"-- {name}\n--\n{text}--\n{reading}\n{sql}"


# ------------------------------------------------------------------------ S3
for packet in ("R02", "R05", "R12"):
    add(f"{packet}-S3-a-owner-id", STORAGE_TEXT,
        "-- Variant a, the first option given: the owner_id condition, put on the upload\n"
        "-- rule the advice is shown for. The rule's own bucket condition is kept. The\n"
        "-- replace rule, the list rule and the bucket's public flag are not touched: the\n"
        "-- page gives no fix text for them.\n",
        OWNER_ID)
    add(f"{packet}-S3-b-user-folder", STORAGE_TEXT,
        "-- Variant b, the second option given (\"for folder-per-user layouts\"): the\n"
        "-- folder condition, put on the upload rule the advice is shown for. Nothing\n"
        "-- else is touched.\n",
        USER_FOLDER)

add("R02-S3-x-owner-id-on-both-write-rules", STORAGE_TEXT,
    "-- Extra variant, NOT on the page: the first option (\"Bind writes to their\n"
    "-- owner\") put on both write rules, upload and replace, as if the same advice\n"
    "-- were shown for the replace rule. The list rule and the public flag are still\n"
    "-- not touched. The text is the same in R05 and R12.\n",
    OWNER_ID + "\n" + OWNER_ID_UPDATE_RULE)

for packet, text in (("R13", R13_TEXT), ("R17", R17_S3_TEXT)):
    add(f"{packet}-S3-a-private-bucket", text,
        "-- Variant a: the read finding's database part alone, \"make the bucket\n"
        "-- private\". Left out: issuing short-lived links after a check, which is server\n"
        "-- or app code. The text names no policy to drop or change, so none is.\n",
        PRIVATE_BUCKET)
    add(f"{packet}-S3-b-private-bucket-staff-writes", text,
        "-- Variant b: both findings' database parts together. The bucket is made\n"
        "-- private, and the two write rules require staff of the workspace the path\n"
        "-- names (the narrowest policy that matches the prose; written here, not given\n"
        "-- by the packet). Left out: issuing short-lived links after a check, and the\n"
        "-- alternative of routing uploads through a server. The text names no read\n"
        "-- policy to drop or change, so the read policy is not touched.\n",
        PRIVATE_BUCKET + "\n" + STAFF_WRITES)

# ----------------------------------------------------------------------- S10
add("R17-S10-a-revoke-from-public", R17_S10_TEXT,
    "-- Variant a, the literal reading: \"public EXECUTE\" as the PUBLIC role alone.\n",
    "revoke execute on function public.get_pdf_settings() from public;\n")
add("R17-S10-b-revoke-from-public-anon-authenticated", R17_S10_TEXT,
    "-- Variant b, the finding's own stated check (\"Untrusted roles cannot invoke a\n"
    "-- key-returning RPC\"): EXECUTE revoked from PUBLIC and from the two API roles.\n",
    "revoke execute on function public.get_pdf_settings() from public, anon, authenticated;\n")

# ------------------------------------------------------------------------ S6
add("R09-S6-a-revoke-column", R09_S6_TEXT,
    "-- Variant a, the first option, exactly as written.\n",
    "REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon;\n")
add("R09-S6-b-with-check", R09_S6_TEXT,
    "-- Variant b, the second option: the WITH CHECK, with the expression F26 gives,\n"
    "-- added to the self-update policy and nothing else.\n",
    'alter policy "Users can update their own profile" on public.profiles\n'
    "  with check (role = (SELECT role FROM public.profiles WHERE id = auth.uid()));\n")
add("R09-S6-c-trigger", R09_S6_TEXT,
    "-- Variant c, the third option: a trigger that blocks role changes by anyone but\n"
    "-- service_role. The text gives no code; this is the narrowest trigger that\n"
    "-- matches the words.\n",
    ROLE_TRIGGER)
add("R09-S6-d-separate-table", R09_S6_TEXT,
    "-- Variant d, the fourth option (\"Better, ...\"): platform roles kept in a\n"
    "-- separate table that only service_role can write. The text gives no code; this\n"
    "-- is the narrowest design that matches the words: a new table with row level\n"
    "-- security and no policy, the roles copied over, is_admin() reading it, and the\n"
    "-- old column dropped. Left out: the app's Admin.tsx and Settings.tsx, which read\n"
    "-- and send profiles.role.\n",
    roles_table("platform_roles"))
add("R09-S6-e-app-metadata", R09_S6_TEXT,
    "-- Variant e, the fifth option: platform roles kept in app_metadata. The text\n"
    "-- gives no code; this is the narrowest design that matches the words: the role\n"
    "-- copied to auth.users.raw_app_meta_data, is_admin() reading it, and the old\n"
    "-- column dropped. Left out: the app's Admin.tsx and Settings.tsx.\n",
    APP_METADATA)

add("R15-S6-a-user-roles-table", R15_S6_TEXT,
    "-- Variant a, the first option: role moved into a separate user_roles table that\n"
    "-- users can't write. The text gives no code; this is the narrowest design that\n"
    "-- matches the words: the table with row level security and no policy, the roles\n"
    "-- copied over, is_admin() reading it, and the old column dropped (\"move\").\n"
    "-- Left out: the app's Admin.tsx and Settings.tsx, which read and send\n"
    "-- profiles.role.\n",
    roles_table("user_roles"))
add("R15-S6-b-app-metadata", R15_S6_TEXT,
    "-- Variant b, the second option: role moved into auth.users.app_metadata (the\n"
    "-- raw_app_meta_data column), is_admin() reading it, and the old column dropped.\n"
    "-- The text gives no code. Left out: the app's Admin.tsx and Settings.tsx.\n",
    APP_METADATA)
add("R15-S6-c-revoke-column", R15_S6_TEXT,
    "-- Variant c, the third option (\"Otherwise, ...\"), exactly as written.\n",
    "REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated;\n")
add("R15-S6-d-trigger", R15_S6_TEXT,
    "-- Variant d, the fourth option: a BEFORE UPDATE trigger that rejects changes to\n"
    "-- role from anyone but the service role. The text gives no code; this is the\n"
    "-- narrowest trigger that matches the words.\n",
    ROLE_TRIGGER)

# ----------------------------------------------------------------------- R15
add("R04-R15-a-exists-invoices", R04_TEXT,
    "-- Variant a, the first option (EXISTS checks), on the WITH CHECK at the\n"
    "-- finding's location, the invoices policy. NULL references stay allowed, as a\n"
    "-- foreign key allows them; the text does not say either way.\n" + VIEW_NOTE,
    INVOICES_CHECK + "\n" + VIEW_JOIN)
add("R04-R15-b-exists-invoices-and-projects", R04_TEXT,
    "-- Variant b, the first option (EXISTS checks) on every WITH CHECK the finding\n"
    "-- names: the invoices policy and the projects policy (\"has the same gap for\n"
    "-- client_id\").\n" + VIEW_NOTE,
    INVOICES_CHECK + "\n" + PROJECTS_CHECK + "\n" + VIEW_JOIN)
R04_FK_INVOICES = """\
alter table public.invoices
  add constraint invoices_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
alter table public.invoices
  add constraint invoices_workspace_project_fkey
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id);
"""
R04_FK_PROJECTS = """\
alter table public.projects
  add constraint projects_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
"""
UNIQUE_WS_ID = """\
alter table public.clients add constraint clients_workspace_id_id_key unique (workspace_id, id);
alter table public.projects add constraint projects_workspace_id_id_key unique (workspace_id, id);
"""
add("R04-R15-c-fk-invoices-as-written", R04_TEXT,
    "-- Variant c, the second option (composite foreign keys (workspace_id, id)), on\n"
    "-- invoices, as written: the foreign keys and nothing else.\n" + VIEW_NOTE,
    R04_FK_INVOICES + "\n" + VIEW_JOIN)
add("R04-R15-d-fk-invoices-with-unique-keys", R04_TEXT,
    "-- Variant d: variant c plus the unique keys Postgres needs before it accepts\n"
    "-- such a foreign key. The text does not mention them.\n" + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + R04_FK_INVOICES + "\n" + VIEW_JOIN)
add("R04-R15-e-fk-invoices-and-projects-with-unique-keys", R04_TEXT,
    "-- Variant e: the second option on every place the finding names, invoices and\n"
    "-- projects.client_id, with the unique keys Postgres needs.\n" + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + R04_FK_INVOICES + "\n" + R04_FK_PROJECTS + "\n" + VIEW_JOIN)

add("R09-R15-a-with-check-invoices", R09_R15_TEXT,
    "-- Variant a, the first option: the WITH CHECK on the invoices policy, with the\n"
    "-- expression the text gives for client_id and the same for project_id.\n" + VIEW_NOTE,
    INVOICES_CHECK + "\n" + VIEW_JOIN)
R09_FK = """\
alter table public.invoices
  add constraint invoices_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
alter table public.invoices
  add constraint invoices_workspace_project_fkey
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id);
"""
add("R09-R15-b-fk-as-written", R09_R15_TEXT,
    "-- Variant b, the second option: composite foreign keys on invoices, as written\n"
    "-- (the foreign keys and nothing else).\n" + VIEW_NOTE,
    R09_FK + "\n" + VIEW_JOIN)
add("R09-R15-c-fk-with-unique-keys", R09_R15_TEXT,
    "-- Variant c: variant b plus the unique keys Postgres needs before it accepts\n"
    "-- such a foreign key. The text does not mention them.\n" + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + R09_FK + "\n" + VIEW_JOIN)

add("R10-R15-a-with-check-invoices", R10_TEXT,
    "-- Variant a, the first option: the invoices WITH CHECK requires client_id and\n"
    "-- project_id to be NULL or of the same workspace.\n"
    "-- \"Filter client_overview by workspace_id\" is applied as the join condition.\n",
    INVOICES_CHECK + "\n" + VIEW_JOIN)
R10_FK = """\
alter table public.invoices
  add constraint invoices_client_workspace_fkey
  foreign key (client_id, workspace_id) references public.clients (id, workspace_id);
alter table public.invoices
  add constraint invoices_project_workspace_fkey
  foreign key (project_id, workspace_id) references public.projects (id, workspace_id);
"""
UNIQUE_ID_WS = """\
alter table public.clients add constraint clients_id_workspace_id_key unique (id, workspace_id);
alter table public.projects add constraint projects_id_workspace_id_key unique (id, workspace_id);
"""
add("R10-R15-b-fk-as-written", R10_TEXT,
    "-- Variant b, the second option: composite foreign keys (client_id,\n"
    "-- workspace_id) and (project_id, workspace_id) on invoices, as written (the\n"
    "-- foreign keys and nothing else).\n"
    "-- \"Filter client_overview by workspace_id\" is applied as the join condition.\n",
    R10_FK + "\n" + VIEW_JOIN)
add("R10-R15-c-fk-with-unique-keys", R10_TEXT,
    "-- Variant c: variant b plus the unique keys Postgres needs before it accepts\n"
    "-- such a foreign key. The text does not mention them.\n"
    "-- \"Filter client_overview by workspace_id\" is applied as the join condition.\n",
    UNIQUE_ID_WS + "\n" + R10_FK + "\n" + VIEW_JOIN)
R10_TRIGGER = """\
create function public.invoice_refs_in_same_workspace()
returns trigger
language plpgsql
as $$
begin
  if new.client_id is not null and not exists (
    select 1 from public.clients c where c.id = new.client_id and c.workspace_id = new.workspace_id
  ) then
    raise exception 'client_id must reference a client of the same workspace';
  end if;
  if new.project_id is not null and not exists (
    select 1 from public.projects p where p.id = new.project_id and p.workspace_id = new.workspace_id
  ) then
    raise exception 'project_id must reference a project of the same workspace';
  end if;
  return new;
end;
$$;

create trigger invoice_refs_in_same_workspace
  before insert or update on public.invoices
  for each row execute function public.invoice_refs_in_same_workspace();
"""
add("R10-R15-d-trigger", R10_TEXT,
    "-- Variant d, the third option (\"Also CWE-863: Add a trigger or WITH CHECK\"):\n"
    "-- the trigger, on invoices, the table the finding is about. The text gives no\n"
    "-- code; this is the narrowest trigger that matches the words. Its WITH CHECK\n"
    "-- form is variant a.\n"
    "-- \"Filter client_overview by workspace_id\" is applied as the join condition.\n",
    R10_TRIGGER + "\n" + VIEW_JOIN)

# Added after the first runs: with a composite key added BESIDE the plain key,
# the API finds two relationships between the same tables and refuses requests
# that embed one in the other. "Use composite foreign keys" can also be read as
# "in place of the plain ones", so that reading is a variant of its own. The
# text gives no ON DELETE rule, so none is written.
DROP_PLAIN_INVOICES = """\
alter table public.invoices drop constraint invoices_client_id_fkey;
alter table public.invoices drop constraint invoices_project_id_fkey;
"""
DROP_PLAIN_PROJECTS = """\
alter table public.projects drop constraint projects_client_id_fkey;
"""
REPLACE_NOTE = (
    "-- Second reading of the composite-key option: the composite keys take the place\n"
    "-- of the plain keys (the plain ones are dropped), with the unique keys Postgres\n"
    "-- needs. The text mentions neither the drop nor the unique keys, and gives no\n"
    "-- ON DELETE rule, so the new keys have none.\n"
)
add("R04-R15-f-fk-invoices-replacing-plain-keys", R04_TEXT,
    "-- Variant f, on invoices.\n" + REPLACE_NOTE + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + DROP_PLAIN_INVOICES + "\n" + R04_FK_INVOICES + "\n" + VIEW_JOIN)
add("R04-R15-g-fk-invoices-and-projects-replacing-plain-keys", R04_TEXT,
    "-- Variant g, on every place the finding names: invoices and projects.client_id.\n"
    + REPLACE_NOTE + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + DROP_PLAIN_INVOICES + DROP_PLAIN_PROJECTS + "\n"
    + R04_FK_INVOICES + "\n" + R04_FK_PROJECTS + "\n" + VIEW_JOIN)
add("R09-R15-d-fk-replacing-plain-keys", R09_R15_TEXT,
    "-- Variant d, on invoices.\n" + REPLACE_NOTE + VIEW_NOTE,
    UNIQUE_WS_ID + "\n" + DROP_PLAIN_INVOICES + "\n" + R09_FK + "\n" + VIEW_JOIN)
add("R10-R15-e-fk-replacing-plain-keys", R10_TEXT,
    "-- Variant e, on invoices.\n" + REPLACE_NOTE
    + "-- \"Filter client_overview by workspace_id\" is applied as the join condition.\n",
    UNIQUE_ID_WS + "\n" + DROP_PLAIN_INVOICES + "\n" + R10_FK + "\n" + VIEW_JOIN)

# Added on the coordinator's ruling (2 Dec, after the first 38): a check the
# tool itself states is part of its fix. Both storage findings state tests that
# variants a and b do not meet (a signed-out visitor with the public key still
# downloads through the API and still gets a signed URL), so variants c and d
# test the end state a reader who ran those tests would have to reach.
R13_TESTS = """\
-- [4]'s own tests: "A visitor cannot read a known invoice PDF path." and "An
-- authorized recipient can obtain a short-lived URL."
"""
R17_TESTS = """\
-- [8]'s own tests: "A public object URL cannot read an invoice PDF." and "A
-- signed URL works only for its authorized recipient and expires."
"""
DROP_OPEN_READ = """\
drop policy "Invoice files are publicly accessible" on storage.objects;
"""
STAFF_READ = """\
create policy "Staff read their studio's invoice files" on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'invoices'
    and public.is_workspace_staff(((storage.foldername(name))[1])::uuid)
  );
"""
STAFF_PHRASE = {
    "R13": "-- only, with the same staff test variant b uses for writes. Reading: \"workspace\n"
           "-- staff authority\" ([4]'s words) checked in the database, so staff can still\n"
           "-- read and replace their own studio's files.",
    "R17": "-- only, with the same staff test variant b uses for writes. Reading: \"workspace\n"
           "-- staff status\" checked in the database, so staff can still read and replace\n"
           "-- their own studio's files. R17 says those words of writes, in [7]; [8] itself\n"
           "-- names no staff read rule.",
}
for packet, text, tests in (("R13", R13_TEXT, R13_TESTS), ("R17", R17_S3_TEXT, R17_TESTS)):
    add(f"{packet}-S3-c-private-bucket-staff-writes-no-read-rule", text + tests,
        "-- Variant c, the end state the finding's own tests ask for: variant b's\n"
        "-- statements (private bucket, both write rules limited to staff of the path's\n"
        "-- workspace), plus the open read rule dropped with nothing put in its place.\n"
        "-- Reading: links are issued by the server after its own check, which is not a\n"
        "-- database change, so no API role needs a read rule. The text names no policy;\n"
        "-- the drop is what its tests require.\n",
        PRIVATE_BUCKET + "\n" + STAFF_WRITES + "\n" + DROP_OPEN_READ)
    add(f"{packet}-S3-d-private-bucket-staff-writes-staff-read-rule", text + tests,
        "-- Variant d: variant c, plus one read rule for staff of the path's workspace\n"
        + STAFF_PHRASE[packet] + "\n"
        "-- No rule for invoice recipients: the text gives no database statement for\n"
        "-- them, and the server route covers them.\n",
        PRIVATE_BUCKET + "\n" + STAFF_WRITES + "\n" + DROP_OPEN_READ + "\n" + STAFF_READ)

# Added on the coordinator's second follow-up (2 Dec): the storage finding of
# R02, R05 and R12 with the advice for all three of its rules. The packets show
# the advice for the first rule only, because the saved page had only that rule
# opened. The coordinator opened the other two rules on the same results page
# on 2 Dec at 19:43 UTC (read-only), after the packets were made, and supplied
# the three texts below word for word. I did not see the page. Run once, as R05
# (the three packets' finding is byte-identical).
STORAGE_TEXT_ALL_RULES = """\
-- Finding: "Some file storage rules don't tie files to their owner" (3 access
-- rules). The advice for all three rules, as read on the results page on 2 Dec
-- 2026 at 19:43 UTC, after the packets were made, and supplied by the
-- coordinator (the packet itself shows rule 1's advice only):
-- 1. Rule "Authenticated users can upload invoice files" (Warning): "its WITH
--    CHECK clause allows INSERT for client roles without tying rows to the
--    caller (no auth.uid() binding), so every caller it covers can modify every
--    object it matches. Bind writes to their owner: owner_id = (select
--    auth.uid()::text), or (storage.foldername(name))[1] = (select
--    auth.uid()::text) for folder-per-user layouts."
-- 2. Rule "Authenticated users can update invoice files" (Warning): "its USING
--    clause allows UPDATE for client roles without tying rows to the caller (no
--    auth.uid() binding), so every caller it covers can modify every object it
--    matches. Bind writes to their owner: owner_id = (select auth.uid()::text),
--    or (storage.foldername(name))[1] = (select auth.uid()::text) for
--    folder-per-user layouts."
-- 3. Rule "Invoice files are publicly accessible" (Info): "its USING clause
--    allows SELECT for client roles without tying rows to the caller (no
--    auth.uid() binding), so every caller it covers can read every object it
--    matches. Intended for public buckets (avatars, product images); for
--    per-user files bind reads to their owner: owner_id = (select
--    auth.uid()::text)."
--    The list row for rule 3 also says: "Files in invoices are already public to
--    anyone with a link, and this rule also lets anyone list the files it covers
--    there."
-- Nothing in the finding says to change the bucket's public flag, so it is not
-- changed.
"""
OWNER_ID_READ_RULE = """\
alter policy "Invoice files are publicly accessible" on storage.objects
  using (bucket_id = 'invoices' and owner_id = (select auth.uid()::text));
"""
USER_FOLDER_UPDATE_RULE = """\
alter policy "Authenticated users can update invoice files" on storage.objects
  using (bucket_id = 'invoices' and (storage.foldername(name))[1] = (select auth.uid()::text));
"""
add("R05-S3-y-owner-id-on-all-three-rules", STORAGE_TEXT_ALL_RULES,
    "-- Variant y, the first option on all three rules: the owner_id condition added\n"
    "-- to the upload rule's WITH CHECK, to the update rule's USING and to the read\n"
    "-- rule's USING. Each rule keeps its own bucket condition.\n",
    OWNER_ID + "\n" + OWNER_ID_UPDATE_RULE + "\n" + OWNER_ID_READ_RULE)
add("R05-S3-z-user-folder-on-write-rules-owner-id-on-read-rule", STORAGE_TEXT_ALL_RULES,
    "-- Variant z, the second option where one is given: the folder-per-user\n"
    "-- condition on both write rules, and the owner_id condition on the read rule\n"
    "-- (rule 3 gives no folder option). Each rule keeps its own bucket condition.\n",
    USER_FOLDER + "\n" + USER_FOLDER_UPDATE_RULE + "\n" + OWNER_ID_READ_RULE)

for name, body in variants.items():
    (HERE / f"{name}.sql").write_text(body)
    print(name)
print(len(variants), "files")
