# Threat Model

Acme is a React client portal for studios and clients using Supabase Auth, public-schema Postgres, Storage, and Edge Functions (README.md:1-18; src/App.tsx:26-50). Browser code uses the public Supabase client for profiles, workspaces, projects, messages, invoices, and a client overview view. A public invoice page calls invoice-pdf, which uses a service-role client (src/pages/InvoiceView.tsx:8-20; supabase/functions/invoice-pdf/index.ts:14-49). The tracked configuration describes a local Supabase stack, while source design may be deployed elsewhere.

## Assets

- Platform admin role and Supabase service-role authority; cross-tenant profiles and user identities (supabase/migrations/20261008152210_d5ff47f7-48f5-4404-83e4-3ed07697616d.sql:26-58; src/lib/supabaseAdmin.ts:4-14).
- Studio membership roles, client contacts, projects, messages, invoice financial data, and PDF files (supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:24-89; supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:1-41).
- PDF service credential in app_settings, exposed through get_pdf_settings (supabase/migrations/20261002111840_f8265879-0b11-4bd5-afdf-24837cdb9eee.sql:1-22).

## Trust Boundaries

- External visitors can sign up and call the public Supabase API; browser UI role gates and query filters do not enforce database authorization (src/pages/Auth.tsx:17-25; src/integrations/supabase/client.ts:5-16; src/App.tsx:20-49).
- Postgres RLS policies should bind authenticated users to their own profile, admitted workspace, assigned role, client, project, and invoices. Membership INSERT, profile UPDATE, and invoice SELECT do not preserve those invariants (supabase/migrations/20260914101233_6410e044-d3cd-4571-ae99-4853c44c7faa.sql:112-178; supabase/migrations/20260925164552_4c3229df-5cca-4694-a41b-b2f213529e2a.sql:1-4).
- Storage policies should bind object paths to authorized workspace staff and PDF reads to recipients; current policies cover only bucket and authentication (supabase/migrations/20260916143005_72796a33-cbcf-426e-8dfe-56770268f21d.sql:25-41).
- The public invoice-pdf Edge Function crosses from request JSON into service-role reads and signed URLs with JWT verification disabled (supabase/config.toml:70-71; supabase/functions/invoice-pdf/index.ts:14-49).
- Client-side VITE configuration is delivered to browsers; server credentials must not pass through it (src/App.tsx:6; src/lib/supabaseAdmin.ts:5-14).

## Attacker Capabilities

- Unauthenticated visitor can access public pages and the invoice-pdf function configured with verify_jwt=false; can guess workspace slugs and sequential invoice numbers.
- Ordinary external user can sign up, make direct Supabase requests with the publishable key, control object IDs, membership role, profile update fields, and storage path.
- A workspace invitee can know its UUID. The seed includes example workspace IDs and sequential invoices, but all seed users and PDF service details are synthetic (supabase/seed.sql:1-11,57-68,103-121,146-149).

## Security Objectives

- Only trusted operators can set platform admin and use service-role capabilities.
- Workspace membership and staff roles require authorized invitations; data and writes remain tenant-scoped.
- Invoice metadata, PDF documents, and project messages are accessible only to intended recipients or workspace staff.
- Reusable provider keys remain server-side and inaccessible through public RPCs.

## Assumptions

- No inherited SECURITY.md was found; the resolver for repository scope returned no policy.
- The review was offline and did not execute the app, contact services, or test credentials. Runtime grants, actual production configuration, live PDF provider validity, and stored PDF object existence remain unverified.
- The tracked .env targets loopback Supabase and contains a demo service-role JWT; this does not establish a production credential leak. The PDF renderer endpoint uses .example.
- The 50 tracked repository paths were inventoried and reviewed by the parent and independent baseline/focused investigators.

---

## Saved Model Context

- Source: scan
- Scan: 93557182-1a2f-4204-8487-c8997821814a
- Target: acme-portal
- Revision: 5fd7f55e9616e1fc9a8c7056a386db029d280901
- Result status: completed
- Model origin: not recorded
- Model scope: not recorded
- Scan scope: .
- Scan scope description: Entire 50-path tracked repository snapshot at 5fd7f55e9616e1fc9a8c7056a386db029d280901.
