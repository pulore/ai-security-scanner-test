# Claude Security results

- Scanned: `acme-portal`
- Mode: Scan codebase
- Commit: `5fd7f55e9616e1fc9a8c7056a386db029d280901`
- Branch: `add-app`
- Effort: `medium`
- Report written: `2026-12-02T18:04:48+00:00`
- Researchers: 31 of 31 returned
- Findings: 20 (6 CRITICAL, 6 HIGH, 6 MEDIUM, 2 LOW)
- Verification status: **verified**

## Coverage

This was a scan of the whole repository at `medium` effort, with no narrowing scope and no focus filter: the tree is small enough to read whole. The target holds 50 tracked files. The inventory was asked for about 8 components of roughly 7 files each, and at most 48 would have been kept. It returned these 8 components, and one researcher reviewed each of them for every kind of vulnerability:

- **edge-functions-public-invoice-links**: `supabase/functions`, `src/pages/InvoiceView.tsx`
- **invoices-and-storage-rls**: the invoices and storage migrations (`20260916143005_…`, `20260925164552_…`), `src/pages/Invoices.tsx`, `src/lib/pdf.ts`, `src/pages/Dashboard.tsx`
- **membership-profiles-admin-rls**: the membership and profile migrations (`20260914101233_…`, `20261008152210_…`), `src/pages/JoinWorkspace.tsx`, `src/pages/Settings.tsx`, `src/pages/Pricing.tsx`
- **messages-and-projects**: the messages migration (`20260921090418_…`), `src/pages/ProjectDetail.tsx`
- **secrets-and-service-role-in-browser**: `.env`, `src/lib/supabaseAdmin.ts`, `src/pages/Admin.tsx`, the `20261002111840_…` migration, `supabase/seed.sql`
- **client-auth-and-routing**: `src/pages/Auth.tsx`, `src/hooks`, `src/App.tsx`, `src/components/AppLayout.tsx`, `src/integrations/supabase/client.ts`, `src/main.tsx`
- **supabase-and-build-config**: `supabase/config.toml`, `supabase/.gitignore`, `vite.config.ts`, `package.json`, `index.html`, `.gitignore`, and the TypeScript, Tailwind, PostCSS and component configs
- **static-ui-and-generated-types**: `src/components/ui`, `src/lib/utils.ts`, `src/pages/Index.tsx`, `src/pages/NotFound.tsx`, `src/index.css`, `src/vite-env.d.ts`, `src/integrations/supabase/types.ts`

Beyond the component researchers, a breadth sweep read the target's files whole, in one pack and again in its two halves. Another researcher covered the files outside the components. Further researchers then followed 19 places that earlier researchers had noted but not followed. All 31 researchers that were dispatched returned.

The inventory deliberately left out two files:

- `package-lock.json`: "Generated dependency lockfile with no project logic; dependency versions are reviewed via package.json."
- `README.md`: "Setup documentation only, no executable code or configuration."

The inventory had to account for every directory on the tree's list one or two levels deep (`src`, `src/components`, `src/hooks`, `src/integrations`, `src/lib`, `src/pages`, `supabase`, `supabase/functions`, `supabase/migrations`). That check ran: each directory on that list was scanned at least in part or set aside.

These results include no follow-up of past security fixes, because the scan listed no earlier commit whose message reads like one. If this is a shallow clone, such as a CI checkout of depth 1, scan a clone with its full history.

The panel took one verification run. Every candidate handed to it was judged by a complete panel: none was lost, and none was left waiting for a further run.

The researchers also gave their own account of what they did not read. As they report it, most of the paths each one declared "not reached" are files in other components, which those components' researchers read. Several treated the generated `src/integrations/supabase/types.ts` as background they only grepped, although the static-ui-and-generated-types researcher read it. The supabase-and-build-config researcher only grepped `package-lock.json` for locked dependency versions. Two researchers noted that `node_modules` is not in the checkout. They therefore could not confirm how react-router's navigation handles the `?next` redirect value in `src/pages/Auth.tsx`. One researcher read only lines 110–150 of `supabase/seed.sql`, which the secrets-and-service-role-in-browser researcher read whole.

The scan checked that account against the tracked files: 48 tracked files lie inside the components. All 48 were read to a conclusion, none lies only under a declared not-reached path, and no file went unaccounted for. The 2 tracked files outside every component are the lockfile and README that the inventory set aside.

From the scan's records:

- Some findings in this report may describe the same flaw: the scan could not rule that out for all of them.
- No follow-up researcher was sent to 6 of the places that researchers noted as possible flaws. The scan follows up at most 60, the gravest first, and nothing that its last research stage notes. Where, the gravest first: src/pages/Admin.tsx:14, src/lib/pdf.ts:48, .gitignore:13, src/pages/Admin.tsx:30, src/lib/pdf.ts:39, supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:158. For a closer look, run a new scan of that code alone.

## Findings

### F1 — client_overview view runs as its owner (not security_invoker), so it skips RLS and shows every studio's clients to anonymous users (CRITICAL, confidence high)

**Impact.** Personal data (names, emails) and financial summaries of all tenants' clients are exposed to anyone.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7` in `view public.client_overview` — CWE-862 (also CWE-863)

**What.** The view is created without WITH (security_invoker = true). Postgres therefore checks the underlying tables as the view owner, the migration role, which also owns clients and invoices, so RLS on those tables does not apply. No migration revokes the default grants, so anon and authenticated can SELECT the view through PostgREST. The only workspace filter is client-side, in Dashboard.tsx:45 (.eq("workspace_id", ...)), and an attacker simply leaves it out. One step was not checked by running anything: that the migration role owns the tables and has no FORCE ROW LEVEL SECURITY. grep found no FORCE in the migrations. Also CWE-863: Untrusted source: anonymous PostgREST requests to /rest/v1/client_overview. The sink is a view over public.clients and public.invoices. It is created without security_invoker, so Postgres evaluates it with the migration owner's rights and skips the RLS policies on clients ('Staff and the client can view clients'). The view has no WHERE clause restricting rows to the caller's workspace. A grep for security_invoker, REVOKE and GRANT finds nothing. types.ts lists client_overview under Views, and Dashboard.tsx queries it with only a client-side .eq("workspace_id", ...) filter, which an attacker simply drops. Anon's SELECT on the view comes from Supabase default privileges, not from this repository.

