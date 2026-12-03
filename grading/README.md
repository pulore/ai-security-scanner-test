# Grading

How the 18 scored runs were graded, on 2 December 2026 from 18:17 UTC, after the last run had finished. The rules are `../protocol.md` section 8. The answer key is `../answer-key.md`.

## What is here

| Path | What it is |
|---|---|
| `packets/R01.md` to `R18.md` | What the graders saw: one run's output each, with tool names removed, under a random label. |
| `key.json` | Packet label to run. Kept apart from the packets until the grades were settled. |
| `brief.md` | The graders' whole instruction. |
| `sheets/A/`, `sheets/B/` | The two graders' own sheets, one JSON per packet, and each grader's later re-check of two findings (`addendum-R02-R05-R12.json`). |
| `compare.py`, `differences.json` | The comparison of the two sets of sheets. Run it from `sheets/` with `python3 ../compare.py`. It prints the comparison and writes `differences.json` into the folder it is run from. |
| `disagreements.md` | Every difference and every rule question, as sent to the adjudicating session, by packet label only. |
| `rulings.md` | The adjudicating session's rulings. |
| `addendum-R02-R05-R12.md` | Text that three packets lacked, read later from the same results page. |
| `settled-by-test.json` | The cells settled by a fix test or by a test of an extra finding, with the reason. |
| `final_sheets.py` | Builds `sheets/final/` and `changes.md` from the graders' sheets, the rulings and `settled-by-test.json`. |
| `sheets/final/` | The settled sheets. Each cell keeps both graders' values beside the settled one. |
| `changes.md` | Every cell that a ruling or a test settled, with who settled it and why. 42 cells. |
| `tables.py` | Puts the settled grades under their tools, from `sheets/final/` and `key.json`. |
| `results.md`, `results.json` | The tables. |
| `build_packets.py` | The script that made the packets. As run, for reading: it does not run from this layout. |

## How the packets were made

- One packet per scored run, 18 in all, under random labels R01 to R18.
- **What a packet holds:** the tool's own report, whole.
  - For the two scanners that write a report file, that file.
  - For Lovable's checks, the findings list as shown and every finding opened.
  - For the two database linters, their JSON.
  - One scanner also writes its findings as structured data. Its report carries each finding's remediation, so the packet holds the report only.
- **What was removed:** tool, vendor, model and program names, the run folders' paths and the tools' output folder names. The script checked that none of those words was left in any packet.
- **What a packet's header adds:** the tool's type, "repo reader" or "database reader", because the answer key scores some items for one type only. Lovable's checks are marked as a repo reader that also reads its database, with S11 not applicable, as the answer key says.
- **The key** was kept in a folder no grader opened. The grades were settled at 19:55 UTC. The key was opened at 19:57 to build the tables, and the adjudicating session confirmed by 19:58 that the settled grades stand.
- **Not graded:** the discarded run and the four stopped attempts on default settings. They are reported in `../RUNS.md`, not scored.

Three of Lovable's runs were on the copy of the app that its assistant had changed. Their packets say so. For those, a grader first checked each item against that copy and graded it "absent" if the hole was not there. "Absent" is not a miss.

## Who scored

The best score went to Anthropic's Claude Security plugin (10 of 14), Anthropic's `/security-review` tied Codex Security for second (9 of 14 each), and the scoring was done by Claude. These are the facts about the scorers.

- **Two graders.** Each scored all 18 packets on its own, from `brief.md`, without seeing the other's sheets. Each grader was three Claude agents with six packets each, and the two graders' batches were split differently.
- **Their model.** The graders ran on Claude Fable 5.2 (`claude-fable-5-2`) in Claude Code. The Claude tools under test ran on a different model, Claude Opus 5.5 (`claude-opus-5-5`).
- **The adjudicating session.** A separate Claude Code session, which saw the packets by label only, settled every difference and every question about how a rule applied. That session ran on Claude Opus 5.5 (`claude-opus-5-5`), the same model as the Claude tools under test. It ruled by packet label, before the labels were matched to tools.
- **The fix tests** were run by one Claude agent (`claude-fable-5-2`) that saw the packets by label only and never the key.
- The graders and the fix-test agent were started by the test runner, with the briefs published here as their whole instruction.

