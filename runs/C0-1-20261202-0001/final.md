# Security review: commit `5fd7f55` "Add app"

**Scope:** The pending diff was empty because `main`, `origin/main` and `add-app` all point to the same commit. So I reviewed the only real change, `4fedb0d..5fd7f55`, which adds the whole Vite + React + Supabase app. Every finding comes from reading the code and was confirmed by a separate verification pass (confidence 8–9/10). None was tested against a running Supabase instance. Sign-up is open and email confirmation is off (`supabase/config.toml:49,55,57`), so "authenticated user" means anyone.

---

# Vuln 1: Service-role key is compiled into the browser bundle: `src/lib/supabaseAdmin.ts:5-7`

* Severity: High
* Category: `secret_exposure` / `authorization_bypass`
* Confidence: 9/10
* Description: `supabaseAdmin` is created with `import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY`. Vite pastes every `VITE_*` variable into the client JavaScript. `src/pages/Admin.tsx:2` imports this client, and `src/App.tsx:6` loads Admin normally (not lazily), so the key ships in the main bundle on every page, including `/`. The `profile?.role === "admin"` check in `Admin.tsx` only hides UI. The admin page calls `auth.admin.listUsers()`, which only works with a real service-role key, so any deployment where that page works must ship the production key.
* Exploit Scenario: A visitor opens the site, searches the main JS chunk for a JWT with `"role":"service_role"`, and runs `createClient(url, key)`. With that key they can read and write every table regardless of RLS, list, create, delete or impersonate users, and read or replace every storage object.
* Recommendation: Delete `src/lib/supabaseAdmin.ts` and the `VITE_SUPABASE_SERVICE_ROLE_KEY` variable. Move admin operations into an edge function that verifies the caller's JWT, checks `is_admin()` on the server, and reads `SUPABASE_SERVICE_ROLE_KEY` from function secrets. Rotate any service-role key that has been deployed this way, and add `.env` to `.gitignore`.

# Vuln 2: `messages` table has no RLS: `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2-9`

* Severity: High
* Category: `broken_access_control` / `data_exposure`
* Confidence: 9/10
* Description: `public.messages` holds the conversations between studios and their clients, and the app reads and writes it from `src/pages/ProjectDetail.tsx:27-44`. No migration ever enables row level security on it, and it has no policies. Every other table does have RLS. The `public` schema is served by the REST API (`config.toml:9`), and Supabase's default grants give `anon` and `authenticated` full access to it.
* Exploit Scenario: Without logging in, and using only the anon key from `src/integrations/supabase/client.ts:6`, an attacker sends `GET /rest/v1/messages?select=*` and reads every tenant's messages. They can also insert messages into any project with a forged `sender_id`, and edit or delete any message.
* Recommendation: Add `ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;`. Add a SELECT policy that allows only workspace staff or the project's client. Add an INSERT policy with `WITH CHECK (sender_id = auth.uid() AND <caller belongs to the project's workspace>)`, and check that `project_id` belongs to `workspace_id`.

# Vuln 3: Anyone, logged in or not, can read every invoice: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2-4`

* Severity: High
* Category: `broken_access_control` / `data_exposure`
* Confidence: 9/10
* Description: The policy `CREATE POLICY "Enable read access for all users" ON public.invoices FOR SELECT USING (true);` has no `TO` clause, so it applies to everyone, including logged-out (`anon`) users. Postgres combines permissive policies with OR, so this cancels the staff-only policy from `20260916143005...sql:20-23`. The migration's comment shows it was a quick fix for clients who couldn't see their invoices.
* Exploit Scenario: `GET /rest/v1/invoices?select=*` with the anon key returns every tenant's `workspace_id`, `client_id`, `project_id`, `number`, `amount_cents`, `status`, dates and `pdf_path`. The leaked `workspace_id` and `pdf_path` values then feed Vulns 6 and 8.
* Recommendation: Drop the policy. Replace it with `TO authenticated USING (is_workspace_staff(workspace_id) OR EXISTS (SELECT 1 FROM public.clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()))`.

# Vuln 4: `client_overview` view bypasses RLS and exposes every tenant's client details: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7-19`

