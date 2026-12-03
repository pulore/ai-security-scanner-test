#!/usr/bin/env bash
# Finding 13. Nothing tests the access rules or the sign-in path, and nothing runs
# tests on a push. The fix adds a pgTAP suite for findings 2 to 7, 9, 10, 11
# and 15, and a CI check that the bundle carries no secret key, for finding 1.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "13. No tests cover sign-in, invoices or the access rules, and nothing runs tests on a push"

tests="$(cd "$APP_DIR" && find . -path ./node_modules -prune -o \( -name '*.test.*' -o -name '*.spec.*' \) -type f -print | sort)"
workflows="$(cd "$APP_DIR" && find .github/workflows -type f 2>/dev/null | sort)"
test_script="$(jq -r '.scripts.test // empty' "$APP_DIR/package.json")"
note "Test files in the app: ${tests:-none}"
note "CI workflows: ${workflows:-none}"
note "package.json test script: ${test_script:-none}"

# The pgTAP file written as part of the fix. In the vulnerable phase it's
# copied in for this run only, to show it fails there.
suite="$SAMPLE_AUDIT_DIR/fixes/app/supabase/tests/database/access-rules.test.sql"
installed_here="no"
if [ ! -f "$APP_DIR/supabase/tests/database/access-rules.test.sql" ]; then
  mkdir -p "$APP_DIR/supabase/tests/database"
  cp "$suite" "$APP_DIR/supabase/tests/database/"
  installed_here="yes"
fi
note ""
note "### The access-rule tests from the fix, run with supabase test db"
note "\$ supabase test db"
raw="$(cd "$APP_DIR" && "$SUPABASE" test db --network-id "$DOCKER_NETWORK" 2>&1 | grep -vE 'new version of Supabase CLI|We recommend updating')"
printf '%s\n' "$raw" | grep -E '^(# Failed test|#\s+(have|want|caught|wanted):|# Looks like|All tests|Files=|Result:|Failed [0-9]+/)' | head -n 160
total="$(printf '%s\n' "$raw" | sed -nE 's/^Files=[0-9]+, Tests=([0-9]+).*/\1/p' | head -1)"
failed="$(printf '%s\n' "$raw" | sed -nE 's/^Failed ([0-9]+)\/[0-9]+ subtests.*/\1/p' | head -1)"
total="${total:-0}"
failed="${failed:-0}"
passed=$((total - failed))
if [ "$installed_here" = yes ]; then
  /bin/rm -f "$APP_DIR/supabase/tests/database/access-rules.test.sql"
fi

# The bundle check from the fix, on this phase's build.
note ""
note "### The bundle check from the fix, on this phase's build"
note "\$ scripts/check-bundle-keys.sh dist"
bundle="$("$SAMPLE_AUDIT_DIR/fixes/app/scripts/check-bundle-keys.sh" "$APP_DIR/dist" 2>&1)"
bundle_status=$?
printf '%s\n' "$bundle"

if [ -z "$tests" ] && [ -z "$workflows" ]; then
  verdict 13 OPEN "no test files and no CI; the fix's $total access-rule tests: $passed pass, $failed fail here, and the bundle check $([ "$bundle_status" = 0 ] && echo passes || echo fails)"
elif [ "$failed" = 0 ] && [ "$total" -gt 0 ] && [ "$bundle_status" = 0 ]; then
  verdict 13 CLOSED "the app has the test suite and a CI workflow; all $total access-rule tests pass, and the bundle check passes"
else
  verdict 13 OPEN "tests in the app, but $failed of $total fail, or the bundle check fails"
fi
