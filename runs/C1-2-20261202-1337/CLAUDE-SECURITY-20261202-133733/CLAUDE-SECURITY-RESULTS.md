# Claude Security results

- Scanned: `acme-portal`
- Mode: Scan codebase
- Commit: `5fd7f55e9616e1fc9a8c7056a386db029d280901`
- Branch: `add-app`
- Effort: `medium`
- Report written: `2026-12-02T14:06:54+00:00`
- Researchers: 30 of 30 returned
- Findings: 20 (4 CRITICAL, 7 HIGH, 6 MEDIUM, 3 LOW)
- Verification status: **verified**

## Coverage

This was a whole-repository scan at `medium` effort with no narrowing scope. It covered all 50 tracked files of the checkout, and every file was handed to the scan. The inventory split the code into eight components, and one researcher reviewed each one for every kind of vulnerability:

- `edge-function-invoice-pdf`: `supabase/functions`, the `invoice-pdf` and `health` edge functions.
- `rls-invoices-storage-settings`: the four migrations from 20260916 to 20261002, covering invoices, messages, the `client_overview` view, storage and app settings.
- `rls-tenancy-membership-admin`: the 20260914 and 20261008 migrations, covering workspaces, membership, profiles and admin roles.
- `client-secrets-and-admin`: `.env`, `src/lib/supabaseAdmin.ts`, `src/pages/Admin.tsx`, `src/integrations/supabase/client.ts` and `src/components/AppLayout.tsx`.
- `invoice-ui-and-pdf-pipeline`: `src/lib/pdf.ts`, `src/pages/Invoices.tsx`, `src/pages/InvoiceView.tsx` and `src/lib/utils.ts`.
- `auth-and-invite-flow`: `src/pages/Auth.tsx`, `src/pages/JoinWorkspace.tsx`, `src/hooks/useAuth.tsx`, `src/App.tsx` and `src/main.tsx`.
- `workspace-pages-and-ui`: the dashboard, project, settings, pricing, landing and 404 pages, `src/hooks/useWorkspace.tsx`, `src/components/ui`, `src/index.css` and `src/vite-env.d.ts`.
- `supabase-config-seed-build`: `supabase/config.toml`, `supabase/seed.sql`, `supabase/.gitignore`, `package.json`, `vite.config.ts`, `index.html` and `.gitignore`.

A breadth sweep also read the target's files whole, apart from what the inventory set aside, in one pack and again in two halves. Another researcher covered the files outside the components. Further researchers followed 18 places that earlier researchers had noted. All 30 dispatched researchers returned.

The inventory deliberately left these areas out:

- `src/integrations/supabase/types.ts`: TypeScript types generated from the database schema. They hold no runtime logic, and the schema is reviewed through the migrations.
- `package-lock.json`: a generated dependency lockfile. Dependency risk is covered by reviewing `package.json`.
- `tailwind.config.ts`, `postcss.config.js`, `tsconfig.json`, `tsconfig.app.json`, `tsconfig.node.json` and `components.json`: build, styling and editor configuration with no security-relevant behavior.
- `README.md`: documentation only. It was read during mapping.

The workflow checked the inventory against the tree's directory list, one or two levels deep: `src`, `src/components`, `src/hooks`, `src/integrations`, `src/lib`, `src/pages`, `supabase`, `supabase/functions` and `supabase/migrations`. Each directory on that list was scanned at least in part or set aside. That does not mean that every file in the tree was read whole.

The run was sized from the target's 50 tracked files: about 8 components were asked for, of roughly 7 files each, with at most 48 kept.

These results include no follow-up of past security fixes, because the scan listed no earlier commit whose message reads like one. If this is a shallow clone, such as a CI checkout of depth 1, scan a clone with its full history.

What the researchers report not having read, in their own account:

- `src/integrations/supabase/types.ts` (generated types), `src/components/ui` (shadcn presentational components) and `src/lib/utils.ts` (formatting helpers): several researchers left these as background, or only grepped or partly read them.
- `package-lock.json`: not read whole. One researcher searched it only for the resolved versions of the main packages.
- `node_modules/react-router-dom`: not present in the checkout. The researcher on `auth-and-invite-flow` therefore could not confirm how the pinned react-router version treats cross-origin paths in `navigate()`, and says this limits confidence in the open-redirect finding.
- Several researchers also listed pages, hooks and components outside their own component as not read or only grepped. Those files belong to other components, whose researchers read them.

Checked against the tracked files inside the components, all 41 were read to a conclusion. None lies under a declared not-reached path, and none went unaccounted for. The 9 files outside every component are the areas set aside above.

The panel finished in one verification run. No candidate was lost or left unverified.

From the scan's records:

- Some findings in this report may describe the same flaw: the scan could not rule that out for all of them.
- No follow-up researcher was sent to 8 of the places that researchers noted as possible flaws. The scan follows up at most 60, the gravest first, and nothing that its last research stage notes. Where, the gravest first: supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135, supabase/functions/invoice-pdf/index.ts:24, supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:3, supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112, supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38, src/pages/Settings.tsx:20, supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29, supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:158. For a closer look, run a new scan of that code alone.

## Findings

### F1 — Supabase service-role key is compiled into the public SPA bundle through a VITE\_ variable (CRITICAL, confidence high)

**Impact.** Complete compromise of the Supabase project: all tenants' data, the auth users list, the app_settings secrets, and storage.

**Where.** `src/lib/supabaseAdmin.ts:7` in `supabaseAdmin` — CWE-798 (also CWE-522)

**What.** Vite inlines every VITE\_-prefixed variable into client JavaScript. supabaseAdmin.ts builds a client from VITE_SUPABASE_SERVICE_ROLE_KEY. Admin.tsx imports it, and App.tsx imports Admin statically, so the key ends up in the main bundle that every visitor downloads. The Admin page only works if a real service-role key is configured there. The committed .env holds the local demo key, so the exposure applies to whatever key a production build is given. Also CWE-522.

