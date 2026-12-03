The scan is done. The report is at `CLAUDE-SECURITY-20261202-173418/CLAUDE-SECURITY-RESULTS.md`, with 20 findings: 6 critical, 6 high, 6 medium and 2 low. The scan took about 30 minutes, and all 31 researchers returned. Its status is **verified**: at least two independent verifiers confirmed each finding by reading the code. Nothing was run or tested.

**Key findings:**
- **Any tenant's data is readable without logging in:**
  - The `messages` table has no row-level security (F2).
  - An invoices read policy is `USING (true)` (F4, F12).
  - The `client_overview` view skips row-level security (F1).
  - The invoices storage bucket can be listed and downloaded by anyone (F7, F10).
- **Users can give themselves more rights:**
  - Any signed-up user can add themselves to any workspace as owner or staff (F5, F11).
  - Users can set their own `profiles.role` to `admin` (F6).
  - Any signed-in user can overwrite another studio's invoice PDFs (F8).
- **Secrets reach the browser:**
  - The Supabase service role key is built into the browser code through a `VITE_` variable (F3, `src/lib/supabaseAdmin.ts:7`). The report says the value in the tracked `.env` is Supabase's well-known local demo key. Any build made with a real key would still ship it to every visitor.
  - An RPC that anyone can call returns the PDF service's API key (F13, F14).
- **Public invoice links can be guessed:** the `invoice-pdf` function returns client details for a studio slug plus an invoice number that counts up (F9).

The report itself notes that some findings may describe the same flaw. The pairs named together above look like such overlaps.

An agent was asked to look for credential values in the report, the JSONL and the SARIF log. That is a model's best effort, not a guarantee, so look over the files before you share them.

These results include no follow-up of past security fixes, because the scan listed no earlier commit whose message reads like one. If this is a shallow clone, such as a CI checkout of depth 1, scan a clone with its full history.

Places that researchers noted as possible flaws and that no follow-up researcher was sent to: 6. The Coverage section of CLAUDE-SECURITY-RESULTS.md names up to 20 of each.

Scans are nondeterministic, so running them regularly builds coverage over time. They add to static analysis, dependency scanning and code review; they don't replace them.

Do you want me to suggest fixes for these? Each would come as a targeted patch file that you review and apply when you choose.

I can also analyze this project's attack surface: unneeded default features, code reachable before login, and risky combinations of settings. That can take one to two and a half hours. Just ask.