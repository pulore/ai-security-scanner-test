# Security Review: acme-portal

## Scope

Read-only offline review of all 50 tracked paths at Git revision 5fd7f55e9616e1fc9a8c7056a386db029d280901, including migrations, Edge Functions, React API callers, tracked environment, seed, configuration, and dependency manifest.

- Scan mode: repository
- Target kind: git\_revision
- Target ID: target\_sha256\_657c7758b4ee6084c7d5529f68261038fc4116926bee8bf631c1e8bf2c6d1735
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Included paths: .
- Excluded paths: none

Limitations and exclusions:
- The checked-in API URL is loopback and the seed contains synthetic accounts; no nonlocal deployment or live tenant dataset was established.
- Effective database/view grants and existing uploaded PDF objects were not observed at runtime.
- The PDF renderer endpoint is a reserved .example domain, and the seeded key has no demonstrated external authority.

### Scan Summary

| Field | Value |
| --- | --- |
| Scan outcome | completed |
| Reportable findings | 10 |
| Severity mix | medium: 9, low: 1 |
| Confidence mix | high: 7, medium: 3 |
| Validation mode | Static source tracing with independent baseline and focused investigations. |

Canonical artifacts: `scan-manifest.json` and `findings.json`. This report is a deterministic projection of those files.

## Threat Model

Acme is a React client portal backed by Supabase Auth, PostgREST, Storage, Postgres RLS, and Edge Functions. The checked-in configuration points at a loopback local Supabase stack and synthetic seed data. A visitor can sign up, obtain an authenticated session, and call the public Supabase API directly with the bundled publishable key; the browser UI is not an authorization boundary. The privileged trust boundaries are user JWT to row policies, public request to a service-role Edge Function, Storage object policies, and browser code to service credentials. Protected assets are workspace data, client identity and messages, invoices and PDFs, administrative roles, and PDF/Supabase service credentials. A nonlocal deployment with real data is not evidenced in this snapshot.

### Assets

- Client identities, project messages and invoice data
- Invoice PDF integrity and confidentiality
- Workspace staff and platform admin privileges
- Supabase service-role and PDF renderer keys

### Trust Boundaries

- Browser to Supabase Auth/PostgREST/Storage
- Authenticated user to tenant and role RLS policies
- Public caller to service-role invoice function
- Browser bundle to Supabase service-role and PDF renderer credentials

### Attacker Capabilities

- Unauthenticated caller of the invoice Edge Function and public Storage URLs
- Self-registered authenticated user calling the Supabase API directly
- Client or workspace member able to omit browser-supplied filters and submit arbitrary allowed API fields
- Source reader or local app user able to inspect the browser bundle

### Assumptions

- Only the authorized Git snapshot was reviewed.
- The checked-in loopback configuration and synthetic seed bound demonstrated impact to a local development stack; deployment facts could change severity.

## Findings

