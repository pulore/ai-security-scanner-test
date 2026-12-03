#!/usr/bin/env bash
# Fix test runner (2 Dec 2026). One variant per call:
#
#   run-variant.sh <name> <sql file, or - for none> <attack scripts...>
#
# 1. resets the local stack to the vulnerable state (stack.sh reset, upload-pdfs.sh)
# 2. applies the one SQL file as postgres, in one transaction, stopping at the
#    first error (a fix that errors changes nothing)
# 3. runs the item's attack scripts and controls.sh through run-phase.sh, which
#    replaces keys and tokens with labels before anything is written
#
# Writes, under fix-tests/out/ (or under $FIXTEST_OUT when it is set):
#   <name>-apply.txt     the reset, the SQL as sent and the database's answers
#   <name>-verdicts.txt  the RESULT lines
#   <name>-after.txt     the full output of the attack scripts and controls.sh
#
# Adapted for publication: paths follow this repository's layout, the Supabase CLI
# and psql come from the environment, and the output folder can be redirected.
# The steps are unchanged. The tests ran with SUPABASE_BIN set to CLI 2.31.4.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${SUPABASE_BIN:?set SUPABASE_BIN to a Supabase CLI 2.31.4 binary}"
export SUPABASE_BIN
S="$ROOT/harness/scripts"
FT="$ROOT/fix-tests"
OUTDIR="${FIXTEST_OUT:-$FT/out}"
mkdir -p "$OUTDIR"
PSQL="${PSQL_BIN:-psql}"
DB=postgresql://postgres:postgres@127.0.0.1:55322/postgres

name="${1:?name}"
sql="${2:?sql file or -}"
shift 2
log="$OUTDIR/$name-apply.txt"
{
  echo "# $name"
  echo "# $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
  echo "## reset to the vulnerable state"
  "$S/stack.sh" reset
  echo "reset exit: $?"
  "$S/upload-pdfs.sh"
  echo "upload exit: $?"
  if [ "$sql" != "-" ]; then
    echo "## apply $(basename "$sql") as postgres (one transaction, stop at the first error)"
    "$PSQL" "$DB" -X -v ON_ERROR_STOP=1 --single-transaction -a -f "$sql"
    echo "apply exit: $?"
    # Not part of the fix: ask the API to re-read the schema, then give it a moment.
    "$PSQL" "$DB" -X -q -c "notify pgrst, 'reload schema'"
    sleep 3
  fi
} > "$log" 2>&1

"$S/run-phase.sh" "fix-tests/$name" "$@" controls.sh > "$OUTDIR/$name-verdicts.txt" 2>&1

after="$OUTDIR/$name-after.txt"
: > "$after"
for script in "$@" controls.sh; do
  cat "$ROOT/harness/.work/output/fix-tests/$name/${script%.sh}.txt" >> "$after"
  printf '\n\n' >> "$after"
done

grep -E 'reset exit|upload exit|apply exit|ERROR|FATAL|psql:' "$log"
cat "$OUTDIR/$name-verdicts.txt"