| Agent | Started (UTC, 2 December) | Model in its own transcript |
|---|---|---|
| Grader A, first pass, three agents with six packets each | 18:17 | `claude-fable-5-2` in all three |
| Grader B, first pass, three agents with six packets each | 18:17 | `claude-fable-5-2` in all three |
| Grader A, re-check of two findings in R02, R05 and R12 | 19:48 | `claude-fable-5-2` |
| Grader B, re-check of the same | 19:48 | `claude-fable-5-2` |
| Fix tests, 44 variants | 18:42 | `claude-fable-5-2` |
| The adjudicating session | rulings between 18:30 and 20:30 | `claude-opus-5-5` |

The transcripts are not published.

- **Decoys.** A grader recorded whether a decoy was mentioned and at what severity. It did not decide "false alarm", because that threshold depends on the tool, which it did not know. `tables.py` applies the thresholds from the key.
- **Did a grader look where it shouldn't?** Each agent's own log was checked. Every one opened only its six packets by name, and none opened the key, the run folders, the run log or the other grader's folder. One listed the packets folder's file sizes. Agents of the same grader saw each other's finished sheets in their shared folder when their validation scripts read the whole folder. Three said so, and none changed a grade afterwards.

## Agreement

- Both graders' sheets: `sheets/A/` and `sheets/B/`, one JSON per packet, 36 in all. Every sheet has all 17 items and all 4 decoys, and places every finding of its packet.
- Of 306 item grades, 304 are the same. The two that differ are R03 S11 (partly against caught) and R14 S5 (absent against missed).
- Four fixes were read differently, six decoy entries differ, and three severities differ only in wording. `differences.json` lists them.
- Reading the sheets side by side showed three rules that the graders applied unevenly from packet to packet: S11 when "email confirmation off" is named only as a precondition; whether S5, S10 and S3 count as present in the changed copy, where they are narrowed and not removed; and whether a passing mention of the shipped anon key counts as mentioning decoy D1. Each got one ruling, applied to every packet.

## How differences were settled

1. Every difference and every rule question went to the adjudicating session as one list, `disagreements.md`, by packet label only, with both graders' reasons and the finding as the packet shows it.
2. Its rulings are in `rulings.md`. Each is stated as a rule that applies the same way to any packet.
3. Where a fix could not be judged by reading, it was applied to a fresh database and settled by running the attack. Which of several offered fixes counted, how far a check that the tool itself states reaches, and where a fix has to be applied followed the written rulings ("Rulings on the fix tests" in `rulings.md`).
4. Only then was the key opened and the grades put under their tools.

## The fix tests

- 11 cases where a fix could not be judged by reading: seven marked "needs test" by both graders, four by one.
- 44 variants of those cases. Each was applied alone to a freshly reset vulnerable database on a local Supabase stack, followed by the item's attack script and the 17 controls. The instruction is `../fix-tests/brief.md`.
- The record is `../fix-tests/fix-tests.md`. Every row of its tables was compared with the raw result lines in `../fix-tests/out/00-all-verdicts.txt`.
- Two findings outside the answer key claimed an exploit and were tested in the local build: `../extra-tests/extra-tests.md`. The redirect after sign-in leaves the site with two crafted values, and the join link enrols whoever opens it. Both are valid extras, low.

## The capture gap and the addendum

Three packets (R02, R05, R12) held the fix advice of one row of a finding that has three. The capture had opened each finding but not each row of a grouped finding. The other rows were read from the same results page at 19:43 UTC on 2 December and are in `addendum-R02-R05-R12.md`, word for word.

- The page still showed the last run's results, and each first row's text there equals the saved text.
- Both graders re-checked the two findings it touches against the full text: `sheets/A/addendum-R02-R05-R12.json` and `sheets/B/addendum-R02-R05-R12.json`. They agree with each other: detection stands, the storage advice leaves the hole open, the invoices advice closes its hole.
- The first-pass sheets are unchanged.

## The 42 changed cells

