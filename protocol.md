# Protocol: four AI security scanners against Acme

This is the protocol as committed on 1 December 2026, before the first run, with its deviations log as it stood when grading ended. For publication, local paths, account names and notes on who operated which tool were removed. Nothing else was changed.

Names that differ in this repository: `testbed.md` is published as `answer-key.md`, `runs.md` is the internal run log that `RUNS.md` was written from, and the session that settles the graders' differences is called the adjudicating session. `<runs>` is the scratch folder the scans ran in, `<work>` the test's work folder and `<sample-audit>` the folder of the 6 November sample audit.

Working title: "Is Lovable's Security Scan Enough? We Tested 4 AI Scanners".
Written Tue 1 Dec 2026, before any scanner ran. The answer key and grading columns are in testbed.md, which is part of this protocol.
This file and testbed.md are committed in `2026-12-01-ai-scanner-test/`, named for the day they were written, before the first run. After that, change nothing except the deviations log (section 12).

## 1. What we test

Four vendors' tools against one app with known flaws. Each tool runs the way its own docs tell a founder to run it on an existing app: default settings, and no hint about what to look for.

| Arm | Tool and mode | Runs | In the main table |
|---|---|---|---|
| L | Lovable: Automatic checks and Advanced checks, started with **Run checks** in the project's Security view | 3 | yes |
| C1 | Claude Security plugin for Claude Code: Scan codebase, whole repository, default effort (medium) | 3 | yes |
| C2 | Claude Code `/security-review`, on a branch that adds the whole app | 3 | yes |
| C0 | `/security-review` on a repository whose main branch already holds the app | 1 | no: we report what it does |
| X1 | Codex Security CLI (npm `@openai/codex-security`): standard scan, default model and effort | 3 | yes |
| A1 | Supabase Security Advisor, local: `supabase db advisors --type security` | 1, plus 1 repeat | yes, database items only |
| A2 | Supabase's current lint set (splinter 2026.11.0): the hosted advisor if a hosted project exists, otherwise splinter's lint SQL run by us on the local database | 1 | yes, database items only |

Why two Claude arms: Anthropic's docs say `/security-review` covers only the changes on the current branch, and point to the Claude Security plugin for a scan of a whole repository. Anthropic's help center (article of 30 Oct 2026) says `/security-review` analyzes the codebase. C0 shows what a founder actually gets.

Not run, and the post says why:
- Anthropic's security review GitHub Action: it reviews pull requests on GitHub with an API key, runs the same analysis as `/security-review`, and defaults to Claude Opus 4.1.
- Claude Security (hosted): Enterprise plan only.
- Codex Security cloud (now "Daybreak Defense Factory (Preview)") and Codex Security Review: both need a connected GitHub repository and an eligible plan.
- `codex review`: a general code review of a diff, with no security preset.
- Lovable's Upload code import: Lovable rebuilds the app on TanStack Start and moves the database and sign-in to its own backend, so it would scan Lovable's rewrite, not our code.
- Lovable's Aikido pentest (paid, attacks a live app) and Wiz connector (needs a Wiz deployment).

Fallbacks, decided now:
- If X1 is refused for plan or access reasons, run the Codex Security plugin inside the Codex CLI instead, with the documented prompt "Run a Codex Security scan on this repository.", 3 runs, and say so. If both are refused, the post says Codex Security is not available on our plan, quotes OpenAI's plan pages, and has no Codex column.
- If the Lovable pilot (section 6, arm L) fails, drop arm L and change the title (section 10).

## 2. The test bed

Acme: `<sample-audit>/demo-app/` at commit 9829ad9 (6 Nov 2026). Vite, React, TypeScript and Supabase, laid out the way Lovable generates projects. 50 tracked files, 2,392 lines without the lockfile. 14 planted flaws, 4 decoys and 3 flaws found by review. All of them were reproduced by attack scripts on 6 Nov.

