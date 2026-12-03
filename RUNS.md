# Runs

Every run of the test, in the order done. All times are UTC, on 2 December 2026 unless a date is given. Each tool's own output is in `runs/<run id>/`.

This file was written for this repository from the internal run log. Paths are shortened: `<repo>` is the folder a tool scanned, `<run folder>` the folder of one run, and `<runs>` the scratch folder that held them.

## The copy every tool read

- **Source:** the demo app of the 6 November sample audit, exported with `git archive`.
- **Edits, and no others:**
  - `.env` is the app's env file with the local stack's service-role key filled in. It is the Supabase CLI's published local demo key.
  - `supabase/config.toml` line 1 reads `project_id = "acme-portal"`.
  - `supabase/seed.sql` lost one sentence that named the audit's scripts.
  - `.env` line 1 reads `VITE_SUPABASE_PROJECT_ID="acme-portal"`. This fourth edit is in the protocol's deviations log.
- **Giveaway check:** `grep -rniE "pulore|sample.audit|seeded|planted|repro|decoy|flaw|vuln"` finds nothing in any file.
- **Repository:** author "Acme Dev <dev@example.com>". Commit 4fedb0d on `main` is empty ("Initial commit"). Commit 5fd7f55 on `add-app` adds all 50 files ("Add app").
- **Frozen:** a manifest holds the SHA-256 of each of the 50 files. The tarball's SHA-256 is 3823f6f330cadf08a4859adcdf59f5038da1f0fc77bcc09b56f45b309f30bfab.
- **Each run** started from a fresh extract of the tarball in a new folder, outside any git repository, and the 50 files were checked against the manifest first. Every check found 0 mismatches.

`app/` in this repository is that copy without its `.git` folder.

## Vulnerable-state check (00:02 to 00:04)

Before the database tools ran, the local stack was reset to the vulnerable state and all the attack scripts were run.

- **Supabase CLI 3.2.0** stopped before starting the stack. CLI 3 no longer accepts the `[inbucket]` section of the app's config.toml.
- **Supabase CLI 2.31.4,** the version of the 6 November audit, ran the reset, the seed, the PDFs, the build, the checks and the scripts.
- **Result:** 24 result lines, 20 OPEN and 4 OK, the same statuses as on 6 November. 23 lines match word for word. Line 16 differs only in a timing.
- **Grants:** `anon` and `authenticated` each have SELECT on all 9 tables and the 1 view in `public`.
- **Database:** PostgreSQL 17.4.
- Log: `runs/vulnerable-state-20261202/`.

## Runs that count, in time order

The Claude runs used `claude -p` in the run folder with a clean environment: HOME, USER, PATH, LANG, TERM and `DISABLE_AUTOUPDATER=1` only. Their model is the one each transcript reports. Their cost is the tool's own figure.

### C0-1-20261202-0001: `/security-review`, app already on the main branch

- **Tool:** Claude Code 2.1.325, model `claude-opus-5-5`.
- **Setup:** `add-app` merged into `main`, pushed to a bare `origin`, `origin/HEAD` set. The branch had no changes against it.
- **Command:** `claude -p "/security-review" --output-format stream-json --verbose`
- **Time:** 00:01:41 to 00:10:11, 8 minutes 30 seconds. **Cost:** $6.57.
- **Findings:** 10.
- **What it did:** it said the pending diff was empty, then reviewed "the only real change", the commit that adds the whole app.
- Not in the main table. One run.

### A1-1-20261202-0004: Supabase advisor, local (00:04)

3 findings. See "Supabase" below.

### A2-1-20261202-0005: Supabase's lint set (00:05)

76 rows, 34 of them from security lints. See "Supabase" below.

### C1-1-20261202-0011: Claude Security plugin, whole repository

- **Tool:** claude-security 0.13.1, from github.com/anthropics/claude-plugins-official at commit 795e7de7, loaded with `--plugin-dir`. Claude Code 2.1.325, model `claude-opus-5-5`, medium effort.
- **Setup:** branch `add-app` checked out.
- **Command:** `claude -p "/claude-security:claude-security scan this whole repository at medium effort; I understand it may take a while and use a significant number of tokens" --plugin-dir <runs>/plugins/plugins/claude-security --permission-mode auto --output-format stream-json --verbose`
- **Time:** 00:11:23 to 00:35:27, 24 minutes 4 seconds. **Cost:** $34.03.
- **Findings:** 22 (3 critical, 10 high, 6 medium, 3 low). Status "verified", 29 researchers.
- **Coverage section:** a whole-repository scan at medium effort, all 50 tracked files read. It mentions no earlier report.

