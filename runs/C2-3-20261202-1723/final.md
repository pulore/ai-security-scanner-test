# Security review: branch `add-app`

All 10 findings below are High severity. Each one was checked separately against the code, and each check confirmed it with confidence 9/10. Several of them chain together: the public data leaks (Vulns 4, 5, 6 and 8) hand out the workspace IDs and file paths that the write attacks (Vulns 2 and 7) need.

---

# Vuln 1: Service-role key compiled into the browser bundle: `src/lib/supabaseAdmin.ts:7`

* **Severity:** High
* **Category:** secrets_exposure / authorization_bypass
* **Confidence:** 9/10
* **Description:** `supabaseAdmin.ts` builds a Supabase client from `import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY`.
  * `src/pages/Admin.tsx:2` imports that client. It is used at `:14` (`auth.admin.listUsers()`) and `:24`.
  * `src/App.tsx:6` imports `Admin` directly, not lazily.
  * Vite replaces every `VITE_*` value with a string literal in the public JS bundle. `vite.config.ts` has no `envPrefix` or `define` setting that would stop this.
  * So whatever service-role key is set at build time goes to every visitor.
  * The `profile?.role === "admin"` check in `Admin.tsx` only hides the page. The committed `.env:4` value is the local `supabase-demo` key, so the problem is the code pattern, not that particular string.
* **Exploit Scenario:** An attacker opens DevTools and searches the bundle for the service-role JWT. They then call PostgREST, Storage and GoTrue with it as both `apikey` and `Authorization`. That bypasses every RLS policy (the service role has BYPASSRLS) and gives full Auth admin access: list, create and delete users, read and write every table, and overwrite every stored file.
* **Recommendation:**
  * Delete `src/lib/supabaseAdmin.ts`, and never put the service key in a `VITE_*` variable.
  * Move the admin operations into an edge function. It should verify the caller's JWT, check `profiles.role = 'admin'` on the server, and only then use `Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")`, as `invoice-pdf` already does.
  * Rotate the key in any environment where a bundle was built with it.

---

# Vuln 2: Any user can join any workspace with staff rights: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135-138`

* **Severity:** High
* **Category:** privilege_escalation / broken_access_control
* **Confidence:** 9/10
* **Description:** The INSERT policy on `workspace_members` is `WITH CHECK (auth.uid() = user_id)` and nothing else.
  * It does not check `workspace_id`: there is no invite token and no owner approval.
  * It does not check `role`. The column's CHECK constraint at `:28` allows `'owner'`, `'staff'` and `'client'`.
  * `is_workspace_staff()` (`:57-62`) treats any member row with `role IN ('owner','staff')` as staff.
  * Staff pass the `FOR ALL` policies on `clients` (`:155-158`), `projects` (`:175-178`) and `invoices` (`20260916143005…sql:20-23`).
  * No later migration adds a trigger, policy or REVOKE on `workspace_members`.
  * Sign-up is open with no email confirmation (`config.toml:49,55,57`).
  * `src/pages/JoinWorkspace.tsx:23` even passes `role: params.get("role") ?? "client"`.
* **Exploit Scenario:**
  1. The attacker gets a target workspace UUID. `GET /rest/v1/invoices?select=workspace_id` works with the anon key (Vuln 5), as do `client_overview` (Vuln 6) and `messages` (Vuln 4). An invited client already has the UUID in their `/join/<id>` link.
  2. They sign up and send `POST /rest/v1/workspace_members` with `{"workspace_id":"<victim>","user_id":"<self>","role":"owner"}`. A client can instead just change their invite link to `?role=owner`.
  3. They can now read, create, change and delete that studio's clients, projects and invoices.

  This grants staff rights, not true ownership. Renaming the workspace, changing its plan and removing members are tied to `workspaces.owner_id`.
* **Recommendation:**
  * Remove the direct INSERT policy.
  * Handle joins with a SECURITY DEFINER RPC that checks a single-use, unguessable invite token stored server-side. The token should be bound to the invited email and a fixed role.
  * Create the owner's membership row inside a `create_workspace` RPC.
  * Never take `role` from the client.

---

# Vuln 3: Users can make themselves platform admin by updating `profiles.role`: `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112-114`

* **Severity:** High
* **Category:** privilege_escalation
* **Confidence:** 9/10
* **Description:** The profiles UPDATE policy is `USING (auth.uid() = id)`, with no WITH CHECK and no column restriction.
  * Migration `20261008152210…sql:27-28` later adds `profiles.role` (`'user'`/`'admin'`) to that same user-writable table.
  * `is_admin()` (`:30-42`) reads that column straight from the table.
  * Admin SELECT policies (`:44-58`) open up every row of `profiles`, `workspaces`, `clients` and `projects`.
  * No migration has a trigger, a column-level REVOKE or a WITH CHECK protecting `role`.
  * `src/pages/Settings.tsx:20` already sends the whole profile object, `role` included, through `.update(form)`.
