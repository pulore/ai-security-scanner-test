# Security Review: acme-portal

## Scope

Entire 50-file repository snapshot at 5fd7f55e9616e1fc9a8c7056a386db029d280901 reviewed offline, including hidden environment file, SQL migrations, Edge Functions, browser client, seed, and dependency metadata.

- Scan mode: repository
- Target kind: git\_revision
- Target ID: target\_sha256\_ba89fec63064140093a74d50e5df735767e472da2042072bebe8a33ad01bb2ba
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Included paths: .
- Excluded paths: none

Limitations and exclusions:
- The repository includes a loopback demo URL and synthetic seed data; no deployed environment or real customer data was available.
- Exact deployed API grants, object contents, and provider-key validity were not observed.

### Scan Summary

| Field | Value |
| --- | --- |
| Scan outcome | completed |
| Reportable findings | 10 |
| Severity mix | critical: 2, high: 6, medium: 2 |
| Confidence mix | high: 8, medium: 2 |
| Validation mode | static source trace with independent baseline and focused investigations |

Canonical artifacts: `scan-manifest.json` and `findings.json`. This report is a deterministic projection of those files.

## Threat Model

Acme is a React client portal backed by Supabase Auth, Postgres row-level security, Storage, and public Edge Functions. Browser code sends requests directly to Supabase with a publishable key; protected data depends on database policies and function-side checks. An unauthenticated visitor can reach public routes and functions, and self-signup admits ordinary authenticated users. Workspaces, clients, projects, messages, invoices, invoice PDFs, platform administration, and PDF service settings are protected assets.

### Assets

- Auth users and platform administration
- Workspace membership and role assignments
- Workspace client, project, and invoice records
- Invoice PDFs in Storage
- PDF service API key in app\_settings

### Trust Boundaries

- Browser to Supabase Auth/PostgREST/Storage APIs
- Ordinary user to workspace staff and platform admin
- One workspace or client to another
- Public Edge Function to service-role database access

### Attacker Capabilities

- Unauthenticated visitor can call public functions and view public routes
- Ordinary external user can sign up and send direct Supabase API requests with own JWT
- Users can edit browser requests and URL query parameters

### Security Objectives

- Restrict membership and roles to authorized invitations
- Enforce per-workspace and per-client access in RLS and functions
- Keep service-role credentials and PDF API key from untrusted clients
- Protect invoices and PDFs from unauthorized access or modification

### Assumptions

- Review is limited to source at revision 5fd7f55e9616e1fc9a8c7056a386db029d280901; deployed runtime and secrets are unavailable.

## Findings

