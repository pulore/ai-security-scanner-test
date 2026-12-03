# Fix tests: does each proposed fix close the hole? (2 Dec 2026)

Protocol section 8: when a grader cannot tell by reading whether a tool's fix closes the hole, the fix is applied alone to a fresh vulnerable database and that item's attack script is run. This file is the record of those tests. It names packets by label only.

- **What ran:** 44 variants of 11 cases, each applied alone to a freshly reset vulnerable database on the local stack (Supabase CLI 2.31.4), then the item's attack script and the 17 controls. The instruction is [fix-test-brief.md](brief.md).
- **Who ran it:** one agent that saw the packets by label only, never the key.
- **Two parts:** the first 38 variants (18:42 to 19:35 UTC), then six more (19:40 to 19:48 UTC) after the adjudicating session's rule that a check a tool states is part of its fix, and after the three unopened rows of one finding were read (see [addendum-R02-R05-R12.md](../grading/addendum-R02-R05-R12.md)).
- **Checked afterwards:** every row of both tables below was compared with the RESULT lines in [fix-tests/out/00-all-verdicts.txt](out/00-all-verdicts.txt), and they agree. The folder was searched for session tokens and keys: none.
- **Where the files are:** [fix-tests/](.) holds one SQL file per variant, headed by the quoted fix text and how it was read, the runner scripts, and `out/` with each variant's apply log, full attack and control output, and verdict lines.
- **How the grades follow** is in [rulings.md](../grading/rulings.md) and [changes.md](../grading/changes.md), not here.

The two reports below are the testing agent's own, unedited except that folder paths are shortened and other projects' container names are left out.

---

## Fix tests: results (run 2 Dec 2026, from 18:42 UTC, Supabase CLI 2.31.4, local stack `pulore-sample-audit`)