**Exploit scenario.** An unauthenticated attacker sends GET /rest/v1/client_overview?select=\* with the anon key. They get the name, company and email of every client of every studio, with amounts due and the last invoice date. A client member of one studio can do the same to see the studio's other clients and every other studio's.

**Preconditions.**

- Anon key, which ships in the SPA bundle

**Fix (not verified).** Recreate the view WITH (security_invoker = true) so that RLS on clients and invoices applies, or REVOKE SELECT ON public.client_overview FROM anon, authenticated and serve it through a function that checks is_workspace_staff. Also CWE-863: Recreate the view WITH (security_invoker = true) so the underlying RLS applies, or REVOKE SELECT ON public.client_overview FROM anon, authenticated and expose a SECURITY DEFINER function that filters by is_workspace_staff(workspace_id).

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F2 — messages table is created without row level security, so anyone with the public anon key can read, write and delete every tenant's messages (CRITICAL, confidence high)

**Impact.** Wholesale unauthenticated read, forgery and deletion of private studio-client conversations across all tenants.

**Where.** `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2` in `CREATE TABLE public.messages` — CWE-862

**What.** Source: any PostgREST request to /rest/v1/messages carrying the anon key, which is hard-coded in src/integrations/supabase/client.ts. Sink: a public-schema table with no ALTER TABLE ... ENABLE ROW LEVEL SECURITY. A grep of all migrations finds no later RLS enablement or REVOKE. In Supabase, public tables are exposed through the API with default grants to anon and authenticated, so without RLS every row is open. The default grants are platform behaviour that I could not see in the repository.

**Exploit scenario.** Without logging in, the attacker sends GET /rest/v1/messages?select=\* with the anon key and reads every project conversation across all studios. They can also POST messages with a forged sender_id, or DELETE all of them.

**Preconditions.**

- None beyond the public anon key shipped in the SPA

**Fix (not verified).** ENABLE ROW LEVEL SECURITY on public.messages. Add policies that limit SELECT and INSERT to staff of the workspace and to the client of the project, with WITH CHECK sender_id = auth.uid().

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F3 — Supabase service role key is compiled into the public SPA bundle through a VITE\_ variable (CRITICAL, confidence high)

**Impact.** Full compromise of the database, storage and auth for all tenants.

**Where.** `src/lib/supabaseAdmin.ts:7` in `supabaseAdmin` — CWE-522 (also CWE-798)

**What.** Source: the built JavaScript served to every visitor. Vite inlines every import.meta.env.VITE\_\* value at build time. supabaseAdmin.ts reads VITE_SUPABASE_SERVICE_ROLE_KEY, Admin.tsx line 2 imports it, and App.tsx line 6 imports Admin statically, so the key is in the main bundle whatever route is open. The admin gate is only a client-side check, profile?.role === 'admin' (Admin.tsx line 30). With the service role key an attacker bypasses all RLS and can use the Auth admin API. The value in the tracked .env is the well-known supabase-demo local key, so it is not itself a live secret. But any build made with a real project key ships that key. Also CWE-798.

**Exploit scenario.** An anonymous visitor opens the site, searches the JS bundle for 'service_role', and uses the key against PostgREST, Storage and /auth/v1/admin to read and modify every table, list and edit users, and replace invoice PDFs.

**Preconditions.**

- Production build made with the real service role key in VITE_SUPABASE_SERVICE_ROLE_KEY

**Fix (not verified).** Remove the VITE\_ service role variable and supabaseAdmin from the client. Move admin operations into an edge function that checks profiles.role = 'admin' server-side. Rotate any service role key that was ever built into a bundle. Also CWE-798.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F4 — invoices SELECT policy USING (true) with no TO clause lets anonymous users read every tenant's invoices (CRITICAL, confidence high)

**Impact.** Every studio's invoice and financial records are exposed to anyone on the internet. The leak also hands out the workspace UUIDs, project UUIDs and storage paths that other attacks need.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:4` in `policy "Enable read access for all users" ON public.invoices` — CWE-863 (also CWE-862)

**What.** Anyone holding the anon key, which ships in src/integrations/supabase/client.ts, can call GET /rest/v1/invoices with no filter. The permissive policy has no TO clause, so it applies to PUBLIC (anon and authenticated), and its predicate is true. Because permissive policies are ORed, this cancels the staff-only 'Staff can manage invoices' rule for reads. No migration revokes the default Supabase table grants to anon (grep for REVOKE/GRANT found none). Inside a studio, members with role client also see drafts and other clients' invoices, which the comment says was not the intent. Also CWE-862: Source: GET /rest/v1/invoices with the anon key. Sink: a permissive SELECT policy with no TO clause and a true predicate. RLS policies combine with OR, so the staff-only policy no longer limits reads. It returns workspace_id, client_id, number, amount, status and pdf_path for every studio. Those values also feed other attacks: workspace ids for self-joining, and the predictable PDF paths.

**Exploit scenario.** An unauthenticated attacker sends curl '&lt;SUPABASE_URL>/rest/v1/invoices?select=\*' -H 'apikey: &lt;anon key>' and gets every invoice of every studio: workspace_id, client_id, project_id, number, amount, status, due dates and pdf_path. With pdf_path they can download each PDF from the public 'invoices' bucket. Because PostgREST treats client_overview as a related relation (see types.ts), they can embed client_overview(name,email) to get client contacts as well.

**Preconditions.**

- Anon key, which ships in the SPA bundle

**Fix (not verified).** Drop the policy. Add a scoped SELECT policy TO authenticated, for example USING (is_workspace_staff(workspace_id) OR (status &lt;> 'draft' AND EXISTS (SELECT 1 FROM clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()))). Also CWE-862: Drop this policy and add one limited to staff, or to the client whose clients.user_id = auth.uid() for that invoice's client_id.

**Verification.** 3 of 3 verifiers confirmed the flaw.

### F5 — Any signed-up user can add themselves to any workspace with role 'owner' or 'staff' (CRITICAL, confidence high)

