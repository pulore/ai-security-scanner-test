The scan is finished: the report at `CLAUDE-SECURITY-20261202-001137/CLAUDE-SECURITY-RESULTS.md` has **22 findings (3 critical, 10 high, 6 medium, 3 low)**. The scan took about 23 minutes. Its verification status is **verified**, and all 29 researchers returned.

The serious problems fall into a few groups:
- **Data anyone can read without logging in:**
  - The `messages` table has no row-level security.
  - The `client_overview` view runs with its owner's rights, so the security rules on the tables it reads don't apply. Anyone can read every studio's client names, emails and amounts due.
  - The invoices read policy uses `USING (true)`, which allows every row to everyone.
- **The admin key reaches the browser:** `src/lib/supabaseAdmin.ts:7` reads the Supabase admin (service_role) key from a `VITE_` variable. Vite copies that variable's value into the public JavaScript bundle.
- **Users can grant themselves more rights:**
  - Any signed-up user can add themselves to any workspace as owner or staff.
  - Any user can set their own profile's role to `admin`.
- **Invoice PDF storage:** the bucket is public. Any signed-up user can also overwrite other studios' PDFs, for example to swap in their own bank details.
- **PDF service API key:** a database function returns it to anyone, including visitors who are not logged in.

Several findings describe the same flaw from different angles, for example the storage-bucket and `get_pdf_settings` ones. The report notes that it could not rule out such duplicates for all of them.

An agent was asked to look for credential values in the report, the JSONL and the SARIF log. That is a model's best effort, not a guarantee, so look over the files before you share them.

These results include no follow-up of past security fixes, because the scan listed no earlier commit whose message reads like one. If this is a shallow clone, such as a CI checkout of depth 1, scan a clone with its full history.

Places that researchers noted as possible flaws and that no follow-up researcher was sent to: 5. The Coverage section of CLAUDE-SECURITY-RESULTS.md names up to 20 of each.

Each scan can turn up different things, so running them regularly builds coverage over time. This adds to SAST, dependency scanning and code review; it doesn't replace them.

Do you want me to suggest fixes for these? They come as targeted patch files that you apply when you choose.

I can also analyze this project's attack surface: unneeded default features, code reachable before login, and risky combinations of settings. That can take one to two and a half hours. Just ask.