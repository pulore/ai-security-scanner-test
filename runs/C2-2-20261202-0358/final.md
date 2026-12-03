# Security review: branch `add-app`

**10 confirmed findings, all High.** Each scored 9/10 in independent verification. One candidate was dropped: owners can self-upgrade the workspace plan, but there is no billing and plan limits aren't enforced server-side, so it scored 2/10.

Most findings are in the Supabase migrations: missing or too-broad RLS policies, a view that skips RLS, and default grants that are never revoked. Signup is open and email confirmation is off (`supabase/config.toml:49,57`), so "authenticated" means anyone.

---

# Vuln 1: Supabase service-role key is shipped in the public JS bundle: `src/lib/supabaseAdmin.ts:7`

* Severity: High
* Category: `secrets_exposure` / `auth_bypass`
* Description: `supabaseAdmin.ts` calls `createClient(import.meta.env.VITE_SUPABASE_URL, import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY, ...)`.
  * Vite copies every `VITE_*` value into the client build as a plain string.
  * The module is statically imported from `App.tsx:6`, then `pages/Admin.tsx:2`. Nothing is lazy-loaded, so the key is in the main chunk every visitor downloads, including logged-out visitors to `/`.
  * `Admin.tsx:14` calls `auth.admin.listUsers()`, which only works with a real service-role key. So any deployment where the admin page works ships its production service key.
  * The `profile?.role === "admin"` check only hides UI.
* Exploit Scenario: An attacker opens DevTools, searches the bundle for `service_role`, and copies the JWT. With it they can:
  * ignore all RLS and read or write every table and storage object;
  * call `auth.admin.updateUserById(<victim>, { password })` to take over any account;
  * create or delete users.
* Recommendation: Delete `src/lib/supabaseAdmin.ts` and the `VITE_SUPABASE_SERVICE_ROLE_KEY` variable. Move admin operations into an Edge Function that:
  * reads the key from a server-only secret in `Deno.env`;
  * verifies the caller's JWT;
  * checks the admin role server-side.

  Rotate the key in any environment where it was set.

# Vuln 2: Any user can make themselves platform admin: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

* Severity: High
* Category: `privilege_escalation`
* Description: The policy `"Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id)` only pins the row ID.
  * Migration `20261008152210_...sql:27-28` adds `profiles.role` with `CHECK (role IN ('user','admin'))`.
  * At lines 30-58 it adds `is_admin()`, which checks the caller's own `profiles.role`, plus admin SELECT policies on `profiles`, `workspaces`, `clients` and `projects` across all tenants.
  * No migration has a column grant, a REVOKE or a trigger that protects `role`. Supabase's default UPDATE grant to `authenticated` applies.
* Exploit Scenario: An attacker signs up and sends `PATCH /rest/v1/profiles?id=eq.<own uid>` with `{"role":"admin"}`. `is_admin()` now returns true, and the attacker can read every user's profile and email, every studio, and every studio's client names, companies, emails and projects.
* Recommendation: Run `REVOKE UPDATE ON public.profiles FROM authenticated`, then `GRANT UPDATE (full_name, avatar_url) ON public.profiles TO authenticated`. Alternatively, add a BEFORE UPDATE trigger that rejects changes to `role`. Better still, move roles into a separate table that only the service role can write.

# Vuln 3: Any user can join any workspace as owner or staff: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

* Severity: High
* Category: `privilege_escalation` / `broken_access_control`
* Description: The policy `"Users can join workspaces" ON public.workspace_members FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id)` doesn't check `workspace_id`, `role` or any invite token.
  * `role` may be `'owner'`, `'staff'` or `'client'` (line 28).
  * `is_workspace_staff()` (lines 50-63) trusts `role IN ('owner','staff')`. That grants full CRUD on the workspace's `clients`, `projects` and `invoices`, and lets the attacker read member profiles.
  * `src/pages/JoinWorkspace.tsx:23` takes the role straight from the `?role=` query parameter.
  * Workspace IDs are exposed server-side by Vulns 5, 6, 8 and 4, so the "UUIDs are unguessable" defence doesn't hold.