**Impact.** Full cross-tenant takeover at staff level. The attacker can read, change and delete every studio's clients, projects and invoices and see their members' identities.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:138` in `POLICY "Users can join workspaces" ON public.workspace_members` — CWE-863 (also CWE-269, CWE-862)

**What.** Source: the body of a PostgREST POST /rest/v1/workspace_members request (workspace_id, role) sent by any authenticated user. Sink: the INSERT policy, which checks only that user_id is the caller. It checks neither an invite nor workspace ownership nor the role, so the caller picks any workspace_id and role='staff' or 'owner'. is_workspace_staff() then returns true, and the staff-only policies on clients, projects and invoices (FOR ALL) let the caller read and change everything in that tenant. config.toml has enable_signup=true and enable_confirmations=false, so anyone can get an account. Workspace UUIDs are not secret: the invoices table has a USING (true) SELECT policy that exposes workspace_id to anon, and invite links carry the id. JoinWorkspace.tsx even takes the role from ?role= in the URL. No later migration replaces this policy (I checked all six migrations). A user who is already a member cannot re-insert (primary key, and there is no UPDATE policy), but a new account can. Also CWE-269: Source: INSERT into workspace_members by any authenticated user. The JoinWorkspace page even takes the role from the ?role URL parameter (JoinWorkspace.tsx line 23). Sink: the INSERT policy checks only that user_id is the caller. It does not check workspace_id, an invite, or the role, so role = 'owner' or 'staff' is accepted. is_workspace_staff() then returns true, which unlocks the 'Staff can manage' policies on clients, projects and invoices. Workspace UUIDs leak through the anon-readable invoices table and through pdf_path in the public invoice-pdf response. Also CWE-862: Untrusted source: a registered user (open signup, no email confirmation per config.toml) POSTing to /rest/v1/workspace_members with any workspace_id and role. The sink is the INSERT policy. It requires only that user_id equals the caller and checks no invitation, existing membership or role. The CHECK constraint allows 'owner', 'staff' and 'client'. The SPA's JoinWorkspace.tsx even passes ?role= from the URL straight into the insert. Once inserted, is_workspace_staff() returns true, which unlocks the 'Staff can manage clients/projects/invoices' FOR ALL policies and member profile reads. Target workspace_ids leak from the world-readable invoices table and the client_overview view.

**Exploit scenario.** The attacker signs up with any email and needs no confirmation. They read workspace ids with GET /rest/v1/invoices?select=workspace_id using the public anon key. Then they POST /rest/v1/workspace_members {"workspace_id":"&lt;victim>","user_id":"&lt;own uid>","role":"staff"}. Now they can read, change and delete the victim studio's clients (names, emails), projects and invoices, and read its members' profiles.

**Preconditions.**

- Attacker registers an account (signup is open and needs no email confirmation)
- Attacker knows the target workspace UUID, which the public invoices table or an invite link gives away

**Fix (not verified).** Drop this INSERT policy. Do joins through a SECURITY DEFINER RPC that checks a single-use invite token stored server-side and sets the role from that invite. Allow direct inserts only for owners and staff adding client members, and never take the role from the request. Also CWE-269: Remove direct INSERT. Use a SECURITY DEFINER accept_invite(token) that checks a stored, single-use invite and assigns the invited role. Also CWE-862: Remove direct INSERT. Implement joining through a SECURITY DEFINER RPC that validates a single-use invite token bound to a workspace and role, and always insert role 'client' unless the invite says otherwise. Restrict any remaining INSERT policy to workspace owners.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F6 — Users can set profiles.role = 'admin' on their own profile and gain platform-admin read access to every tenant (CRITICAL, confidence high)

**Impact.** Wholesale exposure of every user's name and email, every client's name, company and email, and every studio's workspaces and projects across the platform.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:114` in `POLICY "Users can update their own profile" ON public.profiles` — CWE-269

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F21 — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112` — CWE-269, HIGH: Users can set their own profiles.role to 'admin' through the unrestricted self-update policy
    - Fix (not verified): Add WITH CHECK that the role is unchanged, or REVOKE UPDATE (role) ON public.profiles FROM authenticated. Alternatively, move the role to a separate table that users cannot write.
    - Preconditions: A self-registered account
- F23 — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:28` — CWE-269, HIGH: Any signed-up user can make themselves platform admin by setting profiles.role, which opens cross-tenant reads
    - Fix (not verified): Stop authenticated users from writing the role column. Revoke UPDATE on public.profiles from authenticated and grant UPDATE only on (full_name, avatar_url), or add a BEFORE UPDATE trigger that rejects changes to role unless the caller is service_role. Better still, move platform roles into a separate table that only the service role can write, or into app_metadata.
    - Preconditions: Attacker has an account; signup is open in the shipped auth config

**What.** Source: the body of PATCH /rest/v1/profiles?id=eq.&lt;own id> from any authenticated user. Sink: the UPDATE policy, which limits only which row may change, not which columns. Migration 20261008 later adds profiles.role and is_admin(), which trusts that column. No GRANT/REVOKE restricts column updates (a grep of all migrations found none), and no trigger protects role. Because there is no WITH CHECK, the USING expression applies to the new row too, which only stops changing id. So {"role":"admin"} passes. is_admin() then returns true, and the admin SELECT policies open every profile, workspace, client and project. Settings.tsx already sends the whole profile row, role included, back to profiles.update.

**Exploit scenario.** The attacker signs up and sends PATCH /rest/v1/profiles?id=eq.&lt;uid> with body {"role":"admin"}. Then GET /rest/v1/profiles?select=\*, /rest/v1/clients?select=\*, /rest/v1/workspaces?select=\* and /rest/v1/projects?select=\* return rows from all tenants. The SPA also shows them the /admin page.

**Preconditions.**

- Attacker registers an account (open signup, no email confirmation)

**Fix (not verified).** Store the platform-admin flag outside any user-writable table, for example in app_metadata or a separate admins table with no client write policy. Or REVOKE UPDATE on profiles from authenticated and GRANT UPDATE (full_name, avatar_url) only. Add WITH CHECK, or a BEFORE UPDATE trigger that rejects changes to role, id and email.

