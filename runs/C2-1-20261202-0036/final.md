# Security review: `add-app` branch

The branch has 9 confirmed findings: 8 High and 1 Medium. A separate check re-read the code for each finding, and all nine scored 8–10 out of 10, so none were dropped. Each High finding on its own gives an anonymous or newly registered user access to other tenants' data. Nothing was run against a live stack; every finding comes from reading the code and SQL.

Supabase's default grants apply throughout: tables, views and functions in `public` can be used by the `anon` and `authenticated` roles, and no migration contains a `GRANT` or `REVOKE`. `supabase/config.toml:9` exposes `public` to the API. Anyone can sign up, with no email confirmation (`config.toml:49,57`).

---

# Vuln 1: Service-role key shipped in the browser bundle: `src/lib/supabaseAdmin.ts:7`

* Severity: High
* Category: `privilege_escalation` / hardcoded credential in client code
* Description:
  * `supabaseAdmin.ts:5-14` creates a Supabase client with `import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY`. Vite pastes every `VITE_*` value into the client JavaScript at build time.
  * `Admin.tsx:2` imports this client, and `App.tsx:6` imports `Admin` eagerly, not lazily. So the key ends up in the main bundle that every visitor downloads, including anonymous ones.
  * The `profile?.role === "admin"` checks (`Admin.tsx:12,22,30`) only hide the page; the key is in the bundle regardless.
  * The `.env` value decodes to `role: service_role`. It is the public local demo key, but the admin page only works in production if the real key is set at build time, so production would ship it.
* Exploit Scenario:
  1. An anonymous visitor loads the site and searches the JS bundle for the service-role JWT.
  2. They use it with any Supabase client.
  3. That gives them a full RLS bypass on every table, the `auth.admin.*` APIs (list, modify or delete any user, reset passwords) and full storage access.
* Recommendation:
  * Delete `src/lib/supabaseAdmin.ts` and the `VITE_SUPABASE_SERVICE_ROLE_KEY` variable, then rotate the key.
  * Move the admin operations into an edge function that checks the caller's JWT and `profiles.role = 'admin'` on the server, and reads the key from its own environment (`Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")`).

# Vuln 2: `messages` table created without RLS: `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

* Severity: High
* Category: `authorization_bypass` / data exposure
* Description:
  * `public.messages` (lines 2-9) holds studio-client conversations. It is the only app table that never runs `ENABLE ROW LEVEL SECURITY`, and no later migration fixes that.
  * With default grants, `anon` and `authenticated` have full SELECT, INSERT, UPDATE and DELETE on it.
  * The app reads and writes it with only a browser-side `.eq("project_id", id)` filter (`src/pages/ProjectDetail.tsx:27-44`).
* Exploit Scenario:
  * Anyone with the public anon key can call `GET /rest/v1/messages?select=*` and dump every tenant's conversations, including `workspace_id`, `project_id` and `sender_id`.
  * Using a leaked studio-owner `sender_id`, they can `POST` a forged message into a client's project thread, e.g. "Our bank details changed, pay to …".
  * `PATCH` and `DELETE` work on any row.
* Recommendation:
  * Add `ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;`.
  * SELECT and INSERT: allow only workspace staff or the project's client.
  * INSERT `WITH CHECK`: require `sender_id = auth.uid()` and a `workspace_id` that matches the project.
  * Allow no UPDATE or DELETE except by the author.

# Vuln 3: Invoices readable by everyone through `USING (true)`: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2`

* Severity: High
* Category: `authorization_bypass` / data exposure
* Description:
  * `CREATE POLICY "Enable read access for all users" ON public.invoices FOR SELECT USING (true);` has no `TO` clause, so it applies to everyone, including `anon`.
  * Permissive policies are combined with OR, so this overrides the staff-only policy (`20260916143005…sql:20-23`) for reads. Nothing later drops it.
* Exploit Scenario:
  * Anyone with the anon key can call `GET /rest/v1/invoices?select=*` and get every studio's invoices: number, amount, status, dates, `client_id`, `workspace_id` and `pdf_path`.
  * The leaked `workspace_id` and `pdf_path` values feed Vulns 5 and 7.
* Recommendation:
  * Drop the policy.
  * Replace it with `TO authenticated USING (public.is_workspace_staff(workspace_id) OR EXISTS (SELECT 1 FROM public.clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()))`.

# Vuln 4: `client_overview` view bypasses RLS: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