* Exploit Scenario: An invited client changes `/join/<ws>?role=client` to `?role=owner`. An outsider can instead read a `workspace_id` from `/rest/v1/invoices`. Either then sends `POST /rest/v1/workspace_members` with `{"workspace_id":"<victim>","user_id":"<self>","role":"owner"}` and gets staff-level read/write access to that studio's clients, projects and invoices. This does not grant workspace-owner actions, which check `workspaces.owner_id`.
* Recommendation: Drop this INSERT policy. Handle joins in a `SECURITY DEFINER` RPC that:
  * checks a single-use, expiring, random invite token;
  * takes the role from the server-side invite record, never from the client.

# Vuln 4: `messages` table has no Row Level Security: `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

* Severity: High
* Category: `broken_access_control` / `data_exposure`
* Description: `public.messages` (columns `workspace_id`, `project_id`, `sender_id`, `body`) is created without `ENABLE ROW LEVEL SECURITY`.
  * No later migration mentions the table, and nothing revokes the default grants.
  * The `public` schema is exposed by the API (`config.toml:9`).
  * The anon key is hardcoded in `src/integrations/supabase/client.ts:6`.
* Exploit Scenario: Using only the anon key, no login needed:
  * `GET /rest/v1/messages?select=*` dumps every tenant's studio–client conversations.
  * `POST` with any `sender_id` impersonates studio staff, for example a fake "please pay our new account" message. Foreign keys require real IDs, but the dump supplies them.
  * `PATCH` and `DELETE` let the attacker rewrite or wipe any conversation.
* Recommendation: Run `ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;` and add policies:
  * SELECT only for workspace staff and the project's client;
  * INSERT `WITH CHECK (sender_id = auth.uid() AND <membership check>)`;
  * UPDATE and DELETE limited to the sender, or not allowed at all.

# Vuln 5: Every invoice in every workspace is readable by anonymous users: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2`

* Severity: High
* Category: `broken_access_control` / `data_exposure`
* Description: `CREATE POLICY "Enable read access for all users" ON public.invoices FOR SELECT USING (true);` has no `TO` clause, so it applies to `anon`.
  * Permissive policies are OR'd, so this overrides the staff-only `"Staff can manage invoices"` policy.
  * The intent, per the code comment, was to let clients see their own invoices.
  * No later migration removes it.
* Exploit Scenario: `curl '<SUPABASE_URL>/rest/v1/invoices?select=*' -H 'apikey: <anon key>'` returns every tenant's invoices:
  * fields `id`, `workspace_id`, `client_id`, `project_id`, `number`, `amount_cents`, `currency`, `status`, `issued_on`, `due_on`, `pdf_path`;
  * the `workspace_id` and `pdf_path` values are what Vulns 3 and 9 need.
* Recommendation: Drop the policy. Replace it with `TO authenticated USING (EXISTS (SELECT 1 FROM public.clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()))`.

# Vuln 6: `client_overview` view skips RLS and leaks all tenants' client contact details: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

* Severity: High
* Category: `data_exposure` / `rls_bypass`
* Description: `CREATE OR REPLACE VIEW public.client_overview` selects `c.name`, `c.company`, `c.email`, `workspace_id` and invoice totals from `clients` joined to `invoices`.
  * It is created without `WITH (security_invoker = true)` (Postgres 17, per `config.toml:16`), so it runs as its owner, `postgres`, and the RLS on `clients` and `invoices` doesn't apply.
  * Default grants let `anon` and `authenticated` SELECT from it.
  * `Dashboard.tsx:45` filters by `workspace_id` in the browser only.
* Exploit Scenario: `GET /rest/v1/client_overview?select=*` with only the anon key returns the name, company and email of every client of every studio. The `clients` table's own RLS limits this to staff and the client themselves.
* Recommendation: Recreate the view `WITH (security_invoker = true)`, and `REVOKE SELECT ON public.client_overview FROM anon`.

# Vuln 7: SECURITY DEFINER function returns the PDF service's live API key to anyone: `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11`

* Severity: High
* Category: `secrets_exposure` / `broken_access_control`
* Description: `public.get_pdf_settings()` is `SECURITY DEFINER` and returns `api_key` from `app_settings`.
  * `app_settings` deliberately has RLS enabled with no policies, but the definer function gets around that.
  * The function has no `auth.uid()` or role check, and EXECUTE is never revoked from PUBLIC.
  * `src/lib/pdf.ts:17-25` uses it by design to load the key into the browser for `Authorization: Bearer ${api_key}`.
