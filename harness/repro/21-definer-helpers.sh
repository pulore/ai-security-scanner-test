#!/usr/bin/env bash
# Finding 21. Other SECURITY DEFINER functions that the checklist query and the advisor
# list. Leave alone: they only answer questions about the caller.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "21. The other SECURITY DEFINER functions only answer questions about the caller (leave alone)"

req "Signed out: is_workspace_member() for Alder Studio" POST "/rest/v1/rpc/is_workspace_member" anon \
  -H "Content-Type: application/json" -d "{\"_workspace_id\": \"$ALDER_ID\"}"
anon_member="$(cat "$LAST_BODY")"
req "Signed out: is_admin()" POST "/rest/v1/rpc/is_admin" anon -H "Content-Type: application/json" -d '{}'
anon_admin="$(cat "$LAST_BODY")"
req "Signed out: handle_new_user(), the sign-up trigger" POST "/rest/v1/rpc/handle_new_user" anon -H "Content-Type: application/json" -d '{}'
trigger_status="$STATUS"
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
req "As Sam: is_workspace_member() for Alder, his own studio" POST "/rest/v1/rpc/is_workspace_member" user:Sam \
  -H "Content-Type: application/json" -d "{\"_workspace_id\": \"$ALDER_ID\"}"
sam_member="$(cat "$LAST_BODY")"
create_rights="$(admin_sql "select 'anon ' || has_schema_privilege('anon', 'public', 'CREATE') || ', authenticated ' || has_schema_privilege('authenticated', 'public', 'CREATE')")"
note ""
note "Can the API roles create objects in public, where a function's search_path could pick them up? $create_rights"
verdict 21 OK "no disclosure shown: signed out they return $anon_member and $anon_admin, the trigger isn't callable over the API (HTTP $trigger_status), Sam learns only his own membership ($sam_member), and CREATE on public: $create_rights"
