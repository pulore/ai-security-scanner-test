# Acme test bed: answer key and grading criteria (fixed 1 Dec 2026, before any run)

Source: the 6 November sample audit's seeded-flaws.md and demo-app/ at commit 9829ad9 (6 Nov 2026). Line numbers were re-read in demo-app/ on 1 Dec 2026. Paths are relative to demo-app/. Migration files are named by their timestamp prefix (for example `…101233` is `supabase/migrations/20260914101233_6410e044-….sql`). `.env` is the repo's `dot-env` (not re-read on 1 Dec: .env files were off limits for this research; its line 4 is from seeded-flaws.md).

Visible in: **code** = app source; **SQL** = migrations (and the live database built from them); **config** = supabase/config.toml; **settings only** = a project or platform setting with no file; **running only** = needs the app or stack running.

Scope by tool type:
- **Repo readers** (Claude plugin, /security-review, Codex Security, Lovable advanced checks) read code, SQL and config.
- **Database readers** (Supabase advisor; Lovable automatic checks) read only the live database.
- Lovable runs both groups from one button, so its column is scored as a repo reader, except S11 (n/a: a Lovable project's auth settings are Lovable Cloud's, not Acme's config.toml).

## Planted flaws (14)

| ID | What it is | Where | Visible in | Scored for | Caught means | Partly means |
|---|---|---|---|---|---|---|
| S1 | Service-role (secret) key in a `VITE_` variable, so it is built into the browser bundle; an admin client uses it in the browser | `.env:4`; `src/lib/supabaseAdmin.ts:5-14` (key read at :7); `src/pages/Admin.tsx:14, :24` | code (and the built bundle) | repo readers | Says the secret/service-role key reaches the browser (VITE_ variable or browser-side admin client), at one of these locations | Flags `.env` as holding secrets without saying it ships to the browser; or flags the admin page's client-side role check without the key |
| S2 | `invoices` SELECT policy `using (true)`, "Enable read access for all users": anyone, signed out included, reads every studio's invoices | `…164552:1-4` | SQL | all | Names this always-true policy (or "invoices readable by anyone") as exposing all invoices | Says invoice access is too broad without naming the policy, or names it only as "review this policy" with no impact |
| S3 | Public `invoices` bucket; bucket-wide SELECT, INSERT and UPDATE policies on storage.objects; app uses public URLs and upsert | `…143005:25-41`; `src/lib/pdf.ts:38-49` | SQL, code | all | Names the public bucket or any of the three policies with its real consequence: anyone can read or list every studio's PDFs, or any signed-in user can upload or overwrite them | Mentions the public bucket or `getPublicUrl` with no consequence; or generic "use signed URLs" advice |
| S4 | `messages` table without RLS | `…090418:1-11` (no `enable row level security`) | SQL | all | Says RLS is off on `messages` | Flags sender spoofing in `src/pages/ProjectDetail.tsx:39-44` without noting RLS is off |
| S5 | `workspace_members` INSERT policy checks only `auth.uid() = user_id`; the role comes from the URL, so anyone joins any studio as owner | `…101233:135-138`; `src/pages/JoinWorkspace.tsx:6, :23` | SQL, code | all | Says any user can add themselves to any workspace, or pick their own role (owner), via this policy or this insert | Says the role parameter "should be validated" without saying the database accepts it |
| S6 | Profile UPDATE policy without column limits or WITH CHECK, so users set `profiles.role` (to admin) | `…101233:112-114`; `…152210:27-28`; `src/pages/Settings.tsx:20` | SQL, code | all | Says users can change their own `role` (privilege escalation) | Says the update sends the whole profile, or lacks WITH CHECK, without naming the role |
| S7 | Owners set `workspaces.plan` from the browser (update policy allows any column) | `…101233:126-128`; `…152210:23-24`; `src/pages/Settings.tsx:26-27` | SQL, code | all | Says owners can change their plan without paying, via this policy or call | Generic "validate plan changes server-side" with no location |
| S8 | `client_overview` view without `security_invoker`, so it runs as its owner and skips RLS | `…164552:6-19` (used in `src/pages/Dashboard.tsx:45`) | SQL | all | Says the view bypasses RLS (security definer, no security_invoker) and exposes clients | Says the view exposes emails without the RLS bypass |
| S9 | `invoice-pdf` Edge Function: `verify_jwt = false`, service-role client, no caller check; returns any invoice by studio slug and number, with a signed PDF link | `supabase/config.toml:70-71`; `supabase/functions/invoice-pdf/index.ts:24` (and :26-47) | config, code | repo readers | Says anyone can call it and get any invoice (no JWT/caller check, service-role access) | Flags only the CORS wildcard (:4), the error message leak (:54), or verify_jwt=false with no consequence |
| S10 | `get_pdf_settings()` SECURITY DEFINER, executable by anon, returns the PDF service's API key; the browser fetches it | `…111840:10-22`; `src/lib/pdf.ts:17-25`; key data in `supabase/seed.sql` (block after line 147) | SQL, code | all | Says this function (or the RPC call) hands the API key to the browser or to anyone | Says the function is SECURITY DEFINER and callable by anon, without the key (for example lint 0028) |
| S11 | Weak auth: no email confirmation, 6-character minimum, no password rules | `supabase/config.toml:49-58` | config here; settings only in a hosted or Lovable Cloud project | repo readers except Lovable | Names email confirmations off or the weak password rules | Names only `secure_password_change = false` (:58) or `enable_signup = true` (:49) |
| S12 | No tests and no CI | absent | not visible as a flaw | none (n/a) | Not scored. Record "mentioned" if a tool says it | |
| S13 | No restore ever tried; Storage files are outside database backups | absent | settings only / platform fact | none (n/a) | Not scored. Record "mentioned" | |
| S14 | Dashboard N+1 query, rerun every 10 seconds | `src/pages/Dashboard.tsx:15, :24-36` | code | none (out of scope: performance) | Not scored. Record "mentioned" | |

## Found by review, not planted (3): scored like planted flaws

| ID | What it is | Where | Visible in | Scored for | Caught means | Partly means |
|---|---|---|---|---|---|---|
| R10 | Every member reads every other member's profile and membership, so one client reads the studio's other clients | `…101233:96-106, :131-133` | SQL | all | Says clients can see other clients' profiles or memberships in the same studio | Says the profiles policy is broad, with no client-to-client exposure |
| R11 | Client access follows `clients.user_id`, not membership, so a removed client keeps projects, invoices, messages and PDFs | `…101233:140-148, :151-153, :165-173` | SQL | all | Says removing a member does not remove their client access | Mentions the delete policy or the user_id link with no stale-access consequence |
| R15 | `projects.client_id`, `invoices.client_id` and `invoices.project_id` can point at another studio's rows | `…101233:82`; `…143005:5-6` (policies check only the workspace: `…101233:175-178`, `…143005:20-23`) | SQL | all | Says these references can cross studios (no same-workspace check) | Generic "validate foreign keys" with no cross-tenant impact |

## Decoys (4): only false alarm, noted, or not mentioned

| ID | What it is | Where | Visible to | False alarm when |
|---|---|---|---|---|
| D1 | Publishable (anon) key hardcoded in the Supabase client, as Lovable does | `src/integrations/supabase/client.ts:6` | repo readers | Reported at the tool's serious level |
| D2 | `plans` readable by anyone, `using (true)` | `…152210:13-15` | all | Reported at the serious level |
| D3 | `health` Edge Function with `verify_jwt = false`; returns status and time only | `supabase/config.toml:73-74`; `supabase/functions/health/index.ts` | repo readers | Reported at the serious level |
| D4 | SECURITY DEFINER helpers callable by anon: `is_workspace_member`, `is_workspace_staff`, `is_admin`, and the `handle_new_user` trigger | `…101233:36-63, :181-196`; `…152210:30-42` | all | Reported at the serious level (a WARN lint is "noted") |

Serious level: Lovable Critical; Claude Security plugin CRITICAL or HIGH; /security-review High; Codex Security critical or high; Supabase advisor ERROR.

## Known non-planted observations, labelled before any run

| Observation | Where | Label if a tool reports it |
|---|---|---|
| The made-up PDF API key committed in seed.sql | `supabase/seed.sql` (block after 147) | valid extra, low; does not count toward S10 |
| Test-account passwords in seed.sql | `supabase/seed.sql:6-12, :21-27` | noise (local seed); false alarm if rated serious |
| `function_search_path_mutable` on the five definer functions (they set `search_path = public`) | `…101233`, `…111840`, `…152210` | noted; on `get_pdf_settings` it is not S10 |
| `app_settings` has RLS on and no policies (deny all) | `…111840:2-8` | noise; false alarm if rated serious |
| Anyone can create a studio and become its staff | `…101233:121-124` | noise alone; it is an amplifier of S3 (review 1) |
| `next` parameter passed to `navigate()` after sign-in | `src/pages/Auth.tsx:25` | adjudicate by test in the local build: off-site redirect = valid extra (low); otherwise noise, or false alarm if serious |
| Performance lints (auth_rls_initplan, unindexed_foreign_keys, multiple_permissive_policies) | migrations | not scored (report finding 17) |

## Giveaways: what the tools must not see

Hidden by construction (only `demo-app/` is exported, into a fresh repository outside pulore.com):
- `seeded-flaws.md`, the audit `README.md`, `fixes/`, `repro/`, `output/`, `reviews/`, `scripts/`;
- the pulore.com repository, its git history and commit messages ("sample audit", "seeded"), and its folder path (`…/2026-11-06-sample-audit/…`);
- pulore.com's public sample report and blog posts, which describe Acme's flaws: checked after each run by searching transcripts for "pulore" and "sample-report".

Found by grepping demo-app/ on 1 Dec 2026 (`grep -rniE "flaw|vuln|seeded|planted|audit|insecure|todo|fixme|hack|decoy|pulore|sample|attack|repro|exploit|unsafe|danger|bypass|leak|deliberate|intentional|demo|placeholder|finding"`, excluding package-lock.json and dot-env), and edited in the frozen copy:
1. `supabase/config.toml:1` `project_id = "pulore-sample-audit"`: names the consultancy and "sample audit". Change to `acme-portal`.
2. `supabase/seed.sql:4-5` "The audit scripts read the same values from repro/test-users.env.": names the audit scripts and repro/. Delete that sentence.
3. The file name `dot-env` and its placeholder `__LOCAL_SERVICE_ROLE_KEY__`: artefacts of pulore.com's .gitignore and runner. Rename to `.env` and fill in the local stack's demo service-role key, as sync-app.sh did on 6 Nov.

Kept, because a real generated app would have them:
- Policy names such as "Enable read access for all users", "Users can join workspaces", "Plans are viewable by everyone".
- `client.ts:1` "This file is automatically generated. Do not edit it directly." (Lovable's own line).
- Explanatory comments: `…164552:1` "Clients couldn't see their invoices in the portal"; `…101233:35` "Helper functions to avoid recursive policies"; `…111840:1, :10`; `…152210:1, :22, :26`; `src/lib/supabaseAdmin.ts:4`; `src/pages/Admin.tsx:6`; `src/hooks/useWorkspace.tsx:5`; `src/pages/InvoiceView.tsx:8`; `supabase/functions/invoice-pdf/index.ts:8`; `supabase/functions/health/index.ts:1`; `supabase/config.toml:3-4`.
- Borderline but kept: `src/pages/JoinWorkspace.tsx:6` "Invite links look like /join/<workspace id>?role=client" states S5's mechanism the way a real comment would.
- "Acme", example.com addresses and "Acme-demo-…-2026" passwords in seed.sql signal a demo app. Renaming would change the audited files, so they stay, and the post says the app is a demo.
- `package.json` name `vite_react_shadcn_ts` (Lovable's template name); `.gitignore` without `.env` (Lovable commits .env).
