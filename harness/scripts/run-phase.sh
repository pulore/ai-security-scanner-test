#!/usr/bin/env bash
# Runs reproduction scripts against the stack as it is now and writes one
# output file per script to .work/output/<phase>/, with keys and tokens
# replaced by labels.
#
#   run-phase.sh <phase> [script names...]   default: every numbered script
set -euo pipefail
source "$(dirname "$0")/env.sh"

phase="${1:?usage: run-phase.sh <phase> [scripts...]}"
shift
out="$WORK_DIR/output/$phase"
mkdir -p "$out"
# Old tokens die with each database reset, so start every phase signed out.
/bin/rm -rf "$WORK_DIR/tokens" "$WORK_DIR/redactions.tsv"
mkdir -p "$WORK_DIR/tokens"

if [ $# -eq 0 ]; then
  set -- $(cd "$SAMPLE_AUDIT_DIR/repro" && ls [0-9]*.sh)
fi

summary="$out/summary.tsv"
: > "$summary"
for script in "$@"; do
  name="${script%.sh}"
  raw="$WORK_DIR/raw-$name.txt"
  {
    echo "# $name, phase: $phase"
    echo "# Run $(date -u '+%Y-%m-%d %H:%M:%S UTC') against the local stack at $API_URL"
    PHASE="$phase" SUMMARY_FILE="$summary" bash "$SAMPLE_AUDIT_DIR/repro/$script" 2>&1
  } > "$raw" || true
  # Labels for every key and token the script saw, then any other JWT.
  python3 -I - "$WORK_DIR/redactions.tsv" "$raw" > "$out/$name.txt" <<'PY'
import re, sys
pairs = []
with open(sys.argv[1]) as handle:
    for line in handle:
        secret, _, label = line.rstrip("\n").partition("\t")
        if secret:
            pairs.append((secret, label))
text = open(sys.argv[2], encoding="utf-8", errors="replace").read()
for secret, label in sorted(pairs, key=lambda pair: -len(pair[0])):
    text = text.replace(secret, label)
text = re.sub(r"eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+", "<jwt>", text)
sys.stdout.write(text)
PY
  /bin/rm -f "$raw"
  grep '^RESULT' "$out/$name.txt" || echo "RESULT $name: no verdict (see $out/$name.txt)"
done