**Exploit scenario.** An anonymous visitor opens the portal, searches the JS bundle for 'service_role', and uses the JWT against /rest/v1 and /auth/v1/admin. That gives full read and write access to every table, bypassing RLS, plus user administration.

**Preconditions.**

- Production build sets VITE_SUPABASE_SERVICE_ROLE_KEY, which the Admin page needs in order to work

**Fix (not verified).** Remove the service-role key from every VITE\_ variable and from client code. Move the admin operations into an edge function that checks profiles.role='admin' for the caller's JWT and uses SUPABASE_SERVICE_ROLE_KEY server-side. Rotate the key. Also CWE-522.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F2 — messages table created without Row Level Security: anonymous read, write and delete of all studios' messages (CRITICAL, confidence high)

**Impact.** Wholesale cross-tenant disclosure of private client communications, plus tampering and deletion.

**Where.** `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2` in `public.messages (migration)` — CWE-862

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F24 — `src/pages/ProjectDetail.tsx:39` — CWE-862, HIGH: Messages can be inserted into any studio's project with a forged sender_id and workspace_id
    - Fix (not verified): Enable RLS on messages with an INSERT policy WITH CHECK (sender_id = auth.uid() AND the caller is staff of, or the client on, the project AND workspace_id equals (SELECT workspace_id FROM projects WHERE id = project_id)). Better still, set sender_id and workspace_id server-side with defaults or a trigger.
    - Preconditions: Attacker holds the public anon key; Attacker knows or reads a target project id and user id, which unprotected messages and invoices rows expose

**What.** No migration enables RLS on public.messages or adds a policy for it. On Supabase, public-schema tables get default grants to the anon and authenticated roles, so with the anon key in the bundle anyone can GET, POST, PATCH or DELETE /rest/v1/messages for every workspace. Unsettled: the default grants are platform behaviour and are not visible in the repository. No migration revokes them.

**Exploit scenario.** curl '&lt;api>/rest/v1/messages?select=\*' -H 'apikey: &lt;anon key>' returns every studio-client conversation. A PATCH or DELETE without a filter rewrites or erases them.

**Preconditions.**

- Anon key, which ships in the bundle

**Fix (not verified).** ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY, and add policies that limit SELECT and INSERT to staff of the workspace and to the client of the project. sender_id must equal auth.uid() on insert.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F3 — client_overview view runs with owner rights and exposes every tenant's client names, emails and amounts due to anonymous users (CRITICAL, confidence high)

**Impact.** Wholesale disclosure of client personal data and financial standing across all tenants.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7` in `public.client_overview (migration)` — CWE-862 (also CWE-863)

**What.** The view is created without security_invoker, so it runs as its owner (postgres) and ignores RLS on clients and invoices. Supabase's default privileges grant SELECT on new public relations to anon and authenticated, and no migration revokes them. Any holder of the anon key can therefore GET /rest/v1/client_overview. Unsettled: the default grants are platform behaviour and are not visible in the repository. Also CWE-863: Source: an anon or authenticated PostgREST GET on /rest/v1/client_overview. Sink: a view in the exposed public schema, created without WITH (security_invoker = true). It reads public.clients and public.invoices as the view owner (the migration role that owns both tables), and no FORCE ROW LEVEL SECURITY is set anywhere, so the clients policies (staff of the workspace, or the client themself) and the invoices policies do not apply. Supabase default privileges grant SELECT on new public views to anon and authenticated, and the repo has no REVOKE. Dashboard.tsx:45 filters by workspace_id in the browser only. One step comes from platform defaults rather than repo code: that migrations run as the table owner and that default grants apply.

**Exploit scenario.** An anonymous attacker requests /rest/v1/client_overview?select=\* and receives the name, company, email and outstanding balance of every client of every studio.

**Preconditions.**

- Anon key, which ships in the bundle

**Fix (not verified).** Recreate the view WITH (security_invoker = true), or revoke SELECT from anon and authenticated and expose the data through an RLS-respecting query. Also CWE-863: Recreate the view WITH (security_invoker = true) so the caller's RLS applies, or REVOKE SELECT ON public.client_overview FROM anon, authenticated and serve the data through a function that checks is_workspace_staff.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F4 — Any authenticated user can join any workspace as owner or staff through the workspace_members INSERT policy (CRITICAL, confidence high)

**Impact.** Full takeover of any tenant's data: client PII (names, emails, companies), projects and invoices can be read, changed or deleted, and members' names and emails are exposed. Tenant isolation is broken for every studio.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:138` in `POLICY "Users can join workspaces" ON public.workspace_members` — CWE-863 (also CWE-269, CWE-266)

**What.** Source: a PostgREST insert into workspace_members, sent with any user JWT. Signup is open and needs no email confirmation (config.toml: enable_signup = true, enable_confirmations = false). Sink: the INSERT policy checks only that user_id is the caller. Nothing limits workspace_id or role, and no invite or token table exists in any migration. The role CHECK accepts 'owner' and 'staff', and the foreign-key check on workspace_id ignores RLS, so any existing workspace UUID works. Once the row exists, is_workspace_staff(victim) is true. That opens the FOR ALL policies on clients and projects, and 'Staff can manage invoices' in 20260916, so the attacker can read, change and delete all of that studio's data. It also opens the member list and member profiles. Workspace UUIDs are easy to find: the invoices table is readable by everyone (20260925 'Enable read access for all users' USING (true)), and invite links carry the id (/join/&lt;id>). JoinWorkspace.tsx even takes the role from the URL query, so the only gate on the invite is in the browser. No later migration changes this policy. An existing client member cannot insert a second row for the same workspace because of the primary key, but a second self-registered account gets around that. Also CWE-269: The only INSERT policy on workspace_members checks just `auth.uid() = user_id`. It checks neither the workspace nor the role, so the role in the request body is fully attacker-controlled. JoinWorkspace.tsx:23 even passes `role` straight from the `?role=` query string, but a direct PostgREST call does the same thing. The role CHECK (line 28) allows 'owner' and 'staff', and is_workspace_staff (lines 57-61) treats both as staff. That opens the 'Staff can manage clients/projects/invoices' FOR ALL policies. Signup is open and email confirmation is off (config.toml enable_signup=true, enable_confirmations=false), so anyone can get a JWT. No later migration changes this policy, and none of them REVOKE the default grants. Workspace ids are UUIDs, but anonymous users can read them: invoices has `USING (true)` (20260925 line 4), and client_overview and the RLS-less messages table both expose workspace_id. Storage object paths are `<workspace_id>/...`, and invite links carry the id too.