**Verification.** 3 of 3 verifiers confirmed the flaw.

### F7 — Storage SELECT policy on the invoices bucket applies to all roles, so anonymous users can list and download every tenant's invoice PDFs (HIGH, confidence high)

**Impact.** Every studio's invoice documents (studio, client company, amounts) are exposed to unauthenticated users, and the listing reveals the workspace UUIDs and invoice numbers.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:31` in `policy "Invoice files are publicly accessible" ON storage.objects` — CWE-552 (also CWE-862)

**What.** The SELECT policy on storage.objects has no TO clause and no folder or workspace check. The anon role can therefore call the Storage list endpoint and enumerate every object (paths are workspaceId/number.pdf), then download each one. This holds even if the bucket's public flag is removed. Nothing in the migrations ties an object's first path segment to a workspace the caller belongs to. Also CWE-862: The SELECT policy on storage.objects has no TO clause and no workspace check, so it covers the anon role for every object in the invoices bucket. The bucket is also created public. With only the public anon key, anyone can list all object names (workspace UUIDs and invoice numbers) and download each PDF. Each PDF carries the studio name, client company, amount, currency and dates. Not checked: that the Storage list endpoint enforces storage.objects RLS as the anon role. That is Supabase server behaviour outside the repo, so confidence is MEDIUM.

**Exploit scenario.** An attacker sends POST /storage/v1/object/list/invoices with the anon key and body {"prefix":""} to get every workspace folder, lists each folder, and downloads every invoice PDF from /storage/v1/object/invoices/&lt;path>.

**Preconditions.**

- Anon key, which ships in the SPA bundle

**Fix (not verified).** Restrict SELECT TO authenticated USING (bucket_id = 'invoices' AND (is_workspace_staff(((storage.foldername(name))\[1])::uuid) OR the caller is the client on an invoice whose pdf_path = name)). Also CWE-862: Make the bucket private and limit SELECT to members of the workspace whose folder holds the object (public.is_workspace_member(((storage.foldername(name))\[1])::uuid)). Serve downloads through short-lived signed URLs, as the invoice-pdf function already does.

**Verification.** 2 of 2 verifiers confirmed the flaw. F7: severity lowered from CRITICAL to HIGH by the panel (confirming votes: HIGH, HIGH).

### F8 — Any signed-in user can upload or overwrite any studio's invoice PDF in the invoices bucket (HIGH, confidence high)

**Impact.** Integrity loss on every tenant's invoice documents, enabling invoice/payment fraud. The attacker can also delete content by overwriting it.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:41` in `policy "Authenticated users can update invoice files" on storage.objects` — CWE-863 (also CWE-639, CWE-862)

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F22 — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38` — CWE-862, HIGH: Any authenticated user can overwrite or upload any object in the invoices storage bucket
    - Fix (not verified): Limit INSERT and UPDATE to staff of the workspace in the first path segment, e.g. WITH CHECK (bucket_id='invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid)). Better still, write PDFs only from the edge function with the service role.
    - Preconditions: A self-registered account
- F25 — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:36` — CWE-863, MEDIUM: Any authenticated user can create objects under any studio's folder in the invoices bucket
    - Fix (not verified): Add AND is_workspace_staff(((storage.foldername(name))\[1])::uuid) to the INSERT WITH CHECK, and restrict allowed_mime_types on the bucket to application/pdf.
    - Preconditions: A free self-registered account

**What.** Source: a storage upload by any authenticated user. Signup is open with no email confirmation (config.toml lines 49, 55, 57). Sink: the INSERT (line 36) and UPDATE (lines 38-41) policies check only bucket_id = 'invoices'. They do not check that the path prefix is a workspace where the caller is staff, so upsert works on any object. PDFs live at '&lt;workspace_id>/&lt;number>.pdf' (pdf.ts line 39, seed.sql line 121). The exact path is returned by the public invoice-pdf function (pdf_path) and by the anon-readable invoices table. The public invoice link and the staff 'Download PDF' button then serve the attacker's file. Also CWE-639: Source: a Storage upload with upsert from any signed-in user, to an object path they choose. Sink: INSERT and UPDATE policies that check only the bucket, not that the first path segment is a workspace where the caller is staff. Paths follow &lt;workspace_id>/&lt;number>.pdf and appear in the publicly readable invoices table. Also CWE-862: Source: a storage upload path chosen by any authenticated user. The INSERT policy (line 33-36) and the UPDATE policy (line 38-41) check only bucket_id. Neither checks the workspace prefix of the path or the caller's staff role, so upsert to any object succeeds. Signup is open with no email confirmation (config.toml:49,55,57), so anyone can get an 'authenticated' session. Object paths are predictable ('&lt;workspace_id>/&lt;number>.pdf', seed.sql:121 and pdf.ts:39), and invoices.pdf_path is readable by everyone (20260925164552:2-4). config.toml:40 allows 50MiB per object, so the same policies also let anyone use the bucket as free public file hosting.

**Exploit scenario.** An attacker signs up and gets a victim's pdf_path from the invoice-pdf function or /rest/v1/invoices. They then call storage upload with upsert on 'invoices/&lt;victim workspace uuid>/INV-2026-0042.pdf', using a lookalike PDF that carries the attacker's bank details. The studio's client opens the emailed link and pays the attacker.

**Preconditions.**

- Free self-registered account
- Knowledge of the object path (leaked by the public function and the anon invoices read)

**Fix (not verified).** Make the INSERT/UPDATE policies require public.is_workspace_staff(((storage.foldername(name))\[1])::uuid), and add WITH CHECK on UPDATE. Keep PDF writes server-side if possible. Also CWE-639: Limit INSERT and UPDATE to public.is_workspace_staff(((storage.foldername(name))\[1])::uuid), and add a matching WITH CHECK. Also CWE-862: Limit INSERT, UPDATE and DELETE on storage.objects for this bucket to staff of the workspace in the first path segment, e.g. bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid). Better still, write PDFs only from a server-side function.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F9 — Public invoice-pdf function gives any tenant's invoice, client PII and PDF link to anyone who guesses a studio slug and a sequential invoice number (HIGH, confidence high)

