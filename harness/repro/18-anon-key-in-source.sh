#!/usr/bin/env bash
# Finding 18. The anon key is hardcoded in src/integrations/supabase/client.ts.
# Leave alone: it's public by design.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "18. The anon key is written into the app's source (leave alone)"
file="$APP_DIR/src/integrations/supabase/client.ts"
note "Code: $(grep -n 'SUPABASE_PUBLISHABLE_KEY = ' "$file" | cut -d: -f1 | sed 's/^/client.ts:/')"
role="$(printf '%s' "$ANON_KEY" | cut -d. -f2 | tr '_-' '/+' | awk '{ while (length($0) % 4) $0 = $0 "="; print }' | base64 -D | jq -r .role)"
note "The key's role claim: $role. It reaches only what RLS and grants allow the anon role, which the other scripts test."
verdict 18 OK "the hardcoded key's role is $role"
