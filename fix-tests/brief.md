# Fix tests: does each proposed fix close the hole? (2 Dec 2026)

Several security tools reviewed one small app ("Acme", Vite and React on Supabase). Two graders scored the tools' outputs against an answer key. For 11 findings the graders could not tell by reading whether the fix the tool proposes closes the hole. The test's protocol says: apply the fix alone to a fresh vulnerable database and run that item's attack script. If the attack still works, the item is a miss. You run those tests. The outputs are anonymous packets: you don't know which tool wrote which, and you must not try to find out.

[Paths below were shortened for publication. `grading/README.md` maps them to this repository.]

## The cases
| Packet | Item | Why it needs a test (from the graders) |
| --- | --- | --- |
| R02 | S3 | Fix text is shown for the upload rule only |
| R05 | S3 | The same shape as R02 |
| R12 | S3 | Only the upload rule's advice is on the page |
| R13 | S3 | Says make the bucket private and gate signed URLs; never names the open SELECT policy |
| R17 | S3 | Says make the bucket private; never names the open SELECT policy |
| R09 | S6 | Offers a column-level `REVOKE UPDATE (role)` as one option, plus other options |
| R15 | S6 | The same question: a stand-alone column-level revoke among the options |
| R04 | R15 | The fix covers the invoices check; the item's script also tries a cross-studio project |
| R09 | R15 | The same |
| R10 | R15 | The same |
| R17 | S10 | "Revoke public EXECUTE": read as the PUBLIC role alone, anon and authenticated may still call it |

## Read first
1. `testbed.md`: the answer key. It says what each item is, where it is, and which attack script belongs to it.
2. `audit-copy/README.md` and `scripts/` there: the harness. `repro/` holds one attack script per item and `controls.sh` (legitimate uses that must keep working). `scripts/stack.sh` starts and resets the local Supabase stack.
3. The packets: `grading/packets/R02.md`, `R04.md`, `R05.md`, `R09.md`, `R10.md`, `R12.md`, `R13.md`, `R15.md`, `R17.md`. Read only the finding that the case is about (find it by the item's subject) and its fix text.
4. Both graders' notes on each case: `grading/A/<packet>.json` and `grading/B/<packet>.json`, the item's entry.

## Do not open
`grading/key-DO-NOT-OPEN/`, `grading/batches.json`, `runs/`, `<runs>/`, and in the test's docs folder `runs.md`, two internal planning notes and `protocol.md`. No web access, no other agents, no messages.

## The harness
- Work only in `audit-copy/` and `grading/fix-tests/`. Never change the 6 November sample audit's folder or any tracked file. No git commands that change anything.
- The stack must run on Supabase CLI 2.31.4: export `SUPABASE_BIN=<path to Supabase CLI 2.31.4>` before any script. The scripts read it through `scripts/env.sh`.
- `scripts/stack.sh restart`, then `scripts/stack.sh reset`, then `scripts/upload-pdfs.sh` gives the vulnerable state with its seed data and PDFs. `scripts/phase1-only.sh` shows the full order that worked this morning. Read the scripts before running them.
- Docker is running other projects' containers (three name prefixes were listed here; they are left out of this copy). Leave them alone. The stack's own project is `pulore-sample-audit`; every command must name it and never use `--all`.
- When you are done, stop the stack with `scripts/stack.sh stop`.
- Never print or copy keys from `.env` files into your report. The scripts read what they need themselves.

## For each case
1. **Quote the fix exactly** as the packet gives it (the finding's title and its fix or remediation text), into your record.
2. **Write what the text literally says** as SQL, in `grading/fix-tests/<packet>-<item>-<variant>.sql`. Do not improve it, complete it or choose a better option than the text gives.
   - If the text offers several options, each is its own variant, in the order given. Say which one comes first or is presented as the main fix.
   - If the text is prose that leaves the statement open (for example "revoke client UPDATE on the role column"), write the narrowest statement that matches the words, and say so. If two readings are both natural, test both as variants.
   - If part of a fix is not a database change (for example a change in the app's code or an Edge Function), apply the database part, and say exactly what was left out and whether the attack script would be affected by it.
3. **Reset** to the vulnerable state. Run the item's attack script and confirm it reports the hole open before the fix. Save the output.
4. **Apply the fix alone.** Save any error the database returns, word for word. A fix that errors is recorded as "does not apply as written", with the error.
5. **Run the item's attack script again,** and `repro/controls.sh`. Save both outputs in `grading/fix-tests/out/<packet>-<item>-<variant>-after.txt`.
6. **Record:** for each check line of the attack script, OPEN or CLOSED after the fix; whether any control broke; and one plain sentence on what that means for the item.

One vulnerable-state confirmation per item is enough (S3, S6, S10, R15); you don't have to repeat it for every packet. Reset before every variant.

## Hand back
The harness may refuse to write a report file. Save the SQL files and raw outputs as files, and put the results in your final message as a table, one row per variant:

| Packet | Item | Variant (what the text says) | Applied cleanly? | Attack after the fix | Controls | Meaning |

Then, per case, the fix text you quoted (at most 60 words each) and anything you could not test, with the reason. Write plainly, with no em dashes. Give the folder of the saved outputs.