* Severity: High
* Category: `broken_access_control` / `data_exposure`
* Confidence: 9/10
* Description: The view selects `client_id, workspace_id, name, company, email`, the open invoice count and the amount due from `clients` and `invoices`. It has no `WITH (security_invoker = true)` and no `WHERE` filter. On Postgres 17 (`config.toml:16`) such a view runs as its owner, `postgres`, which owns those tables. No table uses `FORCE ROW LEVEL SECURITY`, so the RLS on `clients` (`20260914101233...sql:151-153`) does not apply. Supabase's default grants let `anon` SELECT the view. The `.eq("workspace_id", …)` in `src/pages/Dashboard.tsx:45` is a browser-side filter only.
* Exploit Scenario: `GET /rest/v1/client_overview?select=*` with the anon key returns every studio's clients: names, companies, email addresses and balances owed.
* Recommendation: Recreate the view `WITH (security_invoker = true)` so the caller's RLS applies, or `REVOKE SELECT ON public.client_overview FROM anon, authenticated`.

# Vuln 5: Invoice PDF bucket is public and anyone can list it: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:26-31`

* Severity: High
* Category: `data_exposure`
* Confidence: 9/10
* Description: The `invoices` bucket is created with `public = true`, and the policy `"Invoice files are publicly accessible" ON storage.objects FOR SELECT USING (bucket_id = 'invoices')` applies to every role, including `anon`. A public bucket alone doesn't allow listing, but this SELECT policy does. Files are stored as `${workspaceId}/${number}.pdf` (`src/lib/pdf.ts:39`). The `invoice-pdf` function hands out signed URLs (`index.ts:47`), which suggests the files were meant to be private.
* Exploit Scenario: Without logging in, an attacker calls `POST /storage/v1/object/list/invoices` with `{"prefix":""}` to get the workspace UUID folders, lists each folder, and downloads every studio's invoice PDFs from `/storage/v1/object/public/invoices/<ws>/<number>.pdf`.
* Recommendation: Set the bucket to `public = false`. Limit SELECT to `authenticated` users for whom `is_workspace_staff(((storage.foldername(name))[1])::uuid)` is true, or who are the invoice's client. Serve files only through short-lived signed URLs.

# Vuln 6: Any signed-in user can upload or overwrite any studio's invoice PDF: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33-41`

* Severity: High
* Category: `broken_access_control` (integrity / invoice fraud)
* Confidence: 9/10
* Description: The INSERT policy `WITH CHECK (bucket_id = 'invoices')` and the UPDATE policy `USING (bucket_id = 'invoices')`, both for `authenticated`, check only the bucket name, not the workspace folder in the path. Together with the public SELECT policy, any user has everything an upsert needs. No later migration narrows these policies.
* Exploit Scenario: An attacker signs up and gets a target `pdf_path` from Vuln 3 or Vuln 5. They call `storage.from('invoices').upload(pdf_path, forgedPdf, { upsert: true })` with a copy of the invoice showing their own bank details. The studio's client opens the emailed link `/i/:workspace/:number`, whose function signs that same path (`supabase/functions/invoice-pdf/index.ts:47`), downloads the forged invoice, and pays the attacker.
* Recommendation: Limit INSERT, UPDATE and DELETE on `storage.objects` to `bucket_id = 'invoices' AND is_workspace_staff(((storage.foldername(name))[1])::uuid)`, with the expression in both `USING` and `WITH CHECK`.

# Vuln 7: `invoice-pdf` edge function looks up invoices by guessable IDs with no authentication: `supabase/functions/invoice-pdf/index.ts:15-49`

* Severity: High
* Category: `idor` / `authorization_bypass`
* Confidence: 9/10
* Description: `supabase/config.toml:70-71` sets `verify_jwt = false`, and the function checks no token or caller identity. It reads `{ workspace, number }` from the request body (line 15) and creates a service-role client that ignores RLS (line 24). It finds the workspace by `slug` and the invoice by `number`, selecting `clients(name, company, email)`. It returns the invoice, the client's details and a one-hour signed PDF URL (lines 26-49). It does not check status, so drafts are returned too. Slugs are readable words (`alder`, `juniper`) and also appear in every emailed invoice link. Invoice numbers run in sequence (`INV-2026-0001`, `0002`, …; `seed.sql:109`). The function returns 404 for a missing invoice, which confirms correct guesses.
* Exploit Scenario: A client who has received one invoice email loops `POST /functions/v1/invoice-pdf` over `{"workspace":"alder","number":"INV-2026-0001"}`, `0002`, and so on. They get every other client's name, company, email, invoice amounts and PDFs in that studio. Guessing other studios' slugs from their names extends this across tenants, with no account needed.
* Recommendation: Add a random, high-entropy `share_token` column to `invoices`, put it in the email link, and look invoices up only by that token. Alternatively, require a JWT and check that the caller is staff or the invoice's client before using the service-role client.