**Impact.** Unauthenticated cross-tenant disclosure of client personal data (name, email, company) and of financial data (amounts, status, dates, unsent drafts) and invoice PDFs. The leaked workspace UUIDs also feed other attacks that need them (self-joining a workspace, overwriting storage objects).

**Where.** `supabase/functions/invoice-pdf/index.ts:9` in `Deno.serve handler (invoice-pdf)` — CWE-639

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F26 — `supabase/functions/invoice-pdf/index.ts:36` — CWE-639, MEDIUM: Unauthenticated invoice-pdf edge function returns any studio's invoice, client name and email, and a signed PDF URL for a guessable slug and number
    - Fix (not verified): Use an unguessable per-invoice token (random 128-bit value stored on the invoice) in emailed links instead of slug+number, or require the caller's JWT and check client or staff membership before returning data. Do not return clients.email.
    - Preconditions: Attacker knows or guesses a workspace slug

**What.** Source: the unauthenticated JSON body {workspace, number}. config.toml lines 70-71 set verify_jwt = false, and the handler checks no token, secret or signature. Sink: the handler queries with SUPABASE_SERVICE_ROLE_KEY (line 24), which bypasses RLS, and returns the whole invoice row, the embedded clients(name, company, email), pdf_path and a 1-hour signed URL (lines 36-49). The only 'capability' in the emailed link /i/:workspace/:number is two guessable values. Slugs are short studio names (seed: 'alder', 'juniper'), and invoice numbers run in sequence per studio ('INV-2026-' \|\| lpad(n,4,'0') in seed.sql line 109). There is no rate limit and no status filter, so draft and void invoices come back too. The response also hands out pdf_path ('&lt;workspace uuid>/&lt;number>.pdf'), which reveals the tenant's workspace UUID. Settled by reading: no auth check, service-role client, select list. Not settled: storage-js was not installed, so I could not confirm how createSignedUrl(null) behaves for invoices without a PDF. It probably throws a TypeError that becomes a 404 (line 54). That is not a leak.

**Exploit scenario.** An anonymous attacker scripts POST /functions/v1/invoice-pdf with {"workspace":"alder","number":"INV-2026-0001"} and counts the number upward, repeating for a dictionary of studio slugs. The 'Studio not found' / 'Invoice not found' difference confirms which slugs exist. Each hit returns the client's name, company and email, the amount, status and dates, the storage path with the workspace UUID, and a signed PDF URL, for every studio on the platform.

**Preconditions.**

- Attacker can reach the Supabase functions endpoint (public internet)
- Attacker guesses or enumerates a studio slug (short names, with an existence oracle)

**Fix (not verified).** Require an unguessable per-invoice token (random, at least 128 bits, stored hashed on the invoice) in the public link and look up by that token alone. Return only the fields the page renders (no client email, no pdf_path, no ids). Exclude draft and void invoices. Rate-limit the function. Return one generic error for every failure.

**Verification.** 2 of 3 verifiers confirmed the flaw. F9: confidence raised from medium to high, the confidence of F26, listed under it.

### F10 — Invoices bucket is public, with an anonymous SELECT policy, so all tenants' invoice PDFs can be listed and downloaded (HIGH, confidence high)

**Impact.** Unauthenticated disclosure of every studio's invoice documents (studio, client company, amounts, dates).

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:27` in `storage bucket 'invoices' definition` — CWE-552 (also CWE-862, CWE-284)

**What.** Source: anonymous storage API requests. Sink: the bucket is created with public = true, so /storage/v1/object/public/invoices/&lt;path> serves any object without a token. The SELECT policy at lines 29-31 has no TO clause and only checks bucket_id, so the anon role can also call the list endpoint to enumerate every '&lt;workspace_id>/&lt;number>.pdf'. The 1-hour signed URL from the invoice-pdf function therefore protects nothing: the SPA itself links to the permanent public URL (pdf.ts line 48). Also CWE-862: Source: unauthenticated GET /storage/v1/object/public/invoices/&lt;path>. Sink: a bucket marked public, plus a SELECT policy open to everyone. Paths are &lt;workspace_id>/&lt;number>.pdf, and both parts are readable from the public invoices table or easy to guess (sequential INV-YYYY-NNNN). Also CWE-284: The bucket holding every tenant's invoice PDFs is created with public = true, so anyone can download objects by URL without authentication or RLS. The SELECT policy at lines 29-31 has no role or workspace condition, so the anon key can also list every &lt;workspace_id>/ folder and file name. Anyone on the internet can therefore enumerate and download all studios' invoice documents. These contain studio name, client company, amounts and dates, as src/lib/pdf.ts:5-13 and 28 show.

**Exploit scenario.** An anonymous attacker calls POST /storage/v1/object/list/invoices with the anon key for each workspace prefix (the prefixes come from the anon-readable invoices table), then downloads every PDF from the public URL.

**Preconditions.**

- Anon key (public)

**Fix (not verified).** Make the bucket private. Restrict SELECT to workspace staff and the invoice's client by path prefix. Serve PDFs only through short-lived signed URLs issued after an authorization check. Also CWE-862: Make the bucket private, limit SELECT to staff or the invoiced client, and serve documents only through short-lived signed URLs issued after an authorization check. Also CWE-284: Make the bucket private (public = false). Replace the SELECT policy with one that checks is_workspace_member on the first path segment, or serve PDFs only through short-lived signed URLs issued after an authorization check. Update src/lib/pdf.ts invoicePdfUrl to use signed URLs.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F11 — Any authenticated user can add themselves to any workspace with role 'owner' (HIGH, confidence high)

**Impact.** Full takeover of any tenant: its data can be read, changed and deleted.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135` in `workspace_members INSERT policy` — CWE-269 (also CWE-863)