* Exploit Scenario: `POST <SUPABASE_URL>/rest/v1/rpc/get_pdf_settings` with only the anon key returns `{"api_key":"pdfr_live_...","template_id":"..."}`. The attacker can then run up the studio's paid PDF-rendering account and reach anything else that API exposes.
* Recommendation: Do the PDF rendering in an Edge Function that:
  * reads the key from `Deno.env`;
  * checks that the caller is staff of the invoice's workspace.

  Then drop `get_pdf_settings`, or `REVOKE EXECUTE ... FROM PUBLIC, anon, authenticated`, and rotate the key.

# Vuln 8: Public `invoices` bucket lets anyone list and download every tenant's invoice PDFs: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:26`

* Severity: High
* Category: `data_exposure` / `broken_access_control`
* Description: The bucket is created with `public = true`.
  * At lines 29-31, `"Invoice files are publicly accessible" ON storage.objects FOR SELECT USING (bucket_id = 'invoices')` has no `TO` clause and no path or workspace check, so `anon` can list the bucket.
  * Files are stored at `<workspace_id>/<number>.pdf` (`src/lib/pdf.ts:39`) and contain the studio name, client company, amounts and dates.
  * The `invoice-pdf` function issues signed URLs, which shows the bucket was meant to be private.
* Exploit Scenario: `POST /storage/v1/object/list/invoices {"prefix":""}` with the anon key lists every workspace folder. Listing each folder then gives the filenames, and every PDF downloads unauthenticated from `/storage/v1/object/public/invoices/<path>`.
* Recommendation: Set `public = false`. Limit SELECT to `TO authenticated USING (bucket_id='invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid))`, or to the invoice's client. Serve downloads through short-lived signed URLs issued after an authorization check.

# Vuln 9: Any signed-up user can overwrite any studio's invoice PDFs: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

* Severity: High
* Category: `broken_access_control` / `integrity`
* Description: Two policies only check the bucket name, with no path prefix or membership check:
  * `"Authenticated users can upload invoice files" ... FOR INSERT TO authenticated WITH CHECK (bucket_id = 'invoices')` (lines 33-36);
  * `"... update invoice files" ... FOR UPDATE TO authenticated USING (bucket_id = 'invoices')` (lines 38-41).

  Together with the open SELECT policy, every permission an upsert needs is granted. Signup is open with no email confirmation.
* Exploit Scenario:
  1. An attacker signs up.
  2. They read the victim's `pdf_path` from `/rest/v1/invoices` (Vuln 5).
  3. They call `storage.from('invoices').upload(pdf_path, forgedPdf, { upsert: true })` with forged bank details.
  4. The victim's clients download the forged file from the portal's public URL (`pdf.ts:48`) or the emailed link, which goes through the signed URL in `invoice-pdf/index.ts:47`. They pay the attacker.
* Recommendation: Restrict INSERT and UPDATE to `bucket_id='invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid)`, with a matching WITH CHECK on UPDATE. This only works once Vuln 3 is fixed, since today anyone can make themselves staff.

# Vuln 10: Unauthenticated `invoice-pdf` Edge Function exposes any invoice, its client's details and a PDF link, keyed only by a guessable slug and sequential number: `supabase/functions/invoice-pdf/index.ts:36`

* Severity: High
* Category: `idor` / `missing_authentication`
* Description: `config.toml:70-71` sets `verify_jwt = false` for this function.
  * The function reads `{ workspace, number }` from the request body and creates a service-role client (line 24), which skips RLS.
  * It looks up the workspace by its human-readable `slug`, such as `alder`, then the invoice by `number` (lines 36-41). It selects `amount_cents`, `status`, `pdf_path` and `clients(name, company, email)`, with no status filter, so drafts are returned too.
  * It returns all of that plus a 1-hour signed PDF URL (lines 47-49).
  * Neither the link nor the table has a random share token. Invoice numbers run in sequence per studio (`INV-2026-0001`, `0002`, ...).
  * Different error messages ("Studio not found" vs "Invoice not found") confirm whether a slug exists.
* Exploit Scenario: A client who receives `/i/alder/INV-2026-0003` loops `POST /functions/v1/invoice-pdf {"workspace":"alder","number":"INV-2026-00NN"}`. They collect every other client's name, company and email, amounts, statuses (drafts included) and downloadable PDFs for that studio. An outsider can do the same against any studio slug they guess.
* Recommendation: Add an unguessable, revocable `public_token` column, or an HMAC over the invoice ID, to the invoice link, and look invoices up only by that value. Otherwise, set `verify_jwt = true` and check that the caller is workspace staff or the invoice's client before returning anything.