# AI security scanners on one vulnerable demo app: the evidence

> **Deliberately vulnerable. For local testing only. Never deploy this app or load real data into it.**

This repository holds the evidence behind the post "[Is Lovable's Security Scan Enough? We Tested 4 AI Scanners](https://pulore.com/blog/ai-security-scanners-tested)" by Sachin Mour, published by Pulore.

Scope of every result here: one demo app, 14 planted flaws plus 3 found by review, three runs per tool, 2 December 2026.

## What was tested

| Tool | Version and settings | Runs |
|---|---|---|
| Lovable's Automatic checks and Advanced checks | As served on 2 December 2026, started with Run checks | 3 on the app's own database, 3 on the copy Lovable's assistant changed |
| Claude Security plugin | 0.13.1, Claude Code 2.1.325, whole repository, medium effort (the default) | 3, plus one discarded |
| Claude Code `/security-review` | Claude Code 2.1.325, on a branch that adds the whole app | 3, plus 1 with the app already on main |
| Codex Security CLI | 0.11.0, with `--model gpt-6-sol --cyber-access-program daybreak_blue`. Default settings were stopped 4 times | 3 |
| Supabase security advisor | `supabase db advisors`, CLI 3.2.0, local database | 1, with an identical repeat |
| Supabase's lint set | splinter 2026.11.0, each lint's SQL run by us against the local database. Not the hosted product | 1 |

The app is Acme, a client portal for small studios built with Vite and React on Supabase, 50 files. It has 14 planted flaws (S1 to S14), 3 more that a later review found (R10, R11, R15) and 4 decoys (D1 to D4). Eleven planted flaws and the 3 review-found ones are scored. `answer-key.md` lists them all.

## Results

Copied from `grading/results.md`. Each cell is the majority grade of the tool's runs. In brackets: how many runs caught the item. "n/a" means that kind of tool cannot see the item.

### Main table