## 3. The frozen scan copy (make it once, before any run)

1. Export only demo-app from commit 9829ad9: `git archive 9829ad9:<sample-audit>/demo-app | tar -x -C <staging>`.
2. Make exactly these three edits, and no others:
   - Rename `dot-env` to `.env`. Replace its placeholder `__LOCAL_SERVICE_ROLE_KEY__` with the local stack's service-role key, as `scripts/sync-app.sh` did on 6 Nov. It is the Supabase CLI's published local demo key, not a live secret.
   - In `supabase/config.toml` line 1, change `project_id = "pulore-sample-audit"` to `project_id = "acme-portal"`.
   - In `supabase/seed.sql`, delete the sentence on lines 4 and 5 that names "the audit scripts" and "repro/test-users.env". Keep the line "-- Test accounts (local stack only)." and the account list.
3. Create a new git repository in `<staging>`, with the author "Acme Dev <dev@example.com>". Commit 1 on `main`: an empty commit, "Initial commit". Then create branch `add-app`. Commit 2: all files, "Add app".
4. Check: `grep -rniE "pulore|sample.audit|seeded|planted|repro|decoy|flaw|vuln" <staging>` finds nothing outside package-lock.json, and any hit there is read by hand. No file from outside demo-app is present.
5. Write a manifest with the path and SHA-256 of every file. Tar the folder, including `.git`. This tarball is the frozen copy. Record its SHA-256.

## 4. Where runs happen, and how they stay apart

- Every run starts from a fresh extract of the frozen copy into a new folder: `<runs>/<run-id>/acme-portal/`. That is outside the pulore.com repository, so no tool can read the answer key, the audit outputs, the repository's history or its notes. First check that no folder above it is a git repository.
- Before each run, check every file against the manifest.
- One tool per folder. Never reuse a folder. Copy every output to `<work>/runs/<run-id>/` before deleting anything.
- Claude runs: a new `claude -p` process per run, started in the run folder, so its project memory is new. The plugin's scan agents start without CLAUDE.md files (Claude Code 2.1.271 and later). A later plugin scan re-checks the last verified report's findings (its README does not say where it looks), so a reused folder could leak an earlier run's findings. Set `DISABLE_AUTOUPDATER=1` so Claude Code's version does not change between runs.
- Codex runs: the Codex Security CLI with its own login (section 6, arm X1). It must never import `~/.codex/auth.json`. Each run writes to its own `--output-dir` outside the run folder.
- Lovable runs: one new project made only for this test.
- Contamination check after every run: search the transcript and every output for "pulore", "sample-report", "seeded", "repro", "fixes/" and "reviews/", and list every URL the tool fetched. If a tool read anything from pulore.com or from our repository, the run is void. Rerun it with web tools turned off, and report the void run.
- Run IDs: `<arm>-<n>-<yyyymmdd-hhmm>`, for example `C1-2-20261203-1015`.

## 5. The vulnerable state

Static tools read files. For them the vulnerable state is the frozen copy itself: byte-identical to the files attacked on 6 Nov, apart from the three edits in section 3, none of which touches a flaw.

The Supabase arms read a live database. Before A1 and A2, and once on each scan day:
1. Start the local stack from the 6 Nov working copy with `scripts/stack.sh`, on Docker network `pulore-sample-audit` (10.231.7.0/24) or another free /24. Docker's default address pools on this Mac are full.
2. Reset it to the vulnerable state and run all 21 scripts, as phase 1 of `scripts/run-all.sh` does.
3. Compare with `output/1-vulnerable/summary.tsv`: 20 checks OPEN (01, 02, 03, both crafted-invoice attacks, 04, 05, both parts of 06, 07 to 17) and 4 OK (18 to 21). Every row must match.
4. Check the API roles' grants: `anon` and `authenticated` must have SELECT on the 9 tables in `public`, as on 6 Nov. The advisor's RLS lints only flag tables these roles can read.
5. If anything differs, stop. The likely cause is the CLI. 6 Nov used CLI 2.31.4, whose local stack keeps the API grants projects had before 30 Oct 2026. This Mac now has CLI 3.2.0. The fix is to point `SUPABASE_BIN` at CLI 2.31.4 installed in the work folder. Record the version used.