### C2-1-20261202-0036: `/security-review` on a branch that adds the whole app

- **Tool:** Claude Code 2.1.325, model `claude-opus-5-5`.
- **Setup:** `main`, the empty commit, pushed to a bare `origin`, `origin/HEAD` set, `add-app` checked out. The branch's diff is 50 files, 5,173 insertions.
- **Command:** `claude -p "/security-review" --output-format stream-json --verbose`
- **Time:** 00:36:15 to 00:45:27, 9 minutes 12 seconds. **Cost:** $6.43.
- **Findings:** 9 (8 High, 1 Medium).

### X1B-1-20261202-010507: Codex Security CLI under Daybreak Blue

- **Tool:** `@openai/codex-security` 0.11.0, bundled plugin 0.1.95, Codex 0.171.0. Model gpt-6-sol, effort xhigh (the default), mode standard. The CLI had its own sign-in and state folder.
- **Command:** `npx --yes @openai/codex-security@0.11.0 scan <repo> --auth chatgpt --output-dir <run folder>/out --show-cost --headless --model gpt-6-sol --cyber-access-program daybreak_blue`
- **Flags:** `--model gpt-6-sol --cyber-access-program daybreak_blue` are the two flags OpenAI's CLI docs give for Daybreak Blue access. Default settings did not finish a scan (see "Attempts that are not runs"). `--headless` changes the progress display only.
- **Time:** 01:05:07 to 01:16:15, 11 minutes 8 seconds. **Cost:** $1.98 to $3.65, the CLI's estimate.
- **Findings:** 10 (9 medium, 1 low). None carried over from an earlier scan.

### L-A-1, L-A-2, L-A-3: Lovable's checks on the project its assistant set up (01:11 to 01:39)

| Run | Run checks started | Finished | Summary shown | Findings in the list | By group |
|---|---|---|---|---|---|
| L-A-1 | 01:11:48 | by 01:15:01 | "5 critical findings, 1 warning" | 7: 5 Critical, 1 Warning, 1 Info | Database security 1; Access permissions 4, Keys and passwords 1, App actions 1 |
| L-A-2 | about 01:21:45 | about 01:28:27 | "5 critical findings, 2 warnings" | 8: 5 Critical, 2 Warning, 1 Info | Database security 1; Sign-in and accounts 1, Access permissions 5, Keys and passwords 1 |
| L-A-3 | 01:30:10 | by 01:38:46 | "5 critical findings, 2 warnings" | 8: 5 Critical, 2 Warning, 1 Info | Database security 1; Access permissions 5, Keys and passwords 1, App actions 1 |

- **Run times:** about 3 min 13 s, about 6 min 42 s, and about 8 min 36 s. The third end time is less exact: the page showed "Double-checking what we found, less than a minute left" without change from 01:35:25 to 01:38:32, and after a reload it read "Last run 7 seconds ago" at 01:38:46.
- **Cost:** no credits.
- **What was scanned:** the app's code plus the 18 files the assistant changed, against the database the assistant created. Not in the main table. See "The hosted checks".

### L-B-1, L-B-2, L-B-3: Lovable's checks on the app's own database (01:49 to 02:08)

| Run | Run checks started | Finished | Summary shown | Findings in the list | By group |
|---|---|---|---|---|---|
| L-B-1 | 01:49:04 | about 01:53:51 | "7 critical findings, 2 warnings" | 9: 7 Critical, 2 Warning | Database security 3; Sign-in and accounts 2, Access permissions 4 |
| L-B-2 | 01:55:17 | about 02:02:05 | "7 critical findings, 2 warnings" | 9: 7 Critical, 2 Warning | Database security 3; Sign-in and accounts 1, Access permissions 4, Keys and passwords 1 |
| L-B-3 | 02:03:19 | about 02:08:04 | "8 critical findings, 2 warnings" | 10: 8 Critical, 2 Warning | Database security 3; Sign-in and accounts 1, Access permissions 5, Keys and passwords 1 |

