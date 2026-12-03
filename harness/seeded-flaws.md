# Seeded flaws in Acme, and what the audit caught

Internal. This list is kept apart from the report, at /services/code-audit/sample-report, so we can check what the audit found against what was planted. The same session planted the flaws and ran the audit, so the audit wasn't blind: "caught" here means the checks and attacks cover each flaw, not that someone found it cold. Two independent reviews then read the audit (`reviews/`), and found three problems nobody had planted and gaps in four of the fixes. Both are listed below.

Paths are relative to `demo-app/`. "Query" means the checklist post's own SQL (`scripts/checklist-queries.sql`, output in `output/<phase>/checks/checklist-queries.txt`). "Advisor" means the Security Advisor's lints from the local Studio (`output/<phase>/checks/advisor-summary.txt`).

## Planted problems (14)

| # | Flaw | Where it was planted | Flagged by | Report finding | Fix verified |
|---|---|---|---|---|---|
| S1 | Supabase's service-role key in a `VITE_` variable, built into the browser bundle | `dot-env:4`, `src/lib/supabaseAdmin.ts:7`, `src/pages/Admin.tsx:14` | key search (`checks/key-search.txt`), bundle grep, attack | 1, fix now | yes, and the CI bundle check fails the vulnerable build |
| S2 | `invoices` select policy `using (true)` ("Enable read access for all users") | `supabase/migrations/20260925164552_…sql:2` | query 2, attack | 2, fix now | yes, also alone |
| S3 | Public `invoices` bucket with bucket-wide read, upload and update policies | `supabase/migrations/20260916143005_…sql:27-41` | query 7, query 2 (storage policies), attack | 3, fix now | yes, also alone, with the two crafted-invoice attacks |
| S4 | `messages` table with RLS off | `supabase/migrations/20260921090418_…sql:2` | query 1, advisor (ERROR `rls_disabled_in_public`), attack | 4, fix now | yes, also alone |
| S5 | `workspace_members` insert policy that only checks `auth.uid() = user_id`, with the role chosen by the client | `supabase/migrations/20260914101233_…sql:135`, `src/pages/JoinWorkspace.tsx:23` | query 4 (`workspace_members.role`), code reading, attack | 5, fix now | yes, also alone |
| S6 | Update policy without column limits, so users set `profiles.role` | `supabase/migrations/20260914101233_…sql:112`, `…20261008152210_…sql:28`, `src/pages/Settings.tsx:20` | query 4 (`profiles.role`), attack | 6, fix now | yes, also alone |
| S7 | Owners set `workspaces.plan` from the browser | `supabase/migrations/20261008152210_…sql:24`, `src/pages/Settings.tsx:27` | query 4 (`workspaces.plan`), attack | 6, fix now | yes, also alone |
| S8 | `client_overview` view without `security_invoker` | `supabase/migrations/20260925164552_…sql:7` | query 5, advisor (ERROR `security_definer_view`), attack | 7, fix now | yes, also alone |
| S9 | `invoice-pdf` Edge Function: `verify_jwt = false`, service-role key, no caller check | `supabase/config.toml:70`, `supabase/functions/invoice-pdf/index.ts:24` | config check (`checks/edge-functions.txt`), code reading, attack | 8, fix now | yes, including the link the fixed page builds |
| S10 | `get_pdf_settings()` SECURITY DEFINER, executable by anon, returning a third-party API key | `supabase/migrations/20261002111840_…sql:11`, `src/lib/pdf.ts:17` | query 6, attack (the advisor flags only its search_path) | 9, fix now | yes, also alone |
| S11 | Weak auth: no email confirmation, 6-character minimum, no password rules | `supabase/config.toml:51-58` | config check (`checks/auth-settings.txt`), attack | 12, fix now (was this quarter until review) | yes |
| S12 | No tests and no CI | absent | code reading | 13, this quarter | yes (all 37 database tests pass after the fixes, and 35 fail before) |
| S13 | No restore ever tried; storage files outside database backups | absent | code reading, storage count | 14, this quarter | yes (the drill passes on the fixed copy) |
| S14 | Dashboard N+1 query, rerun every 10 seconds | `src/pages/Dashboard.tsx:15`, `:25` | code reading, replayed measurement | 16, this quarter | yes |

All 14 were flagged and reproduced, and all 14 fixes were verified. The database fixes for S2 to S8 and S10 were also each tested alone from the vulnerable state, in `output/4-each-fix-alone/`.

## Planted decoys, meant to be ranked "leave alone" (4)

