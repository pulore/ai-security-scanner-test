# Claude Security results

- Scanned: `acme-portal`
- Mode: Scan codebase
- Commit: `5fd7f55e9616e1fc9a8c7056a386db029d280901`
- Branch: `add-app`
- Effort: `medium`
- Report written: `2026-12-02T00:34:38+00:00`
- Researchers: 29 of 29 returned
- Findings: 22 (3 CRITICAL, 10 HIGH, 6 MEDIUM, 3 LOW)
- Verification status: **verified**

## Coverage

This was a whole-repository scan at `medium` effort, with no narrowing scope. The tree is small (50 tracked files), so the scan read all of it: it did not focus on production code, and it did not set test or generated code aside as background.

**How the run was sized.** The target has 50 tracked files. The inventory was asked for about 8 components of roughly 7 files each, and at most 48 would have been kept. It returned these 8 components, and each was given to its own researcher, who looked for every kind of vulnerability in it:

- **edge-functions-public**: `supabase/functions`, `supabase/config.toml`
- **db-tenancy-membership-rls**: the 20260914 migration (tenancy, membership and row-level security)
- **db-invoices-storage-settings**: the 20260916, 20260925 and 20261002 migrations
- **db-messages-plans-admin-seed**: the 20260921 and 20261008 migrations, and `supabase/seed.sql`
- **secrets-admin-client**: `.env`, `src/lib/supabaseAdmin.ts`, `src/integrations`, `src/pages/Admin.tsx`, `vite.config.ts`, `index.html`, `package.json`
- **auth-invite-routing**: `src/pages/JoinWorkspace.tsx`, `src/pages/Auth.tsx`, `src/hooks`, `src/App.tsx`, `src/main.tsx`, `src/components/AppLayout.tsx`
- **invoices-frontend-pdf**: `src/pages/Invoices.tsx`, `src/pages/InvoiceView.tsx`, `src/lib/pdf.ts`
- **portal-pages-ui**: `src/pages/Dashboard.tsx`, `ProjectDetail.tsx`, `Settings.tsx`, `Index.tsx`, `Pricing.tsx`, `NotFound.tsx`, `src/components/ui`, `src/lib/utils.ts`

Other researchers covered the files outside these components and gave the target's files a whole reading. Further researchers followed places that earlier researchers had noted. All 29 researchers dispatched returned.

**Set aside on purpose.** The inventory deliberately left these areas out of the scan:

- **lockfile** (`package-lock.json`): "Generated dependency lockfile. Dependency risk is covered through package.json in secrets-admin-client."
- **build-and-style-config** (`tailwind.config.ts`, `postcss.config.js`, `tsconfig.json`, `tsconfig.app.json`, `tsconfig.node.json`, `components.json`, `src/index.css`, `src/vite-env.d.ts`): "Styling, TypeScript and shadcn tooling config, plus type stubs. None of it runs at runtime or handles input."
- **docs-and-ignore-files** (`README.md`, `.gitignore`, `supabase/.gitignore`): "Documentation and git ignore lists. They contain no executable code."

**Completeness.** The 9 directories one or two levels deep are `src`, `src/components`, `src/hooks`, `src/integrations`, `src/lib`, `src/pages`, `supabase`, `supabase/functions` and `supabase/migrations`. Each was scanned at least in part, or set aside as listed above.

**What the researchers say they did not read.** This is the researchers' own account, not a measured fact. Most of the paths they declared not reached lie in other researchers' components, and those components were read there. The rest are background:

- `src/integrations/supabase/types.ts` is generated types. Researchers only grepped or skimmed it to confirm column names.
- `src/components/ui` holds presentational shadcn components with no data access. They were left as background.
- `package-lock.json` was only grepped for the locked versions of key dependencies, as set aside above.
- `node_modules` is not in the checkout. As a result, one researcher could not check in the library's source how react-router 6.30.6 `navigate()` handles `//host` paths.
- One researcher read only the first 80 lines of `supabase/seed.sql`, as background. Other researchers read it whole.

Checked against the tracked files: 38 files lie inside the components, and all 38 were read to a conclusion. None lies under a path that a researcher declared not reached, and none was left unaccounted for. The 12 files outside every component are the areas set aside above, plus root files that no component claims.

**Verification.** The panel took 1 verification run. Every candidate was judged by a complete panel: none was lost, and none was handed on to a further run.

These results include no follow-up of past security fixes, because the scan listed no earlier commit whose message reads like one. If this is a shallow clone, such as a CI checkout of depth 1, scan a clone with its full history.

From the scan's records:

- Some findings in this report may describe the same flaw: the scan could not rule that out for all of them.
- No follow-up researcher was sent to 5 of the places that researchers noted as possible flaws. The scan follows up at most 60, the gravest first, and nothing that its last research stage notes. Where, the gravest first: src/pages/Admin.tsx:30, src/lib/pdf.ts:39, supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:178, src/lib/pdf.ts:49, supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:131. For a closer look, run a new scan of that code alone.

## Findings

### F1 — messages table is created without Row Level Security, so anyone with the anon key can read, write and delete every studio's messages (CRITICAL, confidence high)

**Impact.** Full cross-tenant confidentiality and integrity loss for all project messages, including impersonated senders.

**Where.** `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2` in `public.messages DDL` — CWE-862

**What.** Source: any PostgREST request made with the public anon key, which ships in the bundle. Sink: public.messages has no ALTER TABLE ... ENABLE ROW LEVEL SECURITY and no policies in any of the six migrations (grep finds only the CREATE TABLE and an index). The migrations contain no REVOKE, so Supabase's default grants to anon and authenticated on public tables apply, and config.toml exposes the public schema through the API.

**Exploit scenario.** An unauthenticated user calls GET /rest/v1/messages?select=\* with the anon key and receives every studio's project messages. They can also POST forged messages with any sender_id, or DELETE them.

**Preconditions.**

- Anon key from the public bundle

**Fix (not verified).** ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY, then add policies scoping SELECT/INSERT to workspace staff or the project's client, with sender_id = auth.uid() on INSERT.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F2 — Supabase service_role key is read from a VITE\_ env var and compiled into the public browser bundle (CRITICAL, confidence high)