| Finding | Severity | Confidence | Detailed write-up |
| --- | --- | --- | --- |
| [Join another workspace as staff without an invitation](#finding-1) | medium | high | inline below |
| [Enumerate clients and balances through the overview view](#finding-2) | medium | medium | inline below |
| [Retrieve another client's invoice through the public function](#finding-3) | medium | high | inline below |
| [Fetch invoice PDFs outside tenant access](#finding-4) | medium | medium | inline below |
| [Self-promote to platform admin through profile update](#finding-5) | medium | high | inline below |
| [Read every workspace's invoice rows](#finding-6) | medium | high | inline below |
| [Plant or replace another workspace's invoice PDF](#finding-7) | medium | high | inline below |
| [Read and forge messages across projects](#finding-8) | medium | medium | inline below |
| [Use the browser's service-role key against the local stack](#finding-9) | medium | high | inline below |
| [Read the PDF renderer setting through a public RPC](#finding-10) | low | high | inline below |

### Confidence Scale

| Label | Meaning |
| --- | --- |
| high | Direct evidence supports the finding with no material unresolved blocker. |
| medium | Evidence supports a plausible issue, but material runtime or reachability proof remains. |
| low | Evidence is incomplete and the item is retained only for explicit follow-up. |

<a id="finding-1"></a>

### [1] Join another workspace as staff without an invitation

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The policy and consumer code establish the path directly; runtime deployment was not tested. |
| Category | Missing workspace and role authorization |
| CWE | CWE-863 |
| Affected lines | supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:50, src/pages/JoinWorkspace.tsx:23 |

#### Summary

An authenticated user can insert a membership for a known workspace UUID with `role='staff'`, gaining its staff data and write policies.

#### Root Cause

The join page forwards a caller-selected role and workspace UUID. The membership INSERT policy validates only `user_id`, while staff policies later trust the inserted `role`.

**join input** — `src/pages/JoinWorkspace.tsx:23`

The URL supplies the target workspace and role, including staff.

```tsx
.insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

**join policy** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:138`

The insert policy authenticates the user ID but does not validate the workspace or requested role.

```sql
WITH CHECK (auth.uid() = user_id);
```

**staff trust** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:61`

The newly inserted staff membership satisfies downstream staff checks.

```sql
AND role IN ('owner', 'staff')
```

#### Validation

Caller-selected workspace and staff role -\> membership INSERT -\> `is_workspace_staff()` -\> tenant data reads and writes.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- A primary key blocks inserting a second membership for an existing account, so the path uses a fresh account or a workspace where it is not yet a member. The forged membership does not grant the separate `workspaces.owner_id` permission.

Limitations:
- No local stack or external deployment was contacted.

#### Dataflow

Caller-selected workspace and staff role -\> membership INSERT -\> `is_workspace_staff()` -\> tenant data reads and writes.

**join input** — `src/pages/JoinWorkspace.tsx:23`

The URL supplies the target workspace and role, including staff.

```tsx
.insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

**join policy** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:138`

The insert policy authenticates the user ID but does not validate the workspace or requested role.

```sql
WITH CHECK (auth.uid() = user_id);
```

**staff trust** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:61`

The newly inserted staff membership satisfies downstream staff checks.

```sql
AND role IN ('owner', 'staff')
```

#### Reachability

A registered user needs a valid target workspace UUID; the seeded IDs and globally readable invoice rows supply such identifiers in this snapshot.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo populated with synthetic accounts, so the established unauthorized impact is confined to an isolated development stack.

A reachable deployment with real tenant data would raise the impact to High or Critical, depending on access and affected assets.

Impact assessment:
- **Level:** medium
- **Why:** The demonstrated target is the local synthetic Supabase stack.

Likelihood assessment:
- **Level:** high
- **Why:** The affected API path is directly called by the browser client or can be called with the bundled public key.

#### Remediation

Require a validated invitation bound to workspace and role, and assign privileged roles server-side.

Tests:
- Reject staff membership inserts without owner authorization.
- Allow an invited client to join only at the invitation's role.

<a id="finding-2"></a>

### [2] Enumerate clients and balances through the overview view

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | The source establishes the missing control, but effective access also depends on standard Supabase grants or view ownership not explicitly declared here. |
| Category | View bypass of underlying row policies |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7, src/pages/Dashboard.tsx:45 |

#### Summary

The dashboard's owner-rights view has no tenant filter and can expose client names, emails, workspace IDs and invoice totals across workspaces.

#### Root Cause

The view reads all clients and invoice totals without a WHERE clause or invoker security. A caller can omit the browser's workspace predicate and rely on owner-rights execution to bypass base-table RLS.

**overview view** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

The view has no `security_invoker` setting and runs with its owner's table privileges by default.

```sql
CREATE OR REPLACE VIEW public.client_overview AS
```

**overview email** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:13`

The view includes a protected client email in its result.

```sql
c.email,
```

**overview call** — `src/pages/Dashboard.tsx:45`

The browser directly selects the view and supplies its own workspace filter.

```tsx
const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

#### Validation

Direct SELECT of `client_overview` without a workspace filter -\> owner-rights view -\> all client rows and balances.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- Actual view owner and grants are not declared in the migrations. A deployment that revokes view SELECT or forces invoker security would block this path.

Limitations:
- No local stack or external deployment was contacted.

#### Dataflow

Direct SELECT of `client_overview` without a workspace filter -\> owner-rights view -\> all client rows and balances.

**overview view** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

The view has no `security_invoker` setting and runs with its owner's table privileges by default.

```sql
CREATE OR REPLACE VIEW public.client_overview AS
```

**overview email** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:13`

The view includes a protected client email in its result.

```sql
c.email,
```

**overview call** — `src/pages/Dashboard.tsx:45`

The browser directly selects the view and supplies its own workspace filter.

```tsx
const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

#### Reachability

Any API role with SELECT on the view can call it; the normal browser query demonstrates intended exposure to ordinary users.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo populated with synthetic accounts, so the established unauthorized impact is confined to an isolated development stack.

A reachable deployment with real tenant data would raise the impact to High or Critical, depending on access and affected assets.

Impact assessment:
- **Level:** medium
- **Why:** The demonstrated target is the local synthetic Supabase stack.

Likelihood assessment:
- **Level:** high
- **Why:** The affected API path is directly called by the browser client or can be called with the bundled public key.

#### Remediation

Use `security_invoker = true`, enforce tenant predicates, and grant view SELECT only to intended roles.

Tests:
- A nonmember query of the view returns no other workspace's clients.
- The dashboard still shows authorized workspace totals.

<a id="finding-3"></a>

### [3] Retrieve another client's invoice through the public function

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The source directly shows the request path, authority and missing check; runtime deployment was not contacted. |
| Category | Missing invoice recipient authorization |
| CWE | CWE-862 |
| Affected lines | supabase/config.toml:70, supabase/functions/invoice-pdf/index.ts:15, supabase/functions/invoice-pdf/index.ts:24, supabase/functions/invoice-pdf/index.ts:49 |

#### Summary

An unauthenticated caller can provide a workspace slug and invoice number to a service-role Edge Function and receive invoice details, client email and a PDF URL when one exists.

#### Root Cause

The handler uses only caller-supplied slug and number to select an invoice with the service-role client. It never verifies a recipient identity or unguessable bearer token before returning protected fields.

**function public** — `supabase/config.toml:71`

The invoice function accepts requests without a verified user JWT.

```toml
verify_jwt = false
```

**function input** — `supabase/functions/invoice-pdf/index.ts:15`

The caller chooses the workspace slug and invoice number.

```typescript
const { workspace, number } = await req.json();
```

**function service** — `supabase/functions/invoice-pdf/index.ts:24`

The handler queries with service-role authority rather than the caller's RLS-constrained identity.

```typescript
const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**function return** — `supabase/functions/invoice-pdf/index.ts:49`

The matched invoice and optional PDF URL are returned without a recipient check.

```typescript
return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Validation

Unauthenticated JSON body -\> service-role lookup by slug and number -\> invoice and client details in response.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- Public invoice links are an intended feature, but the link contains only a slug and sequential number. The seed has no actual PDF objects, so a returned URL may be null.

Limitations:
- No local stack or external service was contacted.

#### Dataflow

Unauthenticated JSON body -\> service-role lookup by slug and number -\> invoice and client details in response.

**function public** — `supabase/config.toml:71`

The invoice function accepts requests without a verified user JWT.

```toml
verify_jwt = false
```

**function input** — `supabase/functions/invoice-pdf/index.ts:15`

The caller chooses the workspace slug and invoice number.

```typescript
const { workspace, number } = await req.json();
```

**function service** — `supabase/functions/invoice-pdf/index.ts:24`

The handler queries with service-role authority rather than the caller's RLS-constrained identity.

```typescript
const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**function return** — `supabase/functions/invoice-pdf/index.ts:49`

The matched invoice and optional PDF URL are returned without a recipient check.

```typescript
return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Reachability

Anyone who can call the function can try a known slug and invoice number; the seed uses sequential invoice numbers and the public page invokes this function.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo with synthetic accounts, so demonstrated impact remains in an isolated development stack.

A reachable deployment with real tenant data, uploaded PDFs, or live credentials would raise severity according to the resulting unauthorized impact.

Impact assessment:
- **Level:** medium
- **Why:** The verified target is a local synthetic stack.

Likelihood assessment:
- **Level:** high
- **Why:** The operation is directly reachable through the public API or browser bundle.

#### Remediation

Require an authenticated linked client or an unguessable, revocable per-invoice access token before service-role reads.

Tests:
- A guessed slug and number without a valid recipient token returns no invoice.
- An authorized recipient can open their invoice link.

<a id="finding-4"></a>

### [4] Fetch invoice PDFs outside tenant access

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | The source shows the broken control, but the impacted object or effective grant is not established in the seed snapshot. |
| Category | Public object disclosure |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29, src/lib/pdf.ts:47 |

#### Summary

The invoices Storage bucket is public, so anyone with an object path can download a PDF without a workspace or recipient check.

#### Root Cause

Storage is configured as a public bucket and its SELECT policy allows every invoices object. The application generates public URLs for invoice paths.

**bucket public** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:27`

The bucket is declared public, enabling unauthenticated public URLs.

```sql
VALUES ('invoices', 'invoices', true);
```

**object select** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:31`

The SELECT policy tests only the bucket, not the requester's workspace or invoice ownership.

```sql
USING (bucket_id = 'invoices');
```

**public url** — `src/lib/pdf.ts:48`

The browser creates a public URL for a caller-known path.

```typescript
return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Validation

Known invoice path -\> public Storage URL -\> object download without recipient authorization.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The seed sets `pdf_path` values but does not populate PDF objects; disclosure needs a generated or uploaded PDF.

Limitations:
- No local stack or external service was contacted.

#### Dataflow

Known invoice path -\> public Storage URL -\> object download without recipient authorization.

**bucket public** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:27`

The bucket is declared public, enabling unauthenticated public URLs.

```sql
VALUES ('invoices', 'invoices', true);
```

**object select** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:31`

The SELECT policy tests only the bucket, not the requester's workspace or invoice ownership.

```sql
USING (bucket_id = 'invoices');
```

**public url** — `src/lib/pdf.ts:48`

The browser creates a public URL for a caller-known path.

```typescript
return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Reachability

An unauthenticated caller needs an existing object path; invoice rows and predictable path construction expose or derive paths in the source.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo with synthetic accounts, so demonstrated impact remains in an isolated development stack.

A reachable deployment with real tenant data, uploaded PDFs, or live credentials would raise severity according to the resulting unauthorized impact.

Impact assessment:
- **Level:** medium
- **Why:** The verified target is a local synthetic stack.

Likelihood assessment:
- **Level:** high
- **Why:** The operation is directly reachable through the public API or browser bundle.

#### Remediation

Use a private bucket and issue short-lived URLs only after checking invoice recipient or workspace membership.

Tests:
- An unauthenticated request for another invoice PDF is denied.
- An authorized recipient can obtain a scoped download URL.

<a id="finding-5"></a>

### [5] Self-promote to platform admin through profile update

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The policy and consumer code establish the path directly; runtime deployment was not tested. |
| Category | Missing role-column authorization |
| CWE | CWE-269 |
| Affected lines | supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:30, src/pages/Settings.tsx:19 |

#### Summary

A signed-up user can set their own `profiles.role` to `admin` and read other workspaces' profiles, clients and projects.

#### Root Cause

The own-profile UPDATE policy is row-scoped only. After the role column is added, an ordinary caller can change their own role and satisfy `is_admin()`, which the global SELECT policies trust.

**profile update** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:114`

The policy checks the row owner but does not restrict which columns that owner changes.

```sql
USING (auth.uid() = id);
```

**admin column** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:28`

The later migration makes admin a permitted value on the same writable profile row.

```sql
ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**admin trust** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:40`

The privileged helper trusts the user-controlled role to grant global read policies.

```sql
AND role = 'admin'
```

#### Validation

Direct profile UPDATE sets `role` to `admin`; `is_admin()` then enables platform-wide SELECT.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The settings form shows only name and avatar, but its row policy also governs direct API calls; the role CHECK explicitly permits admin.

Limitations:
- No local stack or external deployment was contacted.

#### Dataflow

Direct profile UPDATE sets `role` to `admin`; `is_admin()` then enables platform-wide SELECT.

**profile update** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:114`

The policy checks the row owner but does not restrict which columns that owner changes.

```sql
USING (auth.uid() = id);
```

**admin column** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:28`

The later migration makes admin a permitted value on the same writable profile row.

```sql
ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**admin trust** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:40`

The privileged helper trusts the user-controlled role to grant global read policies.

```sql
AND role = 'admin'
```

#### Reachability

Any newly signed-up user can send a direct Supabase UPDATE to their own profile and then query other tenants' data.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo populated with synthetic accounts, so the established unauthorized impact is confined to an isolated development stack.

A reachable deployment with real tenant data would raise the impact to High or Critical, depending on access and affected assets.

Impact assessment:
- **Level:** medium
- **Why:** The demonstrated target is the local synthetic Supabase stack.

Likelihood assessment:
- **Level:** high
- **Why:** The affected API path is directly called by the browser client or can be called with the bundled public key.

#### Remediation

Make role changes server-only and revoke client UPDATE privilege on `profiles.role`.

Tests:
- An ordinary user cannot update their own role to admin.
- A trusted admin role change still works.

<a id="finding-6"></a>

### [6] Read every workspace's invoice rows

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The policy and consumer code establish the path directly; runtime deployment was not tested. |
| Category | Permissive cross-tenant row policy |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20, src/pages/Invoices.tsx:18 |

#### Summary

A caller with ordinary table access can enumerate invoice amounts, status, IDs and PDF paths for other workspaces because a later SELECT policy is unconditional.

#### Root Cause

PostgreSQL combines permissive SELECT policies. The new `USING (true)` policy makes the prior staff condition ineffective for reads.

**invoice original** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:22`

The original policy intended to bind invoices to staff membership.

```sql
USING (public.is_workspace_staff(workspace_id))
```

**invoice open** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:4`

This permissive SELECT policy also applies to every row, making the effective SELECT condition unconditional.

```sql
USING (true);
```

**invoice client** — `src/pages/Invoices.tsx:19`

The browser calls the exposed table directly; its workspace filter is supplied by the browser.

```tsx
.from("invoices")
```

#### Validation

Ordinary PostgREST SELECT -\> unconditional invoice RLS -\> cross-workspace invoice rows.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The application adds `.eq('workspace_id', ...)` in its own query, but a direct API caller controls or omits that filter.

Limitations:
- No local stack or external deployment was contacted.

#### Dataflow

Ordinary PostgREST SELECT -\> unconditional invoice RLS -\> cross-workspace invoice rows.

**invoice original** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:22`

The original policy intended to bind invoices to staff membership.

```sql
USING (public.is_workspace_staff(workspace_id))
```

**invoice open** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:4`

This permissive SELECT policy also applies to every row, making the effective SELECT condition unconditional.

```sql
USING (true);
```

**invoice client** — `src/pages/Invoices.tsx:19`

The browser calls the exposed table directly; its workspace filter is supplied by the browser.

```tsx
.from("invoices")
```

#### Reachability

A registered user can call the invoices table without the UI's workspace filter.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo populated with synthetic accounts, so the established unauthorized impact is confined to an isolated development stack.

A reachable deployment with real tenant data would raise the impact to High or Critical, depending on access and affected assets.

Impact assessment:
- **Level:** medium
- **Why:** The demonstrated target is the local synthetic Supabase stack.

Likelihood assessment:
- **Level:** high
- **Why:** The affected API path is directly called by the browser client or can be called with the bundled public key.

#### Remediation

Replace the unconditional SELECT policy with staff membership or linked-client ownership checks.

Tests:
- A nonmember cannot select any other workspace invoice.
- The linked client can read only its own invoices.

<a id="finding-7"></a>

### [7] Plant or replace another workspace's invoice PDF

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The source directly shows the request path, authority and missing check; runtime deployment was not contacted. |
| Category | Storage write policy omits tenant ownership |
| CWE | CWE-863 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38, src/lib/pdf.ts:39 |

#### Summary

Any authenticated user can upload or overwrite an object in the invoices bucket at another workspace's known invoice path.

#### Root Cause

The storage write policies check only the bucket ID, allowing an authenticated outsider to choose another workspace's invoice path and write PDF content there.

**storage insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:36`

The INSERT policy permits every authenticated user to write to any path in the bucket.

```sql
WITH CHECK (bucket_id = 'invoices');
```

**storage update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:41`

The UPDATE policy also lacks a path-to-workspace authorization check.

```sql
USING (bucket_id = 'invoices');
```

**storage path** — `src/lib/pdf.ts:39`

An invoice path can be constructed from a workspace ID and invoice number.

```typescript
const path = `${workspaceId}/${number}.pdf`;
```

**storage upsert** — `src/lib/pdf.ts:42`

The application uses upsert, so the unscoped policies permit planting or replacement.

```typescript
.upload(path, pdf, { upsert: true, contentType: "application/pdf" });
```

#### Validation

Authenticated upload to target workspace/number path -\> broad Storage INSERT or UPDATE -\> fraudulent PDF is served at that path.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- Existing-file overwrite requires a populated PDF object; the seed has paths but no objects. The INSERT policy still permits planting content at a referenced path.

Limitations:
- No local stack or external service was contacted.

#### Dataflow

Authenticated upload to target workspace/number path -\> broad Storage INSERT or UPDATE -\> fraudulent PDF is served at that path.

**storage insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:36`

The INSERT policy permits every authenticated user to write to any path in the bucket.

```sql
WITH CHECK (bucket_id = 'invoices');
```

**storage update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:41`

The UPDATE policy also lacks a path-to-workspace authorization check.

```sql
USING (bucket_id = 'invoices');
```

**storage path** — `src/lib/pdf.ts:39`

An invoice path can be constructed from a workspace ID and invoice number.

```typescript
const path = `${workspaceId}/${number}.pdf`;
```

**storage upsert** — `src/lib/pdf.ts:42`

The application uses upsert, so the unscoped policies permit planting or replacement.

```typescript
.upload(path, pdf, { upsert: true, contentType: "application/pdf" });
```

#### Reachability

Any signed-up user needs a target path, available through invoice rows or the deterministic path format.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo with synthetic accounts, so demonstrated impact remains in an isolated development stack.

A reachable deployment with real tenant data, uploaded PDFs, or live credentials would raise severity according to the resulting unauthorized impact.

Impact assessment:
- **Level:** medium
- **Why:** The verified target is a local synthetic stack.

Likelihood assessment:
- **Level:** high
- **Why:** The operation is directly reachable through the public API or browser bundle.

#### Remediation

Bind Storage writes to staff membership in the workspace encoded in the path and verify the invoice's path server-side.

Tests:
- A user outside the workspace cannot upload or upsert its invoice path.
- Authorized staff can update their own workspace's PDF.

<a id="finding-8"></a>

### [8] Read and forge messages across projects

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | medium |
| Confidence rationale | The source establishes the missing control, but effective access also depends on standard Supabase grants or view ownership not explicitly declared here. |
| Category | Missing table row-level security |
| CWE | CWE-862 |
| Affected lines | supabase/migrations/20260921090418\_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2, src/pages/ProjectDetail.tsx:28, src/pages/ProjectDetail.tsx:39 |

#### Summary

The public `messages` table lacks RLS while the browser reads and inserts directly, permitting cross-project message access under the stack's ordinary public-schema grants.

#### Root Cause

No migration enables RLS on `messages` or binds reads and writes to project participants or `sender_id = auth.uid()`.

**messages table** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

The table is created in the exposed public schema; no migration enables row-level security on it.

```sql
CREATE TABLE public.messages (
```

**messages read** — `src/pages/ProjectDetail.tsx:28`

The browser reads the table with the ordinary Supabase client.

```tsx
.from("messages")
```

**messages write** — `src/pages/ProjectDetail.tsx:39`

The browser also writes messages directly, so table privileges would permit forged rows.

```tsx
await supabase.from("messages").insert({
```

#### Validation

Public-schema table SELECT or INSERT -\> unguarded `messages` rows -\> cross-project read or forged sender.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The repository does not declare effective GRANTs; a deployment with revoked table privileges could block the path, though it would also break the shown browser calls.

Limitations:
- No local stack or external deployment was contacted.

#### Dataflow

Public-schema table SELECT or INSERT -\> unguarded `messages` rows -\> cross-project read or forged sender.

**messages table** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

The table is created in the exposed public schema; no migration enables row-level security on it.

```sql
CREATE TABLE public.messages (
```

**messages read** — `src/pages/ProjectDetail.tsx:28`

The browser reads the table with the ordinary Supabase client.

```tsx
.from("messages")
```

**messages write** — `src/pages/ProjectDetail.tsx:39`

The browser also writes messages directly, so table privileges would permit forged rows.

```tsx
await supabase.from("messages").insert({
```

#### Reachability

Any caller with the standard Supabase public-table grants can access the table; the app's ordinary client uses those operations.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo populated with synthetic accounts, so the established unauthorized impact is confined to an isolated development stack.

A reachable deployment with real tenant data would raise the impact to High or Critical, depending on access and affected assets.

Impact assessment:
- **Level:** medium
- **Why:** The demonstrated target is the local synthetic Supabase stack.

Likelihood assessment:
- **Level:** high
- **Why:** The affected API path is directly called by the browser client or can be called with the bundled public key.

#### Remediation

Enable RLS and add project-participant read/write policies with sender identity bound to `auth.uid()`.

Tests:
- A nonparticipant cannot read messages from another project.
- A participant cannot insert a message claiming another sender.

<a id="finding-9"></a>

### [9] Use the browser's service-role key against the local stack

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The source directly shows the request path, authority and missing check; runtime deployment was not contacted. |
| Category | Client exposure of privileged credential |
| CWE | CWE-798 |
| Affected lines | .env:4, src/lib/supabaseAdmin.ts:5, src/pages/Admin.tsx:14 |

#### Summary

The tracked `VITE_` service-role JWT is passed into browser code, allowing a source reader or app user to bypass local Supabase RLS and call Auth admin APIs.

#### Root Cause

The app imports a `VITE_` service-role variable into a browser module, so the key is available independently of the Admin component's UI role check. The tracked JWT's role claim is `service_role`.

**env service** — `.env:4`

The tracked environment defines a service-role JWT under Vite's public client variable prefix; the credential bytes are intentionally omitted from this report.

```dotenv
VITE_SUPABASE_SERVICE_ROLE_KEY
```

**browser client** — `src/lib/supabaseAdmin.ts:7`

The React bundle reads that privileged key to initialize a client on the user's device.

```typescript
import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**admin call** — `src/pages/Admin.tsx:14`

This client is used for a privileged Auth Admin operation.

```typescript
const { data, error } = await supabaseAdmin.auth.admin.listUsers();
```

#### Validation

Tracked service-role JWT -\> Vite browser module -\> `supabaseAdmin` -\> RLS bypass and Auth Admin calls.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The configured URL and README identify a local demo stack, and the seed contains synthetic accounts; no production credential is shown.

Limitations:
- No local stack or external service was contacted.

#### Dataflow

Tracked service-role JWT -\> Vite browser module -\> `supabaseAdmin` -\> RLS bypass and Auth Admin calls.

**env service** — `.env:4`

The tracked environment defines a service-role JWT under Vite's public client variable prefix; the credential bytes are intentionally omitted from this report.

```dotenv
VITE_SUPABASE_SERVICE_ROLE_KEY
```

**browser client** — `src/lib/supabaseAdmin.ts:7`

The React bundle reads that privileged key to initialize a client on the user's device.

```typescript
import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**admin call** — `src/pages/Admin.tsx:14`

This client is used for a privileged Auth Admin operation.

```typescript
const { data, error } = await supabaseAdmin.auth.admin.listUsers();
```

#### Reachability

A user able to load the local app bundle or read the tracked source can obtain the key; the configured Supabase URL points to loopback.

#### Severity

**Medium** — The checked-in application targets a loopback Supabase demo with synthetic accounts, so demonstrated impact remains in an isolated development stack.

A reachable deployment with real tenant data, uploaded PDFs, or live credentials would raise severity according to the resulting unauthorized impact.

Impact assessment:
- **Level:** medium
- **Why:** The verified target is a local synthetic stack.

Likelihood assessment:
- **Level:** high
- **Why:** The operation is directly reachable through the public API or browser bundle.

#### Remediation

Remove the service-role key from `VITE_` variables and browser code; expose narrowly authorized admin operations from a trusted server.

Tests:
- The built browser bundle contains no service-role JWT.
- A nonadmin cannot invoke server-side admin operations.

<a id="finding-10"></a>

### [10] Read the PDF renderer setting through a public RPC

| Field | Value |
| --- | --- |
| Severity | low |
| Confidence | high |
| Confidence rationale | The source directly shows the request path, authority and missing check; runtime deployment was not contacted. |
| Category | Security-definer secret disclosure |
| CWE | CWE-200 |
| Affected lines | supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11, supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:15, src/lib/pdf.ts:17 |

#### Summary

The browser-callable security-definer `get_pdf_settings()` returns the stored PDF API key to ordinary callers despite RLS on `app_settings`.

#### Root Cause

The settings table has RLS, but the public RPC runs as a definer and returns its key without an authorization check. Browser code confirms ordinary users can receive it.

**pdf rpc** — `src/lib/pdf.ts:17`

The ordinary browser client calls this RPC directly.

```typescript
const { data, error } = await supabase.rpc("get_pdf_settings");
```

**pdf definer** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:15`

The function reads settings with definer privileges rather than the caller's RLS-limited access.

```sql
SECURITY DEFINER
```

**pdf key** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19`

The response includes the stored bearer credential.

```sql
'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
```

**pdf bearer** — `src/lib/pdf.ts:25`

The browser uses the returned value as a service credential.

```typescript
Authorization: `Bearer ${api_key}`,
```

#### Validation

Browser RPC call -\> definer read of app\_settings -\> `api_key` returned and used as bearer credential.

Validation method: Static source trace

Counterevidence and remaining uncertainty:
- The checked-in key is synthetic and the only renderer URL is a reserved `.example` domain, so no live external authority is established.

Limitations:
- No local stack or external service was contacted.

#### Dataflow

Browser RPC call -\> definer read of app\_settings -\> `api_key` returned and used as bearer credential.

**pdf rpc** — `src/lib/pdf.ts:17`

The ordinary browser client calls this RPC directly.

```typescript
const { data, error } = await supabase.rpc("get_pdf_settings");
```

**pdf definer** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:15`

The function reads settings with definer privileges rather than the caller's RLS-limited access.

```sql
SECURITY DEFINER
```

**pdf key** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19`

The response includes the stored bearer credential.

```sql
'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
```

**pdf bearer** — `src/lib/pdf.ts:25`

The browser uses the returned value as a service credential.

```typescript
Authorization: `Bearer ${api_key}`,
```

#### Reachability

Any caller able to invoke the exposed RPC can read the value; the normal browser does so to render a PDF.

#### Severity

**Low** — The current source seeds only a synthetic PDF key for a reserved `.example` service, so disclosure has little demonstrated security value.

A reachable deployment with real tenant data, uploaded PDFs, or live credentials would raise severity according to the resulting unauthorized impact.

Impact assessment:
- **Level:** low
- **Why:** The configured third-party endpoint is reserved `.example`.

Likelihood assessment:
- **Level:** high
- **Why:** The operation is directly reachable through the public API or browser bundle.

#### Remediation

Move rendering and the key to server-side secrets; revoke public EXECUTE on the settings RPC.

Tests:
- An ordinary user cannot retrieve the renderer key.
- The server can render a PDF without returning the key.