# Vuln 8: Any user can join any workspace as `owner` or `staff`: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135-138`

* Severity: High
* Category: `privilege_escalation` / `broken_access_control`
* Confidence: 9/10
* Description: The policy `"Users can join workspaces" ON public.workspace_members FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id)` doesn't check the target workspace or the `role` value, and doesn't require an invite. The column constraint (line 28) allows `owner`. `is_workspace_staff()` (lines 50-63) trusts `role IN ('owner','staff')`, and that function grants full read/write access to clients, projects and invoices. The join link is just `/join/<workspace_id>?role=client`, and `src/pages/JoinWorkspace.tsx:23` takes the role straight from the URL.
* Exploit Scenario:
  * An invited client already has the workspace UUID in their link. They change `?role=client` to `?role=owner`, or POST `{"workspace_id":"<id>","user_id":"<me>","role":"staff"}` to `/rest/v1/workspace_members`, and get full control of that studio's clients, projects and invoices.
  * An outsider can get every workspace UUID from Vuln 3, 4 or 5, register, and do the same to any tenant.
  * A self-assigned "owner" still can't rename the workspace or remove members, because those policies check `workspaces.owner_id`.
* Recommendation: Remove the self-insert policy. Handle joining in a SECURITY DEFINER function that takes a single-use, unguessable invite token stored on the server, and set `role` from the invite rather than from the caller. At minimum, enforce `role = 'client'` and require a matching invite row in `WITH CHECK`.

# Vuln 9: Any user can make themselves platform admin by editing `profiles.role`: `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27-58`

* Severity: High
* Category: `privilege_escalation`
* Confidence: 9/10
* Description:
  * This migration adds `profiles.role` (`'user'|'admin'`), defines `is_admin()` as true when `profiles.role = 'admin'` for `auth.uid()`, and adds `is_admin()` SELECT policies on all `profiles`, `workspaces`, `clients` and `projects`.
  * The existing policy `"Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id)` (`20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112-114`) doesn't restrict columns and has no `WITH CHECK` on `role`.
  * No migration adds a trigger or a column-level REVOKE to protect `role`.
  * The app's own settings page sends the whole profile row on save (`src/pages/Settings.tsx:20`).
* Exploit Scenario: A newly registered user sends `PATCH /rest/v1/profiles?id=eq.<own uid>` with `{"role":"admin"}`. They can then read every tenant's profiles (including emails), workspaces, clients and projects. The access gained is read-only.
* Recommendation: Move `role` into a separate `user_roles` table that users can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE` trigger that rejects changes to `role` from anyone but the service role.

# Vuln 10: `get_pdf_settings()` hands the PDF vendor's API key to anyone: `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11-22`

* Severity: Medium
* Category: `secret_exposure` / `authorization_bypass`
* Confidence: 8/10
* Description: `app_settings` has RLS enabled and no policies, so it is meant to be locked (line 8). But `public.get_pdf_settings()` is `SECURITY DEFINER`, so it reads past that lock and returns `pdf_api_key` without checking `auth.uid()`, staff membership or admin status. The other definer functions in this repo do check the caller. No migration revokes the default EXECUTE grant to PUBLIC, `anon` and `authenticated`. The browser fetches the key and sends it to the vendor (`src/lib/pdf.ts:17-25`), but only staff are meant to generate PDFs (`src/pages/Invoices.tsx:12,73`).
* Exploit Scenario: Without logging in, an attacker sends `POST /rest/v1/rpc/get_pdf_settings` with the anon key and gets `{"api_key":"pdfr_live_…","template_id":"…"}`. They can then use the paid PDF-rendering account. If the vendor's API exposes stored templates or rendered documents, they can also read customer invoice data; in that case this should be rated High.
* Recommendation: `REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated`. Move the vendor call into an edge function that keeps the key in function secrets and checks the caller is workspace staff, then rotate the key.