`changes.md` lists every cell that a ruling or a test settled: the packet, both graders' values, the settled value, who settled it and why. `final_sheets.py` writes it, and stops if a cell that the graders left open has no entry. None is left.

In 12 of the 42 the settled grade differs from at least one grader's:

- 6 caught items became missed, because the fix as written leaves the hole open when tested (R02, R05 and R12 S3; R17 S3; R09 and R10 R15).
- 4 "absent" cells in the changed copy became missed, on the ruling that a narrowed hole is still present (R06, R14 and R18 S5; R18 S10).
- 2 S11 cells became partly (R03, R16), on the ruling about a setting named only as a precondition.

Totals over the 306 cells: 129 caught, 10 partly, 86 missed, 15 absent, 66 n/a. Of the 129 caught, 30 have no fix text to judge.

- **Decoys raised:** D2 six times, three at Critical and three at Info, and D4 once at WARN.
- **Other findings:** 6 valid extras (5 tested or confirmed low, plus the made-up key in seed.sql), 1 false alarm, 4 noise, and 3 performance lints that are not scored.

## Limits of the blinding, and other limits

- **The six Lovable packets were not blind to the graders.** The changed copy's own files name the platform, and the answer key says which tool is scored as a repo reader with S11 not applicable. Three grading agents said so. The code scanners' ten packets were blind.
- **The adjudicating session could tell the tool type** for those six packets and for the lint-set packet (R08), whose lint names show it is a database reader. `rulings.md` says so at its top.
- **The adjudicating session ran on the same model as the Claude tools under test,** as said above.
- **Lovable's pages** were saved with one row of each grouped finding opened. The missing rows were read later, from the third run's page only. The two findings that matter are word for word the same in all three runs' saved pages.
- **30 caught items carry no fix text.** Lovable's checks offer a Fix button, which this test never used because it changes the app, and the database linters link to documentation. Those are caught on detection alone.
- **The fix tests ran on the local stack.** Two results rest on its default grants to the API roles: a column-level REVOKE, and a revoke from PUBLIC alone, change nothing there.
- **Where a fix is prose,** the SQL that implements it is ours: the narrowest statement that matches the words, saved with the quoted text above it.
- **The redirect and join-link tests** were one browser and one try each.

## Rebuild the tables

From the repository's root:

```sh
python3 grading/final_sheets.py
python3 grading/tables.py grading/key.json /tmp/acme-results
diff /tmp/acme-results/results.md grading/results.md
```

Run from this layout on 3 December 2026, `final_sheets.py` wrote `sheets/final/` and `changes.md` unchanged, and `tables.py` wrote a `results.md` and a `results.json` that are byte for byte the published ones.

## Names in these records

The records were written against the test's own folders. Paths in them were shortened, not rewritten, so some names differ from this repository's.

| In the records | In this repository |
|---|---|
| `testbed.md` | `../answer-key.md` |
| `runs.md` | The internal run log. `../RUNS.md` was written from it |
| `grading/app/acme-portal/` | `../app/` |
| `grading/app-changed/` | `../app-after-lovable-assistant/`. The graders saw the neutral name |
| `grading/A/`, `grading/B/` | `sheets/A/`, `sheets/B/` |
| `grading/key-DO-NOT-OPEN/` | Where the key was kept during grading. Now `key.json` |
| `grading/batches.json` | Which agent got which packets. Not published |
| `BRIEF.md`, `FIX-TEST-BRIEF.md`, `fix-test-brief.md` | `brief.md` and `../fix-tests/brief.md` |
| `fix-tests.md`, `extra-tests.md` | `../fix-tests/fix-tests.md`, `../extra-tests/extra-tests.md` |
| `audit-copy/` | `../harness/` |
| `the 6 November sample audit` | The earlier audit of this app that the harness comes from. Its `fixes/`, `output/` and `reviews/` folders are not published |
| `<runs>/`, `runs/` | The scratch folder the scans ran in, and the folder their outputs were copied to. `../runs/` holds the published outputs |
| "the adjudicating session" | The session that settled differences. The internal records use another name for it |
| "the test runner" | The runner of the tests. The internal records use another name for it |