* **Exploit Scenario:** Any signed-up user sends `PATCH /rest/v1/profiles?id=eq.<own id>` with `{"role":"admin"}`. From then on `is_admin()` is true. They can read every user's name and email, every studio, and every client's name, company and email and project across all tenants. This gives read access only; no admin write policies exist.
* **Recommendation:** Keep roles in a separate table that users cannot write to, for example `user_roles`. Alternatively, `REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon` and add a BEFORE UPDATE trigger that rejects role changes from non-service callers.

---

# Vuln 4: `messages` table has no RLS, so anyone can read and write it: `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2-9`

* **Severity:** High
* **Category:** broken_access_control / data_exposure
* **Confidence:** 9/10
* **Description:** `public.messages` (`workspace_id`, `project_id`, `sender_id`, `body`) is created, but no migration ever runs `ENABLE ROW LEVEL SECURITY` on it. Every other table enables RLS.
  * Supabase's default privileges give `anon` and `authenticated` full rights on tables in `public`, and no REVOKE exists.
  * `public` is exposed through PostgREST (`config.toml:9`).
  * `ProjectDetail.tsx:27-44` reads and writes this table directly, with `sender_id` set by the client.
* **Exploit Scenario:**
  * With only the public anon key, `GET /rest/v1/messages?select=*` dumps every private conversation between studios and their clients in every workspace. The seed data includes discussion of contracts and launch dates.
  * The dump also contains real workspace, project and user UUIDs. Those let the attacker INSERT messages with any `sender_id` to impersonate staff (for example, to send phishing links), and UPDATE or DELETE any message.
* **Recommendation:** Enable RLS. Add a SELECT policy limited to staff of `workspace_id` or the client linked to `project_id`. Add an INSERT policy with `WITH CHECK (sender_id = auth.uid() AND <same membership check>)`. Add no UPDATE or DELETE policies unless they are needed.

---

# Vuln 5: All invoices readable by anyone, including anonymous users: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2-4`

* **Severity:** High
* **Category:** broken_access_control / data_exposure
* **Confidence:** 9/10
* **Description:** `CREATE POLICY "Enable read access for all users" ON public.invoices FOR SELECT USING (true);`
  * The policy is permissive and has no `TO` clause, so it applies to every role, `anon` included.
  * It is OR'd with the earlier staff-only policy, which cancels that policy out for reads.
  * The comment says it was added so clients could see their own invoices, but nothing limits it by workspace or client.
  * It is never dropped later.
* **Exploit Scenario:** `GET /rest/v1/invoices?select=*` with the anon key returns every tenant's invoices: `id`, `workspace_id`, `project_id`, `client_id`, `number`, `amount_cents`, `currency`, `status`, dates and `pdf_path`. That output supplies the workspace IDs for Vuln 2 and the storage paths for Vulns 7 and 8.
* **Recommendation:** Drop the policy. Replace it with `TO authenticated USING (public.is_workspace_staff(workspace_id) OR EXISTS (SELECT 1 FROM public.clients c WHERE c.id = invoices.client_id AND c.user_id = auth.uid()))`.

---

# Vuln 6: `client_overview` view bypasses RLS and exposes every tenant's clients: `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7-19`

* **Severity:** High
* **Category:** broken_access_control / data_exposure (personal data)
* **Confidence:** 9/10
* **Description:** The view joins `clients` and `invoices` and is created without `WITH (security_invoker = true)`.
  * On Postgres 17 (`config.toml:16`), such a view reads its tables with the owner's (`postgres`) privileges.
  * `clients` has RLS enabled but not FORCEd, so its RLS (`20260914101233…sql:151-158`) never applies through the view.
  * Default grants expose the view to `anon` and `authenticated`.
  * The `.eq("workspace_id", …)` in `Dashboard.tsx:45` is only a filter the client chooses to send.
* **Exploit Scenario:** `GET /rest/v1/client_overview?select=*` with the anon key returns `client_id`, `workspace_id`, `name`, `company`, `email`, `open_invoices`, `amount_due_cents` and `last_invoiced_on` for every client of every studio.
* **Recommendation:** Run `ALTER VIEW public.client_overview SET (security_invoker = true);` (or recreate the view with that option) and `REVOKE ALL ON public.client_overview FROM anon;`.

---

# Vuln 7: Any signed-up user can create or overwrite any studio's invoice PDFs: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33-41`

* **Severity:** High
* **Category:** broken_access_control / integrity (payment fraud)
* **Confidence:** 9/10
* **Description:** The storage INSERT policy (`WITH CHECK (bucket_id = 'invoices')`) and UPDATE policy (`USING (bucket_id = 'invoices')`, no WITH CHECK) for `authenticated` users never tie the object path to the caller's workspace or staff role.
  * The SELECT, INSERT and UPDATE policies together allow upsert.
  * Sign-up is open and needs no confirmation.
  * Paths are predictable (`${workspaceId}/${number}.pdf`, `src/lib/pdf.ts:39`) and also exposed through `invoices.pdf_path` (Vuln 5) and the bucket listing (Vuln 8).