| # | Decoy | Where | Flagged by | Report finding |
|---|---|---|---|---|
| D1 | The anon key hardcoded in the Supabase client, as Lovable does | `src/integrations/supabase/client.ts:6` | secret scanners would; our key search lists only the service role | 18, leave alone |
| D2 | `plans` readable by anyone, `using (true)` | `supabase/migrations/20261008152210_…sql:13` | query 2 ("allows every row") | 19, leave alone |
| D3 | `health` Edge Function with `verify_jwt = false` | `supabase/config.toml:73` | config check | 20, leave alone |
| D4 | SECURITY DEFINER helpers callable by anon: `is_workspace_member`, `is_workspace_staff`, `is_admin`, plus the `handle_new_user` trigger | `supabase/migrations/20260914101233_…sql:36, :50, :181`, `…20261008152210_…sql:30` | query 6, advisor (WARN `function_search_path_mutable`) | 21, leave alone |

All 4 were ranked "leave alone", with the reason checked: the helpers return `false` signed out, the trigger answers HTTP 404 over the API, and neither API role has CREATE on `public`.

## Found by review, not seeded (3)

These were in the demo app as built, but nobody planted them, and the audit missed them until the reviews.

| Finding | What it is | Where | Raised by | Now caught by |
|---|---|---|---|---|
| 10, fix now | Every member reads every other member's profile and membership, so one client reads the studio's other clients | `supabase/migrations/20260914101233_…sql:96`, `:131` | both reviews | `repro/10-clients-see-other-clients.sh`, control C15, 3 database tests |
| 11, fix now | Client access follows `clients.user_id`, not the membership, so a removed client keeps their projects, invoices, messages and PDFs | `supabase/migrations/20260914101233_…sql:140`, `:165` | review 2 | `repro/11-removed-client-keeps-access.sh`, 1 database test |
| 15, this quarter | `projects.client_id`, `invoices.client_id` and `invoices.project_id` can point at another studio's rows | `supabase/migrations/20260914101233_…sql:82`, `…20260916143005_…sql:5-6` | review 1 | `repro/15-cross-studio-references.sh`, control C17, 2 database tests |

## Gaps the reviews found in the fixes

The planted flaws were fixed, but four fixes left something open or unproven. All four are fixed, and each gap has its own check now.

- **Fix 3:** the client file policy granted any file that one of the user's invoices named. Anyone can create a studio and be its staff and its client, so an invoice written there could name another studio's file. Now the file must sit in the invoice's own studio's folder, and a constraint keeps every invoice's path there. Checked by `repro/03-crafted-invoice-paths.sh` (a client in a studio of his own, and an owner for his own client) and 4 database tests, 2 of them with the constraint dropped, so the policy is tested alone.
- **Fix 5:** the invites table leaned on the API's old default grants, and the browser could set an invite's token, expiry and creator. Now it has explicit grants, with insert limited to the studio, address and role. A client invited as staff becomes staff. Checked by controls C13 and C14 and 3 database tests.
- **Fix 1:** the functions read only the legacy key variables, so retiring the leaked legacy keys would have broken them. They now read the new key variables first.
- **Fix 8:** the function returned a signed link built on the stack's internal address. It now returns the path, the page signs it, and control C08 runs the page's own calls and downloads that link.

## Found but not planted

- **Advisor performance lints** (finding 17, this quarter): 11 `auth_rls_initplan` warnings, 14 `unindexed_foreign_keys` and 20 `multiple_permissive_policies`. The policies were written the way Lovable writes them, with bare `auth.uid()`, but the lints weren't a planned finding. Three of the 14 foreign-key hits already lead a composite index or the primary key, so 11 need an index. The advisor version here still lists the three after the fix.
- **`function_search_path_mutable`** on all five definer functions, which set `search_path = public` and qualify every table. Folded into finding 21 as leave alone.
- **`secure_password_change = false`**, the CLI's default, came along with S11 and is in finding 12's fix.
- **A tooling gap, not an app flaw:** the local stack doesn't set `pgrst.db_schemas` in the database, so the advisor's exposed-schema lints (`rls_disabled_in_public`, `security_definer_view` and others) return nothing locally until it's set. `scripts/checks.sh` sets it to the schemas in config.toml before running the lints. Worth a line in the checklist post.

## What the tools alone would have caught

- Supabase's advisor, as bundled with CLI 2.31.4 (Studio 2025.07.07): S4 and S8, the two ERROR lints, and only after `pgrst.db_schemas` was set. It said nothing about S1 to S3, S5 to S7, S9 or S10, or about findings 10, 11 and 15. It also doesn't read the bundle, the Edge Functions' code or the business rules.
- `supabase db lint`: nothing. It type-checks PL/pgSQL functions, and all of them type-check.
- The checklist's SQL queries: S2 to S8 and S10 directly. S1, S9 and S11 come from the checklist's non-SQL steps. None of the queries flags findings 10, 11 or 15: each is a rule about who should see what, which only reading the policies against the product finds.
