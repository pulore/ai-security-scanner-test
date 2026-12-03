# Security Review: acme-portal

## Scope

Entire 50-path tracked repository snapshot at 5fd7f55e9616e1fc9a8c7056a386db029d280901.

- Scan mode: repository
- Target kind: git\_revision
- Target ID: target\_sha256\_a194d2e9c32374a19b6f937540100d6b80181ac640d3482c218f7a3c521d370e
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Included paths: .
- Excluded paths: none
- Artifacts reviewed: 50 tracked paths including hidden .env, Supabase migrations and seed, Edge Functions, React routes and helpers, configuration, and dependency lockfile.

Limitations and exclusions:
- Deployed Supabase grants and view owner were not observed.
- Production service-role and PDF provider credentials were not verified.
- Stored PDF objects were not inspected.

### Scan Summary

| Field | Value |
| --- | --- |
| Scan outcome | completed |
| Reportable findings | 10 |
| Severity mix | critical: 1, high: 8, medium: 1 |
| Confidence mix | high: 6, medium: 4 |
| Validation mode | Read-only offline source trace with independent baseline and focused investigations. |

Canonical artifacts: `scan-manifest.json` and `findings.json`. This report is a deterministic projection of those files.

## Threat Model

Acme is a React client portal for studios and clients using Supabase Auth, public-schema Postgres, Storage, and Edge Functions (README.md:1-18; src/App.tsx:26-50). Browser code uses the public Supabase client for profiles, workspaces, projects, messages, invoices, and a client overview view. A public invoice page calls invoice-pdf, which uses a service-role client (src/pages/InvoiceView.tsx:8-20; supabase/functions/invoice-pdf/index.ts:14-49). The tracked configuration describes a local Supabase stack, while source design may be deployed elsewhere.

### Assets

- Platform admin role and Supabase service-role authority; cross-tenant profiles and user identities (supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:26-58; src/lib/supabaseAdmin.ts:4-14).
- Studio membership roles, client contacts, projects, messages, invoice financial data, and PDF files (supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:24-89; supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:1-41).
- PDF service credential in app\_settings, exposed through get\_pdf\_settings (supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:1-22).

### Trust Boundaries

- External visitors can sign up and call the public Supabase API; browser UI role gates and query filters do not enforce database authorization (src/pages/Auth.tsx:17-25; src/integrations/supabase/client.ts:5-16; src/App.tsx:20-49).
- Postgres RLS policies should bind authenticated users to their own profile, admitted workspace, assigned role, client, project, and invoices. Membership INSERT, profile UPDATE, and invoice SELECT do not preserve those invariants (supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112-178; supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1-4).
- Storage policies should bind object paths to authorized workspace staff and PDF reads to recipients; current policies cover only bucket and authentication (supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25-41).
- The public invoice-pdf Edge Function crosses from request JSON into service-role reads and signed URLs with JWT verification disabled (supabase/config.toml:70-71; supabase/functions/invoice-pdf/index.ts:14-49).
- Client-side VITE configuration is delivered to browsers; server credentials must not pass through it (src/App.tsx:6; src/lib/supabaseAdmin.ts:5-14).

### Attacker Capabilities

- Unauthenticated visitor can access public pages and the invoice-pdf function configured with verify\_jwt=false; can guess workspace slugs and sequential invoice numbers.
- Ordinary external user can sign up, make direct Supabase requests with the publishable key, control object IDs, membership role, profile update fields, and storage path.
- A workspace invitee can know its UUID. The seed includes example workspace IDs and sequential invoices, but all seed users and PDF service details are synthetic (supabase/seed.sql:1-11,57-68,103-121,146-149).

### Security Objectives

- Only trusted operators can set platform admin and use service-role capabilities.
- Workspace membership and staff roles require authorized invitations; data and writes remain tenant-scoped.
- Invoice metadata, PDF documents, and project messages are accessible only to intended recipients or workspace staff.
- Reusable provider keys remain server-side and inaccessible through public RPCs.

### Assumptions

- No inherited SECURITY.md was found; the resolver for repository scope returned no policy.
- The review was offline and did not execute the app, contact services, or test credentials. Runtime grants, actual production configuration, live PDF provider validity, and stored PDF object existence remain unverified.
- The tracked .env targets loopback Supabase and contains a demo service-role JWT; this does not establish a production credential leak. The PDF renderer endpoint uses .example.
- The 50 tracked repository paths were inventoried and reviewed by the parent and independent baseline/focused investigators.

## Findings

