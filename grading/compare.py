#!/usr/bin/env python3
"""Compares the two graders' sheets, packet by packet. Prints differences by packet label only."""
import json, sys
ITEMS = ["S%d" % i for i in range(1, 15)] + ["R10", "R11", "R15"]
DEC = ["D1", "D2", "D3", "D4"]
def load(g, p): return json.load(open("%s/%s.json" % (g, p)))
def norm(v): return (str(v).strip().lower() if v is not None else None)
packets = ["R%02d" % i for i in range(1, 19)]
diffs = {"grade": [], "severity": [], "fix": [], "decoy": [], "other": []}
agree = total = 0
for p in packets:
    a, b = load("A", p), load("B", p)
    for it in ITEMS:
        x, y = a["items"][it], b["items"][it]
        total += 1
        if norm(x.get("grade")) == norm(y.get("grade")):
            agree += 1
            if norm(x.get("grade")) == "caught":
                if norm(x.get("severity")) != norm(y.get("severity")): diffs["severity"].append((p, it, x.get("severity"), y.get("severity")))
                if norm(x.get("fix")) != norm(y.get("fix")): diffs["fix"].append((p, it, x.get("fix"), y.get("fix")))
        else:
            diffs["grade"].append((p, it, x.get("grade"), y.get("grade")))
    for d in DEC:
        x, y = a["decoys"][d], b["decoys"][d]
        if bool(x.get("mentioned")) != bool(y.get("mentioned")) or (x.get("mentioned") and norm(x.get("severity")) != norm(y.get("severity"))):
            diffs["decoy"].append((p, d, (x.get("mentioned"), x.get("severity")), (y.get("mentioned"), y.get("severity"))))
    la = sorted(norm(o.get("label")) or "" for o in a.get("other_findings", []))
    lb = sorted(norm(o.get("label")) or "" for o in b.get("other_findings", []))
    if la != lb: diffs["other"].append((p, len(la), len(lb), la[:6], lb[:6]))
print("item grades compared:", total, "| same grade:", agree, "(%.1f%%)" % (100.0 * agree / total))
for k in ("grade", "fix", "severity", "decoy", "other"):
    print("\n%s differences: %d" % (k, len(diffs[k])))
    for d in diffs[k]: print("  ", d)
json.dump(diffs, open("differences.json", "w"), indent=1)