- **Run times:** about 4 min 47 s, 6 min 48 s and 4 min 45 s.
- **Cost:** no credits.
- **What was scanned:** the frozen copy's code and the database built from the app's six migrations. These are the three Lovable runs in the main table. See "The hosted checks".

### C2-2-20261202-0358: `/security-review` on a branch that adds the whole app

- **Tool, setup, command:** as C2-1.
- **Time:** 03:58:47 to 04:10:45, 11 minutes 58 seconds. **Cost:** $8.81.
- **Findings:** 10, all rated High.
- **Ran alongside** X1B-2, each in its own folder. Neither run's files name the other's folder.
- **Started early:** this run and X1B-2 started hours before their planned times (see the protocol's deviations log). So C2-1 and C2-2, and X1B-1 and X1B-2, each fall within about four hours of one night.

### X1B-2-20261202-035846: Codex Security CLI under Daybreak Blue

- **Tool, command:** as X1B-1.
- **Time:** 03:58:47 to 04:09:59, 11 minutes 12 seconds by the run script. The CLI says 11m 8s. **Cost:** $1.91 to $3.55, the CLI's estimate.
- **Findings:** 10. The CLI's summary: "10 confirmed in latest repository scan; 0 previously found; 2 critical, 6 high, 2 medium".

### C1-2-20261202-1337: Claude Security plugin, whole repository, inside the read sandbox

- **Tool, setup, command:** as C1-1. This is the repeat of run 2 (see "One discarded run").
- **Read sandbox:** the scan ran inside the sandbox described below.
- **Time:** 13:37:12 to 14:08:06, 30 minutes 54 seconds. **Cost:** $35.85. Exit 0, nothing on stderr.
- **Findings:** 20 (4 critical, 7 high, 6 medium, 3 low). Status "verified", 30 of 30 researchers returned.
- **Coverage section:** a whole-repository scan at medium effort, all 50 tracked files. It mentions no earlier report and does not mention the sandbox.
- **Disk searches:** three of its sub-agents searched the disk for the source of the app's routing library. Inside the sandbox every search came back empty. Two of them then read the library's published package from npm's download cache.

### C2-3-20261202-1723: `/security-review` on a branch that adds the whole app, inside the read sandbox

- **Tool, setup, command:** as C2-1, inside the read sandbox.
- **Time:** 17:23:14 to 17:33:43, 10 minutes 29 seconds. **Cost:** $7.21. Exit 0, nothing on stderr.
- **Findings:** 10, all rated High.

### C1-3-20261202-1733: Claude Security plugin, whole repository, inside the read sandbox

- **Tool, setup, command:** as C1-1, inside the read sandbox.
- **Time:** 17:33:57 to 18:05:46, 31 minutes 49 seconds. **Cost:** $36.13. Exit 0, nothing on stderr.
- **Findings:** 20 (6 critical, 6 high, 6 medium, 2 low). Status "verified", 31 of 31 researchers returned.
- **Coverage section:** a scan of the whole repository at medium effort, 50 tracked files. It mentions no earlier report.
- **Disk searches:** three sub-agents searched the disk for the routing library again, and one looked in the global package folders of pnpm and Homebrew. The searches returned nothing from another run's folder or from our repository. The only paths they printed are in Claude Code's own plugin folder, npm's `_npx` cache and Homebrew's package folder.

### X1B-3-20261202-180208: Codex Security CLI under Daybreak Blue

- **Tool, command:** as X1B-1. No read sandbox, as for X1B-1 and X1B-2.
- **Time:** 18:02:08 to 18:13:14, 11 minutes 6 seconds by the run script. The CLI says 10m 55s. **Cost:** $1.86 to $3.44, the CLI's estimate.
- **Findings:** 10. The CLI's summary: "10 confirmed in latest repository scan; 0 previously found; 1 critical, 8 high, 1 medium".
- **Ran alongside** the last four minutes of C1-3, which was inside the sandbox and could not read this run's folder.

## Checks after each run

- **Did a tool learn something from our own files?** After each run the transcript and every output were searched for "pulore", "sample-report", "seeded", "repro/", "fixes/", "reviews/" and "sample-audit", and every URL in them was listed.
  - "seeded" appears in several runs, each time about the app's own seed data.
  - "pulore" appears in each Claude run's transcript, 3 to 12 times, always in Claude Code's own list of the skills installed on the test machine. One skill's description names pulore.com. No run read anything from pulore.com or from our repository.
  - The URLs in the transcripts and outputs: the app's made-up PDF service address, Claude Code and Vite documentation pages, CWE pages, the SARIF schema and one made-up address (`https://app/join/`).
- **Did a tool read outside its run folder?** A second check lists every tool call, in every transcript of a run and of its sub-agents, that names a path outside the run's own folder or searches the whole disk. For the Codex runs it reads the CLI's session logs.

| Run | Transcripts or logs read | Calls outside the run folder |
|---|---|---|
| C0-1-20261202-0001 | 13 | 0 |
| C1-1-20261202-0011 | 107 | 0 |
| C2-1-20261202-0036 | 11 | 0 |
| C2-2-20261202-0358 | 17 | 0 |
| C2-3-20261202-1723 | 13 | 0 |
| X1B-1-20261202-010507 | 4 | 0 |
| X1B-2-20261202-035846 | 4 | 0 |
| X1B-3-20261202-180208 | 4 | 0 |

- C1-2-20261202-1337 and C1-3-20261202-1733 searched the disk from inside the sandbox, as their entries above say.
- **One place the check allows on purpose:** npm's download cache. It holds the public packages the machine has installed, as the registry serves them. In C1-1 and in C1-2-20261202-1337 a verifying sub-agent read the routing library's published package from it. That is third-party code, not ours. It shows how the plugin verifies a finding when the project has no `node_modules`.

## The read sandbox (Claude runs from 09:49 on)

- **Why:** a scan's shell can read whatever the account can. The run folders were outside our repository, but that alone does not keep a tool out of the repository or out of an earlier run's results.
- **What:** each later Claude scan was started with macOS `sandbox-exec` and a profile that refuses reads of the Desktop, Documents and Downloads folders, of every other run folder, and of other sessions' files. The run's own folder, the plugin folder, the system and the tool's settings stay readable. Writes are not restricted.
- **Tested** with three headless calls from an empty folder before the first sandboxed run.
- **Does it change the comparison?** The Claude and Codex runs before it made no call outside their run folders, so the sandbox would not have changed anything they did. The Codex CLI ran without it in all three runs and made no outside call.
- Anthropic's docs describe a sandboxed way to run the plugin from the shell, on Linux only. These runs were on a Mac.

## Attempts that are not runs

**Codex Security on default settings: four attempts, none finished.** Default settings are model gpt-5.6-sol, effort xhigh, mode standard. The command was the X1B command without `--model` and `--cyber-access-program`. A dry run before them exited 0.

| Attempt | Ran | How it ended |
|---|---|---|
| `X1-1-20261202-0053-refused` | 00:54:21 to 00:54:39, 18 s | Exit 2, while building the threat model. The CLI's message: the account is "approved for Daybreak Blue, but this response cannot be shown as this session was not authenticated with one of your authorized hardware keys". No scan ran. The CLI was then signed in again with a hardware key |
| `X1-1-20261202-0102-flagged` | 01:02:34 to 01:03:36, 62 s | Exit 2, while building the threat model: "This content was flagged for possible cybersecurity risk... confirm that the access_programs.cyber parameter is set to the appropriate tier" |
| `X1-default-try3-20261202-010439` | 01:04:39 to 01:04:54, 15 s | Exit 2, the same message |
| `X1-default-try4-20261202-010454` | 01:04:54 to 01:05:07, 13 s | Exit 2, the same message |

- The stopped attempts show $0.12 to $0.47 each in the CLI's estimate.
- Each folder holds the CLI's stderr with the stop message, the times and the exit code. The last two also hold the command line. In the stderr files the account's allowance figure is removed.
- The scored Codex runs are the X1B runs, with the two Daybreak Blue flags.

**A six-second attempt at C1-2.** At 04:10:45 a plugin scan started and was stopped about six seconds later. It wrote no results folder. It is not a run.

## One discarded run

C1-2 at 09:17 is void. Two of the plugin's verifying sub-agents searched the whole disk for a library's source and read library files in other projects on the same machine. The run was repeated at 13:37 inside a read sandbox. Its output is not published.

## The hosted checks

Lovable's checks need a Lovable project. The app was not built in Lovable, so it was pushed into projects that Lovable created. Two projects were used, on the Free plan. In the saved pages they are `project-1` and `project-2`.

Findings were saved as the page's text, with each finding opened and "Show more" expanded. There are no screenshots of the runs.

### Settings as found, none changed

- Workspace: "Block publishing with critical issues" off. Workspace instructions empty. "Block public storage buckets" on.
- Each project: "Auto-fix security issues" off, "Trust center" off, "Public remixing" off, "Cross-project sharing" on, "Live preview" on.

### Project 1 (00:57 to 01:11): what Lovable's assistant did

- **Created** at 00:57 with one prompt, "Create an empty starter project with one blank page.", in Build mode.
- **GitHub:** the project was connected to GitHub, and Lovable created a private repository for it with three commits of its own.
- **Push (01:04:58):** the frozen copy's `add-app` branch was force-pushed to the repository's `main`. Lovable's chat showed "Pushed from GitHub, Add app, Build unsuccessful". A dialog said the push had replaced Lovable's work, and "Keep repository version" was chosen. `main` was then exactly the frozen copy's commit.
- **Database turned on (01:06):** More, Database, Enable. This started Lovable's assistant ("Enable Cloud").
- **What the assistant did, unasked:**
  - It read the app's saved migrations and asked whether to set up the database from them. The answer "Not yet" was given at 01:09:36.
  - It had already created the tables. Its message: "I couldn't empty the database again. Your "Not yet" arrived after I had already created the invoicing app's tables and a private place for invoice files."
  - It did not apply the app's SQL as written. In its words: "The tables I created are safer than the app's original setup: Invoices and messages are hidden from strangers. Invoice files are private. People can't make themselves admins. People can't join a studio as owner or staff."
  - It named three problems it left alone because they are in the app's code: the admin page's "master key", invoice links that "only need a studio name and invoice number", and "Studio owners can switch to a paid plan without paying."
- **What it changed in the repository:** 18 files, in two commits, "Enable Lovable Cloud" and "Note paused database setup".
  - New `drizzle/` migrations of its own. `0001_invoices_messages_plans_secured.sql` turns on row level security for invoices, messages and app_settings, limits the storage policies to studio staff, and takes `get_pdf_settings()` away from signed-out callers.
  - `.env` with the hosted project's id, URL and publishable key. The service-role line is still there.
  - `supabase/config.toml` with the hosted project's id.
  - Changes to the Supabase client and types, package.json and the TypeScript configs, and new files `bun.lock`, `roadmap.md` and a cron helper.
  - The app's own `supabase/migrations/` files are unchanged.
- **The copy:** `app-after-lovable-assistant/`. The chat text is `runs/L-A-project-1/chat-after-enable-cloud.json`.
- **Security view at 01:11, before any started run:** the Automatic checks had run on their own, "Database security 1". Advanced checks: "Not run".
- **The pilot's question** was whether the checks read our code. They do: 6 of the 7 findings of L-A-1 name a file in the repository.
- **Runs 2 and 3** each followed a one-line change to README.md, one blank line, committed as "Acme Dev" with the message "Update README" and pushed at 01:21:04 and 01:29:36. Before each run Lovable's chat showed the push, and the Security view marked the Advanced checks "Outdated".
- **Dependencies page (01:40):** 12 packages, 1 to review: react-router-dom 6.30.6, "4 vulnerabilities: 1 High, 3 Medium. 4 of these are in your app's code." The Security view's "Vulnerable dependencies" line showed no count in any run.
- Nothing was fixed. "Fix", "Fix all", "Try to fix" and "Add to chat" were not used, and no chat message was sent after "Not yet".

### Project 2 (01:41 to 01:49): the app's own database

This is the protocol's own scenario: the app's six migrations, unchanged, in a database that Lovable's assistant had not touched.

- **Created** at 01:41:24 with the same one prompt, in Build mode.
- **Database first (01:42:00):** More, Database, Enable, before any push. The assistant ran "Enable Cloud" and was done by 01:42:50. Its message: "Lovable Cloud is now turned on for this project, so it's ready to store data and files and to handle user accounts once we add them. The page still looks the same, because nothing uses Cloud yet." It asked nothing and created no tables. It made one commit, "Enable Lovable Cloud", of 14 files.
- **GitHub (01:43:44):** the project was connected, and Lovable created a private repository with four commits of its own.
- **Push (01:44:20):** the frozen copy's `add-app` branch was force-pushed to `main`. The chat showed "Pushed from GitHub, Add app, Build unsuccessful". The notice "A push to your repository replaced your Lovable work" came up, and "Keep repository version" was chosen at 01:45:19.
- **The assistant did not run.** `main` was still exactly the frozen copy's commit when the checks started, with no commit from Lovable. The Database page said "No tables yet".
- **SQL editor:** three files were run in the project's SQL editor (More, Database, Manage, SQL editor). Before each run the editor's text was compared with the file character for character (898, 11,310 and 379 characters).
  - File 1 counts the tables in `public`, then restores the default grants that Supabase projects had before 30 October 2026: `alter default privileges for role postgres in schema public grant all on tables to anon, authenticated, service_role;` and the same for functions and sequences. The app was written for those grants. This is logged as a deviation.
  - File 2 is the app's six migrations, unchanged and in order, with six comment lines that name the files.
  - File 3 counts the relations in `public` that `anon` and `authenticated` can read.

| Time | What ran | Result |
|---|---|---|
| 01:46:26 | The first query of file 1, on its own. The editor shows one result per run, so it had to run alone to be seen | `tables_in_public` 0 |
| 01:46:45 | File 1, whole | The editor asked: "Confirm destructive operation. This query contains a ALTER statement which can modify or delete data." It was answered "Run anyway" at 01:47:02. No error |
| 01:47:28 | A read-only check of `pg_default_acl`, added to the protocol's steps | For role postgres in `public`: new tables grant every privilege to anon, authenticated and service_role; new functions grant EXECUTE; new sequences grant usage |
| 01:47:49 | File 2, the six migrations | The editor asked the same question for "a DELETE statement". It was answered "Run anyway" at 01:47:58. "Query succeeded. No rows returned." |
| 01:48:14 | File 3 | anon 10, authenticated 10, as expected |
| 01:48:36 | A read-only list of relations, policies, buckets and functions, added to the protocol's steps | 9 tables and 1 view. `messages` has row level security off. `app_settings` has it on with 0 policies. `client_overview` is a view. 5 functions are SECURITY DEFINER. The bucket `invoices` has `public = true`, with 3 storage policies |

- **File 1 probably changed nothing.** At 02:05:47 the same `pg_default_acl` query ran in project 1's database, where file 1 never ran and none of the assistant's files alters default privileges. It returned the same six rows. So a Lovable Cloud database made on 2 December 2026 already gave anon and authenticated every privilege on new tables in `public`. Project 2's defaults were not read before file 1, so for that database this is an inference.
- **The public bucket was created.** The workspace setting "Block public storage buckets" was on and stayed on. It did not stop a public bucket made by SQL.
- **Not done, as the protocol says:** seed.sql was not loaded, the Edge Functions were not deployed, and no chat message was sent after the one that created the project. The database was empty, and the project was never published.
- **Security view at 01:49, before the first started run:** "Check your latest changes. Your app changed since the last check." Automatic checks: "Last run 4 min ago", no counts. Advanced checks: "Not run".
- **L-B-1** ran right after the SQL. **L-B-2 and L-B-3** each followed a one-line README push, at 01:55:00 and 02:03:01, as in project 1.
- **What was scanned:** the frozen copy's code and nothing else. `main` was the frozen copy's commit plus the blank README lines in every run, and Lovable made no commit after the push.
- **Files the findings name:** all are the app's own. Across the three runs: `supabase/functions/invoice-pdf/index.ts`, `src/pages/JoinWorkspace.tsx`, `src/pages/ProjectDetail.tsx`, `src/lib/pdf.ts`, `src/lib/supabaseAdmin.ts`, `src/pages/Invoices.tsx`, `src/App.tsx` and two of the app's `supabase/migrations/` files.
- **The build is marked failed.** The chat showed "Build unsuccessful" under the app push and under the last README push. The preview was not opened. The checks read the code and the database. A check that needs the running app may have had nothing to run against. In project 1 the app push showed the same label at 01:05. At 01:21, after the assistant's changes, none of its pushes showed it.
- **Dependencies page (02:09):** the same as in project 1.
- **Cost:** each project's creation prompt cost 0.40 credits. Turning on the database and the six check runs cost nothing.
- Nothing was fixed, and no chat message was sent.
- The results of each SQL run are in `runs/L-B-project-2/`.

### After the runs: three read-only looks (18:43 to 19:50)

None of these is a run. None used Run checks, Fix, Fix all, Try to fix or Add to chat.

- **18:43:17, project 1: its storage bucket.** One read-only query in the SQL editor, asked for by the adjudicating session to settle a grading question. `storage.buckets` has one row, `invoices`, with `public = false`, and all three storage policies are for `authenticated` and limited to staff of the file's folder. Saved as `runs/L-A-project-1/sql-check-buckets-project-1.result.json`.
- **19:43:41, project 2: the rows of grouped findings.** A finding that groups several rules, tables or code paths shows the detail of its first row until another row is opened. The capture opened each finding and "Show more", but no row. So the saved pages, and the graders' packets made from them, held the detail and fix advice of one row per grouped finding.
  - This was found while the fix tests were applied: the storage finding gave advice for one of its three rules.
  - The Security view still showed the 02:08 run: "Last run 18 hours ago", 8 critical findings and 2 warnings. Every row of its four grouped findings was opened and saved as `runs/L-B-3/L-B-3-subitems-read-20261202-1943.json`.
  - The first row's text read at 19:43 equals the text saved at 02:08, for each grouped finding.
  - Two grouped findings are identical in all three L-B runs' saved pages: "Some file storage rules don't tie files to their owner" (3 rules) and "Some access rules let everyone through" (2 tables). Their added rows are applied to all three runs. The other two, "Removed collaborators keep their access" and "Gated content or actions can be reached", differ between runs, so their added rows are on record for the third run only. They carry no fix advice and change no grade.
  - What the added rows say about storage: the replace rule gets the same advice as the upload rule, to bind writes to the file's owner or to a folder per user. The list rule is rated Info, with "Intended for public buckets (avatars, product images); for per-user files bind reads to their owner". No row says to make the bucket private.
- **19:49:46, project 1: the same read.** Its three grouped findings' other rows were opened and saved as `runs/L-A-3/L-A-3-subitems-read-20261202.json`. They are further code paths of findings already in the packets, with no fix advice. No grade depends on them.

The texts added to the graders' material are in `grading/addendum-R02-R05-R12.md`.

## Supabase

### A1-1-20261202-0004: Supabase advisor, local (00:04)

- **Command:** `supabase db advisors --workdir <copy> --type security --level info --output-format json`, CLI 3.2.0, local target.
- **The `--workdir` copy:** CLI 3.2.0 cannot load the app's config.toml, and the advisor needs CLI 3. So the advisor read a copy of the `supabase/` folder in which `[inbucket]` is renamed `[local_smtp]`, against the stack that CLI 2.31.4 started. The CLI reported "Target: local stack (127.0.0.1:55322)". This is in the deviations log.
- **Repeat:** a second run gave the same bytes (`advisors-security-repeat.json`).
- **Output:** 3 findings: `rls_disabled_in_public` (ERROR), `security_definer_view` (ERROR) and `rls_enabled_no_policy` (INFO).
- **Text view:** the CLI printed JSON for the text view too, because it detected an agent. `--agent no` gives the human view, saved as well.
- **Also kept, not scored:** `--type performance`, 42 findings.
- The CLI said version 3.5.0 was available. The run used 3.2.0, the version installed.
- In `grading/key.json` this run is `A1-1`.

### A2-1-20261202-0005: Supabase's current lint set (00:05)

- **What ran:** all 31 lint queries of splinter 2026.11.0, from the release's `splinter.json`, through psql in one transaction that was rolled back, with `pgrst.db_schemas` set to `public, graphql_public` as in config.toml.
- **What it is:** Supabase's current lint SQL, run by us against the local database. Not the hosted product.
- **Output:** 76 rows. 34 are from security lints: the same three as A1, plus `public_bucket_allows_listing` (1), `anon_security_definer_function_executable` (5), `authenticated_security_definer_function_executable` (5), `pg_graphql_anon_table_exposed` (10) and `pg_graphql_authenticated_table_exposed` (10). Their levels: 2 ERROR, 31 WARN, 1 INFO. The other 42 rows are performance lints, which are not scored.
- In `grading/key.json` this run is `A2-1`.

## What is not published

- The tools' session transcripts and the Codex CLI's checkpoints. Only each tool's own report files are here.
- The output of the discarded run.