**Impact.** Complete compromise of the Supabase project: read/write of all tenant data, all files, and user administration.

**Where.** `src/lib/supabaseAdmin.ts:7` in `supabaseAdmin` — CWE-522 (also CWE-798)

**What.** Source: the static JS bundle, which any visitor can download. Sink: Vite statically inlines every import.meta.env.VITE\_\* that the code references. supabaseAdmin.ts is imported by Admin.tsx, which App.tsx routes unconditionally, so the build embeds the service_role key whatever the user's role (the profile.role check in Admin.tsx is client-side only). The committed .env sets the variable, here to the standard local demo key; a production build must set the real key for the Admin page to work. Also CWE-798.

**Exploit scenario.** A visitor opens the site, searches the JS bundle for the 'service_role' JWT, and uses it against PostgREST, Storage and the Auth admin API, bypassing all RLS.

**Preconditions.**

- The production build sets VITE_SUPABASE_SERVICE_ROLE_KEY, which the Admin page needs to function

**Fix (not verified).** Never expose service_role to the browser. Remove supabaseAdmin from src/, rotate the key, and move admin operations into an Edge Function that verifies the caller's JWT and checks admin status on the server. Also CWE-798.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F3 — client_overview view runs with owner rights, so anyone can read every studio's client names, emails, companies and amounts due (CRITICAL, confidence high)

**Impact.** Wholesale cross-tenant exposure of client personal data (names, emails) and each studio's receivables, with no login. It also leaks workspace and client UUIDs that open other attacks.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7` in `client_overview (view)` — CWE-862 (also CWE-863)

**What.** Source: an anonymous or authenticated PostgREST request GET /rest/v1/client_overview?select=\*. Sink: the view has no WITH (security_invoker = true), so on Postgres 17 (config.toml major_version = 17) it runs with the rights of its owner, the migration role that owns clients and invoices. RLS on those tables is therefore not applied, and the view has no workspace or auth.uid() filter of its own. No migration revokes the default SELECT that Supabase grants anon and authenticated on new public relations. The only workspace filter is the client-side .eq("workspace_id", ...) in src/pages/Dashboard.tsx:45, which an attacker leaves out. Also CWE-863: Source: GET /rest/v1/client_overview with the anon key. The view is created without WITH (security_invoker = true), and config.toml sets Postgres 17, where views default to invoker=false. The view therefore queries clients and invoices as its owner, the migration role that owns those tables, and the 'Staff and the client can view clients' RLS policy is bypassed. No grant is revoked in supabase/, so Supabase's default grants on public relations let anon and authenticated select from it. Dashboard.tsx filters by workspace_id on the client side only.

**Exploit scenario.** With only the anon key from the JS bundle, an attacker requests /rest/v1/client_overview?select=\* and gets every client of every studio on the platform: name, company, email, workspace_id, open invoice count, amount due and last invoice date.

**Preconditions.**

- Network access to the REST endpoint with the public anon key

**Fix (not verified).** Recreate the view WITH (security_invoker = true) so that RLS on clients and invoices applies, or REVOKE SELECT ON public.client_overview FROM anon, authenticated and expose a SECURITY DEFINER function that filters by is_workspace_staff(workspace_id). Also CWE-863: Recreate the view WITH (security_invoker = true) so that clients and invoices RLS applies, or revoke SELECT on it from anon and authenticated and serve it through a checked RPC.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F4 — The invoices SELECT policy USING (true) lets anonymous users read every studio's invoices (HIGH, confidence high)

**Impact.** Unauthenticated cross-tenant disclosure of all invoicing records. It also gives away the workspace ids and file paths that other attacks need.

**Where.** `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2` in `policy on public.invoices` — CWE-863

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F23 — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:4` — CWE-863, HIGH: Invoices SELECT policy USING (true) exposes every tenant's invoices to anonymous users
    - Fix (not verified): Replace it with a policy limited to the invoice's client: EXISTS (SELECT 1 FROM clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()).
    - Preconditions: Anon key from the public bundle

**What.** Source: GET /rest/v1/invoices with the anon key. Sink: a permissive SELECT policy with no TO clause, so it applies to PUBLIC including anon, and with USING (true). Permissive policies are OR'ed, so it overrides the staff-only policy in 20260916. The comment shows it was added so clients could see their invoices, but it is not scoped to them.

**Exploit scenario.** An unauthenticated attacker sends GET /rest/v1/invoices?select=\* with apikey: &lt;anon> and receives every invoice on the platform: workspace_id, client_id, number, amount, status, dates and pdf_path. The pdf_path values are then enough to fetch the PDFs from the invoices bucket.

**Preconditions.** None stated.

**Fix (not verified).** Drop the policy. Add one that limits SELECT to staff of the workspace or to the client whose clients.user_id = auth.uid().

**Verification.** 2 of 2 verifiers confirmed the flaw. F4: severity lowered from CRITICAL to HIGH by the panel (confirming votes: HIGH, HIGH).

### F5 — Any authenticated user can insert themselves into any workspace with role 'owner' or 'staff' (HIGH, confidence high)

**Impact.** Privilege escalation to owner/staff of any studio: full read/write of another tenant's data.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:138` in `policy "Users can join workspaces" on public.workspace_members` — CWE-269 (also CWE-863, CWE-639)

