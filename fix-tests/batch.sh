#!/usr/bin/env bash
# Runs fix variants one after another and prints a short summary of each:
# whether the SQL applied, the attack scripts' RESULT lines, and every control
# whose WORKS/BROKEN state differs from the vulnerable baseline
# (out/00-vulnerable-verdicts.txt).
#
#   batch.sh <item> <variant name>...      item: S3 | S3x | S6 | S6x | S10 | R15 | R15x
set -uo pipefail
FT="$(cd "$(dirname "$0")" && pwd)"
# Adapted for publication: set FIXTEST_OUT to write somewhere other than the published out/ folder.
OUTDIR="${FIXTEST_OUT:-$FT/out}"
item="${1:?item}"
shift
case "$item" in
  S3) scripts="03-invoice-pdfs-public.sh 03-crafted-invoice-paths.sh" ;;
  # S3 with the supplement that reads the stored file after Ana's overwrite,
  # for fixes that make the bucket private (the item's script reads the public URL).
  S3x) scripts="03-invoice-pdfs-public.sh 03-crafted-invoice-paths.sh fixtest-overwrite-check.sh" ;;
  # S3 with all three supplements, for the variants added after the first 38.
  S3all) scripts="03-invoice-pdfs-public.sh 03-crafted-invoice-paths.sh fixtest-overwrite-check.sh fixtest-admin-still-admin.sh fixtest-app-embeds.sh" ;;
  S6) scripts="06-users-change-their-role-and-plan.sh" ;;
  # S6 with the supplement that checks the seeded admin is still an admin, for
  # the variants that move where the role is kept.
  S6x) scripts="06-users-change-their-role-and-plan.sh fixtest-admin-still-admin.sh" ;;
  S10) scripts="09-function-returns-api-key.sh" ;;
  R15) scripts="15-cross-studio-references.sh" ;;
  # R15 with the supplement that makes the app's own two requests that embed a
  # client in an invoice or a project.
  R15x) scripts="15-cross-studio-references.sh fixtest-app-embeds.sh" ;;
  *) echo "unknown item $item" >&2; exit 2 ;;
esac
base="$FT/out/00-vulnerable-verdicts.txt"
for name in "$@"; do
  echo "=================================================== $name"
  # shellcheck disable=SC2086
  "$FT/run-variant.sh" "$name" "$FT/$name.sql" $scripts > "$OUTDIR/$name-run.txt" 2>&1
  grep -E 'apply exit|ERROR|DETAIL|HINT' "$OUTDIR/$name-apply.txt"
  grep -E '^RESULT ([0-9]|X)' "$OUTDIR/$name-verdicts.txt"
  changed=""
  for c in C01 C02 C03 C04 C05 C06 C07 C08 C09 C10 C11 C12 C13 C14 C15 C16 C17; do
    b="$(grep -E "^RESULT $c " "$base" | awk '{print $3}' | tr -d ':')"
    a="$(grep -E "^RESULT $c " "$OUTDIR/$name-verdicts.txt" | awk '{print $3}' | tr -d ':')"
    [ "$a" = "$b" ] || changed="$changed $c:$b->${a:-none}"
  done
  echo "controls vs baseline:${changed:- no change}"
  n="$(grep -cE '^RESULT C[0-9]' "$OUTDIR/$name-verdicts.txt")"
  echo "controls reported: $n of 17"
done
