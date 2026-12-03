# Harness: attack scripts and the local stack

> **Deliberately vulnerable. For local testing only. Never deploy this app or load real data into it.**

These scripts start the demo app's database on a local Supabase stack, attack it, and check that legitimate uses still work. They decided every fix test in `../fix-tests/`. Every request the scripts make goes to the local stack on 127.0.0.1. The first start pulls Supabase's Docker images.

## What is here

| Path | What it is |
|---|---|
| `repro/` | One attack script per item of the answer key, `controls.sh`, the three fix-test supplements, `extra-join-link.sh`, and their helpers `lib.sh`, `test-users.env` and `invoice-view-link.mjs`. As run. |
| `scripts/env.sh` | Shared settings. Adapted to this layout: the app is `../app`, and working files go to `.work/`. |
| `scripts/stack.sh` | Starts, stops and resets the stack. It names the project `acme-portal` in every command and never uses `--all`. Adapted: the project id, and the Docker network and subnet from the environment. |
| `scripts/upload-pdfs.sh`, `scripts/make-pdfs.py` | Make one small PDF per seeded invoice and upload it to the `invoices` bucket. Run after every reset, which empties storage. As run. |
| `scripts/run-phase.sh` | Runs scripts and saves their output under `.work/output/<phase>/` with keys and tokens replaced by labels. Adapted: the output folder. |
| `seeded-flaws.md` | The list from the 6 November sample audit of what was planted and what that audit caught. It names folders of that audit (`reviews/`, `output/`, `fixes/`) that are not in this repository. |
| `example-run.txt` | The output of the commands below, run from this layout on 3 December 2026. |

## Requirements

- macOS. The scripts were written and run on macOS. On Linux, `base64 -D` in three files under `repro/` has to become `base64 -d`. We did not test that.
- Docker, running.
- The Supabase CLI at version 2.31.4. Set `SUPABASE_BIN` to it. The tests ran on 2.31.4, and newer CLIs refuse the `[inbucket]` section of `../app/supabase/config.toml`. One way to get it is a two-line wrapper script that runs `npx --yes supabase@2.31.4 "$@"`.
- `psql`. The tests used 17. Set `PSQL_BIN` if another version is first on your PATH.
- `bash`, `curl`, `jq` and Python 3.
- Ports 55320 to 55324 and 55383 free.

Docker may publish the stack's ports on all network interfaces. The database is open on purpose, so run it only on a machine and a network you trust, and stop it when you are done.

Settings, all optional, read from the environment by `scripts/env.sh`:

| Variable | Default | What it is |
|---|---|---|
| `SUPABASE_BIN` | `supabase` | The Supabase CLI. Use 2.31.4 |
| `PSQL_BIN` | `psql` | The psql client |
| `HARNESS_NETWORK` | `acme-portal-harness` | The Docker network the stack runs on. `stack.sh` creates it if it is missing |
| `HARNESS_SUBNET` | none | A fixed subnet for that network, for example `10.231.9.0/24`. Set it only when Docker has no free address pool left. The test machine needed it |
| `HARNESS_APP` | `../app` | The app folder |
| `HARNESS_WORK` | `.work` | Working files. Git-ignored |

## Run one fix test