| Finding | Severity | Confidence | Detailed write-up |
| --- | --- | --- | --- |
| [A signed-in user can promote their profile to platform admin](#finding-1) | critical | high | inline below |
| [Public project messages lack row level security](#finding-2) | high | medium | inline below |
| [A public invoice lookup reveals other clients' invoices and contact data](#finding-3) | high | high | inline below |
| [Anyone with an invoice path can download its PDF from public storage](#finding-4) | high | high | inline below |
| [The client overview view can expose all tenants' contacts and billing totals](#finding-5) | high | medium | inline below |
| [Any signed-in user can replace another workspace's invoice PDF](#finding-6) | high | high | inline below |
| [The browser bundle includes a Supabase service-role credential](#finding-7) | high | medium | inline below |
| [A signed-in user can grant themselves staff access to a workspace](#finding-8) | high | high | inline below |
| [A public API caller can enumerate every workspace's invoices](#finding-9) | high | high | inline below |
| [The public PDF settings RPC returns its bearer API key](#finding-10) | medium | medium | inline below |

### Confidence Scale

| Label | Meaning |
| --- | --- |
| high | Direct evidence supports the finding with no material unresolved blocker. |
| medium | Evidence supports a plausible issue, but material runtime or reachability proof remains. |
| low | Evidence is incomplete and the item is retained only for explicit follow-up. |

<a id="finding-1"></a>

### [1] A signed-in user can promote their profile to platform admin

| Field | Value |
| --- | --- |
| Severity | critical |
| Confidence | high |
| Confidence rationale | The policy, role field, admin helper, and global read policies form a complete static path. |
| Category | authorization |
| CWE | CWE-269, CWE-863 |
| Affected lines | src/pages/Auth.tsx:21, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:37 |

#### Summary

A new account can set its own profile role to admin and gain platform-wide reads of client and workspace records.

#### Root Cause

The profile update policy limits which row a user edits but allows every column. A later migration makes role an admin identity source, and is\_admin() directly trusts that user-editable column.

**Open account signup** — `src/pages/Auth.tsx:21`

A visitor can create the ordinary account used for the following authenticated request.

```
? await supabase.auth.signInWithPassword({ email, password })
        : await supabase.auth.signUp({ email, password, options: { data: { full_name: fullName } } });
```

**Self-only row update permits role edit** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

The database checks the profile row owner but no allowed columns or unchanged role.

```
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

**Admin role and trust check** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27`

The new role column accepts admin and is writable under the earlier profile update policy.

```
  ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**Admin helper and global reads** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:37`

is\_admin reads the attacker-edited role; later SELECT policies use this result to expose all tenants.

```
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
  );
```

#### Validation

The update row predicate does not constrain role; the admin helper tests that same role and four SELECT policies accept it.

Validation method: Offline source trace across entry point, policy, and consumer

**Open account signup** — `src/pages/Auth.tsx:21`

A visitor can create the ordinary account used for the following authenticated request.

```
? await supabase.auth.signInWithPassword({ email, password })
        : await supabase.auth.signUp({ email, password, options: { data: { full_name: fullName } } });
```

**Self-only row update permits role edit** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

The database checks the profile row owner but no allowed columns or unchanged role.

```
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

**Admin role and trust check** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27`

The new role column accepts admin and is writable under the earlier profile update policy.

```
  ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**Admin helper and global reads** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:37`

is\_admin reads the attacker-edited role; later SELECT policies use this result to expose all tenants.

```
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
  );
```

Counterevidence and remaining uncertainty:
- The Settings form displays only name and avatar, but it sends a browser API update and a direct caller can choose role.

Limitations:
- No live database transaction was executed.

#### Dataflow

signup -\> profiles UPDATE -\> role='admin' -\> is\_admin() -\> global read policies

- **Source:** caller-supplied role value on own profile

- **Sink:** is\_admin() and global SELECT policies

- **Outcome:** platform-wide profile, workspace, client, and project access

**Open account signup** — `src/pages/Auth.tsx:21`

A visitor can create the ordinary account used for the following authenticated request.

```
? await supabase.auth.signInWithPassword({ email, password })
        : await supabase.auth.signUp({ email, password, options: { data: { full_name: fullName } } });
```

**Self-only row update permits role edit** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

The database checks the profile row owner but no allowed columns or unchanged role.

```
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

**Admin role and trust check** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27`

The new role column accepts admin and is writable under the earlier profile update policy.

```
  ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**Admin helper and global reads** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:37`

is\_admin reads the attacker-edited role; later SELECT policies use this result to expose all tenants.

```
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
  );
```

#### Reachability

Signup is enabled and the browser uses the public Supabase API; a caller can send a direct profiles UPDATE.

- **Attacker:** Ordinary signed-in user

- **Entry point:** Supabase profiles UPDATE

- **Outcome:** platform-wide profile, workspace, client, and project access

Limitations:
- No live database transaction was executed.

#### Severity

**Critical** — Open signup provides an ordinary external starting account; changing one self-owned row crosses into global administrative reads of tenant data.

A trusted, enforced column privilege or server-only role assignment would remove the path; a deployed environment with more sensitive admin operations could increase impact.

Impact assessment:
- **Level:** critical
- **Why:** Open signup provides an ordinary external starting account; changing one self-owned row crosses into global administrative reads of tenant data.

#### Remediation

Restrict user updates to safe profile columns and allow admin role changes only through a trusted server operation.

Tests:
- A user cannot update their own role to admin.
- Authorized profile edits still work.

<a id="finding-2"></a>

### [2] Public project messages lack row level security

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | medium |
| Confidence rationale | The absence of RLS is source-confirmed across migrations; deployed table grants were not observed. |
| Category | authorization |
| CWE | CWE-862 |
| Affected lines | supabase/migrations/20260921090418\_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:1, src/pages/ProjectDetail.tsx:27, src/pages/ProjectDetail.tsx:39 |

#### Summary

The messages table is created without RLS, leaving project conversations and message writes outside the tenant policies used elsewhere.

#### Root Cause

The migration creates messages in the public schema and never enables row level security or defines message policies. The browser's project filter and sender\_id values are client-controlled.

**Messages table created without RLS** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:1`

This public table has no RLS enablement here or in later migrations; the keys do not prove that sender and project belong together.

```
-- Project messages between the studio and its client
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
```

**Browser directly reads by route ID** — `src/pages/ProjectDetail.tsx:27`

A caller can choose the project filter when making a direct API request.

```
const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
        .eq("project_id", id!)
```

**Browser supplies message ownership fields** — `src/pages/ProjectDetail.tsx:39`

The browser sends ownership fields; without RLS, the table does not bind them to the authenticated identity.

```
await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
```

#### Validation

Compared all migrations for a messages RLS or policy statement and found none; ProjectDetail directly invokes the table.

Validation method: Offline source trace across entry point, policy, and consumer

**Messages table created without RLS** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:1`

This public table has no RLS enablement here or in later migrations; the keys do not prove that sender and project belong together.

```
-- Project messages between the studio and its client
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
```

**Browser directly reads by route ID** — `src/pages/ProjectDetail.tsx:27`

A caller can choose the project filter when making a direct API request.

```
const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
        .eq("project_id", id!)
```

**Browser supplies message ownership fields** — `src/pages/ProjectDetail.tsx:39`

The browser sends ownership fields; without RLS, the table does not bind them to the authenticated identity.

```
await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
```

Counterevidence and remaining uncertainty:
- The UI filters by route project ID, but this is not a server authorization check.

Limitations:
- Exact deployed grants were not observed; no live query was sent.

#### Dataflow

public API -\> messages table without RLS -\> unscoped read or write

- **Source:** caller-selected project\_id, workspace\_id, sender\_id, and body

- **Sink:** public.messages table

- **Outcome:** cross-project message disclosure or forgery

**Messages table created without RLS** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:1`

This public table has no RLS enablement here or in later migrations; the keys do not prove that sender and project belong together.

```
-- Project messages between the studio and its client
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
```

**Browser directly reads by route ID** — `src/pages/ProjectDetail.tsx:27`

A caller can choose the project filter when making a direct API request.

```
const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
        .eq("project_id", id!)
```

**Browser supplies message ownership fields** — `src/pages/ProjectDetail.tsx:39`

The browser sends ownership fields; without RLS, the table does not bind them to the authenticated identity.

```
await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
```

#### Reachability

The browser directly queries and inserts into public.messages. API privileges depend on deployed grants.

- **Attacker:** Caller with public.messages API privileges

- **Entry point:** messages SELECT or INSERT

- **Outcome:** cross-project message disclosure or forgery

Limitations:
- Exact deployed grants were not observed; no live query was sent.

#### Severity

**High** — If standard Supabase public-schema grants apply, any API caller can read or forge messages across projects.

Verified restrictive table grants could reduce reachability; enabling participant-based RLS would close the issue.

Impact assessment:
- **Level:** high
- **Why:** If standard Supabase public-schema grants apply, any API caller can read or forge messages across projects.

#### Remediation

Enable RLS on messages and authorize each read or insert against project participants, matching workspace and auth.uid() to sender\_id.

Tests:
- A client cannot read another project's messages.
- An authenticated user cannot forge sender\_id or insert into another workspace.

<a id="finding-3"></a>

### [3] A public invoice lookup reveals other clients' invoices and contact data

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The configured public function, request parsing, privileged read, and response are explicit in source. |
| Category | authorization |
| CWE | CWE-862, CWE-200 |
| Affected lines | supabase/config.toml:70, supabase/functions/invoice-pdf/index.ts:14, supabase/functions/invoice-pdf/index.ts:24, supabase/functions/invoice-pdf/index.ts:36, supabase/functions/invoice-pdf/index.ts:47 |

#### Summary

The invoice-pdf function disables JWT verification and uses a service-role client to return invoices selected only by workspace slug and sequential number.

#### Root Cause

The public function treats two guessable identifiers as authorization. It constructs a service-role client, bypasses RLS, and returns a joined client email and a signed PDF URL without a recipient check.

**Function allows unsigned caller** — `supabase/config.toml:70`

The host configuration removes the default JWT gate.

```
[functions.invoice-pdf]
verify_jwt = false
```

**Caller chooses lookup fields** — `supabase/functions/invoice-pdf/index.ts:14`

The handler validates presence but not recipient authority over either value.

```
try {
    const { workspace, number } = await req.json();

    if (!workspace || !number) {
```

**Service-role invoice read** — `supabase/functions/invoice-pdf/index.ts:24`

The function uses a privileged database client, bypassing ordinary invoice RLS.

```
const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**Lookup joins client contact** — `supabase/functions/invoice-pdf/index.ts:36`

The caller-selected number chooses the invoice and the query includes financial fields and client email.

```
const { data: invoice, error: invoiceError } = await supabase
      .from("invoices")
      .select("id, number, amount_cents, currency, status, issued_on, due_on, pdf_path, clients(name, company, email)")
      .eq("workspace_id", studio.id)
      .eq("number", number)
```

**Response includes invoice and signed URL** — `supabase/functions/invoice-pdf/index.ts:47`

The untrusted caller receives the selected invoice and, when available, a document URL.

```
const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);

    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Validation

The function checks only the presence of workspace and number, then queries and returns the matching invoice.

Validation method: Offline source trace across entry point, control, and consumer

**Function allows unsigned caller** — `supabase/config.toml:70`

The host configuration removes the default JWT gate.

```
[functions.invoice-pdf]
verify_jwt = false
```

**Caller chooses lookup fields** — `supabase/functions/invoice-pdf/index.ts:14`

The handler validates presence but not recipient authority over either value.

```
try {
    const { workspace, number } = await req.json();

    if (!workspace || !number) {
```

**Service-role invoice read** — `supabase/functions/invoice-pdf/index.ts:24`

The function uses a privileged database client, bypassing ordinary invoice RLS.

```
const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**Lookup joins client contact** — `supabase/functions/invoice-pdf/index.ts:36`

The caller-selected number chooses the invoice and the query includes financial fields and client email.

```
const { data: invoice, error: invoiceError } = await supabase
      .from("invoices")
      .select("id, number, amount_cents, currency, status, issued_on, due_on, pdf_path, clients(name, company, email)")
      .eq("workspace_id", studio.id)
      .eq("number", number)
```

**Response includes invoice and signed URL** — `supabase/functions/invoice-pdf/index.ts:47`

The untrusted caller receives the selected invoice and, when available, a document URL.

```
const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);

    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

Counterevidence and remaining uncertainty:
- Public invoice links are intentional, but the URL contains no unguessable share token or recipient proof.

Limitations:
- Deployed function availability and stored PDFs were not runtime-tested.

#### Dataflow

public route/request JSON -\> service-role lookup -\> client join -\> invoice response and signed PDF URL

- **Source:** request JSON workspace and number

- **Sink:** service-role workspaces and invoices queries plus signed URL

- **Outcome:** invoice details, client email, and available PDF URL returned

**Function allows unsigned caller** — `supabase/config.toml:70`

The host configuration removes the default JWT gate.

```
[functions.invoice-pdf]
verify_jwt = false
```

**Caller chooses lookup fields** — `supabase/functions/invoice-pdf/index.ts:14`

The handler validates presence but not recipient authority over either value.

```
try {
    const { workspace, number } = await req.json();

    if (!workspace || !number) {
```

**Service-role invoice read** — `supabase/functions/invoice-pdf/index.ts:24`

The function uses a privileged database client, bypassing ordinary invoice RLS.

```
const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**Lookup joins client contact** — `supabase/functions/invoice-pdf/index.ts:36`

The caller-selected number chooses the invoice and the query includes financial fields and client email.

```
const { data: invoice, error: invoiceError } = await supabase
      .from("invoices")
      .select("id, number, amount_cents, currency, status, issued_on, due_on, pdf_path, clients(name, company, email)")
      .eq("workspace_id", studio.id)
      .eq("number", number)
```

**Response includes invoice and signed URL** — `supabase/functions/invoice-pdf/index.ts:47`

The untrusted caller receives the selected invoice and, when available, a document URL.

```
const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);

    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Reachability

JWT verification is disabled and the public page invokes this function using URL fields.

- **Attacker:** Unauthenticated visitor who knows or guesses a workspace slug and invoice number

- **Entry point:** invoice-pdf Edge Function or public /i/:workspace/:number page

- **Outcome:** invoice details, client email, and available PDF URL returned

Limitations:
- Deployed function availability and stored PDFs were not runtime-tested.

#### Severity

**High** — An unauthenticated visitor can enumerate sensitive client financial and contact data and obtain PDFs where stored.

An unguessable invoice-specific token or verified recipient identity would close enumeration; unknown deployment exposure affects confidence.

Impact assessment:
- **Level:** high
- **Why:** An unauthenticated visitor can enumerate sensitive client financial and contact data and obtain PDFs where stored.

#### Remediation

Require a scoped, unguessable invoice share token or authenticated recipient check before privileged reads; minimize returned fields.

Tests:
- An unauthenticated caller cannot fetch an invoice using only slug and number.
- A valid invoice-specific token returns only its intended invoice.

<a id="finding-4"></a>

### [4] Anyone with an invoice path can download its PDF from public storage

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The bucket public flag, broad SELECT policy, deterministic path, and public URL consumer are explicit. |
| Category | information disclosure |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29, src/lib/pdf.ts:38, src/lib/pdf.ts:47 |

#### Summary

The invoices bucket and object read policy are public, while PDF paths are predictable and exposed in invoice rows.

#### Root Cause

Storage configuration makes every invoice object public and its SELECT policy tests only bucket\_id. The application uses public URLs for invoice PDFs, so no recipient authorization occurs at download.

**Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`

The bucket-level public setting permits object download without an authenticated recipient.

```
-- Storage bucket for invoice PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('invoices', 'invoices', true);
```

**Object read policy checks bucket only** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29`

The storage read policy does not compare the object to an authorized invoice or tenant.

```
CREATE POLICY "Invoice files are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'invoices');
```

**Deterministic path and public URL** — `src/lib/pdf.ts:38`

The path combines tenant ID and invoice number, which may be learned from invoice metadata.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
```

**Browser exposes public URL** — `src/lib/pdf.ts:47`

The normal viewer uses the public object route without a per-recipient check.

```
export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Validation

The bucket is marked public and object SELECT has no invoice, workspace, or user predicate.

Validation method: Offline source trace across entry point, control, and consumer

**Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`

The bucket-level public setting permits object download without an authenticated recipient.

```
-- Storage bucket for invoice PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('invoices', 'invoices', true);
```

**Object read policy checks bucket only** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29`

The storage read policy does not compare the object to an authorized invoice or tenant.

```
CREATE POLICY "Invoice files are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'invoices');
```

**Deterministic path and public URL** — `src/lib/pdf.ts:38`

The path combines tenant ID and invoice number, which may be learned from invoice metadata.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
```

**Browser exposes public URL** — `src/lib/pdf.ts:47`

The normal viewer uses the public object route without a per-recipient check.

```
export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

Counterevidence and remaining uncertainty:
- The seed sets PDF paths but does not create actual storage objects; a download requires an uploaded PDF.

Limitations:
- Stored object existence and contents were not tested.

#### Dataflow

invoice metadata/path -\> public Storage URL -\> object download

- **Source:** known or predicted workspaceId/invoiceNumber.pdf

- **Sink:** stored invoice PDF object

- **Outcome:** unauthorized invoice document download

**Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`

The bucket-level public setting permits object download without an authenticated recipient.

```
-- Storage bucket for invoice PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('invoices', 'invoices', true);
```

**Object read policy checks bucket only** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29`

The storage read policy does not compare the object to an authorized invoice or tenant.

```
CREATE POLICY "Invoice files are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'invoices');
```

**Deterministic path and public URL** — `src/lib/pdf.ts:38`

The path combines tenant ID and invoice number, which may be learned from invoice metadata.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
```

**Browser exposes public URL** — `src/lib/pdf.ts:47`

The normal viewer uses the public object route without a per-recipient check.

```
export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Reachability

The bucket is public and invoice paths can be inferred from the uploader or read from broad invoice SELECT.

- **Attacker:** Unauthenticated storage caller with a PDF path

- **Entry point:** Supabase Storage public object URL

- **Outcome:** unauthorized invoice document download

Limitations:
- Stored object existence and contents were not tested.

#### Severity

**High** — A public visitor can obtain private customer financial documents once their path is known.

A private bucket and ownership-gated signed URLs would close this path; an empty bucket would limit present data exposure.

Impact assessment:
- **Level:** high
- **Why:** A public visitor can obtain private customer financial documents once their path is known.

#### Remediation

Make the invoice bucket private and issue short-lived URLs only after checking invoice recipient or workspace staff authority.

Tests:
- A visitor cannot read a known invoice PDF path.
- An authorized recipient can obtain a short-lived URL.

<a id="finding-5"></a>

### [5] The client overview view can expose all tenants' contacts and billing totals

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | medium |
| Confidence rationale | Default view-owner execution and missing tenant predicate are source-backed; actual view owner and grants were not observed. |
| Category | authorization |
| CWE | CWE-284, CWE-200 |
| Affected lines | supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7, supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:14, src/pages/Dashboard.tsx:45 |

#### Summary

A default owner-rights view reads clients and invoice aggregates without a tenant predicate, bypassing the base tables' row policies when publicly selectable.

#### Root Cause

The view is created without security\_invoker or any auth.uid() predicate. It joins clients to invoices and returns emails and amount due, while the browser's workspace filter is optional client input.

**View has no tenant filter** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

This default owner-rights view projects client contact data without a caller predicate.

```
CREATE OR REPLACE VIEW public.client_overview AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
```

**View joins invoice aggregates** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:14`

Invoice amounts are included in the exposed summary.

```
  COUNT(i.id) FILTER (WHERE i.status IN ('sent', 'overdue')) AS open_invoices,
  COALESCE(SUM(i.amount_cents) FILTER (WHERE i.status IN ('sent', 'overdue')), 0) AS amount_due_cents,
```

**Client-side filter** — `src/pages/Dashboard.tsx:45`

The browser chooses this filter; it does not bind all API callers to the workspace.

```
const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

#### Validation

The SQL view definition includes all clients and emails and no user/tenant check; the browser calls it from a public client.

Validation method: Offline source trace across entry point, policy, and consumer

**View has no tenant filter** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

This default owner-rights view projects client contact data without a caller predicate.

```
CREATE OR REPLACE VIEW public.client_overview AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
```

**View joins invoice aggregates** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:14`

Invoice amounts are included in the exposed summary.

```
  COUNT(i.id) FILTER (WHERE i.status IN ('sent', 'overdue')) AS open_invoices,
  COALESCE(SUM(i.amount_cents) FILTER (WHERE i.status IN ('sent', 'overdue')), 0) AS amount_due_cents,
```

**Client-side filter** — `src/pages/Dashboard.tsx:45`

The browser chooses this filter; it does not bind all API callers to the workspace.

```
const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

Counterevidence and remaining uncertainty:
- The Dashboard supplies a workspace filter, but direct callers can omit it.
- Actual view grants and owner are deployment-specific and were not inspected.

Limitations:
- The exact deployed view owner and grants were not observed.

#### Dataflow

public API view SELECT -\> owner-rights base-table read -\> all client and invoice aggregates

- **Source:** caller omits or changes workspace\_id filter

- **Sink:** all client contact and billing summary rows

- **Outcome:** cross-tenant contact and invoice-summary disclosure

**View has no tenant filter** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

This default owner-rights view projects client contact data without a caller predicate.

```
CREATE OR REPLACE VIEW public.client_overview AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
```

**View joins invoice aggregates** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:14`

Invoice amounts are included in the exposed summary.

```
  COUNT(i.id) FILTER (WHERE i.status IN ('sent', 'overdue')) AS open_invoices,
  COALESCE(SUM(i.amount_cents) FILTER (WHERE i.status IN ('sent', 'overdue')), 0) AS amount_due_cents,
```

**Client-side filter** — `src/pages/Dashboard.tsx:45`

The browser chooses this filter; it does not bind all API callers to the workspace.

```
const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

#### Reachability

The Dashboard calls the view through the public browser client; direct callers can omit its filter.

- **Attacker:** Caller with SELECT on public.client\_overview

- **Entry point:** client\_overview SELECT

- **Outcome:** cross-tenant contact and invoice-summary disclosure

Limitations:
- The exact deployed view owner and grants were not observed.

#### Severity

**High** — The view contains cross-tenant client emails and financial aggregates.

Restrictive view grants or a security\_invoker view with effective base-table policies would prevent this path.

Impact assessment:
- **Level:** high
- **Why:** The view contains cross-tenant client emails and financial aggregates.

#### Remediation

Use security\_invoker=true with correct base-table policies, or expose an authorized server function that filters by the caller's tenant.

Tests:
- A caller cannot select another workspace's client email from the view.
- The intended workspace's summaries remain available.

<a id="finding-6"></a>

### [6] Any signed-in user can replace another workspace's invoice PDF

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The storage policies and upsert target are explicit; actual malicious replacement was not run. |
| Category | authorization |
| CWE | CWE-863, CWE-732 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38, src/lib/pdf.ts:38 |

#### Summary

Storage INSERT and UPDATE policies authorize every authenticated user for the invoices bucket regardless of workspace.

#### Root Cause

The storage write policies check authentication and bucket name only. The object path is caller-selected, so the policy does not establish the caller's staff role in the path's workspace.

**Any authenticated user may insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

The insert policy does not verify the workspace segment of a caller-chosen object path.

```
CREATE POLICY "Authenticated users can upload invoice files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'invoices');
```

**Any authenticated user may update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38`

The update policy permits changing any existing invoice object in the bucket.

```
CREATE POLICY "Authenticated users can update invoice files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'invoices');
```

**Client upload selects target path** — `src/lib/pdf.ts:38`

The normal API selects a deterministic path and supports overwriting it; a direct caller can choose another path.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
  const { error } = await supabase.storage
    .from("invoices")
    .upload(path, pdf, { upsert: true, contentType: "application/pdf" });
```

#### Validation

Both INSERT and UPDATE permit all authenticated callers in the bucket; the application itself uses upsert on the path.

Validation method: Offline source trace across entry point, control, and consumer

**Any authenticated user may insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

The insert policy does not verify the workspace segment of a caller-chosen object path.

```
CREATE POLICY "Authenticated users can upload invoice files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'invoices');
```

**Any authenticated user may update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38`

The update policy permits changing any existing invoice object in the bucket.

```
CREATE POLICY "Authenticated users can update invoice files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'invoices');
```

**Client upload selects target path** — `src/lib/pdf.ts:38`

The normal API selects a deterministic path and supports overwriting it; a direct caller can choose another path.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
  const { error } = await supabase.storage
    .from("invoices")
    .upload(path, pdf, { upsert: true, contentType: "application/pdf" });
```

Counterevidence and remaining uncertainty:
- The Generate PDF button is shown only to staff, but direct Storage API calls bypass that UI gate.
- A replacement requires an existing object; a new object can still be inserted.

Limitations:
- Storage object state was not inspected.

#### Dataflow

authenticated upload -\> bucket-only INSERT/UPDATE policy -\> upsert victim object

- **Source:** caller-selected path and PDF bytes

- **Sink:** existing invoices bucket object

- **Outcome:** victim invoice PDF is replaced with attacker content

**Any authenticated user may insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

The insert policy does not verify the workspace segment of a caller-chosen object path.

```
CREATE POLICY "Authenticated users can upload invoice files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'invoices');
```

**Any authenticated user may update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38`

The update policy permits changing any existing invoice object in the bucket.

```
CREATE POLICY "Authenticated users can update invoice files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'invoices');
```

**Client upload selects target path** — `src/lib/pdf.ts:38`

The normal API selects a deterministic path and supports overwriting it; a direct caller can choose another path.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
  const { error } = await supabase.storage
    .from("invoices")
    .upload(path, pdf, { upsert: true, contentType: "application/pdf" });
```

#### Reachability

Signup is enabled; invoice paths are deterministic and disclosed by broad invoice SELECT.

- **Attacker:** Any signed-in user with a target object path

- **Entry point:** Supabase Storage upload/upsert API

- **Outcome:** victim invoice PDF is replaced with attacker content

Limitations:
- Storage object state was not inspected.

#### Severity

**High** — A lower-trust user can alter a financial document delivered to another tenant's client.

If no victim object exists, UPDATE cannot replace it, but unrestricted INSERT can still pre-create a predictable path; tenant-scoped write policies close both.

Impact assessment:
- **Level:** high
- **Why:** A lower-trust user can alter a financial document delivered to another tenant's client.

#### Remediation

Bind storage writes to the path's workspace and invoice through server-enforced staff authorization, or route uploads through a trusted server.

Tests:
- A nonstaff account cannot update another workspace's invoice PDF.
- Authorized staff can upload an invoice for their workspace.

<a id="finding-7"></a>

### [7] The browser bundle includes a Supabase service-role credential

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | medium |
| Confidence rationale | Client-side use and tracked key are explicit, while production deployment and key validity are unknown. |
| Category | credential exposure |
| CWE | CWE-522, CWE-798 |
| Affected lines | src/App.tsx:6, src/lib/supabaseAdmin.ts:5, src/pages/Admin.tsx:14, src/pages/Admin.tsx:30, .env:4 |

#### Summary

The React application imports an admin client built from a VITE-prefixed service-role key; a served build exposes that key outside the UI admin gate.

#### Root Cause

The admin client is constructed in browser code from a VITE-prefixed service-role key. The Admin component's profile role check only controls rendering and query execution; it does not keep the key out of delivered JavaScript.

**Admin page is part of browser app** — `src/App.tsx:6`

A visitor can receive the module's compiled JavaScript as part of the application.

```
import Admin from "./pages/Admin";
```

**Browser constructs privileged client** — `src/lib/supabaseAdmin.ts:5`

The VITE-prefixed service-role value is referenced in client code and embedded by the browser build.

```
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**Privileged Auth API use** — `src/pages/Admin.tsx:14`

The client uses the exposed credential for a privileged Auth operation.

```
const { data, error } = await supabaseAdmin.auth.admin.listUsers();
```

**UI gate occurs after bundle delivery** — `src/pages/Admin.tsx:30`

This UI guard cannot protect the key already present in browser code.

```
if (profile?.role !== "admin") return <NotFound />;
```

#### Validation

A tracked .env line defines the service-role key; the browser import consumes it and calls Auth admin methods.

Validation method: Offline source trace across entry point, control, and consumer

**Admin page is part of browser app** — `src/App.tsx:6`

A visitor can receive the module's compiled JavaScript as part of the application.

```
import Admin from "./pages/Admin";
```

**Browser constructs privileged client** — `src/lib/supabaseAdmin.ts:5`

The VITE-prefixed service-role value is referenced in client code and embedded by the browser build.

```
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**Privileged Auth API use** — `src/pages/Admin.tsx:14`

The client uses the exposed credential for a privileged Auth operation.

```
const { data, error } = await supabaseAdmin.auth.admin.listUsers();
```

**UI gate occurs after bundle delivery** — `src/pages/Admin.tsx:30`

This UI guard cannot protect the key already present in browser code.

```
if (profile?.role !== "admin") return <NotFound />;
```

Counterevidence and remaining uncertainty:
- The checked-in key is for a loopback Supabase demo stack; no production instance or credential was confirmed.

Limitations:
- The repository does not establish a production deployment or live key validity.

#### Dataflow

tracked VITE variable -\> browser supabaseAdmin client -\> admin listUsers and cross-workspace query

- **Source:** VITE\_SUPABASE\_SERVICE\_ROLE\_KEY

- **Sink:** Supabase admin API and RLS-bypassing database calls

- **Outcome:** service-role operations independent of UI authorization

**Admin page is part of browser app** — `src/App.tsx:6`

A visitor can receive the module's compiled JavaScript as part of the application.

```
import Admin from "./pages/Admin";
```

**Browser constructs privileged client** — `src/lib/supabaseAdmin.ts:5`

The VITE-prefixed service-role value is referenced in client code and embedded by the browser build.

```
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**Privileged Auth API use** — `src/pages/Admin.tsx:14`

The client uses the exposed credential for a privileged Auth operation.

```
const { data, error } = await supabaseAdmin.auth.admin.listUsers();
```

**UI gate occurs after bundle delivery** — `src/pages/Admin.tsx:30`

This UI guard cannot protect the key already present in browser code.

```
if (profile?.role !== "admin") return <NotFound />;
```

#### Reachability

Admin is statically imported into App, and the key is supplied through a VITE-prefixed variable in tracked .env.

- **Attacker:** Visitor who can load a build configured with a working service-role key

- **Entry point:** public React JavaScript bundle

- **Outcome:** service-role operations independent of UI authorization

Limitations:
- The repository does not establish a production deployment or live key validity.

#### Severity

**High** — A working service-role key grants substantial Supabase Auth and RLS-bypassing database authority to anyone who can load the bundle.

The committed value points to a local demo stack, limiting demonstrated present impact; a deployed production service-role key would make this a high-confidence system compromise.

Impact assessment:
- **Level:** high
- **Why:** A working service-role key grants substantial Supabase Auth and RLS-bypassing database authority to anyone who can load the bundle.

#### Remediation

Remove the service-role key from VITE configuration and browser code; perform admin actions in a server endpoint that verifies caller authorization and rotate any published real key.

Tests:
- Built browser assets contain no service-role key.
- A nonadmin cannot call the server-side admin operation.

<a id="finding-8"></a>

### [8] A signed-in user can grant themselves staff access to a workspace

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The insert predicate, role constraint, URL-controlled role, and staff helper are all explicit. |
| Category | authorization |
| CWE | CWE-863 |
| Affected lines | src/pages/JoinWorkspace.tsx:21, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:57 |

#### Summary

Membership insertion checks only the new user's identity, so a caller with a workspace UUID can add themselves as staff or owner.

#### Root Cause

The membership policy proves only that user\_id is the caller. It never proves an invitation or authority to choose the workspace or staff role. Staff authorization then trusts that inserted role.

**Role comes from link query** — `src/pages/JoinWorkspace.tsx:21`

The route passes caller-controlled workspace and role into the public database insert.

```
supabase
      .from("workspace_members")
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

**Staff role is allowed** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25`

The table accepts staff even for a newly joined caller.

```
CREATE TABLE public.workspace_members (
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('owner', 'staff', 'client')),
```

**Insert checks user ID only** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

The server never verifies the workspace or requested role.

```
CREATE POLICY "Users can join workspaces"
ON public.workspace_members FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

**Staff authorization trusts row** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:57`

The newly inserted role satisfies staff-scoped data policies.

```
  SELECT EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE workspace_id = _workspace_id
      AND user_id = auth.uid()
      AND role IN ('owner', 'staff')
  );
```

#### Validation

A caller-chosen staff role satisfies the table check and is\_workspace\_staff, which gates client, project, and invoice operations.

Validation method: Offline source trace across entry point, policy, and consumer

**Role comes from link query** — `src/pages/JoinWorkspace.tsx:21`

The route passes caller-controlled workspace and role into the public database insert.

```
supabase
      .from("workspace_members")
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

**Staff role is allowed** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25`

The table accepts staff even for a newly joined caller.

```
CREATE TABLE public.workspace_members (
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('owner', 'staff', 'client')),
```

**Insert checks user ID only** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

The server never verifies the workspace or requested role.

```
CREATE POLICY "Users can join workspaces"
ON public.workspace_members FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

**Staff authorization trusts row** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:57`

The newly inserted role satisfies staff-scoped data policies.

```
  SELECT EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE workspace_id = _workspace_id
      AND user_id = auth.uid()
      AND role IN ('owner', 'staff')
  );
```

Counterevidence and remaining uncertainty:
- A duplicate membership is blocked by the primary key; a fresh account can still insert.
- The role label owner does not change workspaces.owner\_id.

Limitations:
- The attacker needs a valid workspace UUID; one may come from an invite or exposed invoice metadata.

#### Dataflow

URL/query or direct request -\> workspace\_members INSERT -\> role staff -\> staff RLS policies

- **Source:** caller-selected workspace\_id and role

- **Sink:** is\_workspace\_staff and staff table policies

- **Outcome:** unauthorized staff reads and writes in the target workspace

**Role comes from link query** — `src/pages/JoinWorkspace.tsx:21`

The route passes caller-controlled workspace and role into the public database insert.

```
supabase
      .from("workspace_members")
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

**Staff role is allowed** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25`

The table accepts staff even for a newly joined caller.

```
CREATE TABLE public.workspace_members (
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('owner', 'staff', 'client')),
```

**Insert checks user ID only** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

The server never verifies the workspace or requested role.

```
CREATE POLICY "Users can join workspaces"
ON public.workspace_members FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

**Staff authorization trusts row** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:57`

The newly inserted role satisfies staff-scoped data policies.

```
  SELECT EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE workspace_id = _workspace_id
      AND user_id = auth.uid()
      AND role IN ('owner', 'staff')
  );
```

#### Reachability

The join route accepts the workspace UUID and role from the URL; a direct API call can send the same fields.

- **Attacker:** Signed-in user with a target workspace UUID

- **Entry point:** workspace\_members INSERT or /join/:workspaceId

- **Outcome:** unauthorized staff reads and writes in the target workspace

Limitations:
- The attacker needs a valid workspace UUID; one may come from an invite or exposed invoice metadata.

#### Severity

**High** — An ordinary user crosses a tenant boundary and gains staff access to clients, projects, and invoices.

Verified secrecy of workspace UUIDs and server-validated invitation claims would narrow reachability; public exposure of UUIDs would strengthen it.

Impact assessment:
- **Level:** high
- **Why:** An ordinary user crosses a tenant boundary and gains staff access to clients, projects, and invoices.

#### Remediation

Create memberships through a trusted invitation flow that binds workspace, user, and server-assigned role.

Tests:
- Reject self-insert as staff without a valid staff invitation.
- Reject self-insert into an unrelated workspace.

<a id="finding-9"></a>

### [9] A public API caller can enumerate every workspace's invoices

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The later permissive policy is explicit; UI queries demonstrate API exposure. Exact deployed grants remain unverified. |
| Category | authorization |
| CWE | CWE-284, CWE-200 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20, supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1 |

#### Summary

An unconditional SELECT policy exposes all invoice rows, including financial fields and PDF paths, across tenants.

#### Root Cause

A later policy adds a true predicate to invoice SELECT. PostgreSQL combines permissive policies with OR, so it defeats the original staff-only read restriction.

**Invoice table contains billing data** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2`

Each row links to a tenant and holds amount, status, client, and PDF path fields defined later in this table.

```
CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
```

**Original staff policy** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20`

The original authorization requires staff membership in the row's workspace.

```
CREATE POLICY "Staff can manage invoices"
ON public.invoices FOR ALL
USING (public.is_workspace_staff(workspace_id))
WITH CHECK (public.is_workspace_staff(workspace_id));
```

**Later unconditional read policy** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1`

This permissive policy allows every selected invoice row irrespective of tenant or client.

```
-- Clients couldn't see their invoices in the portal
CREATE POLICY "Enable read access for all users"
ON public.invoices FOR SELECT
USING (true);
```

#### Validation

The unconditional policy has no role or ownership predicate and applies to the invoice table carrying financial data.

Validation method: Offline source trace across entry point, policy, and consumer

**Invoice table contains billing data** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2`

Each row links to a tenant and holds amount, status, client, and PDF path fields defined later in this table.

```
CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
```

**Original staff policy** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20`

The original authorization requires staff membership in the row's workspace.

```
CREATE POLICY "Staff can manage invoices"
ON public.invoices FOR ALL
USING (public.is_workspace_staff(workspace_id))
WITH CHECK (public.is_workspace_staff(workspace_id));
```

**Later unconditional read policy** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1`

This permissive policy allows every selected invoice row irrespective of tenant or client.

```
-- Clients couldn't see their invoices in the portal
CREATE POLICY "Enable read access for all users"
ON public.invoices FOR SELECT
USING (true);
```

Counterevidence and remaining uncertainty:
- The Invoices UI filters by current workspace, but callers can omit that client-side filter.

Limitations:
- Deployed grants were not inspected at runtime.

#### Dataflow

public API SELECT -\> permissive USING(true) -\> invoice row fields

- **Source:** caller-supplied select query

- **Sink:** all invoice rows

- **Outcome:** cross-tenant invoice metadata and PDF paths

**Invoice table contains billing data** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2`

Each row links to a tenant and holds amount, status, client, and PDF path fields defined later in this table.

```
CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
```

**Original staff policy** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20`

The original authorization requires staff membership in the row's workspace.

```
CREATE POLICY "Staff can manage invoices"
ON public.invoices FOR ALL
USING (public.is_workspace_staff(workspace_id))
WITH CHECK (public.is_workspace_staff(workspace_id));
```

**Later unconditional read policy** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1`

This permissive policy allows every selected invoice row irrespective of tenant or client.

```
-- Clients couldn't see their invoices in the portal
CREATE POLICY "Enable read access for all users"
ON public.invoices FOR SELECT
USING (true);
```

#### Reachability

The public client contains the publishable key and uses invoices through the exposed public schema.

- **Attacker:** Anonymous or ordinary authenticated Supabase API caller, subject to deployed table grants

- **Entry point:** public.invoices SELECT

- **Outcome:** cross-tenant invoice metadata and PDF paths

Limitations:
- Deployed grants were not inspected at runtime.

#### Severity

**High** — This is broad cross-tenant billing data disclosure from the public API.

Removing public table grants or replacing the unconditional policy with ownership checks would close the route.

Impact assessment:
- **Level:** high
- **Why:** This is broad cross-tenant billing data disclosure from the public API.

#### Remediation

Replace USING(true) with checks for workspace staff or the invoice's linked client identity.

Tests:
- An anonymous caller cannot list invoices.
- A client reads only invoices linked to their client record.

<a id="finding-10"></a>

### [10] The public PDF settings RPC returns its bearer API key

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | Function behavior and browser call are explicit; production key validity and deployed grants remain unknown. |
| Category | credential exposure |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:2, supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:10, supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18, src/lib/pdf.ts:17, src/lib/pdf.ts:22 |

#### Summary

A SECURITY DEFINER function returns the PDF renderer credential from an RLS-protected settings table without checking the caller.

#### Root Cause

The app\_settings table has RLS, but a definer function reads pdf\_api\_key and returns it. The function lacks a caller check, and the browser intentionally requests the key to send to the PDF provider.

**Settings table is RLS protected** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:2`

The key is stored as a protected database setting rather than public client configuration.

```
CREATE TABLE public.app_settings (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL,
```

**RPC bypasses table RLS** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:10`

The function runs with owner privileges and declares no caller restriction.

```
-- Returns the settings the invoice editor needs to render a PDF
CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
```

**RPC returns bearer key** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18`

The protected API key is included in the response to whoever executes the function.

```
SELECT json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
    'template_id', (SELECT value FROM public.app_settings WHERE key = 'pdf_template_id')
  );
```

**Browser consumes key** — `src/lib/pdf.ts:17`

The normal web client invokes this RPC and receives its JSON result.

```
const { data, error } = await supabase.rpc("get_pdf_settings");
```

**Key used as bearer credential** — `src/lib/pdf.ts:22`

The returned value is a reusable service credential, not merely template metadata.

```
const response = await fetch(PDF_RENDER_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${api_key}`,
```

#### Validation

Source directly returns the protected setting as api\_key, and the browser consumes it as a Bearer token.

Validation method: Offline source trace across entry point, control, and consumer

**Settings table is RLS protected** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:2`

The key is stored as a protected database setting rather than public client configuration.

```
CREATE TABLE public.app_settings (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL,
```

**RPC bypasses table RLS** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:10`

The function runs with owner privileges and declares no caller restriction.

```
-- Returns the settings the invoice editor needs to render a PDF
CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
```

**RPC returns bearer key** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18`

The protected API key is included in the response to whoever executes the function.

```
SELECT json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
    'template_id', (SELECT value FROM public.app_settings WHERE key = 'pdf_template_id')
  );
```

**Browser consumes key** — `src/lib/pdf.ts:17`

The normal web client invokes this RPC and receives its JSON result.

```
const { data, error } = await supabase.rpc("get_pdf_settings");
```

**Key used as bearer credential** — `src/lib/pdf.ts:22`

The returned value is a reusable service credential, not merely template metadata.

```
const response = await fetch(PDF_RENDER_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${api_key}`,
```

Counterevidence and remaining uncertainty:
- The seed's renderer domain is .example, and its key is synthetic; a live provider account is not established.
- No REVOKE EXECUTE appears in the migrations.

Limitations:
- Deployed function grants and a real provider credential were not inspected.

#### Dataflow

public RPC -\> SECURITY DEFINER app\_settings SELECT -\> api\_key JSON -\> caller

- **Source:** app\_settings pdf\_api\_key value

- **Sink:** RPC JSON result to browser

- **Outcome:** renderer bearer key disclosed to caller

**Settings table is RLS protected** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:2`

The key is stored as a protected database setting rather than public client configuration.

```
CREATE TABLE public.app_settings (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL,
```

**RPC bypasses table RLS** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:10`

The function runs with owner privileges and declares no caller restriction.

```
-- Returns the settings the invoice editor needs to render a PDF
CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
```

**RPC returns bearer key** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18`

The protected API key is included in the response to whoever executes the function.

```
SELECT json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
    'template_id', (SELECT value FROM public.app_settings WHERE key = 'pdf_template_id')
  );
```

**Browser consumes key** — `src/lib/pdf.ts:17`

The normal web client invokes this RPC and receives its JSON result.

```
const { data, error } = await supabase.rpc("get_pdf_settings");
```

**Key used as bearer credential** — `src/lib/pdf.ts:22`

The returned value is a reusable service credential, not merely template metadata.

```
const response = await fetch(PDF_RENDER_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${api_key}`,
```

#### Reachability

The function is in the exposed public schema and the browser invokes it; PostgreSQL grants function EXECUTE to PUBLIC by default unless revoked.

- **Attacker:** Caller allowed to invoke the public get\_pdf\_settings RPC

- **Entry point:** public.get\_pdf\_settings()

- **Outcome:** renderer bearer key disclosed to caller

Limitations:
- Deployed function grants and a real provider credential were not inspected.

#### Severity

**Medium** — The source proves disclosure of the configured key, but the checked-in renderer endpoint and seed key are synthetic; a live provider account is unverified.

A verified live key with paid or sensitive provider authority could raise impact; revoking public EXECUTE or moving rendering server-side closes the path.

Impact assessment:
- **Level:** medium
- **Why:** The source proves disclosure of the configured key, but the checked-in renderer endpoint and seed key are synthetic; a live provider account is unverified.

#### Remediation

Render PDFs in trusted server code using a server-only secret and revoke untrusted EXECUTE on get\_pdf\_settings.

Tests:
- Anonymous and ordinary users cannot retrieve the renderer key.
- Authorized PDF generation succeeds without exposing the key to the browser.