**What.** Source: an INSERT into workspace_members by any self-registered user (signup is open and enable_confirmations = false in config.toml). Sink: the WITH CHECK constrains only user_id, not role or workspace, so role='owner' is accepted. is_workspace_staff() then grants full staff rights over that workspace's clients, projects and invoices. Workspace UUIDs are readable anonymously from public.invoices. The client JoinWorkspace page even passes role from the query string. Also CWE-863: The workspace_members INSERT policy checks only that user_id is the caller. It does not check workspace_id against an invite or ownership, and it does not check the role column. A self-registered user can therefore insert (any_workspace_id, self, 'staff' or 'owner'). Every staff-level policy (is_workspace_staff) trusts that role, so the user gets full read and write over the target studio's clients, projects and invoices (the 'Staff can manage invoices' policy in 20260916143005 uses the same helper). They can also read member profiles through 'Members can view profiles in their workspaces'. Signup is open with enable_confirmations = false (supabase/config.toml). The client page JoinWorkspace.tsx even takes the role from the ?role= query string. I found no trigger, GRANT/REVOKE or column restriction in any migration that limits this. Workspace UUIDs are not secret: invite links carry them, and every tenant's workspace_id is readable without a login through invoices (USING (true)), the client_overview view and the messages table, which has no RLS. Supabase's default table grants to authenticated are platform behaviour I could not see in the repo. Also CWE-639: The only check on inserting into workspace_members is that user_id is the caller. Nothing limits workspace_id or role, and no invite token is checked. A user can therefore insert a row with any workspace_id and role='owner' or 'staff'. The client fills role straight from the ?role= query string (JoinWorkspace.tsx:23), and an attacker can also call PostgREST directly with the public anon key. is_workspace_staff() trusts that role column, so the attacker becomes staff of a studio they were never invited to. On the original lead (useWorkspace.tsx:17): limit(1) with no ORDER BY does return an arbitrary row, but that row is always one of the caller's own memberships, and the role and workspace come from that same row. RLS still enforces access on every later query, so that part is a correctness bug, not a security flaw.

**Exploit scenario.** An attacker signs up, reads a target workspace_id from /rest/v1/invoices, and POSTs {workspace_id, user_id: self, role: 'owner'} to /rest/v1/workspace_members. They now read and modify all of that studio's clients, projects and invoices.

**Preconditions.**

- Self-registered account (signup open, no email confirmation)
- Target workspace UUID (anonymously readable from invoices)

**Fix (not verified).** Remove the self-insert policy. Add members through a SECURITY DEFINER RPC that validates a single-use invite token and fixes the role from the invite, or allow INSERT only when is_workspace_staff(workspace_id) and role is restricted. Also CWE-863: Replace the policy with an invite-based flow: a SECURITY DEFINER RPC that checks a single-use invite token and inserts with the role stored on the invite. Or limit direct inserts to WITH CHECK (auth.uid() = user_id AND role = 'client' AND &lt;valid invite exists>), and allow role in ('owner','staff') only when auth.uid() = (SELECT owner_id FROM workspaces WHERE id = workspace_id). Also CWE-639: Do not let clients insert into workspace_members directly. Use single-use, server-issued invite tokens that fix the workspace and role, redeemed through a SECURITY DEFINER function, or restrict the INSERT policy so only owner/staff of that workspace can add members. Never take role from client input, and block any self-insert with role 'owner' or 'staff'.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F6 — Invoices storage bucket is public and any authenticated user can upload or overwrite any studio's invoice PDFs (HIGH, confidence high)

**Impact.** Cross-tenant tampering with invoice documents (payment redirection fraud) and disclosure of all invoice PDFs.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:41` in `POLICY "Authenticated users can update invoice files" ON storage.objects` — CWE-732 (also CWE-863, CWE-862)

**What.** The storage policies check only the bucket id, not the path prefix (workspace) or the caller's staff membership. Any self-registered user can therefore replace another studio's invoice PDF at &lt;workspace_id>/&lt;number>.pdf, and those paths can be read from the anon-readable invoices table. The public bucket plus the SELECT policy also let anyone list and download every PDF. Also CWE-863: The INSERT and UPDATE policies check only the bucket, not the workspace prefix of the object name or staff membership. Object paths are predictable (workspace_id/number.pdf), and pdf_path is readable in the public invoices table. Any signed-in user can therefore upsert over another studio's invoice PDF. The public bucket with an unscoped SELECT policy also lets anyone list and download all invoice PDFs. Also CWE-862: Source: any self-registered user calls the Storage API (upsert/update) on invoices/&lt;path>. Sink: the INSERT and UPDATE policies check only bucket_id. They check neither the owner nor membership of the workspace named in the path. Paths are predictable (&lt;workspace_id>/&lt;number>.pdf, see seed.sql:121), and pdf_path is exposed by the anon-readable invoices table. The bucket is public, so the replaced file is what clients download.

**Exploit scenario.** An attacker signs up, reads pdf_path values from /rest/v1/invoices, and uploads a forged PDF with changed bank details to the same path with upsert. The studio's client then downloads the attacker's invoice from the official link.

**Preconditions.**

- Attacker holds a self-registered account

**Fix (not verified).** Make the bucket private. Restrict INSERT/UPDATE/SELECT with is_workspace_staff(((storage.foldername(name))\[1])::uuid) (and client access for SELECT). Serve downloads through signed URLs. Also CWE-863: Make the bucket private. Scope INSERT, UPDATE and SELECT with is_workspace_staff(((storage.foldername(name))\[1])::uuid), and serve client downloads through signed URLs after a membership check. Also CWE-862: Make the bucket private. Scope INSERT/UPDATE to is_workspace_staff((storage.foldername(name))\[1]::uuid), and serve downloads through short-lived signed URLs after a membership check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F7 — Invoices storage bucket is created public, so anyone can download every studio's invoice PDFs by URL (HIGH, confidence high)

**Impact.** Disclosure of all tenants' invoice documents: studio, client company, amounts and dates.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:27` in `storage bucket 'invoices'` — CWE-732 (also CWE-284, CWE-552)

**What.** Source: an unauthenticated GET to /storage/v1/object/public/invoices/&lt;workspace_id>/&lt;number>.pdf. Sink: public=true makes Supabase Storage serve every object in the bucket without any auth or RLS check. Object paths are predictable: src/lib/pdf.ts:39 builds `${workspaceId}/${number}.pdf`, and seed numbers are sequential 'INV-2026-NNNN'. Paths are also directly readable from invoices.pdf_path, which anyone can read through the open invoices SELECT policy. The app itself links clients to the public URL (src/lib/pdf.ts:48, src/pages/Invoices.tsx:69). Also CWE-284: Source: unauthenticated storage API requests. The bucket is created public, which serves /storage/v1/object/public/invoices/&lt;path> with no auth. The SELECT policy on storage.objects for the bucket has no role restriction, so anon can also list objects through the storage list API. Paths are &lt;workspace_id>/&lt;number>.pdf, and both parts can be read from the open invoices table. The signed URLs in the invoice-pdf function add no protection. Also CWE-552: Source: an unauthenticated internet user. Sink: the bucket is public=true, so /storage/v1/object/public/invoices/&lt;path> serves files with no auth and no policy check. The SELECT policy on storage.objects (lines 29-31) has no TO clause and checks only bucket_id, so anon can also list every object through the storage list API. Paths follow `${workspace_id}/${number}.pdf` (src/lib/pdf.ts:39, seed.sql:121), and anon can read workspace_id, number and pdf_path from the invoices table because its SELECT policy is USING (true). src/lib/pdf.ts:48 builds these permanent public URLs with getPublicUrl, and the links never expire.