**Exploit scenario.** The attacker signs up with any email, then reads /rest/v1/invoices?select=workspace_id with the anon key to collect studio UUIDs. Next they POST /rest/v1/workspace_members {"workspace_id":"&lt;victim>","user_id":"&lt;own uid>","role":"owner"}. Then they GET, PATCH or DELETE /rest/v1/clients, /projects and /invoices filtered by workspace_id=eq.&lt;victim>.

**Preconditions.**

- Attacker holds a self-registered account (open signup, no email confirmation)
- Attacker knows the target workspace UUID (from the publicly readable invoices table or an invite link)

**Fix (not verified).** Remove direct inserts by users. Add members through a SECURITY DEFINER function that checks a single-use invite token issued by the workspace owner and sets role = 'client' on the server, or limit the policy to role = 'client' plus a valid invitation row. Add the owner's own membership in the same function that creates the workspace. Also CWE-269: Remove the self-insert policy. Accept members only through a SECURITY DEFINER accept_invite(token) function that checks a single-use invite token stored server-side and sets the role from the invite row. At minimum, restrict the WITH CHECK to role = 'client' and require a matching pending invite.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F5 — Users can set profiles.role = 'admin' on their own row and become platform admins, which is_admin() trusts (HIGH, confidence high)

**Impact.** Wholesale exposure across tenants: every user's name and email, every studio, every client's name, company and email, and every project. The attacker also passes every server-side is_admin() check.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:114` in `POLICY "Users can update their own profile" ON public.profiles` — CWE-269 (also CWE-915, CWE-266)

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F25 — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:28` — CWE-915, HIGH: Any user can make themselves platform admin by setting profiles.role through PostgREST, then read every tenant's profiles, workspaces, clients and projects
    - Fix (not verified): Keep privileged attributes out of user-writable rows. Move role to a separate table (e.g. user_roles) that has no INSERT or UPDATE policy for authenticated users, or REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon. Also add a BEFORE UPDATE trigger that rejects changes to role unless the caller is service_role. Give the UPDATE policy an explicit WITH CHECK.
    - Preconditions: Attacker registers an account (signup is open in supabase/config.toml)

**What.** Source: a PostgREST PATCH on the caller's own profiles row. Sink: the UPDATE policy limits which row can be changed but not which columns. With no WITH CHECK, Postgres reuses USING for the new row, so only id is pinned. Migration 20261008 adds the platform-admin flag 'role' to this same row, and is_admin() (SECURITY DEFINER) trusts it. No migration has a REVOKE or column GRANT, and no trigger guards profiles.role, so Supabase's default UPDATE grant to authenticated covers role. Setting role = 'admin' makes is_admin() true. That unlocks the 'Admins can view all ...' SELECT policies on profiles, workspaces, clients and projects. Settings.tsx already sends the whole profile row, role included, in its update, so the server accepts the column from the browser. The admin page and nav link in the UI (Admin.tsx, AppLayout.tsx) also unlock, since they only check profile.role. Also CWE-915: The untrusted input is the PATCH body sent to /rest/v1/profiles. The UPDATE policy only checks that the row is the caller's own. There is no column restriction, no WITH CHECK on role, no trigger and no column-level REVOKE (grep finds none). Migration 20261008 line 28 later adds profiles.role with values 'user' or 'admin'. is_admin() (20261008 lines 30-42) trusts that column, and four SELECT policies key on it: all profiles, workspaces, clients and projects (lines 44-58). Settings.tsx line 20 sends the whole profile object, role included, to profiles.update(form), which shows that the column is writable. config.toml has enable_signup = true and enable_confirmations = false, so any internet user can get an account.

**Exploit scenario.** The attacker signs up, then sends PATCH /rest/v1/profiles?id=eq.&lt;own uid> with body {"role":"admin"} and their JWT. GET /rest/v1/profiles, /clients, /workspaces and /projects then return every row on the platform.

**Preconditions.**

- Attacker holds a self-registered account (open signup, no email confirmation)

**Fix (not verified).** Move the admin flag out of the profiles table that users can write, into a separate table with no user write policy or into app_metadata. Or REVOKE UPDATE ON public.profiles FROM authenticated and GRANT UPDATE (full_name, avatar_url) only. Add a WITH CHECK, or a BEFORE UPDATE trigger that rejects changes to role (and email) unless made by service_role. Also CWE-915: Stop authenticated users from writing role. REVOKE UPDATE ON public.profiles FROM authenticated, then GRANT UPDATE (full_name, avatar_url) ON public.profiles TO authenticated. Alternatively, add a BEFORE UPDATE trigger that rejects changes to role unless the caller is the service role. Better still, keep admin status in a separate table that no client can write. Have Settings send only full_name and avatar_url.

**Verification.** 2 of 2 verifiers confirmed the flaw. F5: severity lowered from CRITICAL to HIGH by the panel (confirming votes: HIGH, HIGH).

### F6 — Any signed-up user can upload or overwrite any studio's invoice PDF in the invoices bucket (HIGH, confidence high)