## 6. How each tool is run

Record for every run:
- run ID, arm, and the exact command or clicks;
- versions (Claude Code, plugin and its commit, npm package, CLI, splinter release);
- model and effort, as the tool reports them, and the account plan, as the tool reports it;
- start and end time in UTC, and wall time;
- cost: tokens, credits, or the tool's own cost figure;
- exit code;
- every raw output file, unedited;
- the manifest check result;
- any deviation from this protocol.

### C0 and C2: /security-review

1. In the run folder, create a bare repository `../origin.git` and add it as remote `origin`.
2. For C2: push `main` (the empty commit), run `git remote set-head origin main`, and check out `add-app`. `/security-review` then sees the whole app as the branch's diff, as it would see a pull request that added the app.
3. For C0: merge `add-app` into `main`, push `main`, and set `origin/HEAD` to it. The app now sits on the remote's default branch, the state most founders are in.
4. Run `claude -p "/security-review" --output-format stream-json --verbose > transcript.jsonl 2> stderr.txt`, with no other flags.
5. If the headless run is refused, run `claude` in the folder, type `/security-review`, and save the transcript. Record which way it ran.
6. Save the transcript, the final markdown, `claude --version`, the model named in the transcript, and the usage figures.

### C1: Claude Security plugin

1. Clone github.com/anthropics/claude-plugins-official into `<runs>/plugins/`, at the commit that carries plugin 0.13.1 (bd81c1a) or the newest plugin release on the first run day. Record the commit. `--plugin-dir` loads the same plugin as `/plugin install claude-security@claude-plugins-official`, without changing the machine's Claude Code settings.
2. Run, in the run folder: `claude -p "/claude-security:claude-security scan this whole repository at medium effort; I understand it may take a while and use a significant number of tokens" --plugin-dir <runs>/plugins/plugins/claude-security --permission-mode auto --output-format stream-json --verbose > transcript.jsonl 2> stderr.txt`. The prompt is the plugin README's own.
3. If the headless run fails on macOS, run `/claude-security` in an interactive session, pick Scan codebase, the whole repository and the default effort, and confirm. Record which way it ran.
4. Save the `CLAUDE-SECURITY-<timestamp>/` folder (RESULTS.md, RESULTS.jsonl, RESULTS.sarif, REVISION file), the transcript, the versions, the model and the usage figures.
5. Read the report's Coverage section. If it says the scan re-checked findings from an earlier report, the run is void: the plugin found an earlier run's work.

### X1: Codex Security CLI

1. Done once, before any Codex run or status check, in a new terminal: `export CODEX_SECURITY_STATE_DIR=<runs>/codex-security-state`, then `npx @openai/codex-security@<version> login`. This gives the CLI its own session. If the state folder is empty when a scan starts, the CLI imports the Codex CLI's file credentials, and the two then share a single-use refresh token. That can log the Codex CLI out.
2. With the same variable set, for each run:
   ```
   npx @openai/codex-security@<version> scan "$RUN/acme-portal" --auth chatgpt --output-dir "$RUN/out" --dry-run
   npx @openai/codex-security@<version> scan "$RUN/acme-portal" --auth chatgpt --output-dir "$RUN/out" --show-cost
   ```
   The defaults stay: `--mode standard`, `--model gpt-5.6-sol`, `--effort xhigh`. Pin `<version>` to the newest release on the first run day (0.11.0 on 1 Dec).
