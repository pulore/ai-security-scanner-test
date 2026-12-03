#!/usr/bin/env bash
# Finding 20. The health function has verify_jwt = false. Leave alone: it returns no data.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "20. The health function skips the JWT check (leave alone)"
note "Code: $(grep -n -A1 'functions.health' "$APP_DIR/supabase/config.toml" | tr '\n' ' ')"
req "Signed out: call it" POST "/functions/v1/health" anon
verdict 20 OK "it returns only a status and the time (HTTP $STATUS), and holds no keys"