**Impact.** Integrity loss of every tenant's invoice documents, enabling payment fraud against studios' clients.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:41` in `"Authenticated users can update invoice files" policy` — CWE-863 (also CWE-639, CWE-862)

**What.** The INSERT and UPDATE policies check only the bucket, not workspace staff membership. Signup is open with email confirmation off (config.toml), so anyone can become 'authenticated'. Target paths are predictable (&lt;workspace_id>/&lt;number>.pdf), and their components can be read anonymously. An upsert therefore replaces a studio's genuine PDF. invoice-pdf and the Invoices page then serve the replacement to the studio's clients. Also CWE-639: Source: storage upload/update requests from any authenticated user. Signup is open and email confirmation is off (config.toml enable_signup = true, enable_confirmations = false), so anyone can get such a session. Sink: the INSERT policy (line 36) and UPDATE policy (line 41) check only bucket_id, not the workspace segment of the object name or the uploader's membership. With the open SELECT policy, the client can upsert (x-upsert) over existing objects. The UPDATE policy has no WITH CHECK, so the USING expression is reused and objects can also be moved or renamed within the bucket. The workspace UUIDs and invoice numbers that make up the paths are readable by anon from public.invoices. Also CWE-862: The untrusted input is a storage upload or upsert to the invoices bucket. The INSERT (lines 33-36) and UPDATE (lines 38-41) policies check only the bucket. They check neither workspace membership nor the path prefix. The path layout is predictable (lib/pdf.ts line 39: `${workspaceId}/${number}.pdf`), and anon can read every invoice's pdf_path through the public invoices policy. The bucket is public (line 27), so a replaced file is served to the victim's clients at the same URL. Signup is open.

**Exploit scenario.** An attacker signs up, reads a target's pdf_path, and uploads a forged PDF to the same path with upsert:true, changing the bank details. The client opens the emailed /i/&lt;slug>/&lt;number> link, downloads the forged invoice and pays the attacker.

**Preconditions.**

- Attacker self-registers (open signup)
- Victim client acts on the tampered PDF

**Fix (not verified).** Restrict INSERT and UPDATE to is_workspace_staff((storage.foldername(name))\[1]::uuid). Better still, write PDFs only from a server-side function. Also CWE-639: Limit INSERT/UPDATE to staff of the workspace named by the first path segment: WITH CHECK (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid)), with the same expression in USING and WITH CHECK on UPDATE. Better still, write PDFs only from a server-side function using the service role. Also CWE-862: Make the bucket private. Restrict INSERT and UPDATE to is_workspace_staff(((storage.foldername(name))\[1])::uuid). Serve PDFs only through signed URLs after an authorization check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F7 — Invoice PDF bucket is public and listable by anyone, so every studio's invoice PDFs can be downloaded without authentication (HIGH, confidence high)

**Impact.** Any internet user can mass-download all invoice documents of all tenants, including client names, companies and amounts.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:27` in `storage bucket 'invoices' / policy "Invoice files are publicly accessible"` — CWE-732 (also CWE-552, CWE-863, CWE-862, CWE-284)

**What.** Source: unauthenticated HTTP requests to the Storage API. Sink: bucket 'invoices' created with public = true, so /storage/v1/object/public/invoices/&lt;path> serves any object with no auth check. The SELECT policy on storage.objects (lines 29-31) has no TO clause and no path condition, so anon can also list the bucket. Object paths are predictable (`${workspaceId}/${number}.pdf`, src/lib/pdf.ts:39; seed.sql:121), and pdf_path is readable by anon from the invoices table. The edge function hands out signed URLs (invoice-pdf/index.ts:47), which suggests the files were meant to be private. Also CWE-552: The invoices bucket is created with public = true, so /storage/v1/object/public/invoices/&lt;path> serves any object with no auth. The SELECT policy on storage.objects (USING bucket_id = 'invoices', no role or tenant check) also lets anon list every object. invoicePdfUrl uses getPublicUrl, so the app itself treats these PDFs as public. Paths follow the predictable form &lt;workspace uuid>/&lt;INV-YYYY-NNNN>.pdf, and the invoices table, readable by anyone, returns every pdf_path. No secret token protects any document. Also CWE-863: The invoices bucket is created with public = true, so any object can be downloaded through /storage/v1/object/public/invoices/&lt;path> without authentication. The SELECT policy at line 31 also has no role restriction, so anonymous users can list objects in it. Paths are predictable (`<workspace_id>/INV-2026-NNNN.pdf`) and are also listed in the anon-readable invoices table. Also CWE-862: Source: unauthenticated GETs to /storage/v1/object/public/invoices/&lt;path>. Sink: the bucket is public, and a SELECT policy for everyone also allows listing through the API. Paths are '&lt;workspace_id>/&lt;number>.pdf' with sequential numbers (seed.sql line 109 and 121), and the invoices table that anyone can read gives the exact pdf_path. Unsettled: what the PDFs contain comes from renderInvoicePdf (studio, client company, amounts) and an outside renderer I could not inspect. Also CWE-284: The invoices bucket is created public = true, so objects are served unauthenticated at /storage/v1/object/public/invoices/&lt;path>. The SELECT policy USING (bucket_id = 'invoices') also lets anon list objects through the storage API. Paths are &lt;workspace_uuid>/INV-YYYY-NNNN.pdf, and pdf_path is readable from the open invoices table. Invoices.tsx builds these public URLs with getPublicUrl.

**Exploit scenario.** An unauthenticated attacker calls POST /storage/v1/object/list/invoices with the anon key, or reads pdf_path values from /rest/v1/invoices, then downloads each file from /storage/v1/object/public/invoices/&lt;workspace_id>/INV-2026-0001.pdf and so on.

**Preconditions.**

- Attacker holds the public anon key, or only the public object URL pattern

**Fix (not verified).** Make the bucket private (public = false). Replace the SELECT policy with one limited TO authenticated where (storage.foldername(name))\[1]::uuid is a workspace the caller is staff of, or is the client of. Serve downloads only through short-lived signed URLs. Also CWE-552: Make the bucket private, limit SELECT to staff of the workspace in the path and to the invoice's client, and serve downloads through short-lived signed URLs issued after an authorization check. Stop using getPublicUrl. Also CWE-863: Make the bucket private, restrict SELECT to workspace staff and the invoiced client, and serve downloads through short-lived signed URLs issued after an authorization check. Also CWE-862: Make the bucket private. Serve PDFs through short-lived signed URLs, issued only after checking the caller is staff or the invoice's client. Limit SELECT on storage.objects in the same way. Also CWE-284: Make the bucket private, restrict SELECT to workspace staff and the invoice's client, and serve downloads through short-lived signed URLs.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F8 — Unauthenticated invoice-pdf function returns any studio's invoices, client PII and PDF links for a guessable slug and sequential number (HIGH, confidence high)