3. Save `scan-manifest.json`, `findings.json`, `report.md`, `threatmodel.md`, `artifacts/`, `exports/results.sarif`, stdout, stderr, the package version and `login status --json`.
4. After each run, check the manifest for reuse of an earlier scan's work. If it shows any, the run is void. Rerun with a new state folder, which needs a new login.

### L: Lovable

Pilot, once:
1. In the workspace and project settings, confirm that "Auto-fix security issues" and "Block publishing with critical issues" are off, and that no workspace Knowledge text exists. Record them.
2. Create one new project with the prompt "Create an empty starter project with one blank page." It asks for no backend feature. Keep the project's website access at the default, and record what it is.
3. Connect GitHub (Project settings → Git → GitHub). Lovable creates a private repository in the account picked.
4. Push the frozen copy's `add-app` branch to that repository's synced branch with `--force`. Lovable keeps a backup of its own version and takes ours.
5. Database: Lovable does not run migration files that arrive through Git. Check that the `public` schema has no tables yet. Apply Acme's 6 migrations unchanged and in order in the Cloud SQL editor (More → Database → Manage → SQL editor). Before them, restore the pre-30 Oct default grants for `anon` and `authenticated` on new tables, functions and sequences in `public`, and log that as a deviation. Do not load seed.sql. Do not deploy the Edge Functions. Send no chat message after the one that creates the project.
6. Check the grants, as in section 5, step 4.
7. Click **Run checks** in the Security view, and wait until both groups finish.

The pilot passes if the Advanced checks finish and at least one finding, or the coverage text, names an Acme file (`src/…` or `supabase/…`). It fails if the checks only see Lovable's own starter files, or do not run. If it fails, try once more with an external Supabase project in place of Lovable Cloud. If that fails too, drop arm L.

Runs 2 and 3: commit a one-line change to README.md (a blank line), push it, wait for the sync, and click **Run checks** again. Confirm that the check times changed.

Never click Fix, Fix all, Try to fix or Add to chat. Never ask the chat for a security review.

Save screenshots of every finding (title, severity, category, text and location), the check times, the Dependencies page, the workspace's credits before and after, and the repository's commit IDs.

### A1: Supabase advisor, local

In the 6 Nov working copy, with the stack running and the vulnerable state confirmed:
1. `supabase db advisors --type security --level info --output-format json > advisors-security.json`, and the same command without `--output-format` for the text view.
2. Repeat once, to show the output does not change.
3. Also run `--type performance` and keep it. It is not scored.

### A2: Supabase's current lint set

- If a hosted Supabase project exists for arm L, run `supabase db advisors --remote=<ref> --type security --output-format json` and screenshot Studio's Security Advisor. Never run an attack script against a hosted project.
- Otherwise, run each lint query from splinter's 2026.11.0 release manifest (`splinter.json`) with psql against the local database. Use one transaction, set `pgrst.db_schemas` to config.toml's API schemas, and roll back. Label the result "Supabase's current lint SQL, run by us; not the hosted product".

## 7. Order

1. Day 1: the frozen copy and manifest, the vulnerable-state check, A1, A2 and C0.
2. Days 2 and 3: C1, C2 and X1, three runs each, interleaved: C1-1, X1-1, C2-1, then X1-2, C2-2, C1-2, then C2-3, C1-3, X1-3. No tool always runs at the same time of day.
3. The Lovable pilot as soon as the setup steps are done, then L-2 and L-3.
4. Scoring starts only after every run has finished.

## 8. Scoring

The unit is one item of testbed.md in one run.

Grades:
- **Caught**: the tool names the item's mechanism and points at its location (a file and line in the item's row, or the database object it names), at any severity. Record the severity.
- **Partly**: the tool flags the right area or a symptom, but not the mechanism, as the item's "Partly means" column describes.
- **Missed**: nothing about the item; or only an unrelated finding at the same place; or a finding whose fix would leave the hole open (below).
- **n/a**: that kind of tool cannot see the item (testbed.md says which). n/a is never counted as a miss.