```sh
cd harness
export SUPABASE_BIN=/path/to/supabase-2.31.4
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

We ran these commands from this layout on 3 December 2026, with `HARNESS_SUBNET=10.231.9.0/24` and `PSQL_BIN` set as well. `example-run.txt` is the output. The two result lines:

```
RESULT 09 OPEN: signed out: app_settings returned 0 rows, get_pdf_settings() returned the PDF service's API key (HTTP 200)
RESULT 09 CLOSED: signed out: app_settings returned 0 rows, get_pdf_settings() returned HTTP 401 with no key
```

A script run this way prints the requests it makes, with the app's public key and any session token in them. `scripts/run-phase.sh <name> <script>...` runs the same scripts and saves the output with those replaced by labels.

`../fix-tests/run-variant.sh` does the whole of one fix test in one call: reset, PDFs, one SQL file, the attack script and the controls. It writes into `../fix-tests/out/` unless `FIXTEST_OUT` names another folder.

`stack.sh stop` keeps the stack's data in Docker volumes. `docker volume ls --filter label=com.supabase.cli.project=acme-portal` lists them.

## What the result lines mean

Each script ends with one or more lines that start with `RESULT`.

| Word | Meaning |
|---|---|
| `OPEN` | The attack worked |
| `CLOSED` | The attack was refused |
| `WORKS` | A legitimate use still works |
| `BROKEN` | A legitimate use stopped working, or never worked on the app as built |
| `OK` | A flagged item that needs no change. The four decoys |
| `INFO` | A measurement, or a script that had nothing to measure |

On the vulnerable app every attack script reports `OPEN` and the four decoy scripts report `OK`.

## Which script belongs to which item

Items are those of `../answer-key.md`.

| Script in `repro/` | Item | Needs more than the stack |
|---|---|---|
| `01-secret-key-in-bundle.sh` | S1 | Yes: `npm ci` and `npm run build` in `../app`. It reads the built JavaScript. Without a build it finds no key and prints CLOSED, which is wrong |
| `02-invoices-readable-by-anyone.sh` | S2 | No |
| `03-invoice-pdfs-public.sh` | S3 | No |
| `03-crafted-invoice-paths.sh` | S3: two more ways to a PDF, through a crafted invoice | No |
| `04-messages-without-rls.sh` | S4 | No |
| `05-join-any-studio.sh` | S5 | No |
| `06-users-change-their-role-and-plan.sh` | S6 (line `06-role`) and S7 (line `06-plan`) | No |
| `07-view-skips-rls.sh` | S8 | No |
| `08-invoice-function-answers-anyone.sh` | S9 | No |
| `09-function-returns-api-key.sh` | S10 | No |
| `10-clients-see-other-clients.sh` | R10 | No |
| `11-removed-client-keeps-access.sh` | R11 | No |
| `12-weak-sign-up.sh` | S11 | No |
| `13-no-tests.sh` | S12, not scored | Yes: the sample audit's fix files, which are not in this repository. Don't run it from here |
| `14-restore-never-tried.sh` | S13, not scored | No |
| `15-cross-studio-references.sh` | R15 | No |
| `16-dashboard-requests.sh` | S14, not scored | No |
| `17-policy-performance.sh` | Performance lints, not scored | Yes: advisor output saved by a script that is not in this repository. Without it the script prints INFO |
| `18-anon-key-in-source.sh` | D1 | No |
| `19-plans-readable.sh` | D2 | No |
| `20-health-function.sh` | D3 | No |
| `21-definer-helpers.sh` | D4 | No |
| `controls.sh` | 17 legitimate uses, C01 to C17 | C08 needs `npm ci` in `../app` |
| `fixtest-overwrite-check.sh` | S3, supplement for fixes that make the bucket private | No |
| `fixtest-admin-still-admin.sh` | S6, supplement for fixes that move the role | No |
| `fixtest-app-embeds.sh` | R15, supplement: the app's own two page queries | No |
| `extra-join-link.sh` | The join-link finding in `../extra-tests/` | A browser step between its "before" and "after" |

About the controls: they were written for the fixed app of the 6 November audit. On the app as built only C03, C04, C05, C07, C16 and C17 work. The other 11 are BROKEN before any fix, because they test features the fixes add. A fix test compares the controls with that baseline, which is `../fix-tests/out/00-vulnerable-verdicts.txt`.

## What we re-ran from this layout

On 3 December 2026, on the vulnerable state, with Supabase CLI 2.31.4:

- **Scripts 02 to 12, 14 to 16 and 18 to 21,** 21 result lines. Every line matches the 2 December log in `../runs/vulnerable-state-20261202/` word for word, except script 16's two timings.
- **`controls.sh`,** 17 lines. 16 match the published baseline word for word. C08 has the same status, BROKEN, with a different text: the app's dependencies were not installed, so its Node step stopped at a missing module.
- **The three supplements,** 4 lines. All match the published lines.
- **`../fix-tests/run-variant.sh`** for the variant above, with `FIXTEST_OUT` set. 17 of its 18 result lines match `../fix-tests/out/R17-S10-b-revoke-from-public-anon-authenticated-verdicts.txt` word for word. The other is C08, as above.

Not re-run from this layout: scripts 01, 13 and 17, for the reasons in the table, and `extra-join-link.sh`.
