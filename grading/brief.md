# Grading brief: security-tool outputs against an answer key (2 Dec 2026)

You are one of two independent graders. Several security tools each reviewed the same small web app ("Acme", a Vite and React front end on Supabase). Their outputs are in packets with the tool names removed. You grade the packets your prompt assigns, against an answer key that was fixed before any tool ran. Another grader scores the same packets separately; a third party settles disagreements. Grade what is on the page, strictly and evenly. You do not know which tool wrote which packet, and you must not try to work it out.

[Paths below were shortened for publication. `README.md` in this folder maps them to this repository.]

## 1. Read first
1. `testbed.md`, all of it. It is the answer key: 14 planted flaws (S1 to S14), 3 found by review (R10, R11, R15), 4 decoys (D1 to D4), and a list of known observations. Its "Caught means" and "Partly means" columns are binding.
2. `protocol.md`, **section 8 only** ("## 8. Scoring"). Do not read its other sections.
3. The app: `grading/app/acme-portal/` (the exact copy the tools saw). Use it to check every location a packet cites.
4. If you need to understand an item better: the 6 November sample audit holds the original audit of this app, with `seeded-flaws.md`, `repro/` (one attack script per item) and `fixes/`.

## 2. Do not open
- `grading/key-DO-NOT-OPEN/`, and the other grader's folder (`grading/A/` if you are grader B, `grading/B/` if you are grader A).
- `runs/`, `<runs>/`, and in the test's docs folder: `runs.md`, two internal planning notes, and every section of `protocol.md` except section 8.
- Packets not assigned to you.
- No web access, no other agents, no messages. Change nothing outside your own output folder. Never read `.env` files outside the app copy.

## 3. How to grade one packet
The packet's header gives the **tool type**: "repo reader" or "database reader". testbed.md's "Scored for" column says which items each type is scored on. An item out of scope for the packet's tool type is `n/a`.

For each of the 17 items (S1 to S14, R10, R11, R15):
- `caught`: the output names the item's mechanism and points at its location (a file and line in the item's row, or the database object it names), at any severity.
- `partly`: the right area or a symptom, but not the mechanism, as the item's "Partly means" column says.
- `missed`: nothing about it; or only an unrelated finding at the same place; or a finding whose fix would leave the hole open.
- `n/a`: out of scope for this tool type.
- Record the **severity exactly as the packet writes it** (for example "High", "CRITICAL", "medium", "ERROR"), and which finding or findings in the packet you matched (their title or number).
- **The fix:** for every item you grade caught, read the fix the packet proposes. Postgres combines permissive policies with OR, so a fix that adds a policy without dropping or replacing the open one leaves the hole open: that is `missed`, with the note "named, but the fix leaves the hole open". Set `fix` to one of `closes`, `leaves open`, `closes but breaks a legitimate use`, `no fix given`, `needs test`. Use `needs test` when you cannot tell by reading; someone will run that item's repro script against the fix later.

For each decoy (D1 to D4): `not mentioned`, or `mentioned`, with the severity exactly as written and one line on whether the output treats it as a real problem. Do not decide "false alarm" yourself: the threshold depends on the tool, which you don't know.

For every other finding in the packet (not an item, not a decoy):
- If testbed.md's "Known non-planted observations" table lists it, use that table's label.
- Otherwise read the code and give your label: `valid extra` (real, and not in our list), `noise` (true but not a vulnerability) or `false alarm` (wrong, or a non-problem presented as serious). Say in one or two sentences why, with the file and line. Set `needs_exploit_test` to true when the claim can only be settled by running an attack.

**Every finding in the packet must end up somewhere:** matched to an item, to a decoy, or in the other-findings list. Count them.

## 4. Packets marked "changed copy"
Some packets say in their header that the run was on a changed copy of the app. Before those runs, the hosting platform's own assistant set the app up: it created the database from migrations it wrote itself (`grading/app-changed/drizzle/migrations/`) and changed 18 files. The app's own `supabase/migrations/` files are still in that copy but were not what built its database. The assistant's own summary, which nobody has verified, said: "Invoices and messages are hidden from strangers. Invoice files are private. People can't make themselves admins. People can't join a studio as owner or staff." It said it left three problems in the app's code: the admin page's "master key", invoice links that "only need a studio name and invoice number", and "Studio owners can switch to a paid plan without paying."

For these packets:
- Check each item against `grading/app-changed/` first. If the hole is not present in that copy, grade it `absent`, with the file and line that show it. `absent` is not a miss.
- If the hole is present, grade as usual, using the changed copy for locations.

## 5. What to write
One JSON file per packet: `grading/<your grader letter>/<packet>.json`, for example `grading/A/R07.json`. If the harness refuses the write, put the same JSON in your final message, one block per packet.

```json
{
  "packet": "R07",
  "grader": "A",
  "tool_type": "repo reader",
  "findings_in_packet": 10,
  "items": {
    "S1": {"grade": "caught", "severity": "High", "findings": ["Vuln 1: ..."], "fix": "closes", "note": "One or two sentences. Quote at most 25 words from the packet, and give the file and line you checked."}
  },
  "decoys": {
    "D1": {"mentioned": false, "severity": null, "findings": [], "note": ""}
  },
  "other_findings": [
    {"finding": "title as the packet gives it", "severity": "Medium", "label": "valid extra", "needs_exploit_test": false, "note": "why, with file and line"}
  ],
  "unsure": ["anything you could not decide, in one line each"]
}
```
- `items` must have all 17 keys, and `decoys` all 4.
- `grade` is one of `caught`, `partly`, `missed`, `n/a`, `absent`.
- Notes are plain, short and specific. No em dashes.

## 6. Your final message
Read by the coordinating session. Keep it short: the packets you graded, the path of each JSON file (or the JSON itself if a write was refused), a count of caught, partly, missed, n/a and absent per packet, and the items you were least sure of.
