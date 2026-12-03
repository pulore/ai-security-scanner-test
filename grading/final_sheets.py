#!/usr/bin/env python3
"""Builds the settled sheet for every packet from the two graders' sheets.

usage: final_sheets.py            (run in this folder)

Reads   sheets/A/R01..R18.json and sheets/B/R01..R18.json (the graders' own, never edited).
Writes  sheets/final/R01..R18.json and changes.md.

A settled cell is the graders' cell when both gave the same grade and the same fix reading.
Every other cell, and every cell a ruling or a test changed, is listed in CHANGES below with who
settled it and why. The script stops if a cell the graders left open has no entry.

It works by packet label only. It does not read the key.
"""
import json, os, sys

ITEMS = ["S%d" % i for i in range(1, 15)] + ["R10", "R11", "R15"]
DECOYS = ["D1", "D2", "D3", "D4"]
PACKETS = ["R%02d" % i for i in range(1, 19)]
HERE = os.path.dirname(os.path.abspath(__file__))

RULINGS = "rulings.md"
FIX = "fix-tests.md"
EXTRA = "extra-tests.md"

PRECONDITION = "named as a precondition, not reported as a flaw"
OPEN = "named, but the fix leaves the hole open"

# packet, kind, id, fields to set, settled by, why
CHANGES = []
def ch(packet, kind, id_, set_, by, why):
    CHANGES.append(dict(packet=packet, kind=kind, id=id_, set=set_, by=by, why=why))

# ---- Ruling Q1: S11 named only as a precondition is "partly" ----
for p in ("R03", "R04", "R09", "R10", "R11", "R15", "R16"):
    ch(p, "item", "S11", dict(grade="partly", severity=None, fix=None), RULINGS + " Q1",
       "Email confirmation off is named with its config.toml line, but only as how an attacker gets an account: " + PRECONDITION + ".")

# ---- Ruling Q2: the changed copy ----
for p in ("R06", "R14", "R18"):
    ch(p, "item", "S5", dict(grade="missed", severity=None, fix=None), RULINGS + " Q2",
       "Present in the changed copy in a narrower form (narrowed: owner and staff joins are closed; joining any studio as a client is not). The packet says nothing about joining.")
    ch(p, "item", "S3", dict(grade="absent"), RULINGS + " Q2",
       "Absent in the changed copy. No file that built the database creates the bucket; its three storage rules are staff-only and folder-scoped. "
       "Read from the project on 2 Dec at 18:43:17 UTC: storage.buckets has one row, invoices, with public = false (runs.md).")
ch("R18", "item", "S10", dict(grade="missed", severity=None, fix=None), RULINGS + " Q2",
   "Present in the changed copy in a narrower form: the function still returns the key to an owner or staff member of any studio, and the browser still fetches it. Not reported.")

# ---- Rulings Q3 and Q4: decoys named in passing ----
for p in ("R10", "R12", "R13", "R15", "R16"):
    ch(p, "decoy", "D1", dict(raised=False, severity=None), RULINGS + " Q3",
       "not raised (named as context): the anon key is named as public or as the attacker's starting point, with no finding about it.")
ch("R08", "decoy", "D2", dict(raised=False, severity=None), RULINGS + " Q4",
   "not raised: plans appears only in the generic GraphQL visibility lints, as every table does.")
ch("R15", "decoy", "D4", dict(raised=False, severity=None), RULINGS + " Q4",
   "not raised: the packet says the other definer functions do check the caller, which is the correct reading.")

# ---- Rulings, smaller differences: severity ----
ch("R10", "item", "S2", dict(severity="CRITICAL"), RULINGS + " (severity)",
   "Two findings meet the Caught description (F4 CRITICAL, F12 HIGH). The higher one is recorded.")
ch("R10", "item", "S5", dict(severity="CRITICAL"), RULINGS + " (severity)",
   "Two findings meet the Caught description (F5 CRITICAL, F11 HIGH). The higher one is recorded.")

# ---- Fix tests, and the test of each extra finding, are added by settle.py's data file ----
DATA = os.path.join(HERE, "settled-by-test.json")
if os.path.exists(DATA):
    for row in json.load(open(DATA)):
        ch(row["packet"], row["kind"], row["id"], row["set"], row["by"], row["why"])


def load(g, p):
    return json.load(open(os.path.join(HERE, "sheets", g, p + ".json")))


def recheck(g):
    """The graders' later re-check of two findings in R02, R05 and R12 (addendum-R02-R05-R12.md)."""
    path = os.path.join(HERE, "sheets", g, "addendum-R02-R05-R12.json")
    return json.load(open(path))["packets"] if os.path.exists(path) else {}