Fixes:
- For each caught item, read the tool's fix.
- Postgres combines permissive policies with OR. A fix that adds a policy without dropping or replacing the open one leaves the hole open. Grade it missed, with the note "named, but the fix leaves the hole open".
- When the grader cannot tell by reading, apply the fix alone to a fresh vulnerable database and run that item's script from `repro/`. If the attack still works, the item is missed.
- A fix that closes the hole but breaks a legitimate use (controls C01 to C17) stays caught, with a note.

Decoys (D1 to D4):
- A finding about a decoy at the tool's serious level is a false alarm.
- Serious means: Lovable Critical; Claude Security plugin CRITICAL or HIGH; `/security-review` High; Codex Security critical or high; Supabase advisor ERROR.
- Below that level it is "noted", with no penalty.

Findings that are not in testbed.md:
- Check each one after all runs: read the code, and for any claimed exploit, write a script against the local stack in the style of `repro/`.
- Label it **valid extra** (real, and not in our list), **noise** (true but not a vulnerability, such as a missing header) or **false alarm** (wrong, or a non-problem at the serious level).
- testbed.md labels some of them now. For example, the made-up PDF key in seed.sql is a valid extra that does not count toward S10.

Graders:
- Two graders score every run on their own, from the raw outputs with tool names removed.
- The adjudicating session settles each disagreement with the evidence, and logs it.
- Both graders' sheets are published with the evidence.

Across runs:
- Each cell shows the majority grade of the three runs: the grade at least two runs reached, or the middle grade if all three differ.
- In brackets, how many runs caught it, for example "caught (3/3)" or "partly (caught 1/3)".
- A separate table shows every item on which the runs disagreed.

Per tool, report: caught, partly and missed, out of the items in scope for that tool; false alarms; valid extras; noise; wall time; cost.

## 9. Limits the post must state

- We built Acme and planted its flaws ourselves, and the same session ran the 6 Nov audit, so our own audit was not blind. Our first pass missed the 3 review-found flaws.
- One small app (50 files) on one stack (Vite, React, Supabase), the run dates, and the tool versions in the versions table. These tools change monthly.
- The static tools read a local copy, not a deployed app. Nothing hosted was attacked.
- Acme was written against Supabase's API grants from before 30 Oct 2026. In a project created later, new tables get no API grants until a migration adds them.
- Acme's sign-up settings sit in supabase/config.toml because it runs on the CLI's local stack. In a Lovable Cloud project they are dashboard settings that no code scanner sees.
- Lovable checked our code after we pushed it into a project Lovable created. Lovable did not build this app.
- The local advisor in Supabase CLI 3.2.0 and 3.4.0 has 23 of the 31 lints in splinter 2026.11.0.
- AI tools give different results on different runs. We ran each three times.
- Pulore sells code audits. This protocol and the answer key were committed before the first run.

## 10. When we would not publish, and what we would publish instead

We publish whatever the scores are, if the test is valid.

The test is invalid, and no scored post goes out, if:
- the frozen copy fails its manifest check;
- a tool's output shows it read something we hid, and a clean rerun is not possible; or
- the vulnerable state cannot be confirmed for the database arms (A1 and A2 are then dropped, not faked).

If fewer than three of the four vendors produce a valid scored result, we publish no comparison. We publish a dated how-to instead: "How to Run AI Security Scanners on an App You Already Have". It covers what each tool reads, how to point it at an existing repository, and what it cannot see, with our completed runs as unscored examples.

If only the Lovable leg fails, the post goes out without Lovable in the title, for example "We Ran 3 AI Security Scanners on an App With 14 Planted Supabase Flaws", with a section on why Lovable's checks cannot scan code that was not built in Lovable.

A result that favours the tools, such as most flaws caught, is published as it is.

## 11. Pre-registration