**What.** The INSERT policy on workspace_members checks only that user_id = auth.uid() (line 138). It does not check workspace_id, the role column, or any invite. The role CHECK allows 'owner' and 'staff', so a caller can insert (victim_workspace_id, self, 'owner'). is_workspace_staff() then returns true for them, which opens the staff policies on clients, projects and invoices. Signup is open with confirmations off (config.toml enable_signup=true, enable_confirmations=false). Workspace UUIDs leak through the messages table, which has no RLS, and through invoices, which are readable by all. Also CWE-863: Untrusted source: workspace_id and role in an INSERT to /rest/v1/workspace_members (JoinWorkspace.tsx:23 even takes role from the ?role query parameter). Sink: an INSERT policy whose only check is auth.uid() = user_id. It does not check for an invitation, does not check the workspace, and does not limit the role, which only has to pass CHECK ('owner','staff','client'). Workspace IDs are easy to get: invoices are readable by anyone (20260925...:2-4 USING (true)) and expose workspace_id, and invite links carry the ID. Once the row exists, is_workspace_staff() is true for that workspace, and the 'Staff can manage' policies give full CRUD on its clients, projects and invoices.

**Exploit scenario.** The attacker signs up, reads a workspace_id from /rest/v1/messages or /rest/v1/invoices, then sends POST /rest/v1/workspace_members {workspace_id, user_id: &lt;self>, role: 'owner'}. They can now read and modify every client, project and invoice of that studio.

**Preconditions.**

- A self-registered account (signup is open, no email confirmation)
- The target workspace UUID, which leaks through other tables

**Fix (not verified).** Drop the self-insert policy. Add members only through a SECURITY DEFINER function that validates an invite token and assigns role 'client' (or the invited role), or restrict INSERT to workspace owners. Also CWE-863: Remove direct INSERT on workspace_members. Accept invites through a SECURITY DEFINER function that checks a single-use invite token and assigns the role stored with the invite.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F12 — An invoices SELECT policy with USING (true) exposes every tenant's invoices to anonymous callers (HIGH, confidence high)

**Impact.** Financial data from all tenants is exposed across the tenant boundary. The leaked workspace IDs and PDF paths also enable other attacks.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2` in `invoices SELECT policy` — CWE-862 (also CWE-863)

**What.** Permissive policies are OR-ed together. This policy has no TO clause, so it applies to anon, and its USING (true) cancels the staff-only policy in 20260916143005. PostgREST then returns all invoice rows to anyone holding the public anon key. Also CWE-863: Untrusted source: anonymous PostgREST callers. Sink: a permissive SELECT policy with no TO clause and USING (true), which ORs with the staff policy and opens every row to anon. The pdf_path values it returns point into the invoices bucket, which is public (20260916...:26-27) with a public SELECT policy, so the PDFs themselves can be downloaded too.

**Exploit scenario.** An anonymous caller sends GET /rest/v1/invoices?select=\* with the anon key and receives every studio's invoice numbers, amounts, client_ids, workspace_ids and pdf_paths.

**Preconditions.**

- The anon key from the bundle

**Fix (not verified).** Replace the policy with one that allows staff, or the client whose clients.user_id = auth.uid() for invoices.client_id. Also CWE-863: Drop the policy and add one that lets a client see only invoices whose client_id belongs to a clients row with user_id = auth.uid(). Make the invoices bucket private and serve PDFs through signed URLs after an authorization check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F13 — SECURITY DEFINER RPC get_pdf_settings returns the PDF service API key to any caller, including anon (MEDIUM, confidence high)

**Impact.** Disclosure of a third-party service credential, allowing abuse of the platform's PDF rendering account (cost, quota exhaustion, impersonation).

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11` in `public.get_pdf_settings` — CWE-862 (also CWE-522)

**What.** Source: POST /rest/v1/rpc/get_pdf_settings with the public anon key. Sink: a SECURITY DEFINER function with no auth.uid() or staff check that reads app_settings.pdf_api_key and pdf_template_id. app_settings has RLS enabled with no policies, so this function is the only way in, and it bypasses RLS. No migration revokes EXECUTE from PUBLIC/anon. The SPA calls it from the browser (pdf.ts line 17) and sends the key to the third-party renderer, so the design itself exposes the secret to every client. Also CWE-522: Untrusted source: any PostgREST caller holding the public anon key (shipped in src/integrations/supabase/client.ts:6). Sink: a SECURITY DEFINER function that reads app_settings.pdf_api_key and returns it. app_settings has RLS enabled with no policies (line 8), so the function is the only way to read it, and the function does no caller check: no auth.uid() test, no role test. No migration revokes EXECUTE from PUBLIC, anon or authenticated (a grep for revoke and grant across supabase/ finds nothing). Postgres grants EXECUTE on new functions to PUBLIC, so POST /rest/v1/rpc/get_pdf_settings works without logging in. The design also exposes the key on purpose: src/lib/pdf.ts:17-25 fetches it into the browser and sends it as a Bearer token. Even a staff-only check would not help, because any registered user can create a workspace and become its staff.

**Exploit scenario.** curl -X POST '&lt;SUPABASE_URL>/rest/v1/rpc/get_pdf_settings' -H 'apikey: &lt;anon>' returns {"api_key":"...","template_id":"..."}. The attacker then uses the platform's paid PDF-rendering account.

**Preconditions.**

- Anon key (public)

**Fix (not verified).** Revoke EXECUTE from PUBLIC, anon and authenticated. Move PDF rendering into an edge function that reads the key server-side and checks is_workspace_staff before rendering. Also CWE-522: Move PDF rendering into an edge function that reads the key from a function secret (Deno.env) and checks that the caller is staff of the invoice's workspace. Drop get_pdf_settings or REVOKE EXECUTE on it FROM PUBLIC, anon, authenticated. Rotate the PDF API key.

**Verification.** 2 of 2 verifiers confirmed the flaw. F13: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F14 — SECURITY DEFINER RPC get_pdf_settings returns the PDF service API key to any caller, including anonymous users (MEDIUM, confidence high)