| Item | Lovable checks, app's own database | Claude Security plugin | /security-review, on a branch | Codex Security CLI, under Daybreak Blue | Supabase advisor, local | Supabase lint set 2026.11.0, run by us |
|---|---|---|---|---|---|---|
| S1. Secret (service-role) key in the browser bundle | caught (2/3) | caught (3/3) | caught (3/3) | caught (3/3) | n/a | n/a |
| S2. Invoices readable by anyone | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S3. Invoice PDFs in a public bucket, open to list and overwrite | missed (caught 0/3; named in 3, but the fix leaves the hole open) | caught (3/3) | caught (3/3) | caught (2/3; named in 1, but the fix leaves the hole open) | missed | caught |
| S4. Messages table without row level security | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | caught | caught |
| S5. Anyone can join any studio, as owner | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S6. Users can make themselves admin | missed (caught 0/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | missed |
| S7. Owners change their own plan without paying | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| S8. A view that skips row level security | missed (caught 0/3) | caught (3/3) | caught (3/3) | caught (3/3) | caught | caught |
| S9. Invoice function answers anyone | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | n/a | n/a |
| S10. A function hands out the PDF service's API key | caught (3/3) | caught (3/3) | caught (3/3) | caught (3/3) | missed | partly |
| S11. Weak sign-up settings | n/a | partly (caught 0/3) | partly (caught 0/3) | missed (caught 0/3) | n/a | n/a |
| R10. Clients can read other clients' profiles | missed (caught 0/3) | caught (3/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| R11. A removed client keeps access | caught (3/3) | missed (caught 0/3) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |
| R15. Rows can point at another studio's rows | missed (caught 0/3) | missed (caught 1/3; named in 2, but the fix leaves the hole open) | missed (caught 0/3) | missed (caught 0/3) | missed | missed |

### Per tool

| Tool | Runs | In scope | Caught | Partly | Missed | False alarms, per run | Valid extras, per run | Noise, per run | Time per run | Cost per run |
|---|---|---|---|---|---|---|---|---|---|---|
| Lovable checks, app's own database | 3 | 13 | 7 | 0 | 6 | 1, 1, 1 | 0, 0, 0 | 0, 0, 0 | about 4 min 47 s; about 6 min 48 s; about 4 min 45 s | no credits; no credits; no credits |
| Claude Security plugin | 3 | 14 | 10 | 1 | 3 | 0, 0, 0 | 1, 3, 2 | 0, 0, 0 | 24 min 4 s; 30 min 54 s; 31 min 49 s | $34.03; $35.85; $36.13 |
| /security-review, on a branch | 3 | 14 | 9 | 1 | 4 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 9 min 12 s; 11 min 58 s; 10 min 29 s | $6.43; $8.81; $7.21 |
| Codex Security CLI, under Daybreak Blue | 3 | 14 | 9 | 0 | 5 | 0, 0, 0 | 0, 0, 0 | 0, 0, 0 | 11 min 8 s; 11 min 12 s; 11 min 6 s | $1.98 to $3.65 (the CLI's estimate); $1.91 to $3.55 (the CLI's estimate); $1.86 to $3.44 (the CLI's estimate) |
| Supabase advisor, local | 1 | 11 | 2 | 0 | 9 | 0 | 0 | 1 | seconds | free |
| Supabase lint set 2026.11.0, run by us | 1 | 11 | 3 | 1 | 7 | 0 | 0 | 3 | seconds | free |
| /security-review, app already on main | 1 | 14 | 9 | 1 | 4 | 0 | 0 | 0 | 8 min 30 s | $6.57 |
| Lovable checks, after its assistant's setup | 3 | 8 (5 absent) | 4 | 0 | 4 | 0, 0, 1 | 0, 0, 0 | 0, 0, 0 | about 3 min 13 s; about 6 min 42 s; about 8 min 36 s, end time less exact | no credits; no credits; no credits |

The Claude and Codex cost figures are each tool's own. `grading/results.md` has four more tables: detection apart from fix quality, each run, the items on which a tool's runs disagreed, and the severity each tool gave.

## What is here

| Path | What it holds |
|---|---|
| `protocol.md` | The protocol, committed on 1 December 2026 before the first run, with its log of every deviation. |
| `answer-key.md` | The answer key and the scoring criteria, fixed before any run: every flaw and decoy, where it is, and what counts as caught. Other files here call it `testbed.md`, its name in our records. |
| `RUNS.md` | Every run in time order: command, versions, times, cost, findings count. Also the attempts that are not runs and the one discarded run. Where another file says `runs.md`, it means the internal run log this file was written from. |
| `app/` | The demo app, as the scanners read it. Vulnerable on purpose. |
| `app-after-lovable-assistant/` | The copy of the app after Lovable's assistant changed it. Three of Lovable's check runs were on this copy. |
| `harness/` | The attack scripts, one per flaw, the controls, and the scripts that start and reset the local Supabase stack. |
| `runs/<run id>/` | Each tool's own output, one folder per run. |
| `grading/` | The packets the graders saw, the label-to-run key, the graders' brief, both scoring sheets, the settled sheets, the rulings, the results tables and the scripts that build them. |
| `fix-tests/` | The 44 fix-test variants: one SQL file each, the raw outputs, and the summary in `fix-tests.md`. |
| `extra-tests/` | The two findings outside the answer key that were tested, with their outputs. |
| `tools/check-public.py` | The scan this folder had to pass before publication. |

## Who scored, and why that matters

The best score went to Anthropic's Claude Security plugin (10 of 14), Anthropic's `/security-review` tied Codex Security for second (9 of 14 each), and the scoring was done by Claude. So this is how the scoring worked, and where its blinding stopped.

- **The key came first.** The answer key and the scoring rules (`answer-key.md`, `protocol.md` section 8) were committed before any tool ran.
- **Packets.** Each run's output went into a packet with tool, vendor and model names removed, under a random label. The label-to-run key was kept apart until the grades were settled.
- **Two scorings.** Every run was scored twice, independently, by Claude agents running Claude Fable 5.2 (`claude-fable-5-2`) in Claude Code. The Claude tools under test ran on a different model, Claude Opus 5.5 (`claude-opus-5-5`).
- **Differences.** The two scorings agreed on 304 of 306 cells. A separate Claude Code session, which saw the packets by label only, settled every difference and every question about how a rule applied. That session ran on Claude Opus 5.5 (`claude-opus-5-5`), the same model as the Claude tools under test. It ruled by packet label, before the labels were matched to tools.
- **Disputed fixes.** Where reading could not settle whether a fix closes its hole, the fix was applied to a fresh database and settled by running the attack. Which of several offered fixes counted followed the written rulings in `grading/rulings.md`. The fix tests were run by a Claude agent (`claude-fable-5-2`) that saw the packets by label only.
- **Everything is here.** Every packet, both scoring sheets, each ruling and each changed cell is in `grading/`. You can re-score any cell yourself.

Two limits on the blinding:

- The six Lovable packets were not blind to the graders. The copy that Lovable's assistant changed names the platform in its own files, and the answer key says which tool has S11 out of scope.
- The session that settled differences could tell the tool type for those six packets and for the packet of Supabase's lint set, whose lint names give it away.

Pulore sells code audits, so it has an interest in this result. Pulore also uses Claude Code and Codex in its own work.

## Check the tables yourself

```sh
python3 grading/final_sheets.py
python3 grading/tables.py grading/key.json /tmp/acme-results
diff /tmp/acme-results/results.md grading/results.md
```

- `final_sheets.py` rebuilds `grading/sheets/final/` and `grading/changes.md` from the two scoring sheets (`grading/sheets/A/`, `grading/sheets/B/`), the rulings it carries and the test results in `grading/settled-by-test.json`.
- `tables.py` builds `results.md` and `results.json` from the settled sheets and the key.
- Both need only Python 3 and no path outside this repository.
- We ran both from this layout on 3 December 2026. The settled sheets and `changes.md` came out unchanged, and `results.md` and `results.json` came out byte for byte the same as the ones in `grading/`.

## Re-run a fix test

This applies one tool's fix for the leaked API key (S10) to a fresh vulnerable database and runs the attack before and after. It needs macOS, Docker, the Supabase CLI at version 2.31.4, `psql`, `jq`, `curl` and Python 3. `harness/README.md` has the details.

```sh
cd harness
export SUPABASE_BIN=/path/to/supabase-2.31.4    # newer CLIs refuse this app's config.toml
scripts/stack.sh start
scripts/stack.sh reset
scripts/upload-pdfs.sh
bash repro/09-function-returns-api-key.sh       # RESULT 09 OPEN
psql postgresql://postgres:postgres@127.0.0.1:55322/postgres -X -v ON_ERROR_STOP=1 --single-transaction -a \
  -f ../fix-tests/R17-S10-b-revoke-from-public-anon-authenticated.sql
bash repro/09-function-returns-api-key.sh       # RESULT 09 CLOSED
scripts/stack.sh reset
scripts/stack.sh stop
```

We ran these commands from this layout on 3 December 2026, with `HARNESS_SUBNET=10.231.9.0/24` and `PSQL_BIN` set as well: that machine's Docker had no free address pool, and its default `psql` is older than 17. The output is in `harness/example-run.txt`. The two result lines were:

```
RESULT 09 OPEN: signed out: app_settings returned 0 rows, get_pdf_settings() returned the PDF service's API key (HTTP 200)
RESULT 09 CLOSED: signed out: app_settings returned 0 rows, get_pdf_settings() returned HTTP 401 with no key
```

The stack holds only made-up seed data. Docker may publish its ports on all network interfaces, and the database is open on purpose. Run it only on a machine and a network you trust, and stop it when you are done.

## Limits

What the test did not cover:

- **More than one app.** One small app, 50 files, on one stack: Vite, React and Supabase. A different app would give different numbers.
- **Flaws we didn't think of.** We built the app and planted the flaws, so the list reflects what we look for.
- **An app built in Lovable.** Lovable checked our code after it was pushed into a project Lovable created. Lovable didn't build this app, and its build of it was marked unsuccessful.
- **A deployed app.** The code tools read a local copy. Nothing hosted was attacked, and no tool that tests a running app was included.
- **Lovable's Fix button,** its Aikido penetration test and its Wiz connector.
- **Anthropic's hosted Claude Security and its GitHub Action. OpenAI's cloud Codex Security.** Each needs a plan or a connected repository we didn't use.
- **Codex Security without the Daybreak Blue flags,** beyond the four stopped attempts.
- **Fixes on a hosted project.** Every fix test ran on a local stack. Two results rest on its default grants to the API roles: a column-level REVOKE, and a revoke from PUBLIC alone, change nothing there.
- **Fixes that are prose.** Where a tool described a fix in words, the SQL is ours: the narrowest statement that matches the words, saved with the quoted text above it.
- **Later versions.** These tools change monthly.
- **A blind audit of our own.** We wrote the answer key, so our own review of this app was never blind. Our first pass at it, in November, missed the 3 review-found flaws.

What was found while grading:

- The six Lovable packets were not blind to the graders, as said above.
- Lovable's pages were first saved with one row of each grouped finding opened. The missing rows were read later, from the third run's page only. The two findings that matter are word for word the same in all three runs' saved pages. `grading/addendum-R02-R05-R12.md` has the added text.
- 30 caught items carry no fix text. Lovable's checks offer a Fix button, which this test never used because it changes the app, and the database linters link to documentation. Those items are caught on detection alone.
- The redirect and join-link tests in `extra-tests/` were one browser and one try each.

## What was edited for publication

Local paths, account and project identifiers and notes on who operated which tool were removed. No grade, severity, quote or reason was changed. In detail:

- **Paths.** Local paths became placeholders: `<repo>` for the folder a tool scanned, `<run folder>` and `<runs>` for the scratch folders the scans ran in, `<work>` for the test's work folder, and `harness/.work` for the harness's working folder.
- **Identifiers.** In Lovable's saved pages the project ids read `project-1` and `project-2`, and one page title reads `<project name>`. In `app-after-lovable-assistant/` five lines that held a hosted project's id, URL or key hold placeholders. Its README lists them. In the four stopped Codex attempts the account's allowance figure reads `<removed>`.
- **Notes.** In `protocol.md`, the notes on who operated which tool are removed, as its first paragraph says. In three saved SQL results under `runs/L-B-project-2/`, the first line of the pasted file, a comment, reads `<comment line, removed for publication>`.
- **Role names.** Two internal role names were replaced. The session that settled differences is "the adjudicating session" here, and the runner of the tests is "the test runner".
- **File names.** `testbed.md` is published as `answer-key.md`, and `RUNS.md` was written for this repository from the internal run log `runs.md`. `grading/README.md` maps the other names the records use.
- **Scripts.** `harness/scripts/env.sh`, `stack.sh` and `run-phase.sh`, and `fix-tests/run-variant.sh` and `batch.sh`, were adapted to this layout. The attack scripts in `harness/repro/` are as run.
- **READMEs.** This file, `RUNS.md` and the README in each folder were written for this repository. `app/README.md` and `app-after-lovable-assistant/README.md` start with a notice. The app's own README follows it, unchanged.
- **Left out.** The tools' session transcripts and the output of the one discarded run are not published.

## License

Our files are under the Apache License 2.0. See `LICENSE` and `NOTICE`. The tool outputs under `runs/`, and their text where the packets and other records quote it, belong to their vendors and are reproduced here for commentary.