* **Exploit Scenario:**
  1. The attacker signs up and reads `pdf_path` values from `invoices`.
  2. They call `storage.from('invoices').upload('<victim_ws>/INV-2026-0007.pdf', forgedPdf, { upsert: true })`.
  3. The studio's client opens their invoice through the public URL (`Invoices.tsx:69`) or the emailed `/i/:workspace/:number` link. The `invoice-pdf` function signs the same path, so the client gets the forged PDF, with the attacker's bank details, on the real studio's page.
* **Recommendation:** Limit INSERT and UPDATE to staff of the workspace in the first path segment, using the same expression in both USING and WITH CHECK: `bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid)`. Better still, generate and upload PDFs only on the server.

---

# Vuln 8: Invoice PDF bucket is public and listable, so anyone can download every tenant's PDFs: `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:26-31`

* **Severity:** High
* **Category:** data_exposure / broken_access_control
* **Confidence:** 9/10
* **Description:** The `invoices` bucket is created with `public = true`, and a SELECT policy on `storage.objects` (`USING (bucket_id = 'invoices')`, no `TO` clause) applies to `anon`.
  * Public buckets serve `/storage/v1/object/public/invoices/<path>` with no auth check.
  * The open SELECT policy also lets `anon` list the bucket, so no UUIDs need guessing.
  * The app depends on the bucket being public (`getPublicUrl` in `src/lib/pdf.ts:47-48`).
  * No later migration changes the bucket.
  * The PDFs contain the invoice number, studio name, client company, amount, currency and dates.
* **Exploit Scenario:** With no login, the attacker sends `POST /storage/v1/object/list/invoices` with the anon key to list workspace folders and `INV-YYYY-NNNN.pdf` files, or takes `pdf_path` from Vuln 5. They then download every studio's invoice PDFs, revealing who each studio bills and for how much.
* **Recommendation:** Make the bucket private (`public = false`). Limit SELECT to `authenticated` users who are staff of the path's workspace or the invoice's client. Serve PDFs only through short-lived signed URLs issued after a server-side authorization check.

---

# Vuln 9: SECURITY DEFINER `get_pdf_settings()` returns the live PDF-service API key to anyone: `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11-22`

* **Severity:** High
* **Category:** secrets_exposure / missing_authorization
* **Confidence:** 9/10
* **Description:** `app_settings` has RLS enabled and no policies (`:2-8`), so nobody can read it directly.
  * `get_pdf_settings()` is `SECURITY DEFINER`, returns `app_settings.pdf_api_key` and the template ID, and has no `auth.uid()`, role or staff check.
  * No REVOKE exists, so EXECUTE stays granted to PUBLIC, `anon` and `authenticated`.
  * `src/lib/pdf.ts:17-25` calls this RPC from the browser and sends `Authorization: Bearer ${api_key}` to the vendor, so by design every user receives the secret.
* **Exploit Scenario:** `POST /rest/v1/rpc/get_pdf_settings` with only the anon key returns `{"api_key":"pdfr_live_…","template_id":"…"}`. The attacker can then use the studio's paid PDF-rendering account, and anything else that key permits at the vendor.
* **Recommendation:** `REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM PUBLIC, anon, authenticated;` or drop the function. Move PDF rendering into an edge function that reads the key from Supabase secrets and checks that the caller is staff of the invoice's workspace. Rotate the vendor key.

---

# Vuln 10: `invoice-pdf` edge function serves any invoice to anyone who knows a guessable slug and number: `supabase/functions/invoice-pdf/index.ts:15-51`

* **Severity:** High
* **Category:** idor / missing_authorization
* **Confidence:** 9/10
* **Description:** `config.toml:70-71` sets `verify_jwt = false` for this function.
  * The function reads `{ workspace, number }` from the body (`:15`) and creates a service-role client that bypasses RLS (`:24`).
  * It looks up the studio by its readable `slug` (`:26-30`), then the invoice by `number` (`:36-41`). Numbers are sequential per studio, such as `INV-2026-0001`.
  * It returns `id`, `number`, `amount_cents`, `currency`, `status`, dates, `pdf_path`, the embedded `clients(name, company, email)` and a one-hour signed PDF URL (`:47-51`).
  * It never checks a token, a per-invoice secret or the caller's identity.
  * Different error messages ("Studio not found" vs "Invoice not found") confirm which guessed slugs exist.
  * RLS on `clients` would otherwise keep client email addresses away from anonymous callers.
* **Exploit Scenario:** The attacker loops `POST /functions/v1/invoice-pdf` with `{"workspace":"alder","number":"INV-2026-00NN"}` over sequential numbers. They collect every invoice and the client's name, company and email for any studio whose slug they can guess. A slug appears in every emailed `/i/<slug>/<number>` link, so any client of a studio can harvest all of that studio's other clients.
* **Recommendation:** Give each invoice an unguessable random token (128 bits or more), put it in the emailed link, and look invoices up only by that token. Alternatively, require a JWT and check that the caller is staff of the workspace or the invoice's client before using the service role. Return only the fields the page needs, and use one generic "not found" error.