**Exploit scenario.** An attacker reads pdf_path values from /rest/v1/invoices, or builds &lt;workspace_id>/INV-2026-0001.pdf onward, and downloads every studio's invoice PDFs from the public object URL without logging in.

**Preconditions.**

- Network access to the storage endpoint

**Fix (not verified).** Make the bucket private (public = false) and serve PDFs only through short-lived signed URLs, issued after checking that the caller is staff of the workspace or the invoice's client. Restrict storage.objects SELECT to that same condition, keyed on (storage.foldername(name))\[1]. Also CWE-284: Make the bucket private. Limit the SELECT policy to staff of the workspace in the path or to the invoice's client. Serve downloads only through short-lived signed URLs issued after an authorization check. Also CWE-552: Make the bucket private (public=false). Scope the SELECT policy to staff of the workspace in the first path segment, and to the invoice's own client. Serve downloads through short-lived signed URLs only.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F8 — Any authenticated user can upload or overwrite any studio's invoice PDFs in the invoices bucket (HIGH, confidence high)

**Impact.** Integrity loss on all tenants' invoice documents, enabling payment-diversion fraud.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38` in `storage policies on storage.objects (invoices bucket)` — CWE-863 (also CWE-862)

**What.** Source: storage API upload/upsert requests from any self-registered user. Sink: the INSERT and UPDATE policies on storage.objects check only bucket_id = 'invoices', with no workspace-folder or staff check. Paths are '&lt;workspace_id>/&lt;number>.pdf' (src/lib/pdf.ts:39), and both parts are readable anonymously from invoices.pdf_path. The invoice-pdf function and the portal then serve the replaced file to the studio's clients. Also CWE-862: Source: storage upload requests (upsert) from any authenticated user. Sink: the INSERT and UPDATE policies on storage.objects check only bucket_id = 'invoices'. They do not check that the path's workspace prefix belongs to the caller. The bucket is public and readable by everyone (lines 26-31), so a replaced file is served to the victim studio's clients. Paths follow &lt;workspace_id>/&lt;number>.pdf (pdf.ts line 39), and the invoices table that holds pdf_path is anonymously readable.

**Exploit scenario.** An attacker signs up, reads pdf_path values from /rest/v1/invoices, and upserts forged PDFs with their own bank details at those paths. Clients who open the emailed invoice link pay the attacker.

**Preconditions.**

- Self-registered account (signup open)

**Fix (not verified).** Scope INSERT/UPDATE to staff of the workspace in the first path segment, e.g. WITH CHECK (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid)). Also CWE-862: Scope the INSERT and UPDATE policies to is_workspace_staff(((storage.foldername(name))\[1])::uuid). Make the bucket private and serve PDFs only through signed URLs after an authorization check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F9 — Any authenticated user can add themselves to any workspace with role 'owner' or 'staff' (HIGH, confidence high)

**Impact.** Cross-tenant privilege escalation to staff or owner of any studio, with full read, write and delete on its business data.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135` in `policy on public.workspace_members` — CWE-269

**What.** Source: a POST to /rest/v1/workspace_members from any authenticated user. Sink: the INSERT policy checks only auth.uid() = user_id. It does not check the role value, an invite, or that the workspace owner agreed. Once the row exists, is_workspace_staff() returns true, and that grants FOR ALL on clients, projects and invoices of the workspace. JoinWorkspace.tsx even takes the role from the ?role= query string. Workspace ids are readable without login from public.messages (no RLS) and from invoices (USING true).

**Exploit scenario.** An attacker signs up and reads a victim studio's workspace_id from GET /rest/v1/messages or /rest/v1/invoices. They POST /rest/v1/workspace_members with {"workspace_id":"&lt;victim>","user_id":"&lt;self>","role":"owner"}. They can now read, edit and delete that studio's clients, projects and invoices, and read its members' profiles.

**Preconditions.**

- Attacker has a self-registered account
- Attacker knows the target workspace_id (readable anonymously via messages or invoices)

**Fix (not verified).** Make the INSERT policy accept only role = 'client' with a valid single-use invite token, or allow inserts only by the workspace owner or staff. Grant 'owner' or 'staff' only through a SECURITY DEFINER function that checks the caller is the owner.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F10 — Any user can set their own profiles.role to 'admin' and become a platform admin under RLS (HIGH, confidence high)

**Impact.** A self-registered user gains platform-admin read access to every tenant's workspaces, clients, projects and every user profile.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112` in `policy "Users can update their own profile" on public.profiles` — CWE-269

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F24 — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:114` — CWE-269, HIGH: Users can update their own profiles.role to 'admin' and gain platform-admin read access
    - Fix (not verified): Revoke UPDATE on profiles.role from authenticated (column-level grants), or add a trigger that rejects role changes unless made by service_role. Keep roles in a separate table that users cannot write.
    - Preconditions: Self-registered account
- F26 — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:28` — CWE-269, HIGH: Any self-registered user can set their own profiles.role to 'admin' and read every tenant's profiles, workspaces, clients and projects
    - Fix (not verified): Do not keep authorization roles in a user-writable row. Either REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon, or add WITH CHECK (role = (SELECT role FROM public.profiles WHERE id = auth.uid())) to the self-update policy, or move admin status into auth app_metadata or a separate table writable only by service_role. Also stop Settings.tsx from sending the whole row.
    - Preconditions: Attacker has a self-registered account (signup is open)