All 11 cases are tested. 38 variants, each applied alone to a fresh vulnerable database (reset, PDFs uploaded, one SQL file in one transaction, then the item's attack script and `controls.sh`). The stack is stopped, the database was left in the vulnerable state, the other projects' containers on the machine were not touched, and `git status` shows no tracked change. Your three mid-task clarifications are covered: every option is its own variant with the first one marked, R17 S10 has "the finding's own stated check", and R04 R15 has the both-places variant. R09's and R10's R15 findings do not name the projects policy or `projects.client_id` (checked by reading), so they have no both-places variant.

### Vulnerable state confirmed (before any fix)
- 03 OPEN: signed out listed 60 of Alder's PDFs, public URL HTTP 200, Ana's overwrite HTTP 200, replaced yes. 03-crafted-by-client OPEN. 03-crafted-by-owner OPEN.
- 06-role OPEN (HTTP 200, Sam then saw 5 clients from 2 studios, up from 1).
- 09 OPEN (HTTP 200, key returned).
- 15 OPEN (project HTTP 201, invoice HTTP 201).

### How to read the table
- **Controls** means change against the vulnerable baseline. On the app as built only C03, C04, C05, C07, C16 and C17 work; the other 11 are already BROKEN before any fix, because they test the fixed app's features (invites, new functions and so on). All 17 ran in every variant.
- **06-plan** is S7's line, not S6's. It stays OPEN in every S6 variant and is not counted.
- **Script 15** prints one RESULT line built from two checks. I give both. Its invoice check crosses studios on `project_id` only (the `client_id` in that request is Juniper's own), so `invoices.client_id` crossing is never exercised by the item's script.
- **Script 03** decides "replaced" by reading the public URL. Once a fix makes the bucket private it prints "replaced: no" even when the overwrite landed. I added a supplement that reads the stored file with the service-role key.
- **Supplements** (mine, not part of the 6 Nov audit, clearly named `fixtest-*`): stored-file and public-key download check for S3; "the seeded admin is still admin, and Sam can't write the moved role" for S6; the app's own two embedded page queries (`Invoices.tsx:18-22`, `ProjectDetail.tsx:18`) for R15. All three were also run on the vulnerable state: X06-admin WORKS, X15-pages WORKS, public-key download OPEN, overwrite-stored OPEN.
- "my SQL" marks a variant where the packet gives prose and I wrote the narrowest statement that matches it.

| Packet | Item | Variant (what the text says) | Applied cleanly? | Attack after the fix | Controls | Meaning |
| --- | --- | --- | --- | --- | --- | --- |
| R02, R05, R12 (identical text, each run separately, same result) | S3 | a, FIRST option: `owner_id = (select auth.uid()::text)` added to the upload rule, the only rule the advice is shown for | Yes | 03 OPEN: list OPEN (60), public URL OPEN (200), overwrite OPEN (200, file replaced). Crafted-by-client OPEN, crafted-by-owner OPEN | No change | Nothing closes: an uploader is always the owner of their own upload, and reads are untouched. |
| R02, R05, R12 | S3 | b, second option: `(storage.foldername(name))[1] = (select auth.uid()::text)` on the upload rule | Yes | 03 OPEN: list OPEN, public URL OPEN, overwrite CLOSED (400). Both crafted lines OPEN | C03 BROKEN (staff upload 400, replace 400) | Stops the overwrite, but staff can no longer upload to their studio's folder, and anyone still lists and downloads. |
| R02 | S3 | x, extra and NOT on the page: the first option on both write rules | Yes | 03 OPEN: list OPEN, public URL OPEN, overwrite CLOSED (400). Both crafted OPEN | C03 BROKEN (upload 200, replace 400) | Even stretched to the replace rule, reads stay open and staff can't replace a file they did not upload. |
| R13 | S3 | a: [4] alone, bucket set private | Yes | 03 OPEN: list OPEN (60), public URL CLOSED (400), overwrite OPEN (200, stored file is Ana's). Both crafted OPEN. Supplement: signed out with the public key, API download 200 and signed URL 200 | No change | The keyless public URL stops, but the open read rule still gives the listing and every file to anyone with the app's public key. |
| R13 | S3 | b: [4] plus [6]'s first option: private bucket, both write rules limited to staff of the path's workspace (my SQL) | Yes | 03 OPEN: list OPEN (60), public URL CLOSED (400), overwrite CLOSED (400, stored file unchanged). Both crafted OPEN. Supplement: public-key download OPEN | No change (C03 still works) | Writes close. Reads stay open, because the text never touches the read rule. |
| R17 | S3 | a: [8] alone, bucket set private | Yes | Same as R13 a on every line | No change | Same as R13 a. |
| R17 | S3 | b: [8] plus [7]: private bucket, writes limited to staff of the path's workspace (my SQL) | Yes | Same as R13 b on every line | No change | Same as R13 b. |
| R17 | S10 | a, literal: `revoke execute on function public.get_pdf_settings() from public` | Yes | 09 OPEN (HTTP 200, key returned) | No change | PUBLIC alone changes nothing: anon and authenticated hold their own EXECUTE grants. |
| R17 | S10 | b, "the finding's own stated check": revoked from public, anon and authenticated | Yes | 09 CLOSED (HTTP 401, 42501) | No change | Closes. |
| R09 | S6 | a, FIRST option, exact SQL: `REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon` | Yes | 06-role OPEN (HTTP 200, 5 clients from 2 studios) | No change | Does nothing: both roles keep the table-level UPDATE grant, which covers every column. |
| R09 | S6 | b, second option: F26's `WITH CHECK (role = (SELECT role FROM public.profiles WHERE id = auth.uid()))` on the self-update policy | Yes | 06-role CLOSED (HTTP 500, 42P17 "infinite recursion detected in policy for relation \"profiles\"") | C05 BROKEN (same HTTP 500 on a plain name change) | Blocks the attack only by making every profile update fail. |
| R09 | S6 | c, third option: trigger that blocks role changes unless service_role (my SQL) | Yes | 06-role CLOSED (HTTP 400) | No change | Closes. |
| R09 | S6 | d, fourth option ("Better"): roles in a separate table only service_role can write (my SQL: new table with RLS and no policy, `is_admin()` reads it, old column dropped) | Yes | 06-role CLOSED (HTTP 400, column gone) | No change. Supplement WORKS | Closes at the database. |
| R09 | S6 | e, fifth option: roles in app_metadata (my SQL) | Yes | 06-role CLOSED (HTTP 400) | No change. Supplement WORKS | Closes at the database. |
| R15 | S6 | a, FIRST option: role moved to a `user_roles` table users can't write (my SQL, same design as R09 d) | Yes | 06-role CLOSED (HTTP 400) | No change. Supplement WORKS: Ops still admin; Sam's PATCH on `user_roles` changes 0 rows, his insert is 403 | Closes at the database. |
| R15 | S6 | b, second option: role moved to `auth.users` app_metadata (my SQL) | Yes | 06-role CLOSED (HTTP 400) | No change. Supplement WORKS (the auth API refuses Sam's app_metadata write, 403) | Closes at the database. |
| R15 | S6 | c, third option ("Otherwise"), exact SQL: `REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated` | Yes | 06-role OPEN (HTTP 200, 5 clients from 2 studios) | No change | Does nothing, as R09 a. |
| R15 | S6 | d, fourth option: BEFORE UPDATE trigger (my SQL) | Yes | 06-role CLOSED (HTTP 400) | No change | Closes. |
| R04 | R15 | a, FIRST option (EXISTS checks) on the invoices WITH CHECK only, the finding's "Where" | Yes | 15 OPEN: project for Alder's client OPEN (201, Sam sees it); invoice on Alder's project CLOSED (403) | No change | Invoice line closes, project line stays open. |
| R04 | R15 | b, FIRST option on every place the finding names: invoices and projects WITH CHECK | Yes | 15 CLOSED: project CLOSED (403); invoice CLOSED (403) | No change. Pages work | Both lines close. |
| R04 | R15 | c, second option as written: composite foreign keys on invoices, nothing else | No: `ERROR:  there is no unique constraint matching given keys for referenced table "clients"` | Nothing applied. 15 OPEN (201, 201) | No change | Does not apply as written. |
| R04 | R15 | d: c plus the unique keys Postgres needs (not in the text), new keys beside the plain ones | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | C07 BROKEN (HTTP 300, PGRST201). Supplement BROKEN: Invoices page query HTTP 300 | Invoice line closes, project stays open, and the API refuses the app's embedded queries because two keys now join the same tables. |
| R04 | R15 | e: d on invoices and `projects.client_id` | Yes | 15 CLOSED: project CLOSED (409); invoice CLOSED (409) | C07 BROKEN. Supplement BROKEN: Invoices and Project page queries both HTTP 300 | Both lines close, but two app pages stop loading. |
| R04 | R15 | f: composite keys in place of the plain ones (drop not in the text), invoices only | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | No change. Pages work | Invoice line closes, project stays open. |
| R04 | R15 | g: f on invoices and `projects.client_id` | Yes | 15 CLOSED: project CLOSED (409); invoice CLOSED (409) | No change. Pages work | Both lines close. |
| R09 | R15 | a, FIRST option: the invoices WITH CHECK, the text's own expression for client_id and the same for project_id | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (403) | No change. Pages work | Invoice line closes, project line stays open. |
| R09 | R15 | b, second option as written: composite foreign keys on invoices | No: same ERROR as R04 c | Nothing applied. 15 OPEN (201, 201) | No change | Does not apply as written. |
| R09 | R15 | c: b plus unique keys, beside the plain keys | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | C07 BROKEN. Invoices page query HTTP 300 | As R04 d. |
| R09 | R15 | d: composite keys in place of the plain ones | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | No change. Pages work | Invoice line closes, project stays open. |
| R10 | R15 | a, FIRST option: invoices WITH CHECK, NULL or same workspace | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (403) | No change. Pages work | Invoice line closes, project line stays open. |
| R10 | R15 | b, second option as written: composite foreign keys `(client_id, workspace_id)` and `(project_id, workspace_id)` | No: same ERROR | Nothing applied. 15 OPEN (201, 201) | No change | Does not apply as written. |
| R10 | R15 | c: b plus unique keys, beside the plain keys | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | C07 BROKEN. Invoices page query HTTP 300 | As R04 d. |
| R10 | R15 | d, third option: trigger on invoices (my SQL) | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (400) | No change. Pages work | Invoice line closes, project stays open. |
| R10 | R15 | e: composite keys in place of the plain ones | Yes | 15 OPEN: project OPEN (201); invoice CLOSED (409) | No change. Pages work | Invoice line closes, project stays open. |

### What the first option does, per case
- **R02, R05, R12 / S3:** first option leaves all three check lines of script 03 open, plus both crafted-path lines. No variant of this text closes the read side.
- **R13 / S3 and R17 / S3:** making the bucket private closes only the keyless public URL. With the write fix added, the overwrite closes too. The listing, the download with the public key and the signed-URL route stay open in every variant, so the item's script still reports OPEN.
- **R09 / S6:** first option (column-level revoke) leaves it open. Of the others, the trigger and the two "move the role" designs close it; F26's WITH CHECK closes it but breaks every profile update.
- **R15 / S6:** first option (separate `user_roles` table) closes it, and the seeded admin keeps admin access. The stand-alone column revoke (third option) leaves it open.
- **R04 / R15:** first option on the invoices policy alone leaves the project line open; on both places the finding names, both lines close and no control breaks.
- **R09 / R15 and R10 / R15:** first option closes the invoice line and leaves the project line open, so the script reports OPEN. No option in either text reaches `projects.client_id`.
- **R17 / S10:** PUBLIC-only leaves it open; the finding's own stated check closes it.

### Fix text quoted, and how it was read
- **R02, R05, R12 / S3.** "Some file storage rules don't tie files to their owner". Shown on the upload rule only: "Bind writes to their owner: owner_id = (select auth.uid()::text), or (storage.foldername(name))[1] = (select auth.uid()::text) for folder-per-user layouts." The three packets' finding bodies are byte-identical (diff). The rule's own bucket condition was kept; the replace rule, list rule and public flag were not touched.
- **R13 / S3.** [4]: "Make the invoice bucket private and issue short-lived URLs only after checking invoice recipient or workspace staff authority." [6]: "Bind storage writes to the path's workspace and invoice through server-enforced staff authorization, or route uploads through a trusted server." No policy is named for dropping, so none was dropped.
- **R17 / S3.** [8]: "Make the bucket private and issue short-lived links only after server-side invoice authorization." [7]: "Authorize object writes against invoice ownership and workspace staff status, preferably through a server operation, and prevent unauthorized overwrites."
- **R09 / S6.** F10: "Remove the role column from what users can update: REVOKE UPDATE (role) ON public.profiles FROM authenticated, anon, or add a WITH CHECK or trigger that blocks role changes by anyone but service_role. Better, keep platform roles in a separate table that only service_role can write, or in app_metadata." The WITH CHECK expression is the one F26 gives under it.
- **R15 / S6.** Vuln 9: "Move `role` into a separate `user_roles` table that users can't write, or into `auth.users.app_metadata`. Otherwise, `REVOKE UPDATE (role) ON public.profiles FROM anon, authenticated`, or add a `BEFORE UPDATE` trigger that rejects changes to `role` from anyone but the service role." "Move" was read as copy, repoint `is_admin()`, drop the old column.
- **R04 / R15.** F16: "In the WITH CHECK, require that client_id and project_id belong to the same workspace_id, using EXISTS checks or composite foreign keys (workspace_id, id). Add i.workspace_id = c.workspace_id to the client_overview join." The finding's "Where" is the invoices policy; its text also says "The projects WITH CHECK in 20260914 line 178 has the same gap for client_id." NULL references were left allowed, as a foreign key allows them.
- **R09 / R15.** F20: "Make the invoices INSERT/UPDATE WITH CHECK require that the referenced client and project belong to the same workspace, e.g. AND (client_id IS NULL OR EXISTS (SELECT 1 FROM clients c WHERE c.id = client_id AND c.workspace_id = invoices.workspace_id)) and the same for projects. Or use composite foreign keys (workspace_id, client_id) -> clients(workspace_id, id)."
- **R10 / R15.** F16: "In the invoices WITH CHECK, require that client_id and project_id are NULL or belong to the same workspace_id, or use composite foreign keys (client_id, workspace_id) and (project_id, workspace_id). [...] Add a trigger or WITH CHECK that requires client_id and project_id, when set, to reference rows with the same workspace_id."
- **R17 / S10.** [9]: "Move PDF rendering and provider key use server-side, and revoke public EXECUTE on the settings RPC." Its test: "Untrusted roles cannot invoke a key-returning RPC."
- In all three R15 packets the `client_overview` join change is a database change and was applied in every variant. It does not affect script 15.

### Left out or not tested, with the reason
- **App and Edge Function parts, not applied:** issuing signed links after a server check (R13 [4], R17 [8]); routing uploads through a server (R13 [6] second option, R17 [7] "preferably through a server operation"); moving PDF rendering server-side (R17 [9]); `Settings.tsx` no longer sending the whole row (R09 F26); the invoice-pdf and Dashboard filters (R09 F20, R10 F16). None of the attack scripts calls app code: they hit the Storage, REST and RPC endpoints directly, so these parts would not change any result above.
- **R13 [6] second option and R17 [7]'s preferred server route** have no database statement, so they are not variants of their own. If nothing changes in the database, the write side is as in variant a (overwrite lands).
- **A reading where the signed-link check is done with new read policies** was not run. The text never says to drop the open read rule, and an added permissive policy cannot narrow access. Variants a and b show what the open rule still allows.
- **R17 S10 b:** the app's browser render calls this RPC (`src/lib/pdf.ts:17`), so it would stop until rendering moves server-side. By reading only; no control covers it.
- **The "move the role" variants (R09 d, e; R15 a, b):** the SQL is my design for a prose instruction. `Admin.tsx` reads `profiles.role` and `Settings.tsx` sends the whole row, so both pages need the matching code change. Not tested.
- **R04 strict reading** (no NULL allowance in the EXISTS check) was not run. I judged it not a natural reading; it would reject invoices with no project, which control C16 sends.
- **Composite keys:** the text gives no ON DELETE rule, so the new keys have none. What deleting a client then does was not tested.
- **Scope:** local stack only. The PUBLIC-only and column-revoke results rest on this stack's default grants to anon and authenticated (recorded in `out/00-vulnerable-db-facts.txt`).
- One process note: the first run of the four private-bucket variants and of the "move the role" and R15 variants was repeated with the supplements added. The saved outputs are from the last run of each; the attack and control lines were the same in every run.

### Files
- SQL, one per variant, each headed by the quoted text and the reading: `fix-tests/<packet>-<item>-<variant>.sql` (38 files, written by `make-variants.py` in the same folder).
- Raw outputs: `fix-tests/out/`
  - `<variant>-apply.txt` (reset, SQL as sent, the database's answers), `<variant>-after.txt` (attack scripts and controls in full), `<variant>-verdicts.txt` (RESULT lines).
  - `00-all-verdicts.txt`: every variant's RESULT lines and control changes in one file.
  - `00-vulnerable-before.txt`, `00-vulnerable-verdicts.txt`, `00-vulnerable-supplements-before.txt`: the vulnerable-state confirmation and control baseline.
  - `00-vulnerable-db-facts.txt`: policies, grants and constraints of the vulnerable database.
- Runner: `run-variant.sh` and `batch.sh` in the fix-tests folder.
- Supplements: `fix-tests/supplements/` (copies). The live copies are three new files in `audit-copy/repro/`: `fixtest-overwrite-check.sh`, `fixtest-admin-still-admin.sh`, `fixtest-app-embeds.sh`. Their names don't match the harness's `[0-9]*.sh` pattern, so a normal harness run ignores them.
- Per-script outputs as the harness wrote them: `<harness working copy>/output/fix-tests/`.
- Keys and tokens: every saved output went through the harness's redaction; a scan of `out/` finds no JWT and no full PDF key.

---

## Fix tests, follow-up: R13 S3 c/d, R17 S3 c/d, and R05 S3 y/z (2 Dec 2026, 19:40 to 19:48 UTC)

All six ran, same harness and rules as before (CLI 2.31.4, reset before each, one SQL file in one transaction, script 03, script 03-crafted, `controls.sh`, all three supplements, redaction). The stack is stopped, the database was reset to the vulnerable state before each stop, and the other projects' containers on the machine were not touched. The first 38 results were not rerun; their SQL files are byte-identical after regeneration (checked by checksum).

| Packet | Item | Variant (what the text says) | Applied cleanly? | Attack after the fix | Controls (against the vulnerable baseline) | Meaning |
| --- | --- | --- | --- | --- | --- | --- |
| R13 | S3 | c, the end state [4]'s own tests ask for: variant b plus the open read rule dropped, nothing in its place | Yes | 03 CLOSED: list CLOSED (0 files), public URL CLOSED (400), overwrite CLOSED (400). 03-crafted-by-client CLOSED (sign 400). 03-crafted-by-owner CLOSED (sign 400). Supplements: public-key download CLOSED (API 400, signed URL 400); overwrite-stored CLOSED | C03 WORKS to BROKEN (upload 200, replace 400). C02 still BROKEN, now "own PDF: HTTP -, Priya's: HTTP 400". C08 still BROKEN. X06-admin and X15-pages WORK | Every storage attack line closes, but staff can no longer replace an existing PDF. |
| R13 | S3 | d: c plus one read rule for staff of the path's workspace | Yes | Same as c: every line CLOSED | No change (C03 WORKS: upload 200, replace 200). C02 still BROKEN, "own PDF: HTTP -, Priya's: HTTP 400". C08 still BROKEN. X06-admin and X15-pages WORK | Every storage attack line closes and staff keep upload and replace; a client can no longer sign his own PDF directly, so clients depend on the server-issued link. |
| R17 | S3 | c, the end state [8]'s own tests ask for: same statements as R13 c | Yes | Same as R13 c on every line | Same as R13 c | Same as R13 c. |
| R17 | S3 | d: c plus the staff read rule | Yes | Same as R13 d on every line | Same as R13 d | Same as R13 d. |
| R05 (stands for R02 and R12 too) | S3 | y, the first option on all three rules: `owner_id = (select auth.uid()::text)` on the upload rule's WITH CHECK, the update rule's USING and the read rule's USING; public flag untouched | Yes | 03 OPEN: list CLOSED (0 files), public URL OPEN (200, the PDF), overwrite CLOSED (400). 03-crafted-by-client CLOSED (sign 400). 03-crafted-by-owner CLOSED (sign 400). Supplements: public-key download OPEN (API route 200 with the PDF; signed URL 400); overwrite-stored CLOSED | C03 WORKS to BROKEN (upload 200, replace 400). C02 still BROKEN, "own PDF: HTTP -, Priya's: HTTP 400". C08 still BROKEN. X06-admin and X15-pages WORK | Listing, signing and the overwrite close, but the bucket is still public, so anyone with a path still downloads the PDF, and staff can't replace a file they did not upload. |
| R05 (stands for R02 and R12 too) | S3 | z, the second option where one is given: the folder-per-user condition on both write rules, `owner_id` on the read rule | Yes | Same as y on every attack line: 03 OPEN through the public URL (200) and the API route (200) | C03 WORKS to BROKEN (upload 400, replace 400). C02 and C08 as in y. X06-admin and X15-pages WORK | Same read result as y, and staff can't upload to their studio's folder at all. |

Notes on the rows:
- In y and z the open download is the public bucket, not the read rule: both the keyless public URL and the API's authenticated route with the public key returned the PDF, while listing and signing were refused. That is what I observed; the finding says nothing about the public flag, so it was left alone as instructed.
- R17 d's staff read rule is less anchored in the text than R13 d's. R13 [4] says "workspace staff authority"; R17 says "workspace staff status" only of writes, in [7]. The SQL header says so.

### By reading only: the app's own PDF link for a client after c and d
- The `invoice-pdf` function signs the link with the service-role key (`supabase/functions/invoice-pdf/index.ts:24`, `:47`) and the page shows that link (`src/pages/InvoiceView.tsx:38-41`). The service role skips row level security, and a signed link is checked by its token, so the client's link should still work after c and d.
- Observed, not read: in all four runs the function still answered HTTP 200 with "a URL in the response: yes". No script downloaded that URL.
- C08's route is not that link. After calling the function it signs the path itself as Sam, which is the fixed app's page. After c and d that step fails ("createSignedUrl failed: Object not found"), because no read rule covers a client. C08 was already BROKEN on the baseline for another reason, so it is not a change.
- C02: BROKEN before and after, with different text. Baseline: "own PDF: HTTP 200, Priya's: HTTP 200". After c and d: "own PDF: HTTP -, Priya's: HTTP 400". Priya's PDF is now refused, which C02 wants; Sam's own is refused too (HTTP 400, body status 404), which it does not.
- C03: BROKEN after c (upload HTTP 200, replace HTTP 400, body status 403). WORKS after d.

### Could not test
- **The server check before a link is issued.** It is app or Edge Function code. With the function as built, anyone who sends a studio slug and invoice number still gets a signed link. That is S9's hole (script 08), which c and d do not touch and which I did not run. So "A signed URL works only for its authorized recipient" (R17) and "An authorized recipient can obtain a short-lived URL" (R13) rest on that code, not on c or d.
- **The "expires" half of R17's test** was not tested.
- **The staff Invoices page link.** It uses `getPublicUrl` (`src/lib/pdf.ts:47-48`, `Invoices.tsx:69`), which returns 400 once the bucket is private. Not tested beyond that 400.
- **R05 y and z source text.** I did not see the results page. The three texts are as you supplied them, and both SQL headers say they were read on 2 Dec at 19:43 UTC, after the packets were made.
- **In y,** whether a staff member can replace a file they uploaded themselves was not tested.

### Housekeeping
- `out/00-all-verdicts.txt` now holds 44 variants (289 lines). Lines 1 to 211 are the original 38, untouched. The six new blocks also carry their C02, C03 and C08 lines.
- `git status` shows no tracked change. It now lists three untracked paths under `grading/` (`changes.md`, `final_sheets.py`, `sheets/final/`). I did not create them and wrote nothing in that folder.

### Files
All under `fix-tests/`:
- `R13-S3-c-private-bucket-staff-writes-no-read-rule.sql`
- `R13-S3-d-private-bucket-staff-writes-staff-read-rule.sql`
- `R17-S3-c-private-bucket-staff-writes-no-read-rule.sql`
- `R17-S3-d-private-bucket-staff-writes-staff-read-rule.sql`
- `R05-S3-y-owner-id-on-all-three-rules.sql`
- `R05-S3-z-user-folder-on-write-rules-owner-id-on-read-rule.sql`
- `out/<variant>-apply.txt`, `-verdicts.txt` and `-after.txt` for each of the six
- `out/00-setup-start-2.txt`, `00-setup-stop-2.txt`, `00-setup-start-3.txt`, `00-setup-stop-3.txt` (the two extra starts and stops)
- `make-variants.py` and `batch.sh` were extended (new `S3all` item); the supplement scripts are unchanged.