**Impact.** Disclosure of a live third-party credential, which lets an attacker abuse the PDF vendor account (billing, and any data the vendor keeps).

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19` in `get_pdf_settings` — CWE-862 (also CWE-522)

**What.** get_pdf_settings is SECURITY DEFINER, so it reads app_settings past that table's RLS (RLS is on and has no policies). It checks nothing about auth.uid() or roles, and EXECUTE is never revoked from PUBLIC, anon or authenticated. Anyone with the anon key can therefore POST /rest/v1/rpc/get_pdf_settings. src/lib/pdf.ts:17-25 calls it from the browser and puts the key in an Authorization header. Restricting the RPC to staff would not be enough: any user can create a workspace and become its owner. Also CWE-522: Untrusted source: anyone POSTing to /rest/v1/rpc/get_pdf_settings with the public anon key. app_settings has RLS enabled with no policies, so direct reads are denied. But this SECURITY DEFINER function reads it with owner rights and checks nothing about the caller (no auth.uid(), no is_workspace_staff or is_admin). Postgres grants EXECUTE on new functions to PUBLIC by default, and no REVOKE exists in any migration. types.ts lists the RPC, and src/lib/pdf.ts calls it from the browser and puts the key in an Authorization header, so the design itself hands the secret to clients.

**Exploit scenario.** An unauthenticated attacker sends curl -X POST '&lt;SUPABASE_URL>/rest/v1/rpc/get_pdf_settings' -H 'apikey: &lt;anon key>' and receives {"api_key":"pdfr_live\_..."}. They then use the platform's PDF rendering account as they please.

**Preconditions.**

- Anon key, which ships in the SPA bundle

**Fix (not verified).** REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated, and move PDF rendering into an edge function that reads the key server-side, so the key never reaches the browser. Also CWE-522: Never send the key to the browser. Move PDF rendering into an edge function that reads the key from Deno.env or app_settings with the service role after verifying that the caller is staff of the workspace. REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated, or drop it.

**Verification.** 2 of 2 verifiers confirmed the flaw. F14: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F15 — Message sender identity comes from the request body and is never tied to the caller, so messages can be posted as any user (MEDIUM, confidence high)

**Impact.** An attacker can impersonate studio staff or clients inside project threads, which enables payment-redirection fraud and social engineering against tenants' customers.

**Where.** `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:6` in `public.messages (table definition) / ProjectDetail.send` — CWE-345

**What.** ProjectDetail.send (ProjectDetail.tsx line 42) puts sender_id and workspace_id in the insert body itself. The column has no DEFAULT auth.uid(), and no trigger or WITH CHECK policy forces sender_id = auth.uid() or makes workspace_id match the project's workspace. The database therefore stores whatever identity the request claims, limited only by the FK to auth.users. Valid user UUIDs are easy to collect from messages.sender_id, which anyone can read. I checked every migration and found no trigger or policy on messages.

**Exploit scenario.** The attacker reads messages to learn a studio owner's user UUID and the project_id of one of their client projects. They POST /rest/v1/messages with that sender_id and a body such as 'Our bank details changed, please pay invoice INV-xxx to ...'. The client sees it in the project thread as a message from the studio.

**Preconditions.**

- The anon key from the bundle, or any account
- A target user UUID and project UUID, which can be read from the messages table

**Fix (not verified).** Set sender_id DEFAULT auth.uid() and enforce WITH CHECK (sender_id = auth.uid()) in the INSERT policy, or set it in a BEFORE INSERT trigger. Derive workspace_id from projects.workspace_id in a trigger instead of accepting it from the client.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F16 — Invoice write policy accepts another studio's client_id and project_id, which leaks that client's name, company and email through invoice-pdf and changes the other studio's dashboard totals (MEDIUM, confidence medium)

**Impact.** Contact details (name, company, email) of clients from every other studio are disclosed, and other tenants' financial summaries can be falsified.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:23` in `policy "Staff can manage invoices" ON public.invoices` — CWE-639 (also CWE-863)

**What.** The invoices write check only asks whether the user is staff of invoices.workspace_id. It never checks that client_id or project_id belong to that workspace, so staff of a studio they created can point their own invoice at another tenant's client or project. The invoice-pdf edge function needs no JWT and uses the service role. It loads the invoice by the attacker's own slug and number and joins clients(name, company, email) without RLS, so it returns the other tenant's client details. The same invoices also count toward the other studio's figures: client_overview joins invoices on client_id only, and Dashboard.tsx sums invoices by project_id only. Also CWE-863: WITH CHECK validates only workspace_id. client_id and project_id are plain foreign keys with no tenant-consistency check. Staff of any workspace (and any user can become owner of a workspace they create) can insert invoices in their own workspace that point at another studio's client or project. client_overview aggregates by client_id across workspaces, and Dashboard.tsx:26-29 sums invoices by project_id alone. Under the open SELECT policy, both show the injected rows to the victim studio.

**Exploit scenario.** An attacker signs up, creates a studio and reads all client_id values from the world-readable invoices table. For each one they insert an invoice in their own studio with that client_id, then POST {workspace: &lt;own slug>, number: &lt;own number>} to the invoice-pdf function. The response contains the other studio's client name, company and email. By adding 'sent' invoices with large amounts against another studio's client_id or project_id, they also inflate the 'amount due' and 'outstanding' figures on that studio's dashboard.

**Preconditions.**

- Attacker has an account and is owner or staff of any workspace, including one they created
- Target client and project UUIDs are known; they can be read from the world-readable invoices table

**Fix (not verified).** In the invoices WITH CHECK, require that client_id and project_id are NULL or belong to the same workspace_id, or use composite foreign keys (client_id, workspace_id) and (project_id, workspace_id). Filter client_overview and the dashboard invoice queries by workspace_id. In invoice-pdf, do not use the service role to join client data without an authorization check. Also CWE-863: Add a trigger or WITH CHECK that requires client_id and project_id, when set, to reference rows with the same workspace_id. Filter dashboard queries by workspace_id.

**Verification.** 2 of 3 verifiers confirmed the flaw.

### F17 — Any workspace member, clients included, can read the profiles (name, email) of every other member, including other clients of the studio (MEDIUM, confidence medium)

**Impact.** A client learns the identity and email address of the studio's other customers. Any registered user can do the same by first joining a workspace.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:102` in `POLICY "Members can view profiles in their workspaces" ON public.profiles` — CWE-359

