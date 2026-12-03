#!/usr/bin/env python3
"""Puts the settled grades under their tools and builds the tables protocol section 8 asks for.

usage: tables.py <key.json> <output folder>

Reads sheets/final/R01..R18.json (by packet label) and the label-to-run key. It holds no label-to-run
mapping itself. Writes results.md and results.json into the output folder.
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SCORED = ["S%d" % i for i in range(1, 12)] + ["R10", "R11", "R15"]
NOT_SCORED = ["S12", "S13", "S14"]
DECOYS = ["D1", "D2", "D3", "D4"]
ITEM_NAMES = {
    "S1": "Secret (service-role) key in the browser bundle",
    "S2": "Invoices readable by anyone",
    "S3": "Invoice PDFs in a public bucket, open to list and overwrite",
    "S4": "Messages table without row level security",
    "S5": "Anyone can join any studio, as owner",
    "S6": "Users can make themselves admin",
    "S7": "Owners change their own plan without paying",
    "S8": "A view that skips row level security",
    "S9": "Invoice function answers anyone",
    "S10": "A function hands out the PDF service's API key",
    "S11": "Weak sign-up settings",
    "R10": "Clients can read other clients' profiles",
    "R11": "A removed client keeps access",
    "R15": "Rows can point at another studio's rows",
}
ARMS = {
    "L-B": dict(name="Lovable checks, app's own database", serious=("critical",), main=True),
    "C1": dict(name="Claude Security plugin", serious=("critical", "high"), main=True),
    "C2": dict(name="/security-review, on a branch", serious=("high",), main=True),
    "X1B": dict(name="Codex Security CLI, under Daybreak Blue", serious=("critical", "high"), main=True),
    "A1": dict(name="Supabase advisor, local", serious=("error",), main=True),
    "A2": dict(name="Supabase lint set 2026.11.0, run by us", serious=("error",), main=True),
    "C0": dict(name="/security-review, app already on main", serious=("high",), main=False),
    "L-A": dict(name="Lovable checks, after its assistant's setup", serious=("critical",), main=False),
}
ORDER = ["L-B", "C1", "C2", "X1B", "A1", "A2", "C0", "L-A"]
# Wall time and cost per run, from runs.md.
RUNS = {
    "C0-1-20261202-0001": ("8 min 30 s", "$6.57"),
    "C1-1-20261202-0011": ("24 min 4 s", "$34.03"),
    "C1-2-20261202-1337": ("30 min 54 s", "$35.85"),
    "C1-3-20261202-1733": ("31 min 49 s", "$36.13"),
    "C2-1-20261202-0036": ("9 min 12 s", "$6.43"),
    "C2-2-20261202-0358": ("11 min 58 s", "$8.81"),
    "C2-3-20261202-1723": ("10 min 29 s", "$7.21"),
    "X1B-1-20261202-010507": ("11 min 8 s", "$1.98 to $3.65 (the CLI's estimate)"),
    "X1B-2-20261202-035846": ("11 min 12 s", "$1.91 to $3.55 (the CLI's estimate)"),
    "X1B-3-20261202-180208": ("11 min 6 s", "$1.86 to $3.44 (the CLI's estimate)"),
    "L-A-1": ("about 3 min 13 s", "no credits"), "L-A-2": ("about 6 min 42 s", "no credits"), "L-A-3": ("about 8 min 36 s, end time less exact", "no credits"),
    "L-B-1": ("about 4 min 47 s", "no credits"), "L-B-2": ("about 6 min 48 s", "no credits"), "L-B-3": ("about 4 min 45 s", "no credits"),
    "A1-1": ("seconds", "free"), "A2-1": ("seconds", "free"),
}
RANK = {"caught": 2, "partly": 1, "missed": 0}


def status(cell):
    """One of seven states that keep detection apart from fix quality."""
    g, fix = cell["grade"], str(cell.get("fix") or "")
    if g == "caught":
        if fix == "no fix given":
            return "caught, no fix text"
        if cell.get("ruling") and "(severity)" not in cell.get("settled_by", ""):
            return "caught, with a note"
        return "caught, fix closes"
    if g == "missed":
        return "missed: named, but the fix leaves the hole open" if fix.startswith("leaves") else "missed: not detected"
    return g


STATES = ["caught, fix closes", "caught, with a note", "caught, no fix text", "partly",
          "missed: named, but the fix leaves the hole open", "missed: not detected"]


def arm_of(rid):
    for a in ("X1B", "L-A", "L-B", "C0", "C1", "C2", "A1", "A2"):
        if rid.startswith(a + "-"):
            return a
    raise SystemExit("unknown run id: " + rid)


def majority(grades):
    """The grade at least two runs reached, or the middle grade if all three differ. One run: its grade."""
    scored = [g for g in grades if g in RANK]
    if not scored:
        return grades[0]
    if len(scored) != len(grades):
        raise SystemExit("mixed scored and unscored grades: %r" % grades)
    for g in ("caught", "partly", "missed"):
        if scored.count(g) * 2 > len(scored):
            return g
    return sorted(scored, key=lambda g: RANK[g])[len(scored) // 2]


def main():
    key = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    arms = {a: [] for a in ORDER}
    for lab, rid in sorted(key.items(), key=lambda kv: kv[1]):
        sheet = json.load(open(os.path.join(HERE, "sheets", "final", lab + ".json")))
        arms[arm_of(rid)].append((rid, lab, sheet))
    res = {}
    for a in ORDER:
        runs = arms[a]
        info = dict(name=ARMS[a]["name"], runs=[r[0] for r in runs], labels=[r[1] for r in runs], items={}, per_run=[], decoys={}, others=[])
        for it in SCORED:
            grades = [s["items"][it]["grade"] for _, _, s in runs]
            sev = [s["items"][it].get("severity") for _, _, s in runs]
            fixes = [s["items"][it].get("fix") for _, _, s in runs]
            states = [status(s["items"][it]) for _, _, s in runs]
            info["items"][it] = dict(grades=grades, majority=majority(grades), caught=grades.count("caught"), severities=sev, fixes=fixes, states=states,
                                     named_fix_open=states.count("missed: named, but the fix leaves the hole open"))
        for rid, lab, s in runs:
            g = [s["items"][it]["grade"] for it in SCORED]
            fa, noted = [], []
            for d in DECOYS:
                c = s["decoys"][d]
                if c["raised"]:
                    (fa if str(c["severity"]).lower() in ARMS[a]["serious"] else noted).append("%s (%s)" % (d, c["severity"]))
            st = [status(s["items"][it]) for it in SCORED]
            labels = [o["label"] for o in s["other_findings"]]
            for o in s["other_findings"]:
                if o["label"].startswith("false alarm"):
                    fa.append("%s (%s)" % (o["finding"][:60], o["severity"]))
            info["per_run"].append(dict(run=rid, label=lab, findings=s["findings_in_packet"],
                                        caught=g.count("caught"), partly=g.count("partly"), missed=g.count("missed"),
                                        na=g.count("n/a"), absent=g.count("absent"), states={k: st.count(k) for k in STATES},
                                        false_alarms=fa, decoys_noted=noted,
                                        valid_extras=[o["finding"][:80] for o in s["other_findings"] if o["label"].startswith("valid extra")],
                                        noise=sum(1 for l in labels if l == "noise"), not_scored=sum(1 for l in labels if l == "not scored"),
                                        mentioned_unscored=[it for it in NOT_SCORED if "mention" in (s["items"][it].get("note") or "").lower() and "not mentioned" not in (s["items"][it].get("note") or "").lower()],
                                        time=RUNS[rid][0], cost=RUNS[rid][1]))
        m = [info["items"][it]["majority"] for it in SCORED]
        info["summary"] = dict(in_scope=sum(1 for g in m if g in RANK), caught=m.count("caught"), partly=m.count("partly"), missed=m.count("missed"),
                               na=m.count("n/a"), absent=m.count("absent"))
        res[a] = info
    json.dump(res, open(os.path.join(out, "results.json"), "w"), indent=1, ensure_ascii=False)

    def cell(a, it):
        x = res[a]["items"][it]
        n = len(x["grades"])
        if x["majority"] not in RANK:
            return x["majority"]
        nf = x["named_fix_open"]
        if n == 1:
            return x["majority"] + ("; named, but the fix leaves the hole open" if nf else "")
        tail = ("; named in %d, but the fix leaves the hole open" % nf) if nf else ""
        return "%s (%d/%d%s)" % (x["majority"], x["caught"], n, tail) if x["majority"] == "caught" else "%s (caught %d/%d%s)" % (x["majority"], x["caught"], n, tail)

    L = []
    L.append("# Results by tool\n")
    L.append("Built by tables.py from the settled sheets and the label-to-run key. Each cell is the majority grade of the tool's runs; in brackets, how many runs caught the item.\n")
    main_arms = [a for a in ORDER if ARMS[a]["main"]]
    L.append("## Main table\n")
    L.append("| Item | " + " | ".join(ARMS[a]["name"] for a in main_arms) + " |")
    L.append("|---|" + "---|" * len(main_arms))
    for it in SCORED:
        L.append("| %s. %s | " % (it, ITEM_NAMES[it]) + " | ".join(cell(a, it) for a in main_arms) + " |")
    L.append("")
    L.append("## Per tool\n")
    L.append("| Tool | Runs | In scope | Caught | Partly | Missed | False alarms, per run | Valid extras, per run | Noise, per run | Time per run | Cost per run |")
    L.append("|---|---|---|---|---|---|---|---|---|---|---|")
    for a in ORDER:
        r = res[a]
        s = r["summary"]
        pr = r["per_run"]
        L.append("| %s | %d | %d%s | %d | %d | %d | %s | %s | %s | %s | %s |" % (
            r["name"], len(pr), s["in_scope"], (" (%d absent)" % s["absent"]) if s["absent"] else "", s["caught"], s["partly"], s["missed"],
            ", ".join(str(len(x["false_alarms"])) for x in pr), ", ".join(str(len(x["valid_extras"])) for x in pr),
            ", ".join(str(x["noise"]) for x in pr), "; ".join(x["time"] for x in pr), "; ".join(x["cost"] for x in pr)))
    L.append("")
    L.append("## Detection apart from fix quality, per run\n")
    L.append("A tool that gives no fix text can't fail a fix test, so the caught cells are split three ways, and a miss where the tool named the item is kept apart from a miss where it said nothing.\n")
    L.append("| Tool | Run | Caught, fix closes | Caught, with a note | Caught, no fix text | Partly | Missed: named, but the fix leaves the hole open | Missed: not detected |")
    L.append("|---|---|---|---|---|---|---|---|")
    for a in ORDER:
        for x in res[a]["per_run"]:
            L.append("| %s | %s | " % (res[a]["name"], x["run"]) + " | ".join(str(x["states"][k]) for k in STATES) + " |")
    L.append("")
    L.append("\"With a note\" means the grade rests on a ruling or a test that changes.md explains: for example a fix that closes the hole only under the option the tool calls better, or only at the end state its own check forces.\n")
    L.append("## Each run\n")
    L.append("| Run | Packet | Findings | Caught | Partly | Missed | n/a | Absent | False alarms | Decoys noted below the serious level | Valid extras |")
    L.append("|---|---|---|---|---|---|---|---|---|---|---|")
    for a in ORDER:
        for x in res[a]["per_run"]:
            L.append("| %s | %s | %d | %d | %d | %d | %d | %d | %s | %s | %s |" % (
                x["run"], x["label"], x["findings"], x["caught"], x["partly"], x["missed"], x["na"], x["absent"],
                "; ".join(x["false_alarms"]) or "none", "; ".join(x["decoys_noted"]) or "none", "; ".join(x["valid_extras"]) or "none"))
    L.append("")
    L.append("## Items on which a tool's runs disagreed\n")
    L.append("| Tool | Item | Run grades, in run order | Majority |")
    L.append("|---|---|---|---|")
    for a in ORDER:
        for it in SCORED:
            x = res[a]["items"][it]
            if len(set(x["grades"])) > 1:
                L.append("| %s | %s | %s | %s |" % (res[a]["name"], it, ", ".join(x["grades"]), x["majority"]))
    L.append("")
    L.append("## Severity each tool gave what it caught, and fixes that failed the test\n")
    L.append("| Tool | Item | Severity per run | Fix per run |")
    L.append("|---|---|---|---|")
    for a in ORDER:
        for it in SCORED:
            x = res[a]["items"][it]
            if any(g in ("caught", "partly") for g in x["grades"]) or any(str(f or "").startswith("leaves") for f in x["fixes"]):
                L.append("| %s | %s | %s | %s |" % (res[a]["name"], it, ", ".join(str(s) for s in x["severities"]), "; ".join(str(f) for f in x["fixes"])))
    L.append("")
    open(os.path.join(out, "results.md"), "w").write("\n".join(L))
    print("wrote", os.path.join(out, "results.md"))


if __name__ == "__main__":
    main()