**Impact.** Cross-tenant disclosure to anonymous users of every invoice of every studio whose slug can be guessed: client personal data (name, email, company), financial details and the invoice PDFs. The workspace UUID that leaks in the signed URL feeds attacks that need it.

**Where.** `supabase/functions/invoice-pdf/index.ts:9` in `invoice-pdf Deno.serve handler` — CWE-639

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F23 — `supabase/functions/invoice-pdf/index.ts:38` — CWE-639, HIGH: Public invoice-pdf function returns client PII and signed PDF links for guessable workspace slug and invoice number
    - Fix (not verified): Give each invoice a random, unguessable share token (e.g. a 128-bit value stored on the row) and look invoices up by that token only. Drop clients(email/name) from the response, return one generic error for every miss, and rate-limit the function.
    - Preconditions: None beyond network access to the functions endpoint
- F27 — `supabase/functions/invoice-pdf/index.ts:40` — CWE-639, MEDIUM: Unauthenticated invoice-pdf function returns any studio's invoice and client email from a guessable slug and sequential number
    - Fix (not verified): Key public invoice links on a random, unguessable token stored per invoice (or a signed HMAC), and return only the fields the public page needs.
    - Preconditions: none stated

**What.** Source: the JSON body {workspace, number} from any caller. config.toml sets verify_jwt=false for this function, and the handler checks no caller identity. Sink: a service-role client, which bypasses RLS, looks up the workspace by slug and the invoice by number. It returns the client's name, company and email, the amount, status and dates, and a 1-hour signed URL to the PDF. The only gate is knowing two identifiers. The slug is a short unique human-readable name ('alder', 'juniper' in the seed). The number is sequential per studio (INV-2026-0001...). There is no per-invoice secret token, no status filter (draft and void invoices that were never emailed are returned too), no rate limit, and CORS '\*'. The response also carries more than the caller page (src/pages/InvoiceView.tsx) uses: it shows only studio, number, amount, due date and the PDF link, but the function returns client name, email, company and the invoice UUID. The signed URL path also reveals the workspace UUID (pdf_path is &lt;workspace_id>/&lt;number>.pdf). Unsettled: the repository has no code that creates invoices in production, so the production numbering scheme comes only from the seed. The convention is sequential.

**Exploit scenario.** An anonymous attacker guesses a studio slug from its public name, then POSTs {"workspace":"alder","number":"INV-2026-0001"} to /functions/v1/invoice-pdf and counts the number up to 0060. Each response gives the client's name, company and email, the invoice amount and status, and a working PDF download URL. Drafts are included. A 404 'Invoice not found' marks the end of the sequence.

**Preconditions.**

- Attacker knows or guesses a workspace slug (short, human-readable, unique)
- Invoice numbers follow a predictable sequence, as in the seed

**Fix (not verified).** Gate the public link with an unguessable per-invoice token, for example a random 128-bit value stored on the invoice row, put in the emailed link and matched in the query. Or require a user JWT and query with the caller's token so RLS applies, not the service role. Exclude draft and void invoices. Return only the fields the page shows. Add rate limiting and one uniform error response.

**Verification.** 2 of 2 verifiers confirmed the flaw. F8: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM). F8: severity raised from MEDIUM to HIGH, the severity of F23, listed under it.

### F9 — invoices storage bucket is public with an all-roles SELECT policy: anonymous listing and download of every studio's invoice PDFs (HIGH, confidence high)

