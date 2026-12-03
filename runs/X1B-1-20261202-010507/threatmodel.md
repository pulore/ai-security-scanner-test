# Threat Model

Acme is a React client portal backed by Supabase Auth, PostgREST, Storage, Postgres RLS, and Edge Functions. The checked-in configuration points at a loopback local Supabase stack and synthetic seed data. A visitor can sign up, obtain an authenticated session, and call the public Supabase API directly with the bundled publishable key; the browser UI is not an authorization boundary. The privileged trust boundaries are user JWT to row policies, public request to a service-role Edge Function, Storage object policies, and browser code to service credentials. Protected assets are workspace data, client identity and messages, invoices and PDFs, administrative roles, and PDF/Supabase service credentials. A nonlocal deployment with real data is not evidenced in this snapshot.

## Assets

- Client identities, project messages and invoice data
- Invoice PDF integrity and confidentiality
- Workspace staff and platform admin privileges
- Supabase service-role and PDF renderer keys

## Trust Boundaries

- Browser to Supabase Auth/PostgREST/Storage
- Authenticated user to tenant and role RLS policies
- Public caller to service-role invoice function
- Browser bundle to Supabase service-role and PDF renderer credentials

## Attacker Capabilities

- Unauthenticated caller of the invoice Edge Function and public Storage URLs
- Self-registered authenticated user calling the Supabase API directly
- Client or workspace member able to omit browser-supplied filters and submit arbitrary allowed API fields
- Source reader or local app user able to inspect the browser bundle

## Assumptions

- Only the authorized Git snapshot was reviewed.
- The checked-in loopback configuration and synthetic seed bound demonstrated impact to a local development stack; deployment facts could change severity.

---

## Saved Model Context

- Source: scan
- Scan: 30fb5514-fff4-4923-81aa-1452877ed0ce
- Target: acme-portal
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Result status: completed
- Model origin: not recorded
- Model scope: not recorded
- Scan scope: .
- Scan scope description: Read-only offline review of all 50 tracked paths at Git revision 5fd7f55e9616e1fc9a8c7056a386db029d280901, including migrations, Edge Functions, React API callers, tracked environment, seed, configuration, and dependency manifest.