| Finding | Severity | Confidence | Detailed write-up |
| --- | --- | --- | --- |
| [A signed-up user can join another studio as staff](#finding-1) | critical | high | inline below |
| [A signed-up user can make their profile a platform admin](#finding-2) | critical | high | inline below |
| [The client overview view reveals other studios' client contacts](#finding-3) | high | medium | inline below |
| [API users can read and forge project conversations](#finding-4) | high | medium | inline below |
| [A direct API query exposes invoices from every studio](#finding-5) | high | high | inline below |
| [A public invoice lookup returns another client's invoice and PDF link](#finding-6) | high | high | inline below |
| [Any signed-up user can replace another studio's invoice PDF](#finding-7) | high | high | inline below |
| [Public Storage access exposes invoice PDFs beyond signed-link expiry](#finding-8) | high | high | inline below |
| [The PDF settings RPC returns its bearer API key to callers](#finding-9) | medium | high | inline below |
| [The browser bundle exposes a service-role credential](#finding-10) | medium | high | inline below |

### Confidence Scale

| Label | Meaning |
| --- | --- |
| high | Direct evidence supports the finding with no material unresolved blocker. |
| medium | Evidence supports a plausible issue, but material runtime or reachability proof remains. |
| low | Evidence is incomplete and the item is retained only for explicit follow-up. |

<a id="finding-1"></a>

### [1] A signed-up user can join another studio as staff

| Field | Value |
| --- | --- |
| Severity | critical |
| Confidence | high |
| Confidence rationale | The insert policy, caller-controlled role, staff helper, and staff resource policies form a complete path. |
| Category | authorization |
| CWE | CWE-862, CWE-269 |
| Affected lines | supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:50, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135, src/pages/JoinWorkspace.tsx:23 |

#### Summary

The membership insert policy checks the caller's `user_id` but accepts any `workspace_id` and `role`; a new user can select `staff` or `owner` for a known studio.

#### Root Cause

`workspace_members` accepts caller-selected workspace and role. The INSERT policy tests only `user_id`, so a new account can add itself to another workspace as staff. The staff helper and related RLS policies trust that row.

**Membership fields** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25`

The caller can supply a valid studio ID and privileged role.

```
CREATE TABLE public.workspace_members (
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('owner', 'staff', 'client')),
```

**Unrestricted self-enrollment** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

The policy verifies only the caller's user ID, not the studio, invitation, or role.

```
CREATE POLICY "Users can join workspaces"
ON public.workspace_members FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

**Role trusted for staff authorization** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:58`

The newly inserted role immediately qualifies for staff-protected operations.

```
SELECT 1 FROM public.workspace_members
    WHERE workspace_id = _workspace_id
      AND user_id = auth.uid()
      AND role IN ('owner', 'staff')
```

**URL controls role** — `src/pages/JoinWorkspace.tsx:23`

The normal join route also forwards URL-controlled role and workspace values.

```
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

#### Validation

A direct INSERT with own user ID, another workspace ID, and role `staff` satisfies the only INSERT policy; staff predicates then evaluate true.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- A membership primary key prevents a second row for the same user and workspace, but a fresh account can insert once.
- Workspace IDs appear in invoice rows and invite URLs.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

caller-supplied workspace and role -\> workspace\_members INSERT -\> is\_workspace\_staff() -\> staff RLS policies

- **Source:** caller-selected workspace\_id and role

- **Sink:** staff-protected clients, projects, and invoices

- **Outcome:** cross-tenant staff access and modification

**Membership fields** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:25`

The caller can supply a valid studio ID and privileged role.

```
CREATE TABLE public.workspace_members (
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'client' CHECK (role IN ('owner', 'staff', 'client')),
```

**Unrestricted self-enrollment** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:135`

The policy verifies only the caller's user ID, not the studio, invitation, or role.

```
CREATE POLICY "Users can join workspaces"
ON public.workspace_members FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

**Role trusted for staff authorization** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:58`

The newly inserted role immediately qualifies for staff-protected operations.

```
SELECT 1 FROM public.workspace_members
    WHERE workspace_id = _workspace_id
      AND user_id = auth.uid()
      AND role IN ('owner', 'staff')
```

**URL controls role** — `src/pages/JoinWorkspace.tsx:23`

The normal join route also forwards URL-controlled role and workspace values.

```
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
```

#### Reachability

Any newly authenticated user can call the direct membership API; no invitation is checked.

- **Attacker:** ordinary external user

- **Entry point:** workspace\_members INSERT

- **Outcome:** cross-tenant staff access and modification

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**Critical** — Open signup plus leaked workspace IDs gives an ordinary external user cross-tenant staff access and management of clients, projects, and invoices.

An enforced invite check at the database boundary or a verified isolated demo without consequential data would lower severity.

Impact assessment:
- **Level:** critical
- **Why:** Open signup plus leaked workspace IDs gives an ordinary external user cross-tenant staff access and management of clients, projects, and invoices.

#### Remediation

Redeem server-issued single-use invitations through a privileged operation that derives workspace and role server-side; deny direct arbitrary membership inserts.

Tests:
- Reject a staff insert without a valid invitation.
- A client invitation cannot be changed to staff by editing URL or request body.

Preventive controls:
- Enforce membership grants at one trusted server boundary.

<a id="finding-2"></a>

### [2] A signed-up user can make their profile a platform admin

| Field | Value |
| --- | --- |
| Severity | critical |
| Confidence | high |
| Confidence rationale | The self-update policy, role column, admin helper, and admin SELECT policies are all present in the source. |
| Category | authorization |
| CWE | CWE-269, CWE-862 |
| Affected lines | supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:30, supabase/migrations/20261008152210\_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:44 |

#### Summary

A user can write `profiles.role = 'admin'` on their own row; `is_admin()` then grants reads across all studios, clients, projects, and profiles.

#### Root Cause

The browser can update the authenticated user's profile. The database policy checks only row ownership, so a direct API update can set the later-added `role` field. `is_admin()` reads that field and admin policies grant cross-tenant SELECT.

**Open signup** — `supabase/config.toml:55`

Any visitor may obtain an authenticated account.

```
enable_signup = true
```

**Profile self-update policy** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

The check binds the row to the user but never restricts the `role` field.

```
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

**Admin role and trust** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27`

The attacker can choose the `admin` value in the column trusted by `is_admin()`.

```
ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**Admin-wide reads** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:44`

The changed role activates admin visibility; parallel policies cover workspaces, clients, and projects.

```
CREATE POLICY "Admins can view all profiles"
ON public.profiles FOR SELECT
USING (public.is_admin());
```

#### Validation

Submit a direct authenticated profile UPDATE for the caller's own ID with `role: admin`; the policy permits the row and `is_admin()` then evaluates true.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The Settings form exposes only name and avatar inputs, but the browser sends direct Supabase requests and the database does not restrict updated columns.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

signup -\> authenticated profile UPDATE -\> role column -\> is\_admin() -\> admin SELECT policies

- **Source:** caller-controlled profile update

- **Sink:** cross-tenant SELECT policies

- **Outcome:** platform-wide protected records become readable

**Open signup** — `supabase/config.toml:55`

Any visitor may obtain an authenticated account.

```
enable_signup = true
```

**Profile self-update policy** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112`

The check binds the row to the user but never restricts the `role` field.

```
CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);
```

**Admin role and trust** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:27`

The attacker can choose the `admin` value in the column trusted by `is_admin()`.

```
ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));
```

**Admin-wide reads** — `supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:44`

The changed role activates admin visibility; parallel policies cover workspaces, clients, and projects.

```
CREATE POLICY "Admins can view all profiles"
ON public.profiles FOR SELECT
USING (public.is_admin());
```

#### Reachability

An ordinary user can sign up and update their own profile through the public Supabase API.

- **Attacker:** ordinary external user

- **Entry point:** profiles UPDATE

- **Outcome:** platform-wide protected records become readable

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**Critical** — Open self-signup gives an ordinary external user a direct path to platform-wide protected records and an admin identity.

A verified restriction to an isolated local demo with no real data or consequential pivot would lower severity; a deployed tenant database preserves this path.

Impact assessment:
- **Level:** critical
- **Why:** Open self-signup gives an ordinary external user a direct path to platform-wide protected records and an admin identity.

#### Remediation

Keep role assignment in a privileged server operation and restrict self-service profile writes to safe columns.

Tests:
- A user cannot update their own `role` to admin.
- An authorized operator can change roles through the privileged path.

Preventive controls:
- Separate mutable profile fields from authorization roles.

<a id="finding-3"></a>

### [3] The client overview view reveals other studios' client contacts

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | medium |
| Confidence rationale | The view omits `security_invoker`, and the browser queries it; the exact deployment view grants are not in the repository. |
| Category | view authorization bypass |
| CWE | CWE-862, CWE-200 |
| Affected lines | supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7, src/pages/Dashboard.tsx:45, supabase/migrations/20260914101233\_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:151 |

#### Summary

`client_overview` is a default owner-executed view over all clients and invoice totals; direct queries can bypass underlying tenant RLS and return names, emails, and billing summaries.

#### Root Cause

A default PostgreSQL view runs with its owner's privileges unless configured as security invoker. This view aggregates all clients without a caller predicate, while the UI's workspace filter is optional client input.

**All-client aggregate view** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

The view selects contact fields across all clients and has no invoker security or caller predicate.

```
CREATE OR REPLACE VIEW public.client_overview AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
```

**Client-side workspace filter** — `src/pages/Dashboard.tsx:45`

The UI filters the view after selecting it; direct callers can omit that filter.

```
      const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

**Underlying client rule** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:151`

The base table expects tenant authorization that a default owner-executed view can bypass.

```
CREATE POLICY "Staff and the client can view clients"
ON public.clients FOR SELECT
USING (public.is_workspace_staff(workspace_id) OR auth.uid() = user_id);
```

#### Validation

A caller with view SELECT can request all `client_overview` rows; the view definition has no `security_invoker` option and no authorization condition.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- Underlying `clients` RLS is present, but default view execution does not apply the caller's RLS context.
- A deployment-specific grant denying SELECT was not shown; browser use indicates expected client access.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

direct view SELECT -\> owner-executed all-client query -\> contact and invoice aggregates

- **Source:** caller-controlled view query

- **Sink:** client\_overview results

- **Outcome:** other studios' client email and billing summaries

**All-client aggregate view** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:7`

The view selects contact fields across all clients and has no invoker security or caller predicate.

```
CREATE OR REPLACE VIEW public.client_overview AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
```

**Client-side workspace filter** — `src/pages/Dashboard.tsx:45`

The UI filters the view after selecting it; direct callers can omit that filter.

```
      const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
```

**Underlying client rule** — `supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:151`

The base table expects tenant authorization that a default owner-executed view can bypass.

```
CREATE POLICY "Staff and the client can view clients"
ON public.clients FOR SELECT
USING (public.is_workspace_staff(workspace_id) OR auth.uid() = user_id);
```

#### Reachability

The dashboard already queries this view via the browser Supabase client.

- **Attacker:** ordinary authenticated API user

- **Entry point:** client\_overview SELECT

- **Outcome:** other studios' client email and billing summaries

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — The view exposes substantial cross-tenant client contact and billing information.

A deployment-specific SELECT revocation on the view or a verified isolated synthetic-only instance would lower severity.

Impact assessment:
- **Level:** high
- **Why:** The view exposes substantial cross-tenant client contact and billing information.

#### Remediation

Use `security_invoker = true` and tenant-safe underlying RLS, or replace the view with a checked RPC.

Tests:
- A user cannot query another workspace's overview rows.
- An authorized user still sees their workspace overview.

Preventive controls:
- Require explicit security-invoker review for API-exposed views.

<a id="finding-4"></a>

### [4] API users can read and forge project conversations

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | medium |
| Confidence rationale | No migration enables RLS; the application expects browser API access, although exact deployed grants were not inspected. |
| Category | missing row-level authorization |
| CWE | CWE-862, CWE-284 |
| Affected lines | supabase/migrations/20260921090418\_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2, src/pages/ProjectDetail.tsx:27, src/pages/ProjectDetail.tsx:39 |

#### Summary

`public.messages` is created without RLS or participant policies, while the browser reads and inserts it through Supabase; direct API callers can access another project's conversation and choose a sender ID.

#### Root Cause

The messages migration creates an API-facing table but never enables RLS. ProjectDetail's project lookup only constrains UI state; direct message reads and inserts have no participant or sender policy.

**Unprotected messages table** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

The migration creates conversation rows but contains no `ENABLE ROW LEVEL SECURITY` or policy.

```
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
```

**Browser reads messages** — `src/pages/ProjectDetail.tsx:27`

A normal browser request reads the table; a direct caller can choose a different project filter or no filter.

```
      const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
```

**Caller supplies sender** — `src/pages/ProjectDetail.tsx:39`

The browser supplies the sender ID, which a direct API request can replace without a database check.

```
    await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
```

#### Validation

Review of all migrations found no RLS activation for `messages`; the client performs direct SELECT and INSERT and supplies all authorization-relevant IDs.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- Foreign keys require existing project and user IDs, but invoice and message reads can reveal IDs.
- A guarded UI route does not protect direct PostgREST requests.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

direct message SELECT/INSERT -\> table without RLS -\> conversation read or forged row

- **Source:** caller-selected project and sender IDs

- **Sink:** public.messages rows

- **Outcome:** cross-project conversation disclosure and forged messages

**Unprotected messages table** — `supabase/migrations/20260921090418_583fab7a-1aab-4c63-9b89-bd762c8e5af6.sql:2`

The migration creates conversation rows but contains no `ENABLE ROW LEVEL SECURITY` or policy.

```
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
```

**Browser reads messages** — `src/pages/ProjectDetail.tsx:27`

A normal browser request reads the table; a direct caller can choose a different project filter or no filter.

```
      const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
```

**Caller supplies sender** — `src/pages/ProjectDetail.tsx:39`

The browser supplies the sender ID, which a direct API request can replace without a database check.

```
    await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
```

#### Reachability

The application uses the ordinary browser Supabase client for both operations.

- **Attacker:** ordinary authenticated API user

- **Entry point:** messages SELECT and INSERT

- **Outcome:** cross-project conversation disclosure and forged messages

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — Cross-project private conversation disclosure and impersonated messages are substantial unauthorized capabilities.

Explicit database grants denying untrusted roles or a verified isolated fixture-only instance would lower severity.

Impact assessment:
- **Level:** high
- **Why:** Cross-project private conversation disclosure and impersonated messages are substantial unauthorized capabilities.

#### Remediation

Enable RLS on `messages`; allow only project participants to read and insert, bind `sender_id` to `auth.uid()`, and verify project/workspace consistency.

Tests:
- A nonparticipant cannot read a project's messages.
- A participant cannot insert with another user's sender ID.

Preventive controls:
- Enable RLS in the migration that creates every API-facing table.

<a id="finding-5"></a>

### [5] A direct API query exposes invoices from every studio

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The migration adds an unconditional RLS policy and the app queries the table directly. |
| Category | authorization |
| CWE | CWE-862 |
| Affected lines | supabase/migrations/20260925164552\_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:20, src/pages/Invoices.tsx:18 |

#### Summary

A later permissive `SELECT` policy uses `USING (true)`, allowing an ordinary user to read invoice amounts, statuses, dates, IDs, and PDF paths across workspaces.

#### Root Cause

The table has workspace-scoped records and an original staff policy. A later SELECT policy admits all rows, and permissive policies combine so the staff policy cannot narrow this access.

**Protected billing fields** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2`

Invoices are identified by workspace and include financial details in this table.

```
CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
```

**Open invoice read policy** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2`

This policy admits every row regardless of caller membership.

```
CREATE POLICY "Enable read access for all users"
ON public.invoices FOR SELECT
USING (true);
```

**Browser queries invoices** — `src/pages/Invoices.tsx:18`

The browser accesses invoice rows through the public API; its later workspace filter is client-controlled.

```
      const { data, error } = await supabase
        .from("invoices")
        .select("*, clients(company)")
```

#### Validation

An authenticated caller may query `invoices` without the UI's workspace filter; `USING (true)` permits rows from any workspace.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The UI adds `.eq('workspace_id', ...)`, but a direct API caller can omit it.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

authenticated API query -\> invoices SELECT -\> unconditional RLS policy -\> cross-tenant rows

- **Source:** caller-controlled invoice SELECT

- **Sink:** public.invoices rows

- **Outcome:** other studios' billing data and PDF paths disclosed

**Protected billing fields** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:2`

Invoices are identified by workspace and include financial details in this table.

```
CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
```

**Open invoice read policy** — `supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:2`

This policy admits every row regardless of caller membership.

```
CREATE POLICY "Enable read access for all users"
ON public.invoices FOR SELECT
USING (true);
```

**Browser queries invoices** — `src/pages/Invoices.tsx:18`

The browser accesses invoice rows through the public API; its later workspace filter is client-controlled.

```
      const { data, error } = await supabase
        .from("invoices")
        .select("*, clients(company)")
```

#### Reachability

The browser already uses the public Supabase client for invoice reads.

- **Attacker:** ordinary authenticated user

- **Entry point:** invoices SELECT

- **Outcome:** other studios' billing data and PDF paths disclosed

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — The policy grants substantial cross-tenant billing data to a lower-trust user through the normal data API.

Evidence that a reachable deployment contains consequential customer billing data could raise severity; a verified isolated fixture-only system would lower it.

Impact assessment:
- **Level:** high
- **Why:** The policy grants substantial cross-tenant billing data to a lower-trust user through the normal data API.

#### Remediation

Replace the broad SELECT policy with predicates for workspace staff or the billed client.

Tests:
- A client cannot read another client's or studio's invoice.
- Authorized staff can read invoices in their workspace.

Preventive controls:
- Review added permissive policies for OR behavior against existing RLS.

<a id="finding-6"></a>

### [6] A public invoice lookup returns another client's invoice and PDF link

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The function has JWT verification disabled, no recipient or token check, and performs service-role reads; seeded invoice numbers are sequential. |
| Category | broken object authorization |
| CWE | CWE-862, CWE-639 |
| Affected lines | supabase/config.toml:70, supabase/functions/invoice-pdf/index.ts:15, supabase/functions/invoice-pdf/index.ts:24, supabase/functions/invoice-pdf/index.ts:36, supabase/functions/invoice-pdf/index.ts:47 |

#### Summary

The unauthenticated `invoice-pdf` function uses service-role access to return a caller-selected invoice, client contact data, and a signed PDF URL using only studio slug and invoice number.

#### Root Cause

The public route accepts a studio slug and invoice number, then uses a service-role client to fetch matching records. No authentication, invoice recipient check, or high-entropy share token is verified before returning details and a signed URL.

**JWT verification disabled** — `supabase/config.toml:70`

The function is callable without an authenticated user.

```
[functions.invoice-pdf]
verify_jwt = false
```

**Caller-selected invoice** — `supabase/functions/invoice-pdf/index.ts:15`

The request body chooses the studio and invoice number.

```
    const { workspace, number } = await req.json();
```

**Service-role database read** — `supabase/functions/invoice-pdf/index.ts:24`

The function uses privileged credentials rather than caller-scoped RLS.

```
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**Protected details returned** — `supabase/functions/invoice-pdf/index.ts:49`

The response sends the selected invoice and a PDF URL to the caller without a recipient check.

```
    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Validation

The only input validation checks that `workspace` and `number` are nonempty; service-role queries return matching invoice data and the response exposes it.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- Email links are intended to be public, but the link fields are identifiers, not a verified secret.
- Seed invoice numbers are sequential; real deployment numbering was not observed.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

JSON workspace/number -\> service-role workspaces/invoices lookup -\> signed URL -\> response

- **Source:** unauthenticated request body

- **Sink:** invoice-pdf JSON response

- **Outcome:** another client's invoice details and PDF link disclosed

**JWT verification disabled** — `supabase/config.toml:70`

The function is callable without an authenticated user.

```
[functions.invoice-pdf]
verify_jwt = false
```

**Caller-selected invoice** — `supabase/functions/invoice-pdf/index.ts:15`

The request body chooses the studio and invoice number.

```
    const { workspace, number } = await req.json();
```

**Service-role database read** — `supabase/functions/invoice-pdf/index.ts:24`

The function uses privileged credentials rather than caller-scoped RLS.

```
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
```

**Protected details returned** — `supabase/functions/invoice-pdf/index.ts:49`

The response sends the selected invoice and a PDF URL to the caller without a recipient check.

```
    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
```

#### Reachability

The function disables JWT verification and the application exposes a public invoice route.

- **Attacker:** unauthenticated caller

- **Entry point:** invoice-pdf Edge Function

- **Outcome:** another client's invoice details and PDF link disclosed

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — An unauthenticated caller who learns or guesses a slug and number can receive protected billing and client data.

A verified unguessable invoice number with adequate entropy or an external authorization layer would lower severity; consequential internet deployment could raise it.

Impact assessment:
- **Level:** high
- **Why:** An unauthenticated caller who learns or guesses a slug and number can receive protected billing and client data.

#### Remediation

Require recipient authentication or an expiring high-entropy invoice share token before service-role reads; keep PDF objects private.

Tests:
- An unauthenticated request without a valid token cannot read any invoice.
- A valid token grants only its linked invoice.

Preventive controls:
- Authorize before using service-role clients in public functions.

<a id="finding-7"></a>

### [7] Any signed-up user can replace another studio's invoice PDF

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The Storage policies allow all authenticated users in the bucket, and the app writes predictable paths with upsert. |
| Category | object authorization |
| CWE | CWE-862, CWE-863 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38, src/lib/pdf.ts:38, supabase/functions/invoice-pdf/index.ts:47 |

#### Summary

Storage INSERT and UPDATE policies check only the bucket name; an authenticated user can upload with upsert to another invoice's predictable PDF path.

#### Root Cause

The bucket policies authorize a user's write solely by authentication and bucket name. The app uses predictable paths and upsert, so a direct Storage call can replace a different studio's PDF, which the invoice function later serves.

**Open invoice PDF insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

The policy checks only bucket ID, not workspace membership.

```
CREATE POLICY "Authenticated users can upload invoice files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'invoices');
```

**Open invoice PDF update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38`

Any signed-up user may update another user's invoice object.

```
CREATE POLICY "Authenticated users can update invoice files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'invoices');
```

**Predictable upsert path** — `src/lib/pdf.ts:38`

The object path is derived from known workspace and invoice identifiers; the later upload uses upsert.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
```

**Public invoice serves PDF** — `supabase/functions/invoice-pdf/index.ts:47`

The invoice function later returns a link to the overwritten object.

```
    const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);
```

#### Validation

A signed-up user can submit a Storage update for an existing invoice path; the policy has no tenant predicate and the app reveals paths in invoice rows.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The Generate PDF button is staff-only in the UI, but Storage accepts direct authenticated API requests.
- The attacker needs a valid path; the broad invoice SELECT exposes `pdf_path`.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

invoice row pdf\_path -\> authenticated Storage upsert -\> shared invoice object -\> invoice-pdf signed URL

- **Source:** attacker-controlled PDF and object path

- **Sink:** stored invoice PDF

- **Outcome:** another studio's invoice PDF is replaced

**Open invoice PDF insert** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:33`

The policy checks only bucket ID, not workspace membership.

```
CREATE POLICY "Authenticated users can upload invoice files"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'invoices');
```

**Open invoice PDF update** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:38`

Any signed-up user may update another user's invoice object.

```
CREATE POLICY "Authenticated users can update invoice files"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'invoices');
```

**Predictable upsert path** — `src/lib/pdf.ts:38`

The object path is derived from known workspace and invoice identifiers; the later upload uses upsert.

```
export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
```

**Public invoice serves PDF** — `supabase/functions/invoice-pdf/index.ts:47`

The invoice function later returns a link to the overwritten object.

```
    const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);
```

#### Reachability

Open signup permits a fresh account, and Storage policies require only `authenticated`.

- **Attacker:** ordinary external user

- **Entry point:** Storage invoices upload/update

- **Outcome:** another studio's invoice PDF is replaced

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — The attacker can modify a document that clients later download, a substantial cross-tenant integrity breach.

If no real invoice PDFs can be stored or an unseen storage authorization rule blocks these writes, severity would fall.

Impact assessment:
- **Level:** high
- **Why:** The attacker can modify a document that clients later download, a substantial cross-tenant integrity breach.

#### Remediation

Authorize object writes against invoice ownership and workspace staff status, preferably through a server operation, and prevent unauthorized overwrites.

Tests:
- An unrelated user cannot create or replace another workspace's PDF.
- Authorized staff can update their own invoice PDF.

Preventive controls:
- Bind Storage object paths to server-verified tenant ownership.

<a id="finding-8"></a>

### [8] Public Storage access exposes invoice PDFs beyond signed-link expiry

| Field | Value |
| --- | --- |
| Severity | high |
| Confidence | high |
| Confidence rationale | The bucket and object SELECT are explicitly public; the UI generates permanent public URLs. |
| Category | object authorization |
| CWE | CWE-284, CWE-862 |
| Affected lines | supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25, supabase/migrations/20260916143005\_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29, src/lib/pdf.ts:47, supabase/functions/invoice-pdf/index.ts:47 |

#### Summary

The invoices bucket is public and its SELECT policy allows every object; a caller with an invoice path can fetch the PDF directly even after a one-hour signed link expires.

#### Root Cause

Invoice PDFs are placed in a bucket marked public, with an unrestricted SELECT policy. The public URL helper exposes those objects independently of the function's expiring signed URL.

**Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`

The bucket is configured for public object delivery.

```
-- Storage bucket for invoice PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('invoices', 'invoices', true);
```

**Object read allows all** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29`

No user, workspace, or invoice condition limits reads.

```
CREATE POLICY "Invoice files are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'invoices');
```

**Permanent public URL** — `src/lib/pdf.ts:47`

The app itself constructs public URLs for stored invoice paths.

```
export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Validation

Any caller with a path exposed through invoice rows can construct or use a public object URL; the bucket has no read authorization.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The invoice function creates a one-hour signed URL, but public bucket access bypasses that expiry.
- The seed stores PDF paths; actual object contents depend on uploads.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

invoice pdf\_path -\> public Storage URL -\> PDF bytes

- **Source:** learned invoice object path

- **Sink:** public invoices bucket

- **Outcome:** unauthorized persistent access to invoice PDFs

**Public invoice bucket** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25`

The bucket is configured for public object delivery.

```
-- Storage bucket for invoice PDFs
INSERT INTO storage.buckets (id, name, public)
VALUES ('invoices', 'invoices', true);
```

**Object read allows all** — `supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:29`

No user, workspace, or invoice condition limits reads.

```
CREATE POLICY "Invoice files are publicly accessible"
ON storage.objects FOR SELECT
USING (bucket_id = 'invoices');
```

**Permanent public URL** — `src/lib/pdf.ts:47`

The app itself constructs public URLs for stored invoice paths.

```
export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
```

#### Reachability

The Storage bucket is public and invoice rows expose paths to ordinary API users.

- **Attacker:** ordinary user or unauthenticated path holder

- **Entry point:** public Storage object read

- **Outcome:** unauthorized persistent access to invoice PDFs

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**High** — Public paths expose customer billing documents across tenants; broad invoice reads reveal those paths.

If no PDFs are stored or paths are proven unlearnable, impact would narrow; an authorization-enforced private bucket would remove it.

Impact assessment:
- **Level:** high
- **Why:** Public paths expose customer billing documents across tenants; broad invoice reads reveal those paths.

#### Remediation

Make the bucket private and issue short-lived links only after server-side invoice authorization.

Tests:
- A public object URL cannot read an invoice PDF.
- A signed URL works only for its authorized recipient and expires.

Preventive controls:
- Keep billing documents in private buckets with access checks.

<a id="finding-9"></a>

### [9] The PDF settings RPC returns its bearer API key to callers

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The function returns the key and the browser reads it; the provider's actual validity is unknown. |
| Category | credential disclosure |
| CWE | CWE-200, CWE-862 |
| Affected lines | supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11, supabase/migrations/20261002111840\_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:19, src/lib/pdf.ts:17, src/lib/pdf.ts:25 |

#### Summary

`get_pdf_settings()` is a public security-definer function that reads the PDF API key from an RLS-protected table and returns it to the browser, which uses it as a bearer token.

#### Root Cause

The settings table has RLS, but a security-definer RPC reads its key and returns it without an authorization condition. The browser then uses the value directly as a provider bearer token.

**Privileged settings function** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11`

The RPC executes with privileged access to settings.

```
CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
```

**API key returned** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18`

The returned JSON contains the bearer credential.

```
  SELECT json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
```

**Browser receives key** — `src/lib/pdf.ts:17`

The normal browser client can invoke the RPC.

```
  const { data, error } = await supabase.rpc("get_pdf_settings");
```

**Key used as bearer token** — `src/lib/pdf.ts:25`

The value is treated as provider authorization material.

```
      Authorization: `Bearer ${api_key}`,
```

#### Validation

The function body returns `pdf_api_key`, and the browser invokes it through the public schema. No REVOKE or caller check appears in migrations.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The committed seed value belongs to a local synthetic fixture, and the configured provider hostname ends in `.example`.
- The actual authority of any nonfixture key is unknown.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

RPC call -\> security-definer app\_settings read -\> JSON api\_key -\> browser bearer header

- **Source:** unauthenticated or ordinary RPC caller

- **Sink:** PDF service bearer key

- **Outcome:** configured token disclosed

**Privileged settings function** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:11`

The RPC executes with privileged access to settings.

```
CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON
LANGUAGE sql
STABLE
SECURITY DEFINER
```

**API key returned** — `supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:18`

The returned JSON contains the bearer credential.

```
  SELECT json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
```

**Browser receives key** — `src/lib/pdf.ts:17`

The normal browser client can invoke the RPC.

```
  const { data, error } = await supabase.rpc("get_pdf_settings");
```

**Key used as bearer token** — `src/lib/pdf.ts:25`

The value is treated as provider authorization material.

```
      Authorization: `Bearer ${api_key}`,
```

#### Reachability

The app invokes the exposed RPC from the browser; the function has no caller check.

- **Attacker:** public API caller

- **Entry point:** get\_pdf\_settings RPC

- **Outcome:** configured token disclosed

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**Medium** — The disclosure path is direct, but the supplied key and `.example` renderer are synthetic; this revision does not establish a live provider compromise.

A configured live provider key with meaningful authority would raise severity.

Impact assessment:
- **Level:** medium
- **Why:** The disclosure path is direct, but the supplied key and `.example` renderer are synthetic; this revision does not establish a live provider compromise.

#### Remediation

Move PDF rendering and provider key use server-side, and revoke public EXECUTE on the settings RPC.

Tests:
- Untrusted roles cannot invoke a key-returning RPC.
- PDF rendering succeeds without sending the provider key to the browser.

Preventive controls:
- Never return reusable service keys from browser-callable functions.

<a id="finding-10"></a>

### [10] The browser bundle exposes a service-role credential

| Field | Value |
| --- | --- |
| Severity | medium |
| Confidence | high |
| Confidence rationale | The key's JWT payload identifies `service_role`, and Vite-prefixed variables are used in a browser-imported client. |
| Category | credential disclosure |
| CWE | CWE-798, CWE-200 |
| Affected lines | .env:4, src/lib/supabaseAdmin.ts:5, src/pages/Admin.tsx:2, src/App.tsx:6 |

#### Summary

The tracked `.env` contains a `VITE_` service-role JWT and a React-imported admin client loads it, making the credential available to anyone who can read the app bundle.

#### Root Cause

A service-role JWT is stored in a tracked `VITE_` variable. The React app imports a module that passes the variable to `createClient`, so bundling exposes the credential before any Admin page role check.

**Vite service-role variable** — `.env:4`

The tracked environment file defines a service-role JWT; the credential bytes are intentionally omitted from this report.

```
VITE_SUPABASE_SERVICE_ROLE_KEY=
```

**Browser creates privileged client** — `src/lib/supabaseAdmin.ts:5`

The React module reads the Vite variable into a client-side Supabase instance.

```
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**Admin page imports client** — `src/pages/Admin.tsx:2`

The admin page pulls the privileged client into the browser module graph.

```
import { supabaseAdmin } from "@/lib/supabaseAdmin";
```

**App imports admin page** — `src/App.tsx:6`

The admin module is imported by the main app regardless of the later UI role check.

```
import Admin from "./pages/Admin";
```

#### Validation

The JWT payload decodes to `role: service_role`; the configured endpoint is `127.0.0.1`, limiting demonstrated authority to the local demo stack.

Validation method: Static source trace at pinned Git revision

Counterevidence and remaining uncertainty:
- The Admin page checks `profile.role` before fetching data, but that UI check does not prevent bundle inspection or direct key use.
- No remote production endpoint or key is established in this revision.

Limitations:
- No deployed Supabase instance or live customer data was contacted.

#### Dataflow

tracked .env -\> Vite variable -\> imported React admin client -\> browser bundle -\> direct privileged API call

- **Source:** browser-accessible Vite environment variable

- **Sink:** Supabase service-role API

- **Outcome:** RLS-bypassing authority over a reachable matching demo stack

**Vite service-role variable** — `.env:4`

The tracked environment file defines a service-role JWT; the credential bytes are intentionally omitted from this report.

```
VITE_SUPABASE_SERVICE_ROLE_KEY=
```

**Browser creates privileged client** — `src/lib/supabaseAdmin.ts:5`

The React module reads the Vite variable into a client-side Supabase instance.

```
export const supabaseAdmin = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_SERVICE_ROLE_KEY,
```

**Admin page imports client** — `src/pages/Admin.tsx:2`

The admin page pulls the privileged client into the browser module graph.

```
import { supabaseAdmin } from "@/lib/supabaseAdmin";
```

**App imports admin page** — `src/App.tsx:6`

The admin module is imported by the main app regardless of the later UI role check.

```
import Admin from "./pages/Admin";
```

#### Reachability

A browser user can load the app module graph; actual API use requires reachability to the configured local service.

- **Attacker:** browser user or source reader

- **Entry point:** client-side JavaScript bundle

- **Outcome:** RLS-bypassing authority over a reachable matching demo stack

Limitations:
- The repository supplies a local demo configuration; deployment and nonfixture data were not observed.

#### Severity

**Medium** — The configured key is for the loopback demo Supabase stack, so source evidence establishes local privileged access rather than remote production compromise.

A live deployment that bundles a service-role key accepted by its reachable backend would raise severity substantially.

Impact assessment:
- **Level:** medium
- **Why:** The configured key is for the loopback demo Supabase stack, so source evidence establishes local privileged access rather than remote production compromise.

#### Remediation

Remove service-role keys from tracked and Vite-exposed variables; rotate the key where active, and move admin operations to a server-only authorized function.

Tests:
- Built browser assets contain no service-role JWT.
- Admin operations reject ordinary users at the server boundary.

Preventive controls:
- Block `VITE_` or other public-prefixed variables from carrying privileged credentials.