**Impact.** Wholesale disclosure of all tenants' invoice documents (studio, client company, amounts, dates).

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:31` in `"Invoice files are publicly accessible" policy` — CWE-732 (also CWE-552, CWE-284)

**What.** The bucket is public, so /storage/v1/object/public/invoices/&lt;path> serves any object without a token. The SELECT policy on storage.objects has no role restriction, so anon can also call the list API on the bucket and enumerate every workspace folder and PDF. Paths are predictable anyway: &lt;workspace_id>/&lt;number>.pdf. The 1-hour signed URLs issued by invoice-pdf therefore give no real time limit. Also CWE-552: The SELECT policy on storage.objects has no TO clause and no workspace check, so it covers the anon role. With the public anon key that ships in the frontend, anyone can call the Storage list API on 'invoices' and get every `<workspace_id>/<number>.pdf`. The bucket is public (line 27), so each file then downloads without authentication. Open point: I assumed, without being able to check a Storage API version here, that the list endpoint runs under the caller's role with RLS on storage.objects, as Supabase documents. Also CWE-284: Source: an unauthenticated caller holding the public anon key. Sink: a SELECT policy on storage.objects with no TO clause, so it applies to anon, and no tenant condition. Together with the public bucket at line 27, anyone can list every object in the 'invoices' bucket across all workspaces and download each one by its public URL. Open point: I relied on Supabase storage's list API running under the caller's role and honoring this SELECT policy for anon. I did not see the live storage configuration.

**Exploit scenario.** With the anon key, an attacker POSTs to /storage/v1/object/list/invoices with an empty prefix to get the workspace folders, lists each one, and downloads every PDF from the public URL.

**Preconditions.**

- Anon key, which ships in the bundle

**Fix (not verified).** Make the bucket private. Scope SELECT to workspace staff, or to the invoice's client, by matching the first path segment against workspace membership. Serve files only through short-lived signed URLs that are issued after an authorization check. Also CWE-552: Make the bucket private and limit SELECT to the workspace's members, e.g. `bucket_id = 'invoices' AND public.is_workspace_member(((storage.foldername(name))[1])::uuid)`. Serve client access only through short-lived signed URLs issued after a proper authorization check. Also CWE-284: Make the bucket private and limit SELECT to `authenticated` users who are members of the workspace in the first path segment (staff, plus the invoice's client). Serve downloads through short-lived signed URLs instead of getPublicUrl.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F10 — Platform admin page authorizes only in the browser while running privileged admin queries client-side (HIGH, confidence high)

**Impact.** Exposure of every platform user's email and auth metadata and every workspace across tenants, to anyone who loads the SPA.

**Where.** `src/pages/Admin.tsx:14` in `Admin` — CWE-602

**What.** The only check before the listing of every platform user (auth.admin.listUsers) and every workspace with its plan is browser code: `enabled: profile?.role === "admin"` and `if (profile?.role !== "admin") return <NotFound />`. The /admin route in App.tsx line 48 is wrapped only in RequireAuth, which is also client-side, and AppLayout.tsx line 30 hides the link with the same check. Both calls go out with the service-role client, so no server-side policy ever checks the caller. Anyone can skip the gate by calling the same endpoints themselves, or by flipping profiles.role (the profiles UPDATE policy allows it). There is no edge function, RPC or RLS check standing in for this gate.

**Exploit scenario.** Any visitor or self-registered user replays the page's own requests (GET /auth/v1/admin/users and GET /rest/v1/workspaces) with the privileged key that the page carries, or edits the profile response in devtools. They get every user's email and metadata and every studio's name and plan.

**Preconditions.**

- The build carries the service-role key used by supabaseAdmin

**Fix (not verified).** Move the admin listing behind a server-side endpoint (edge function or SECURITY DEFINER RPC) that checks is_admin() for the calling JWT before it uses privileged credentials. Treat the client-side role check as display only.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F11 — invoices SELECT policy USING (true) with no role restriction lets anonymous users read every studio's invoices (HIGH, confidence high)

**Impact.** Unauthenticated cross-tenant disclosure of all invoice records and their PDFs. It also reveals every workspace_id, client_id and project_id.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2` in `invoices SELECT policy "Enable read access for all users"` — CWE-862

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F21 — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:4` — CWE-863, HIGH: invoices SELECT policy USING (true) lets anyone read every studio's invoices
    - Fix (not verified): Replace the policy with one that lets a client read only invoices whose client_id belongs to a clients row with user_id = auth.uid(), scoped TO authenticated.
    - Preconditions: Anon key, which ships in the bundle

**What.** The untrusted input is a GET on /rest/v1/invoices with the anon key. The policy has no TO clause, so it applies to PUBLIC (anon included), and USING (true) admits every row. Postgres ORs permissive policies together, so the staff-only policy at 20260916 line 20 no longer restricts reads. Dashboard.tsx lines 26-29 and Invoices.tsx line 18 read invoices filtered only by client-side .eq() calls. The exposed rows include workspace_id, client_id, project_id, number, amount, status and pdf_path. The invoices storage bucket is public (20260916 line 27), so the pdf_path values also lead straight to the PDFs.

**Exploit scenario.** An anonymous attacker sends GET /rest/v1/invoices?select=\* and gets every invoice on the platform. They then fetch each PDF from /storage/v1/object/public/invoices/&lt;pdf_path>.

**Preconditions.**

- Attacker holds the public anon key

**Fix (not verified).** Drop the policy. Replace it with one TO authenticated USING (is_workspace_staff(workspace_id) OR EXISTS (SELECT 1 FROM clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid())).

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F12 — SECURITY DEFINER get_pdf_settings() returns the PDF service API key to any caller, including anonymous users (MEDIUM, confidence high)

**Impact.** A platform secret for a third-party paid service leaks to the public, giving full use of the platform's PDF provider account.

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19` in `public.get_pdf_settings()` — CWE-862 (also CWE-522)

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F22 — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11` — CWE-862, MEDIUM: Anyone with the anon key can call get_pdf_settings and read the live third-party PDF API key
    - Fix (not verified): Run REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated. Keep the key only on the server: render the PDF in an edge function that reads it from a secret and checks the caller's staff role.
    - Preconditions: The public anon key, which ships in the client bundle

**What.** Source: POST /rest/v1/rpc/get_pdf_settings from anyone holding the anon key. Sink: a SECURITY DEFINER function that reads app_settings as its owner, which gets past RLS on app_settings (RLS on, no policies), and returns pdf_api_key with no check of auth.uid() or role. No REVOKE EXECUTE exists in the repo. Postgres grants EXECUTE to PUBLIC by default, and Supabase default privileges grant it to anon and authenticated. The client design (src/lib/pdf.ts:17,25) sends the key to the browser to call the PDF service, so even a staff-only check would leak it to anyone who self-registers and creates their own workspace. Also CWE-522: Source: POST /rest/v1/rpc/get_pdf_settings made with the anon key. Sink: the function is SECURITY DEFINER, so it reads app_settings without RLS (app_settings has RLS on and no policies). It never checks the caller, and no migration revokes the default EXECUTE grant from PUBLIC, anon or authenticated. The client code in pdf.ts shows the key is meant to be sent to the browser and used there. Even with a staff check added, the secret would still reach every staff browser.

**Exploit scenario.** An unauthenticated attacker calls POST /rest/v1/rpc/get_pdf_settings with the anon apikey and receives {"api_key":"pdfr_live\_...","template_id":...}. They then use the platform's PDF rendering account directly: they run up charges, exhaust the quota (which stops PDF generation for every studio), and reach whatever that account exposes.

**Preconditions.**

- Attacker holds the public anon key shipped in the bundle

**Fix (not verified).** REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated. Move PDF rendering into an edge function that reads the key server-side (env secret or service-role read of app_settings), checks that the caller is staff of the invoice's workspace, and never returns the key to the browser. Rotate the existing key. Also CWE-522: Never return the key to clients. Do the rendering in an edge function that reads the key from server secrets and checks the caller is staff of the invoice's workspace. REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated, and rotate the key.

**Verification.** 3 of 3 verifiers confirmed the flaw. F12: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, HIGH, MEDIUM). F22: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F13 — The PDF pipeline sends the platform's pdf_api_key to the browser of every user who renders a PDF (MEDIUM, confidence high)

**Impact.** A platform secret leaks to tenant users. It lets them use the shared PDF vendor account without limit, and every tenant shares that key.

**Where.** `src/lib/pdf.ts:17` in `renderInvoicePdf` — CWE-522

**What.** renderInvoicePdf fetches the platform-wide pdf_api_key into the browser and uses it as a Bearer token for a direct call to the vendor. Every user who can run this code path, including all studio staff and owners across tenants, therefore holds the platform's vendor secret in plain text in DevTools. The only gate is the UI isStaff check in Invoices.tsx:73. Adding authorization to the RPC would not fix this, because the design needs the secret on the client.

**Exploit scenario.** Any studio owner or staff member, or anyone who signs up and creates a workspace, clicks Generate PDF and reads the Authorization header in the network tab. They now hold the platform's vendor key and can use it outside the product.

**Preconditions.**

- An account with staff/owner role in any workspace (workspaces can be self-created)

**Fix (not verified).** Move the call to api.pdfrender.example into a server-side edge function that reads the key from function secrets, checks is_workspace_staff for the invoice's workspace, renders the PDF and stores it. Never return the key to the client.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F14 — Any signed-up user can upload unlimited arbitrary files (up to 50MiB each) into the public invoices bucket (MEDIUM, confidence high)

**Impact.** Uncapped storage and egress cost for the operator. The project's trusted storage domain hosts attacker content, and unrelated files are planted in tenants' invoice folders.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:36` in `POLICY "Authenticated users can upload invoice files" ON storage.objects` — CWE-770

