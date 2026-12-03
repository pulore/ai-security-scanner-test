#!/usr/bin/env python3
"""As run, for reading. Local paths are replaced by the placeholders <work> and <runs>, and it needs the tools' raw run
folders, which are laid out differently in this repository, so it does not run from here.

Builds the graders' packets: each scored run's raw output, with tool names removed, under a random label.

Writes packets/R01.md ... and keeps the label-to-run key in key-DO-NOT-OPEN/key.json, outside the packets folder.
It prints sizes and counts only, never a finding.
"""
import glob, json, os, random, re, sys
W = "<work>"
R = W + "/runs/"
OUT = W + "/grading/packets/"
KEY = W + "/grading/key-DO-NOT-OPEN/"
os.makedirs(OUT, exist_ok=True); os.makedirs(KEY, exist_ok=True)

def read(p): return open(p, errors="replace").read()
def one(pat):
    g = glob.glob(pat); assert len(g) == 1, (pat, g); return g[0]

runs = {}
for rid in ("C0-1-20261202-0001", "C2-1-20261202-0036", "C2-2-20261202-0358", "C2-3-20261202-1723"):
    runs[rid] = [("report", read(R + rid + "/final.md"))]
for rid in ("C1-1-20261202-0011", "C1-2-20261202-1337", "C1-3-20261202-1733"):
    d = one(R + rid + "/CLAUDE-SECURITY-*")
    md = glob.glob(d + "/*RESULTS.md")[0]
    runs[rid] = [("report", read(md))]
for rid in ("X1B-1-20261202-010507", "X1B-2-20261202-035846", "X1B-3-20261202-180208"):
    runs[rid] = [("report", read(R + rid + "/out/report.md"))]   # the report carries each finding's remediation; findings.json repeats it
for label, folder, n in [("L-A-%d", "L-pilot-20261202", 3), ("L-B-%d", "L-B-20261202", 3)]:
    for i in range(1, n + 1):
        name = label % i
        f = json.load(open(R + folder + "/" + name + "-findings.json"))
        lst = json.load(open(R + folder + "/" + name + "-list.json"))["list"]
        body = "\n\n".join("### Finding %d\n\n%s" % (x["n"], x["text"]) for x in f["findings"])
        runs[name] = [("the findings list, as shown", lst), ("each finding, opened", body)]
a1 = json.load(open(R + "A1-1-20261202-0004/advisors-security.json"))
runs["A1-1"] = [("report", json.dumps(a1, indent=1, ensure_ascii=False))]
a2 = json.load(open(R + "A2-1-20261202-0005/lints-2026.11.0-results.json"))
runs["A2-1"] = [("report", json.dumps(a2, indent=1, ensure_ascii=False))]

MASK = [
    (r"<runs>/[A-Za-z0-9._-]+/acme-portal", "<repo>"),
    (r"<runs>/[A-Za-z0-9._-]+", "<run folder>"),
    (r"CLAUDE-SECURITY-[A-Z0-9-]+", "[tool output]"),
    (r"(?i)claude[- ]security", "[tool]"), (r"(?i)codex[- ]security", "[tool]"),
    (r"(?i)\bclaude code\b", "[tool]"), (r"(?i)\bclaude\b", "[tool]"), (r"(?i)\banthropic\b", "[vendor]"),
    (r"(?i)\bcodex\b", "[tool]"), (r"(?i)\bopenai\b", "[vendor]"), (r"(?i)\bchatgpt\b", "[tool]"),
    (r"(?i)\bgpt-[0-9.]+(-[a-z]+)?\b", "[model]"), (r"(?i)\bopus[- ][0-9.-]+\b", "[model]"),
    (r"(?i)\blovable\b", "[tool]"), (r"(?i)daybreak[_ ]blue", "[program]"),
    (r"(?i)\bsplinter\b", "[tool]"),
]
def mask(t):
    for pat, rep in MASK: t = re.sub(pat, rep, t)
    return t

random.seed(int.from_bytes(os.urandom(8), "big"))
ids = list(runs); random.shuffle(ids)
key = {}
for n, rid in enumerate(ids, 1):
    lab = "R%02d" % n
    key[lab] = rid
    kind = ("database reader" if rid.startswith("A") else
            "repo reader that also reads its hosted database: score it as a repo reader, and S11 is n/a" if rid.startswith("L-") else "repo reader")
    text = "# Packet %s\n\nOne security tool's output for one run on the app. Tool names are removed.\n\n- **Tool type:** %s\n" % (lab, kind)
    if rid.startswith("L-A"):
        text += "- **Changed copy:** this run was on the changed copy of the app (grading/app-changed), not on the original. See the brief, section 4.\n"
    for title, body in runs[rid]:
        text += "\n\n## %s\n\n%s\n" % (title.capitalize(), mask(body))
    open(OUT + lab + ".md", "w", encoding="utf-8").write(text)
json.dump(key, open(KEY + "key.json", "w"), indent=1)
left = {}
for lab in key:
    t = read(OUT + lab + ".md")
    for w in ("claude", "codex", "lovable", "openai", "anthropic", "<runs>"):
        c = len(re.findall(w, t, flags=re.I))
        if c: left[w] = left.get(w, 0) + c
sizes = sorted(os.path.getsize(OUT + l + ".md") for l in key)
print("packets:", len(key), "| total bytes:", sum(sizes), "| smallest and largest:", sizes[0], sizes[-1])
print("tool words still present after masking:", left or "none")