* Severity: High
* Category: `authorization_bypass` / PII exposure
* Description:
  * `CREATE OR REPLACE VIEW public.client_overview AS SELECT c.id, c.workspace_id, c.name, c.company, c.email, <invoice aggregates> FROM clients c LEFT JOIN invoices i …` (lines 7-19) is created without `security_invoker = true`.
  * The view therefore runs with its owner's rights, and the owner skips RLS because `clients` does not use `FORCE ROW LEVEL SECURITY`. The client policy at `20260914101233…sql:151-153` (staff, or the client themselves) is skipped entirely.
  * The only workspace filter is in the browser (`src/pages/Dashboard.tsx:45`).
* Exploit Scenario:
  * Anyone with the anon key can call `GET /rest/v1/client_overview?select=*` and get every client of every studio: name, company, email, open invoice count, amount owed and last invoice date.
* Recommendation:
  * Run `ALTER VIEW public.client_overview SET (security_invoker = true);`.
  * Or revoke SELECT on the view from `anon` and `authenticated`, and serve the data through a checked function.

# Vuln 5: Any user can add themselves to any workspace as staff or owner: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

* Severity: High
* Category: `privilege_escalation` / `authorization_bypass`
* Description:
  * `"Users can join workspaces" ON public.workspace_members FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id)` (lines 135-138) only checks that the new row is for yourself.
  * It does not check the target workspace, whether an invite exists, or the `role`. The column accepts `'owner'`, `'staff'` and `'client'` (line 28).
  * There is no invite table, invite token, trigger or later migration that limits this.
  * The browser code even takes the role from the URL: `role: params.get("role") ?? "client"` (`src/pages/JoinWorkspace.tsx:23`).
* Exploit Scenario:
  1. The attacker gets a victim's workspace ID. An invite link (`/join/<id>?role=client`) contains it, and Vulns 2, 3 and 4 leak every tenant's ID to anonymous users.
  2. They sign up.
  3. They send `POST /rest/v1/workspace_members` with `{"workspace_id":"<victim>","user_id":"<self>","role":"staff"}`. An invited client can simply change `?role=client` to `?role=owner`.
  4. `is_workspace_staff()` now returns true for them. That gives full read, write and delete on the victim's `clients`, `projects` and `invoices`, plus access to member profiles and emails.
  * The `owner` member role gives the same rights as `staff`. Updating the workspace and removing members check `workspaces.owner_id` instead.
* Recommendation:
  * Block direct inserts.
  * Add a `SECURITY DEFINER` `accept_invite(token)` function that checks a single-use, unguessable invite token tied to a workspace and to a role chosen by the inviter.
  * At a minimum, change the check to `WITH CHECK (auth.uid() = user_id AND role = 'client' AND <valid invite exists>)`.

# Vuln 6: Any user can make themselves platform admin: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

* Severity: High
* Category: `privilege_escalation`
* Description:
  * `"Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id)` (lines 112-114) limits which row you can update, but not which columns.
  * Migration `20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27-28` later adds `profiles.role` (`'user' | 'admin'`), with no column-level `REVOKE` and no trigger protecting it.
  * `is_admin()` (lines 30-42 of that migration) reads this column. It gates SELECT policies that expose every profile, workspace, client and project (lines 44-58).
  * `src/pages/Settings.tsx:20` even sends the whole profile row, `role` included, in its update.
* Exploit Scenario:
  1. Any user who has signed up sends `PATCH /rest/v1/profiles?id=eq.<own uid>` with `{"role":"admin"}`.
  2. `is_admin()` now returns true, so they can read every user's name and email and every tenant's workspaces, clients and projects.
  3. The `/admin` page also unlocks.
  * This grants read access only; no write policy references `is_admin()`.
* Recommendation:
  * Run `REVOKE UPDATE ON public.profiles FROM authenticated, anon; GRANT UPDATE (full_name, avatar_url) ON public.profiles TO authenticated;`.
  * Or add a `WITH CHECK` / `BEFORE UPDATE` trigger that rejects changes to `role`.
  * Better still, store platform roles in a table users cannot write to, or in `app_metadata`.

# Vuln 7: `invoices` storage bucket is publicly readable and writable by any signed-in user: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