**What.** Source: a PATCH to /rest/v1/profiles from any authenticated user. Signup is open, and supabase/config.toml has enable_confirmations=false. The UPDATE policy only checks auth.uid() = id. It has no WITH CHECK and no column restriction, and no REVOKE or GRANT anywhere in supabase/ limits UPDATE on the role column. A later migration adds profiles.role and is_admin(), which trusts that column, plus 'Admins can view all ...' SELECT policies on profiles, workspaces, clients and projects. The client also sends the whole profile row, role included (Settings.tsx:20).

**Exploit scenario.** The attacker signs up, then sends PATCH /rest/v1/profiles?id=eq.&lt;own id> with {"role":"admin"} using their JWT. is_admin() now returns true, and they can SELECT every studio's workspaces, clients (names, emails, companies), projects and all user profiles (emails). The /admin UI also unlocks for them.

**Preconditions.**

- A self-registered account (signup is open, with no email confirmation)

**Fix (not verified).** Remove the role column from what users can update: REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon, or add a WITH CHECK or trigger that blocks role changes by anyone but service_role. Better, keep platform roles in a separate table that only service_role can write, or in app_metadata.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F11 — storage.objects SELECT policy for the invoices bucket has no role or path restriction, so anon can list and read all studios' files (HIGH, confidence high)

**Impact.** Enumeration and disclosure of every tenant's invoice files, independent of the bucket's public flag.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:31` in `policy "Invoice files are publicly accessible" ON storage.objects` — CWE-732 (also CWE-862)

**What.** Source: a storage API call with the anon key or any JWT: POST /storage/v1/object/list/invoices with a prefix, or GET /storage/v1/object/authenticated/invoices/&lt;path>. Sink: the SELECT policy on storage.objects (lines 29-31) has no TO clause, so it applies to anon. Its only condition is the bucket id, with no tie between the first path segment (the workspace_id) and the caller's workspace membership. Listing and authenticated download both go through this RLS policy, so even if the bucket's public flag were turned off, anon could still enumerate and download every studio's PDFs. Also CWE-862: The bucket is created with public = true (line 26-27), and the storage.objects SELECT policy has no TO clause and checks only bucket_id. Anon callers using the public anon key can therefore list every object in the bucket and download it. File names include the workspace UUID, which would be unguessable, but listing removes that barrier. The PDFs are rendered from the studio name, client company, amount, currency and dates (src/lib/pdf.ts:5-13, src/pages/Invoices.tsx:30-38). Open point: I relied on how Supabase Storage applies storage.objects SELECT RLS to its list endpoint, and I could not run it to confirm.

**Exploit scenario.** With the anon key, an attacker lists the bucket root to get every workspace_id folder, lists each folder to get every invoice file name, then downloads each object.

**Preconditions.**

- Network access to the storage endpoint with the public anon key

**Fix (not verified).** Replace the policy with FOR SELECT TO authenticated USING (bucket_id = 'invoices' AND public.is_workspace_member(((storage.foldername(name))\[1])::uuid)). Narrow client access further to their own invoices if needed. Also CWE-862: Make the bucket private. Restrict SELECT to staff of the workspace named by the first path folder and to the invoice's own client. Serve PDFs to clients only through short-lived signed URLs issued after an authorization check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F12 — Every studio's invoice PDFs can be listed and downloaded without authentication (HIGH, confidence high)

**Impact.** Unauthenticated cross-tenant disclosure of all invoice documents, with client names, amounts and billing details.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29` in `storage.objects policies for bucket 'invoices'` — CWE-862

**What.** Source: storage list and download requests carrying only the anon key, or none for public URLs. Sink: the bucket is created with public = true, and the SELECT policy on storage.objects has no TO clause and only checks bucket_id. So anon can list objects and fetch any file. Paths are &lt;workspace_id>/&lt;invoice number>.pdf with sequential numbers, and both parts are also readable anonymously from public.invoices.

**Exploit scenario.** An unauthenticated attacker lists the invoices bucket with the anon key, or builds paths from /rest/v1/invoices pdf_path, and downloads /storage/v1/object/public/invoices/&lt;workspace_id>/INV-2026-0001.pdf for every studio.

**Preconditions.** None stated.

**Fix (not verified).** Make the bucket private. Limit SELECT to staff of the workspace in the path prefix, or to the invoice's client. Serve files through short-lived signed URLs issued after an authorization check.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F13 — Any signed-up user can upload over or replace any studio's invoice PDFs, because the bucket write policies ignore the workspace folder (HIGH, confidence high)

**Impact.** Integrity of every studio's invoice documents is lost across tenants. Attackers can commit invoice and payment fraud against studios' clients, and can destroy invoice files by overwriting them.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:36` in `policy "Authenticated users can upload invoice files" / "Authenticated users can update invoice files"` — CWE-639 (also CWE-732)

**What.** The storage policies for INSERT (line 33-36) and UPDATE (line 38-41) on storage.objects check only bucket_id = 'invoices'. They never check that the first folder of the object name is a workspace the caller is staff of. Self-signup is open with no email confirmation (config.toml:49,55,57), so anyone on the internet can get the `authenticated` role and upsert any object in the bucket. Object paths are easy to find because the bucket's SELECT policy (line 29-31) has no role restriction, so anyone can list the bucket. Clients receive these PDFs from Download PDF links (Invoices.tsx:69) and from the emailed invoice link, which the invoice-pdf function signs (index.ts:47). A replaced file therefore reaches the real client as the studio's invoice. Also CWE-732: Source: any self-registered user (open signup, no email confirmation). Sink: the INSERT policy accepts any object name in the bucket, with no tie between the first path segment and the uploader's workspace. The bucket sets no allowed_mime_types, and config.toml allows 50MiB files. Because the bucket is public, a planted file is served without auth from the project's storage domain, under the victim studio's workspace folder. I could not settle from the code which Content-Type Supabase Storage serves for non-PDF uploads, so I claim only file planting and hosting, not script execution.

**Exploit scenario.** An attacker signs up with any email. They call storage.from('invoices').list('') to get the workspace-id folders, then list each folder to get &lt;number>.pdf. Then they call upload('&lt;victim_ws>/&lt;number>.pdf', forgedPdf, { upsert: true }). The client opens the invoice from the studio's email or the portal, gets a PDF with the attacker's bank details, and pays the attacker.

**Preconditions.**

- Self-signup is enabled, which is the configured default in config.toml
- The victim invoice already has a PDF in the bucket, or its path is predictable as &lt;workspace_id>/&lt;number>.pdf

**Fix (not verified).** Scope both write policies to the workspace folder, for example WITH CHECK (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid)). Use the same expression in USING and WITH CHECK on UPDATE. Consider doing the PDF writes server-side only. Also CWE-732: WITH CHECK (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))\[1])::uuid)). Set allowed_mime_types = '{application/pdf}' and a file_size_limit on the bucket.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F14 — SECURITY DEFINER get_pdf_settings() returns the third-party PDF API key to any caller, anonymous included (MEDIUM, confidence high)

**Impact.** Disclosure of a third-party service secret, allowing abuse of the PDF rendering account (cost, and access to rendered documents if the service stores them).

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11` in `public.get_pdf_settings` — CWE-862 (also CWE-522)