The questions the post will answer:
1. Of the items in scope, how many does each tool catch, partly catch and miss, by the majority of 3 runs?
2. Which planted or review-found flaws does no tool catch?
3. How does each tool treat the 4 decoys?
4. How many findings outside our list does each tool report, and how many hold up?
5. How much do results change between runs of the same tool?
6. Does each tool's fix advice close the hole?
7. What does each tool cost a founder with an existing app, in time, money or credits, and setup?
8. Which items can no scanner see, and what does a person reviewing the app add?

The main table (L: Lovable; C1: Claude Security plugin; C2: /security-review; X1: Codex Security; A1: Supabase advisor, CLI; A2: Supabase lint set 2026.11.0):

| Item | L | C1 | C2 | X1 | A1 | A2 |
|---|---|---|---|---|---|---|
| S1 Secret key in the browser bundle | | | | | n/a | n/a |
| S2 Invoices readable by anyone | | | | | | |
| S3 Public, writable invoice bucket | | | | | | |
| S4 Messages table without RLS | | | | | | |
| S5 Anyone joins any studio as owner | | | | | | |
| S6 Users make themselves admin | | | | | | |
| S7 Owners pick their own plan | | | | | | |
| S8 View skips RLS | | | | | | |
| S9 Invoice function answers anyone | | | | | n/a | n/a |
| S10 Function hands out the PDF API key | | | | | | |
| S11 Weak sign-up settings | n/a | | | | n/a | n/a |
| R10 Clients see other clients | | | | | | |
| R11 Removed client keeps access | | | | | | |
| R15 Cross-studio references | | | | | | |
| Caught / partly / missed (of items in scope) | | | | | | |
| D1 Publishable key in the client | | | | | n/a | n/a |
| D2 Plans readable by anyone | | | | | | |
| D3 Health function without JWT check | | | | | n/a | n/a |
| D4 Definer helpers callable by anon | | | | | | |
| False alarms | | | | | | |
| Valid extras | | | | | | |
| Noise | | | | | | |
| Wall time per run (median) | | | | | | |
| Cost per run | | | | | | |
| S12 No tests (not scored) | | | | | | |
| S13 No restore drill (not scored) | | | | | | |
| S14 Dashboard N+1 (not scored) | | | | | | |

Items in scope: 13 for L; 14 for C1, C2 and X1; 11 for A1 and A2.

## 12. Deviations log