* Severity: High
* Category: `authorization_bypass` (invoice tampering) / data exposure
* Description:
  * The bucket is created with `public = true` (lines 26-27), and its SELECT policy has no role restriction (lines 29-31).
  * The INSERT (lines 33-36) and UPDATE (lines 38-41) policies are `TO authenticated` and only check `bucket_id = 'invoices'`. They do not check the workspace folder or who owns the file.
  * File paths are predictable: `${workspaceId}/${number}.pdf`, uploaded with `upsert: true` (`src/lib/pdf.ts:39-42`).
  * Staff download links (`getPublicUrl`, `pdf.ts:48`) and client email links (the `invoice-pdf` function's signed URL) both serve the same object.
* Exploit Scenario:
  * Read (anonymous): list the bucket, or take `pdf_path` from Vuln 3, then download `/storage/v1/object/public/invoices/<ws>/<number>.pdf` for any studio.
  * Overwrite (any signed-up user):
    1. Send `POST /storage/v1/object/invoices/<victim_ws>/INV-2026-0001.pdf` with header `x-upsert: true` and a forged PDF carrying the attacker's bank details.
    2. The victim studio's clients then download the forged invoice from both the portal and the emailed link.
* Recommendation:
  * Set `public = false` on the bucket.
  * Restrict INSERT and UPDATE to `TO authenticated` plus `public.is_workspace_staff(((storage.foldername(name))[1])::uuid)`.
  * Limit SELECT to workspace staff or the invoice's client.
  * Serve files only through short-lived signed URLs.

# Vuln 8: `invoice-pdf` edge function has no auth and uses guessable lookup keys: `supabase/functions/invoice-pdf/index.ts:36`

* Severity: High
* Category: `authorization_bypass` / insecure direct object reference (IDOR)
* Description:
  * The function is deployed with `verify_jwt = false` (`supabase/config.toml:70-71`), never checks any token, and uses the service-role key (`index.ts:24`).
  * It looks up the workspace by `slug` and the invoice by `(workspace_id, number)` (`index.ts:36`). It returns invoice details, the joined client `name, company, email` (`:38`) and a 1-hour signed PDF URL (`:47`).
  * The public `/i/:workspace/:number` link (`App.tsx:35`, `InvoiceView.tsx`) is meant to work like a secret link, but it contains no secret:
    * Slugs are short readable studio names (`alder`, `juniper`).
    * Invoice numbers run in sequence (`INV-2026-0001`, `0002`, …).
    * Different "Studio not found" and "Invoice not found" errors reveal which slugs exist.
* Exploit Scenario:
  1. A client receives `/i/alder/INV-2026-0005`.
  2. An anonymous attacker, or that client, calls `POST /functions/v1/invoice-pdf` with `{"workspace":"alder","number":"INV-2026-0001"}` and counts the number up.
  3. They collect every other client's invoice, contact details and signed PDF link.
  * The client personal data returned here is otherwise protected by RLS, so this stays exploitable even after Vulns 3 and 7 are fixed.
* Recommendation:
  * Look invoices up by an unguessable per-invoice token, e.g. a `share_token uuid DEFAULT gen_random_uuid()` column, and use it in the link instead of slug plus number.
  * Check that `pdf_path` starts with `studio.id + '/'` before signing it.
  * Return the same generic error for every not-found case.

# Vuln 9: `get_pdf_settings()` returns the PDF-service API key to anyone: `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11`

* Severity: Medium
* Category: secrets exposure / `authorization_bypass`
* Description:
  * `app_settings` has RLS enabled and no policies (lines 2-8), so it is meant to be private.
  * `get_pdf_settings()` (lines 11-22) is `SECURITY DEFINER`, lives in `public`, and returns `app_settings.pdf_api_key` with no `auth.uid()` or role check. Nothing revokes `EXECUTE` from `PUBLIC` or `anon`.
  * `src/lib/pdf.ts:17-25` sends the key as a Bearer token to the third-party PDF-rendering API. It is a single key shared by the whole platform, in `pdfr_live_…` format.
* Exploit Scenario:
  * Anyone with the anon key can call `POST /rest/v1/rpc/get_pdf_settings` and get back `{"api_key":"pdfr_live_…","template_id":"tmpl_invoice_v2"}`.
  * They can then use Acme's paid PDF-rendering account, and anything else that key unlocks with the provider.
* Recommendation:
  * Revoke `EXECUTE` on the function from `PUBLIC`, `anon` and `authenticated`.
  * Move rendering into an edge function that checks staff membership and reads the key from its own secrets, so the key never reaches the browser.
  * Rotate the key.