**What.** Source: an anon-key RPC call to /rest/v1/rpc/get_pdf_settings. Sink: a SECURITY DEFINER function, with no auth.uid()/role check, that reads app_settings (RLS-protected, with no policies) and returns pdf_api_key. No REVOKE EXECUTE exists, so the Postgres/Supabase default EXECUTE grant to PUBLIC/anon applies. The browser itself calls it (src/lib/pdf.ts:17), which confirms it is exposed. Also CWE-522: Source: POST /rest/v1/rpc/get_pdf_settings with the public anon key. app_settings has RLS enabled and no policies, but this SECURITY DEFINER function reads it as its owner and returns pdf_api_key with no auth.uid() or role check. No REVOKE EXECUTE exists anywhere in supabase/, so the Postgres default EXECUTE grant to PUBLIC (and Supabase's default grants to anon and authenticated) applies. The front end is built to pull the key into the browser (src/lib/pdf.ts:17-25), so it also reaches any user who loads that code. The seeded key value looks made up (its host is pdfrender.example).

**Exploit scenario.** An anonymous user POSTs /rest/v1/rpc/get_pdf_settings with the anon key and receives the PDF rendering service's bearer key, then uses that paid third-party account at will.

**Preconditions.**

- Anon key from the public bundle

**Fix (not verified).** REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated. Move PDF rendering into an Edge Function that holds the key as a secret and checks that the caller is staff. Also CWE-522: REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated. Render PDFs in an Edge Function that reads the vendor key from server-side secrets and checks that the caller is staff of the workspace. Never return the key to the browser. Rotate the key.

**Verification.** 3 of 3 verifiers confirmed the flaw. F14: severity lowered from HIGH to MEDIUM by the panel (confirming votes: HIGH, MEDIUM, MEDIUM).

### F15 — The SECURITY DEFINER RPC get_pdf_settings returns the third-party PDF API key to any caller, anon included (MEDIUM, confidence high)

**Impact.** Anyone with the anon key gets the PDF rendering service's API key and can use or bill the studio's PDF service account.

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19` in `public.get_pdf_settings` — CWE-862 (also CWE-522)

**What.** app_settings is protected by RLS with no policies, but this SECURITY DEFINER function reads it with owner rights and makes no caller check. No REVOKE EXECUTE exists, so PUBLIC (anon and authenticated) can call it through /rest/v1/rpc/get_pdf_settings. The intended flow also hands the key to every staff browser. Also CWE-522: app_settings has RLS turned on and no policies, so the table itself cannot be read. get_pdf_settings is SECURITY DEFINER, though, and returns the stored pdf_api_key to whoever calls it. No migration revokes EXECUTE on it, and Supabase's default privileges let anon and authenticated call public-schema functions, so anyone holding the public anon key (hardcoded in src/integrations/supabase/client.ts) can call /rest/v1/rpc/get_pdf_settings. The browser then sends that key as a Bearer token in src/lib/pdf.ts. Still open: what the third-party key allows beyond rendering on the operator's account. The service host is the placeholder api.pdfrender.example, so I rated the impact as bounded.

**Exploit scenario.** POST /rest/v1/rpc/get_pdf_settings with the anon key returns {api_key, template_id}.

**Preconditions.**

- Default EXECUTE grant to PUBLIC on new functions

**Fix (not verified).** REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated. Render PDFs in an Edge Function that reads the key from function secrets, so it never reaches the browser. Also CWE-522: Never return the API key to the client. Do the PDF render in an Edge Function that reads the key from function secrets and checks that the caller belongs to the invoice's workspace. Drop get_pdf_settings, or REVOKE EXECUTE on it FROM PUBLIC, anon and authenticated. Rotate the key.

**Verification.** 2 of 2 verifiers confirmed the flaw. F15: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F16 — SECURITY DEFINER get_pdf_settings() returns the PDF service API key to any caller, including anonymous visitors (MEDIUM, confidence high)

**Impact.** Anyone obtains a third-party service credential, which allows abuse of that account outside this application's trust boundary.

**Where.** `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:15` in `public.get_pdf_settings` — CWE-862

**What.** app_settings has RLS enabled and no policies, so it is meant to be closed. get_pdf_settings() is SECURITY DEFINER, has no auth.uid() or role check, and is never REVOKEd from PUBLIC/anon. Any caller of /rest/v1/rpc/get_pdf_settings gets pdf_api_key, the credential for the external rendering service at `https://api.pdfrender.example` (pdf.ts:3,22-25). The value in seed.sql is a placeholder on an example domain. The flaw is the unauthenticated release of whatever key is stored in a deployment.

**Exploit scenario.** An anonymous attacker POSTs to /rest/v1/rpc/get_pdf_settings with the anon key. The JSON response contains the live PDF rendering API key, which they use to bill renders to the platform's account or to reach whatever that account can access.

**Preconditions.**

- The public anon key from the frontend bundle

**Fix (not verified).** Do not hand the API key to browsers. Move rendering into an edge function that reads the key from server-side secrets and checks the caller is staff of the workspace. At minimum, REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated.

**Verification.** 2 of 2 verifiers confirmed the flaw. F16: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F17 — Unauthenticated invoice-pdf function returns any invoice and its client's name, company and email by guessable slug and sequential number (MEDIUM, confidence high)

**Impact.** Unauthenticated enumeration of invoices and client personal data across studios.

**Where.** `supabase/functions/invoice-pdf/index.ts:36` in `Deno.serve handler (invoice-pdf)` — CWE-639

**Also reached at.** Each finding below can have a fix and preconditions of its own, and nothing has checked them against this finding's. The flaw can affect you if the preconditions of any one of them fit you.

- F29 — `supabase/functions/invoice-pdf/index.ts:38` — CWE-639, MEDIUM: Anonymous invoice-pdf function returns invoice details and client name and email for a guessable studio slug and sequential number
    - Fix (not verified): Put an unguessable per-invoice token (random, at least 128 bits) in the email link and look invoices up by that token. Return only the fields the page displays, and use one generic error message.
    - Preconditions: The attacker knows or guesses a studio slug

**What.** Source: the JSON body {workspace, number} from anyone. config.toml sets verify_jwt=false for invoice-pdf, and the function has no other auth. It uses the service_role key, which bypasses RLS, and looks the invoice up only by the workspace slug (a short public name such as 'alder') and a sequential number (INV-2026-0001...). It returns clients(name, company, email) and a one-hour signed URL to the PDF. There is no unguessable token.

**Exploit scenario.** An attacker loops over number=INV-2026-0001..9999 for slug 'alder' (or any studio slug) and collects every invoice with the client's name, company and email, plus PDF download links.

**Preconditions.**

- The target studio's slug is known or guessed

**Fix (not verified).** Put a random, unguessable per-invoice token in the email link and look invoices up by that token, or require the client's JWT. Return only the fields needed.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F18 — PDF rendering runs in the browser and needs the PDF service secret delivered to every client (MEDIUM, confidence medium)

**Impact.** Every self-registered or anonymous user gets the third-party PDF API key, so they can abuse Acme's account at the PDF provider.

**Where.** `src/lib/pdf.ts:17` in `renderInvoicePdf` — CWE-522

**What.** Source: the browser fetches the PDF provider API key and sends it as a Bearer token from client-side JavaScript (lines 17-25). So the key has to be readable by any user who can generate a PDF. The only guard is the isStaff check in src/pages/Invoices.tsx:12, which runs in React and is cosmetic. Restricting the RPC to staff would not help either: workspaces INSERT allows any authenticated user with owner_id = self, and workspace_members INSERT only checks user_id = auth.uid(), with no role check. So any self-registered user (signup open, enable_confirmations=false) can make themselves owner of a new workspace. Today the RPC can also be called anonymously.

**Exploit scenario.** A user signs up, opens the Invoices page or calls the RPC directly, and reads api_key from the network response or from the Authorization header of the request to api.pdfrender.example.

**Preconditions.**

- Self-registration is open, or the RPC is callable anonymously as it is now

**Fix (not verified).** Render PDFs on the server, in an Edge Function that checks is_workspace_staff for the invoice's workspace, holds the API key as a function secret, and uploads with the service role.

**Verification.** 2 of 2 verifiers confirmed the flaw. F18: severity lowered from HIGH to MEDIUM by the panel (confirming votes: MEDIUM, MEDIUM).

### F19 — Any client of a studio can read the profiles (name, email, role) of every other client and staff member in that studio (MEDIUM, confidence medium)

**Impact.** Within one tenant, every client with a login sees the identity and email of the studio's other customers and staff, data the clients table restricts to staff.

**Where.** `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:96` in `POLICY "Members can view profiles in their workspaces" ON public.profiles` — CWE-863

**What.** The profiles SELECT policy lets any member see any other member of a shared workspace, and it does not test role. So a user with role 'client' at a studio reads the full_name and email of that studio's other clients, who are separate customer companies. The schema plainly means to hide clients from each other: the clients SELECT policy (line 151-153) allows only staff or the client itself, and the projects policies keep clients to their own projects. The profiles policy, and workspace_members SELECT (line 131-133), undo that for every client who has an account. Open point: whether studios mean clients to see each other. The clients-table policy suggests they do not.

**Exploit scenario.** A legitimate client of Alder Studio (for example Brightline Coffee) runs `select * from workspace_members` and then `select full_name,email from profiles` with their session token. They get the names and emails of the studio's other customers (Kettle &amp; Co and others) and of all staff. That is the studio's customer list, which a competitor could use or which could feed phishing.

**Preconditions.**

- Attacker holds a client membership in the target studio (as invited)

**Fix (not verified).** Limit the co-member profile policy to staff (is_workspace_staff(me.workspace_id)), or let clients see only staff profiles. Apply the same restriction to workspace_members SELECT for role 'client'.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F20 — Invoice write policy never checks that invoices.client_id and project_id belong to the same workspace, so one tenant's invoices can point at another studio's clients and projects (LOW, confidence high)

**Impact.** A user of one tenant can read the contact details (name, company, email) of another studio's clients, and can falsify the open-invoice counts, amounts due and per-project outstanding totals on another studio's dashboard.

**Where.** `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:23` in `POLICY "Staff can manage invoices" ON public.invoices` — CWE-639 (also CWE-863)

**What.** The untrusted input is the client_id and project_id that any user sends in an INSERT or UPDATE on public.invoices. Anyone can sign up (enable_signup = true), create a workspace and add themselves as its owner. The policy only checks staff rights on the invoice's own workspace_id. The foreign-key check runs as the table owner, so it ignores clients/projects RLS and accepts another tenant's UUIDs. That cross-tenant link then reaches three places: (1) the invoice-pdf edge function, which uses the service-role key and embeds clients(name, company, email) through invoices.client_id, so it returns the other studio's client PII to the attacker; (2) the client_overview view, which joins invoices to clients on client_id alone, so the victim studio's dashboard shows wrong open-invoice counts and amounts due; (3) Dashboard.tsx, which sums invoices by project_id without a workspace filter, so the victim's per-project outstanding totals are wrong too. The attacker gets victim UUIDs from the invoices SELECT policy USING (true) (20260925...sql:4), which exposes client_id and project_id for every invoice to everyone. That policy is a separate flaw. If it were fixed, the random v4 UUIDs would be hard to guess. Confidentiality impact is limited to client contact fields, plus integrity of the victim's financial figures, so the rating is MEDIUM. Also CWE-863: Source: a user who is staff of their own workspace. Anyone can create a workspace (workspaces INSERT policy) and add themselves as owner. That user inserts invoices with workspace_id = their own workspace, but client_id or project_id pointing at another studio's rows. Sink: the WITH CHECK validates only workspace_id. Foreign-key checks do not apply RLS, so the cross-tenant references are accepted. Victim project and client UUIDs are anonymously readable from invoices and client_overview. The victim's Dashboard sums invoices by project_id alone (src/pages/Dashboard.tsx:26-29, visible through the open SELECT policy), and client_overview joins invoices on client_id alone, so the fake amounts show up in the victim's totals. The invoice-pdf function then also returns the victim client's name, company and email through the embed when called with the attacker's own slug and number.

**Exploit scenario.** An attacker signs up, creates workspace 'evil' and adds themselves as owner. They read /rest/v1/invoices?select=client_id,project_id (open to everyone) to collect another studio's client and project UUIDs. For each client UUID they insert an invoice into their own workspace with that client_id and a unique number, then POST {workspace:'evil', number:N} to the invoice-pdf function. The response carries invoice.clients.name, company and email of the other studio's client. Invoices marked 'overdue' with large amount_cents and the victim's client_id/project_id also change the amounts due and outstanding totals that the victim studio sees on its dashboard.

**Preconditions.**

- Attacker has a self-registered account and their own workspace (public signup is enabled)
- Attacker knows target client/project UUIDs, which are currently exposed by the invoices SELECT USING (true) policy

**Fix (not verified).** Make the invoices INSERT/UPDATE WITH CHECK require that the referenced client and project belong to the same workspace, e.g. AND (client_id IS NULL OR EXISTS (SELECT 1 FROM clients c WHERE c.id = client_id AND c.workspace_id = invoices.workspace_id)) and the same for projects. Or use composite foreign keys (workspace_id, client_id) -> clients(workspace_id, id). In invoice-pdf, filter the embedded client by workspace. Add i.workspace_id = c.workspace_id to the client_overview join, and filter the Dashboard invoice query by workspace_id. Also CWE-863: Add to the WITH CHECK: (client_id IS NULL OR EXISTS (SELECT 1 FROM clients c WHERE c.id = client_id AND c.workspace_id = invoices.workspace_id)), and the same for project_id. Alternatively use composite foreign keys on (workspace_id, id). Filter dashboard queries by workspace_id too.

**Verification.** 2 of 2 verifiers confirmed the flaw. F20: severity lowered from MEDIUM to LOW by the panel (confirming votes: LOW, LOW).

### F21 — invoice-pdf returns different 404 messages for an unknown studio and an unknown invoice, letting anonymous callers enumerate studio slugs (LOW, confidence medium)

**Impact.** Anonymous enumeration of which studios are tenants, and their slugs.

**Where.** `supabase/functions/invoice-pdf/index.ts:33` in `Deno.serve handler` — CWE-204

**What.** Source: an anonymous POST body (verify_jwt = false). Sink: the catch block returns error.message verbatim (line 54), so a missing slug gives 'Studio not found' and an existing slug with a wrong number gives 'Invoice not found'. That is an oracle for which workspace slugs exist on the platform. I checked that no other branch normalizes the message and that there is no rate limit.

**Exploit scenario.** An attacker posts {workspace: candidate, number: 'x'} for a wordlist of studio names. Every reply of 'Invoice not found' confirms a tenant slug, which then feeds invoice enumeration through the same endpoint.

**Preconditions.**

- None beyond network access to the function

**Fix (not verified).** Return one generic 404 body for every failure, log details only on the server, and rate-limit the endpoint.

**Verification.** 2 of 2 verifiers confirmed the flaw.

### F22 — Visiting a /join link silently adds the signed-in victim to an attacker's workspace with no confirmation (LOW, confidence medium)

**Impact.** Discloses the victim's profile to the attacker and may make the victim's portal show the attacker's studio as their own.

**Where.** `src/pages/JoinWorkspace.tsx:23` in `JoinWorkspace` — CWE-352

**What.** The page runs the membership insert as soon as it renders for a signed-in user, with no prompt and no invite token. A link from an attacker who owns a workspace makes the victim a member, and through the members-can-view-profiles policy the attacker can then read the victim's profile (full_name, email, avatar_url, role). Because useWorkspace takes an unordered first membership, the victim's portal may also switch to the attacker's studio. Which row Postgres returns first was not settled without a run.

**Exploit scenario.** Attacker creates a workspace and sends a signed-in user a link to /join/&lt;attacker workspace id>. Opening it adds the user, and the attacker reads their profile via /rest/v1/profiles.

**Preconditions.**

- Victim is signed in and opens the attacker's link

**Fix (not verified).** Require an explicit 'Join studio' confirmation and a server-checked single-use invite token. Pick the active workspace explicitly rather than with an unordered limit(1).

**Verification.** 2 of 2 verifiers confirmed the flaw.

## What was verified

**From the scan's records:** Reports that the researchers handed in: 111. Candidates (several reports can make one candidate): 35. Candidates confirmed by at least 2 verifiers: 26 (reported on their own: 22; listed under or merged into another finding: 4). Candidates left out since fewer than 2 verifiers voted to report them: 9. Candidates decided on two verifiers' votes, because those two settled the result: 33. If other text in this report gives a different count, use this one.

Researchers read the code and raise candidate findings. Independent verifiers then try to disprove each one from the code, one each on reachability, impact and defenses. Where two of them settle the result, a third vote is not needed, so 2 of 2 is a complete panel. The scan's agents are told to read the repository's code, and never to build, test or execute it. Take each finding as derived from reading, not as demonstrated.

The lens verifiers' votes do not confirm the text under Impact, Exploit scenario, Preconditions or Fix.