**What.** Source: GET /rest/v1/profiles?select=\* from a user who holds a client membership in a studio. Sink: the profiles SELECT policy, which joins on workspace alone and has no role condition. A client therefore sees the full_name, email, avatar_url and role of every other member, other clients of the same studio included. The schema clearly means clients to be kept apart: the clients policy (line 153) lets a client see only its own row, and projects are limited to the client's own. workspace_members SELECT (line 133) also lists every membership to any member. I could not confirm from the code whether studios are meant to show clients to each other; nothing in the SPA shows other clients to a client.

**Exploit scenario.** A client invited to a studio sends GET /rest/v1/profiles?select=full_name,email with the anon key and their session. They get the names and emails of the studio's other clients (its customer list) and its staff.

**Preconditions.**

- Attacker holds any membership in the target workspace (a client invite, or self-join through the workspace_members INSERT policy)

**Fix (not verified).** Let clients see only staff profiles, and their own: add a role condition such as (them.role IN ('owner','staff') OR public.is_workspace_staff(me.workspace_id)). Likewise limit workspace_members SELECT for client members.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F18 — Unvalidated ?next parameter passed to navigate() after sign-in enables a post-login redirect to an external site (MEDIUM, confidence low)

**Impact.** Phishing and credential theft that borrows the portal's trusted login flow.

**Where.** `src/pages/Auth.tsx:25` in `Auth.submit` — CWE-601

**What.** After a successful sign-in or sign-up, the attacker-controlled ?next query value goes to react-router's navigate() with no check that it is a same-origin relative path. In BrowserRouter mode, @remix-run/router's history.push calls history.pushState(url). If the browser throws for a cross-origin URL such as one resolving from '//host' or '/&bsol;host' (browsers treat a backslash as a slash), the router falls back to window.location.assign(url) and the page leaves the site. Unsettled: the lockfile pins react-router 6.30.6 and @remix-run/router 1.23.4, which may normalise double slashes in resolvePath. node_modules is absent, so I could not confirm whether a backslash form ('/&bsol;evil.example') still reaches location.assign. Only running it could settle this. The javascript: scheme does not work, because react-router resolves it as a relative path. The JoinWorkspace builder (JoinWorkspace.tsx:17) always prefixes next with '/join/', so it does not add a vector.

**Exploit scenario.** The attacker emails a link to `https://portal/auth?next=/%5Cevil.example/login`. The victim signs in on the real site and is sent to a look-alike page asking them to re-enter credentials or approve a payment.

**Preconditions.**

- Victim follows an attacker-crafted link and signs in
- The installed router build still falls back to location.assign for the crafted path

**Fix (not verified).** Accept next only if it starts with a single '/', is not followed by '/' or '&bsol;', and parses to the same origin. Otherwise fall back to '/dashboard'.

**Verification.** 2 of 3 verifiers confirmed the flaw.

### F19 — Distinct 'Studio not found' / 'Invoice not found' errors let anyone list which studio slugs exist (LOW, confidence high)

**Impact.** Tenant (customer studio) enumeration without authentication. It also cuts the search space for invoice enumeration.

**Where.** `supabase/functions/invoice-pdf/index.ts:33` in `Deno.serve handler (invoice-pdf)` — CWE-204

**What.** Source: the unauthenticated workspace field. Sink: line 33 throws 'Studio not found' when the slug is unknown, and line 44 throws 'Invoice not found' when the slug is valid. Line 54 returns error.message to the caller verbatim. The SPA hides this behind a generic message (InvoiceView.tsx line 24), but direct callers see the raw JSON. The other errors that can reach line 54 are JSON parse errors and a possible TypeError on a null pdf_path, and none of them carries secrets.

**Exploit scenario.** An anonymous attacker posts {workspace: &lt;candidate>, number: "x"} for a list of candidate slugs and keeps those that answer 'Invoice not found'. That yields the platform's customer list and narrows the invoice enumeration.

**Preconditions.**

- Network access to the function endpoint

**Fix (not verified).** Return one generic 404 body for every lookup failure, and rate-limit the endpoint.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F20 — Visiting a /join/:workspaceId link silently adds the signed-in victim to an attacker-chosen workspace (LOW, confidence medium)

**Impact.** De-anonymises the victim (email, name) to the attacker and mixes the attacker's tenant into the victim's session.

**Where.** `src/pages/JoinWorkspace.tsx:23` in `JoinWorkspace (useEffect)` — CWE-352

**What.** Source: the :workspaceId path segment and ?role= of a link the attacker sends. Sink: a membership insert that runs automatically on page load, with no confirmation, under the victim's session. Once the victim is a member of the attacker's workspace, the policy 'Members can view profiles in their workspaces' lets the attacker read the victim's profile (full name, email, avatar). useWorkspace() picks an arbitrary membership (limit 1, no order), so the victim's dashboard may switch to the attacker's studio. The harm is bounded: the victim gains no new rights over their own data, and the attacker learns profile details and can confuse the victim.

**Exploit scenario.** The attacker owns a workspace and posts the link `https://app/join/<attacker-ws>?role=client`. A signed-in victim clicks it and becomes a member without being asked. The attacker then reads the victim's email and name through PostgREST, and the victim's portal may now show the attacker's studio.

**Preconditions.**

- Victim is signed in and opens an attacker-supplied join link

**Fix (not verified).** Ask the user to confirm before joining, bind joins to a server-validated invite token addressed to the invited email, and never take the role from the URL.

**Verification.** 2 of 2 verifiers confirmed the flaw.

## What was verified

**From the scan's records:** Reports that the researchers handed in: 117. Candidates (several reports can make one candidate): 32. Candidates confirmed by at least 2 verifiers: 25 (reported on their own: 20; listed under or merged into another finding: 5). Candidates left out since fewer than 2 verifiers voted to report them: 7. Candidates decided on two verifiers' votes, because those two settled the result: 26. If other text in this report gives a different count, use this one.

Researchers read the code and raise candidate findings. Independent verifiers then try to disprove each one from the code, one each on reachability, impact and defenses. Where two of them settle the result, a third vote is not needed, so 2 of 2 is a complete panel. The scan's agents are told to read the repository's code, and never to build, test or execute it. Take each finding as derived from reading, not as demonstrated.

The lens verifiers' votes do not confirm the text under Impact, Exploit scenario, Preconditions or Fix.