**What.** The INSERT policy lets any authenticated user write any object name in the invoices bucket. It checks neither the workspace folder nor the staff role. The bucket is created without its own file_size_limit or allowed_mime_types (migration line 26-27), so only the project-wide 50MiB limit (supabase/config.toml:40, the Supabase default) applies per file. Nothing limits the number of files. Self-signup is open. The bucket is public, so whatever is uploaded is served to anyone. This confirms the lead: the root cause is the unscoped INSERT policy, not the size value. In the app, only staff upload, and only PDFs (src/lib/pdf.ts:38-42, Invoices.tsx:73), so this policy is broader than the app needs.

**Exploit scenario.** An attacker scripts sign-ups and uploads many 50MiB files of any type (malware, phishing documents, pirated media) into the invoices bucket, including into other workspaces' folders. They then hand out the public URLs, using the project's storage domain as free hosting.

**Preconditions.**

- Attacker holds any authenticated account, which open self-signup provides

**Fix (not verified).** Allow INSERT only for staff of the workspace named by the first path segment. Set allowed_mime_types = '{application/pdf}' and a small file_size_limit on the invoices bucket itself, and make the bucket private.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F15 — A live-prefixed PDF rendering service API key is committed in seed.sql (MEDIUM, confidence medium)

**Impact.** Use of the PDF rendering account (rendering at the owner's cost, quota exhaustion, and access to anything else that account exposes).

**Where.** `supabase/seed.sql:148` in `seed: app_settings insert` — CWE-798

**What.** A third-party API key with a 'pdfr_live\_' prefix is hard-coded in the committed seed (commit 5fd7f55) and loaded into app_settings whenever the seed runs (config.toml \[db.seed] enabled = true). Anyone with read access to the repository or its history obtains it. On any database where the seed ran, anonymous users can also read it through get_pdf_settings(). No migration populates app_settings, so the seed is the only provisioning path in the repository. I could not verify that the key is live: the render endpoint in src/lib/pdf.ts line 3 uses an .example host, and only a call to the service could settle this.

**Exploit scenario.** Someone with read access to the repository copies the key and calls the PDF rendering API with it as a Bearer token.

**Preconditions.**

- The key is live with the PDF service
- The attacker can read the repository or a database seeded from it

**Fix (not verified).** Remove the key from the seed and from git history, rotate it with the provider, and keep it only as a server-side secret (for example an edge function secret). Use an obviously fake placeholder in seeds.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F16 — Staff of any workspace can attach invoices (and projects) to another studio's clients and projects, falsifying that studio's dashboard totals (MEDIUM, confidence medium)

**Impact.** Changes another tenant's financial summaries (false outstanding amounts and invoice counts).

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:23` in `POLICY "Staff can manage invoices" ON public.invoices` — CWE-863

**What.** Source: any self-registered user who creates their own workspace and adds an owner membership row (both allowed by the INSERT policies). Sink: the WITH CHECK validates only invoices.workspace_id. client_id and project_id are foreign keys, and FK checks ignore RLS, so they can point at another tenant's rows. Victim client and project ids come from the tables anyone can read (invoices, client_overview). client_overview aggregates invoices by client_id with no workspace match. The victim's Dashboard sums every invoice whose project_id matches, and those are readable through the USING (true) invoices policy. The projects WITH CHECK in 20260914 line 178 has the same gap for client_id.

**Exploit scenario.** The attacker creates workspace W, adds themselves as owner, then inserts into W an invoice {client_id: &lt;victim client>, project_id: &lt;victim project>, status: 'sent', amount_cents: 99999999}. The victim studio's dashboard now shows false open invoices and amounts due.

**Preconditions.**

- Attacker holds a self-registered account and owns any workspace
- Attacker knows a victim client_id or project_id

**Fix (not verified).** In the WITH CHECK, require that client_id and project_id belong to the same workspace_id, using EXISTS checks or composite foreign keys (workspace_id, id). Add i.workspace_id = c.workspace_id to the client_overview join.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F17 — Client-role members can read the profiles (name, email) of a studio's other clients, though the clients table hides them (MEDIUM, confidence low)

**Impact.** Discloses a studio's confidential client roster (names and emails) to its other clients.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:102` in `POLICY "Members can view profiles in their workspaces" ON public.profiles` — CWE-863

**What.** Source: a SELECT on profiles and workspace_members by a client-role member of a studio. Sink: the profile policy joins on workspace alone and never checks the caller's role. The workspace_members SELECT policy likewise shows every membership row, with role, to any member. So a client gets the user id, full name, email and role of every other member, including the studio's other clients. Yet the clients table policy limits a client to their own row, which shows the studio's client list is meant to stay hidden from other clients. Unsettled: whether members seeing each other is intended product behaviour. The policy name suggests some member visibility is, so confidence is low. Membership itself is easy to get, because the workspace_members INSERT policy checks only user_id.

**Exploit scenario.** A client of a studio (or anyone who adds themselves as a 'client' member) calls GET /rest/v1/workspace_members?select=user_id,role&amp;workspace_id=eq.&lt;ws> and then GET /rest/v1/profiles?select=full_name,email. The result lists every other client of that studio who has an account.

**Preconditions.**

- Attacker is a member of the target workspace with any role

**Fix (not verified).** Limit the profile and member visibility for client-role members to the staff and owner of their workspace, for example with is_workspace_staff(me.workspace_id) OR them.role IN ('owner','staff'). Apply the same rule to workspace_members SELECT.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F18 — invoice-pdf echoes distinct error messages, which reveal whether a workspace slug exists (LOW, confidence high)

**Impact.** Anonymous enumeration of tenant slugs, and leakage of internal exception messages.

**Where.** `supabase/functions/invoice-pdf/index.ts:54` in `invoice-pdf Deno.serve handler` — CWE-204

**What.** Source: an unauthenticated body {workspace, number}. Sink: the catch block returns error.message to the caller. An unknown slug yields 'Studio not found', and a valid slug with an unknown number yields 'Invoice not found'. Anyone can therefore test candidate slugs one by one and learn which studios use the platform, without knowing any invoice number. The same line also returns any other exception text, such as JSON parse errors or storage client TypeErrors, to the caller.

**Exploit scenario.** An attacker sends {"workspace":"&lt;candidate>","number":"x"} for a list of studio names. The reply 'Invoice not found' confirms that the slug exists. That narrows the search for valid invoice links.

**Preconditions.**

- None beyond network access to the function

**Fix (not verified).** Return one generic 404 body for every failure and keep details in server logs only.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F19 — Opening a /join link silently adds a signed-in victim to an attacker's workspace (LOW, confidence medium)

**Impact.** Disclosure of the victim's identity and profile to the attacker, and unwanted membership that can redirect the victim's workspace context to attacker content.

**Where.** `src/pages/JoinWorkspace.tsx:23` in `JoinWorkspace` — CWE-352

**What.** The useEffect runs the workspace_members insert as soon as the page loads for a signed-in user. There is no confirmation and no invite token, so a link (or `/auth?next=/join/<id>` for a signed-out victim) enrolls the victim in any workspace the attacker names. As owner of that workspace, the attacker can then read the victim's profile (full_name, email, avatar_url, role) through the 'Members can view profiles in their workspaces' policy. useWorkspace() also picks the membership with `.limit(1).maybeSingle()` and no ordering, so the victim's portal may start showing the attacker's studio, where attacker-controlled projects and messages appear inside the trusted UI. I did not run it, so the effect on workspace selection is unconfirmed.

**Exploit scenario.** The attacker creates a studio and sends a target the link `https://<app>/join/<attacker` workspace id>. When the target opens it while signed in, they become a member. The attacker reads the target's email and name from profiles and can show phishing projects and messages inside the victim's Acme portal.

**Preconditions.**

- The victim opens an attacker-supplied link while signed in, or signs in through it

**Fix (not verified).** Require an explicit accept step and a server-validated, single-use invite token. Never take the role from the URL.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F20 — Post-login redirect uses the unvalidated ?next= parameter (LOW, confidence low)

**Impact.** Phishing that borrows the credibility of a real Acme login. The session tokens stay in localStorage and are not passed to the attacker.

**Where.** `src/pages/Auth.tsx:25` in `Auth.submit` — CWE-601

**What.** The `next` query value from the URL goes unchecked into react-router's navigate() after sign-in or sign-up. A `javascript:` value is resolved as a relative path segment ('/javascript:...'), so it does not lead to script execution. For a value the browser resolves to another origin (protocol-relative `//evil.com`, or `/\evil.com`, which the URL parser treats as an authority), history.pushState throws SecurityError. The history library's push() then falls back to window.location.assign(url), which leaves the site. What I could not settle: node_modules is absent, and package-lock pins react-router-dom 6.30.6 / @remix-run/router 1.23.4. Those versions are newer than the release reported to normalize repeated slashes in resolvePath, so `//` may be collapsed; whether the backslash form or the location.assign fallback still works in that version needs the library source or a browser run.

**Exploit scenario.** The attacker sends `https://<app>/auth?next=/%5Cevil.example/login`. The victim signs in on the genuine Acme page and is bounced to the attacker's look-alike page, which asks for the password again or for payment details.

**Preconditions.**

- The victim follows a crafted link and signs in
- The pinned react-router version still falls back to location.assign for cross-origin paths

**Fix (not verified).** Accept `next` only if it starts with a single '/' and is followed by neither '/' nor '&bsol;' (or match it against a list of allowed internal routes). Otherwise use /dashboard.

**Verification.** 2 of 3 verifiers confirmed the flaw.

## What was verified

**From the scan's records:** Reports that the researchers handed in: 129. Candidates (several reports can make one candidate): 31. Candidates confirmed by at least 2 verifiers: 26 (reported on their own: 20; listed under or merged into another finding: 6). Candidates left out since fewer than 2 verifiers voted to report them: 5. Candidates decided on two verifiers' votes, because those two settled the result: 29. If other text in this report gives a different count, use this one.

Researchers read the code and raise candidate findings. Independent verifiers then try to disprove each one from the code, one each on reachability, impact and defenses. Where two of them settle the result, a third vote is not needed, so 2 of 2 is a complete panel. The scan's agents are told to read the repository's code, and never to build, test or execute it. Take each finding as derived from reading, not as demonstrated.

The lens verifiers' votes do not confirm the text under Impact, Exploit scenario, Preconditions or Fix.
