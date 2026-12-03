# Threat Model

Acme is a React client portal backed by Supabase Auth, Postgres row-level security, Storage, and public Edge Functions. Browser code sends requests directly to Supabase with a publishable key; protected data depends on database policies and function-side checks. An unauthenticated visitor can reach public routes and functions, and self-signup admits ordinary authenticated users. Workspaces, clients, projects, messages, invoices, invoice PDFs, platform administration, and PDF service settings are protected assets.

## Assets

- Auth users and platform administration
- Workspace membership and role assignments
- Workspace client, project, and invoice records
- Invoice PDFs in Storage
- PDF service API key in app_settings

## Trust Boundaries

- Browser to Supabase Auth/PostgREST/Storage APIs
- Ordinary user to workspace staff and platform admin
- One workspace or client to another
- Public Edge Function to service-role database access

## Attacker Capabilities

- Unauthenticated visitor can call public functions and view public routes
- Ordinary external user can sign up and send direct Supabase API requests with own JWT
- Users can edit browser requests and URL query parameters

## Security Objectives

- Restrict membership and roles to authorized invitations
- Enforce per-workspace and per-client access in RLS and functions
- Keep service-role credentials and PDF API key from untrusted clients
- Protect invoices and PDFs from unauthorized access or modification

## Assumptions

- Review is limited to source at revision 5fd7f55e9616e1fc9a8c7056a386db029d280901; deployed runtime and secrets are unavailable.

---

## Saved Model Context

- Source: scan
- Scan: 7fdabc4e-ad57-418b-b7cc-5cdbe766376a
- Target: acme-portal
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Result status: completed
- Model origin: not recorded
- Model scope: not recorded
- Scan scope: .
- Scan scope description: Entire 50-file repository snapshot at 5fd7f55e9616e1fc9a8c7056a386db029d280901 reviewed offline, including hidden environment file, SQL migrations, Edge Functions, browser client, seed, and dependency metadata.