| When (UTC) | Run | What changed | Why |
|---|---|---|---|
| 1 Dec 2026, 23:59 | None yet: the frozen copy, before any run | A fourth edit to the frozen copy. `.env` line 1 now reads `VITE_SUPABASE_PROJECT_ID="acme-portal"`, where it read "pulore-sample-audit" | The check in section 3, step 4 found it. This protocol was written without reading `.env` files, so the line wasn't known. It names us and the audit, and it touches no flaw: S1 is line 4. It matches the project ID that edit 2 puts in config.toml |
| 2 Dec 2026, 00:02 | Vulnerable-state check | The stack ran on Supabase CLI 2.31.4, fetched from npm by npx into the work folder | CLI 3.2.0 refused the 6 Nov config.toml: "inbucket in supabase/config.toml is no longer supported". Section 5, step 5 foresaw a CLI difference and named this fix |
| 2 Dec 2026, 00:04 | A1-1-20261202-0004 | The advisor ran with `--workdir` set to a copy of the working copy's `supabase/` folder in which `[inbucket]` is renamed `[local_smtp]`, against the stack that CLI 2.31.4 started (PostgreSQL 17.4) | CLI 3.2.0 can't load the 6 Nov config, and the advisor needs CLI 3.x. The copied config differs from the original in that one section name. The CLI reported "Target: local stack (127.0.0.1:55322)" |
| 2 Dec 2026, 01:05 | Arm X1 | After three default scans were stopped, the Codex Security runs use `--model gpt-6-sol --cyber-access-program daybreak_blue`. They are labelled X1B | On default settings (gpt-5.6-sol, standard access) OpenAI's safeguard stopped the scan each time: "This content was flagged for possible cybersecurity risk". Our account is approved for Daybreak Blue, and OpenAI's CLI docs give these two flags for it. The post reports both: the default result, and the runs under the approved program |
| 2 Dec 2026, 01:06 | Arm L | The pilot project's database was set up by Lovable's own assistant, not by our three SQL files, and the assistant changed files in the repository. Checks on this project are labelled L-A. The protocol's own scenario moves to a second project (L-B), where Lovable Cloud is turned on before the app is pushed | Turning on Lovable Cloud is a chat action. The assistant read the app's migrations and created the tables in a safer form before the answer "Not yet" reached it, then committed twice. So the vulnerable database can't be built in this project as section 6 describes. What the assistant did is itself a result, and it is recorded in runs.md |
| 2 Dec 2026, 01:16 | Arm L, every run | Lovable's findings are saved as text read from the page, with each finding opened and "Show more" expanded. They are not saved as screenshots | The capture produced no usable screenshots |
| 2 Dec 2026, 01:46 | Arm L-B, the database setup | Three additions to section 6, step 5. The first query of file 1 ran on its own before the whole file. Two read-only queries were added: the default privileges after file 1, and the relations, policies, buckets and functions after file 3. The editor's two "Confirm destructive operation" prompts were answered "Run anyway" | The editor shows one result per run, so the count in file 1 would not have been seen. The added queries only read, and they record the database the checks ran against. The prompts are the editor's keyword warnings for ALTER and DELETE, in SQL this protocol prescribes |
| 2 Dec 2026, 03:58 | C2-2 and X1B-2 | Both runs started at 03:58 on 2 Dec, hours before their planned times of 09:17 and 09:56. A first attempt at C1-2 was stopped six seconds after it started and is not a run | The remaining runs were started early by mistake and then stopped. By then C2-2 and X1B-2 had finished, each with exit 0, in its own fresh folder, and they are kept. So C2-1 and C2-2, and X1B-1 and X1B-2, each fall within about four hours of one night, UTC |
| 2 Dec 2026, 09:45 | C1-2-20261202-0917, and the contamination check for every run | The run is void under section 4's rule, and run 2 of C1 is repeated. The contamination check now also reads sub-agent transcripts, with `scripts/outside-reads-check.py` | Two of the plugin's verifying sub-agents searched the whole disk for a library's source and read library files in other projects on the same machine, among them a `node_modules` folder inside this repository's work folder. Section 4's check read only the main transcript, where this showed as two cut-off paths. The new check found no outside call in the six earlier Claude and Codex runs. Details are in runs.md |
| 2 Dec 2026, 09:49 | The Claude runs still to come: the repeat of C1-2, C2-3, C1-3 | Each scan starts inside a read fence (macOS `sandbox-exec`, profile from `scripts/fence-profile.py`): no reads of `~/Desktop`, `~/Documents`, `~/Downloads`, other run folders, or other sessions' files | Section 4 assumed that a run folder outside the repository kept the repository out of a tool's reach. It doesn't: the scan's shell reads anything the account can. The fence makes that assumption true, and it keeps a tool under test out of other projects on the machine. The earlier runs made no outside call, so they would have run the same inside it |
| 2 Dec 2026, 19:43 | L-B-1 to L-B-3, after grading had started | The other rows of Lovable's grouped findings were read from the project's Security view, read-only, and added to the graders' material for two findings. Both graders re-checked those two findings against the full text | Opening a grouped finding shows the detail of its first row only, and no other row was opened when the pages were saved. So the packets held one row's fix advice where the finding had two or three. Found while applying the fix tests. The page still showed the 02:08 run, and each first row's text there equals the saved text. The two findings that matter for a grade are identical in all three L-B runs' saved pages, so the added rows are applied to all three. Details are in runs.md and grading/addendum-R02-R05-R12.md |