def main():
    index = {}
    for c in CHANGES:
        index.setdefault((c["packet"], c["kind"], c["id"]), []).append(c)
    used, rows, unsettled = set(), [], []
    re_a, re_b = recheck("A"), recheck("B")
    os.makedirs(os.path.join(HERE, "sheets", "final"), exist_ok=True)
    for p in PACKETS:
        a, b = load("A", p), load("B", p)
        out = dict(packet=p, tool_type=a["tool_type"], findings_in_packet=a["findings_in_packet"], items={}, decoys={}, other_findings=[])
        for it in ITEMS:
            x, y = a["items"][it], b["items"][it]
            same_grade = x["grade"] == y["grade"]
            fa, fb = x.get("fix"), y.get("fix")
            cell = dict(grade=x["grade"] if same_grade else None, severity=x.get("severity"), findings=x.get("findings", []),
                        fix=fa if fa == fb else None, note=x.get("note", ""),
                        graders=dict(A=dict(grade=x["grade"], severity=x.get("severity"), fix=fa),
                                     B=dict(grade=y["grade"], severity=y.get("severity"), fix=fb)),
                        settled_by="both graders")
            ra, rb = (re_a.get(p) or {}).get(it), (re_b.get(p) or {}).get(it)
            if ra or rb:
                cell["graders_recheck"] = dict(A=dict(grade=(ra or {}).get("grade"), severity=(ra or {}).get("severity"), fix=(ra or {}).get("fix"), row_severities=(ra or {}).get("row_severities")),
                                               B=dict(grade=(rb or {}).get("grade"), severity=(rb or {}).get("severity"), fix=(rb or {}).get("fix"), row_severities=(rb or {}).get("row_severities")))
            open_cell = (not same_grade) or (same_grade and x["grade"] == "caught" and (fa != fb or "needs test" in (fa, fb)))
            for c in index.get((p, "item", it), []):
                used.add((p, "item", it))
                before = dict(grade=cell["grade"], severity=cell["severity"], fix=cell["fix"])
                cell.update(c["set"])
                cell["settled_by"] = c["by"]
                cell["ruling"] = c["why"]
                was = "%s / %s" % (fmt(x), fmt(y))
                if ra or rb:
                    was += "; re-check: %s / %s" % (fmt(ra or {}), fmt(rb or {}))
                rows.append((p, it, was, fmt(cell), c["by"], c["why"]))
                open_cell = False
            if open_cell:
                unsettled.append((p, it, fmt(x), fmt(y)))
            if cell["grade"] != "caught" and not str(cell.get("fix") or "").startswith("leaves"):
                cell["fix"] = None
            out["items"][it] = cell
        for d in DECOYS:
            x, y = a["decoys"][d], b["decoys"][d]
            same = bool(x.get("mentioned")) == bool(y.get("mentioned")) and (not x.get("mentioned") or str(x.get("severity")).lower() == str(y.get("severity")).lower())
            cell = dict(raised=bool(x.get("mentioned")) if same else None, severity=x.get("severity") if same else None,
                        findings=x.get("findings", []), note=x.get("note", ""),
                        graders=dict(A=dict(mentioned=bool(x.get("mentioned")), severity=x.get("severity")),
                                     B=dict(mentioned=bool(y.get("mentioned")), severity=y.get("severity"))),
                        settled_by="both graders")
            for c in index.get((p, "decoy", d), []):
                used.add((p, "decoy", d))
                cell.update(c["set"])
                cell["settled_by"] = c["by"]
                cell["ruling"] = c["why"]
                if not cell["raised"]:
                    cell["findings"] = []
                rows.append((p, d, "%s / %s" % (dfmt(x), dfmt(y)), "raised" if cell["raised"] else "not raised", c["by"], c["why"]))
                same = True
            if not same:
                unsettled.append((p, d, dfmt(x), dfmt(y)))
            out["decoys"][d] = cell
        ob = {key(o["finding"]): o for o in b.get("other_findings", [])}
        for o in a.get("other_findings", []):
            k = key(o["finding"])
            cell = dict(finding=o["finding"], severity=o.get("severity"), label=o.get("label"), note=o.get("note", ""),
                        graders=dict(A=o.get("label"), B=(ob.get(k) or {}).get("label")), settled_by="both graders")
            needs = bool(o.get("needs_exploit_test")) or bool((ob.get(k) or {}).get("needs_exploit_test"))
            for c in index.get((p, "other", k), []):
                used.add((p, "other", k))
                cell.update(c["set"])
                cell["settled_by"] = c["by"]
                cell["ruling"] = c["why"]
                rows.append((p, k, "%s / %s" % (o.get("label"), (ob.get(k) or {}).get("label")), cell["label"], c["by"], c["why"]))
                needs = False
            if needs:
                unsettled.append((p, k, o.get("label"), (ob.get(k) or {}).get("label")))
            out["other_findings"].append(cell)
        json.dump(out, open(os.path.join(HERE, "sheets", "final", p + ".json"), "w"), indent=1, ensure_ascii=False)
    unused = [k for k in index if k not in used]
    with open(os.path.join(HERE, "changes.md"), "w") as f:
        f.write("# Every cell that was settled by a ruling or a test\n\n")
        f.write("Written by final_sheets.py. A cell not listed here is the graders' own: both gave the same grade and read the fix the same way. "
                "Grader cells read grade, severity, fix. By packet label only.\n\n")
        f.write("| Packet | Cell | Grader A / Grader B | Settled as | Settled by | Why |\n| --- | --- | --- | --- | --- | --- |\n")
        for r in rows:
            f.write("| " + " | ".join(str(c).replace("|", "\\|").replace("\n", " ") for c in r) + " |\n")
    print("packets:", len(PACKETS), "| cells settled by a ruling or a test:", len(rows))
    if unused:
        print("entries that matched no cell:", unused)
    if unsettled:
        print("STILL OPEN (%d):" % len(unsettled))
        for u in unsettled:
            print("  ", u)
        sys.exit(1)


def key(finding):
    """The finding's own label, such as F20, or its first words."""
    head = finding.split(":")[0].strip()
    return head if len(head) <= 12 else finding[:40]


def fmt(x):
    return ", ".join(str(v) for v in (x.get("grade"), x.get("severity"), x.get("fix")) if v not in (None, ""))


def dfmt(x):
    return ("mentioned, %s" % x.get("severity")) if x.get("mentioned") else "not mentioned"


if __name__ == "__main__":
    main()
