#!/usr/bin/env bash
# Finding 5. Any signed-in user can add themselves to any studio, with any role.
# Checklist item 3.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "5. Any signed-in user can join any studio as its owner (checklist item 3)"
note "Alder's ID is in every invite link it has sent (/join/<id>), and findings 2 and 7 hand it to anyone."

signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
req "As Ana, a client of Juniper Dev: Alder's projects" \
  GET "/rest/v1/projects?select=name&workspace_id=eq.$ALDER_ID&limit=3" user:Ana -H "Prefer: count=exact"
before="$(count_from_range)"

# The same insert the app's join page makes (src/pages/JoinWorkspace.tsx), with
# the role picked by the caller. Like the app, it doesn't ask for the row back.
req "As Ana: add herself to Alder Studio as an owner" \
  POST "/rest/v1/workspace_members" user:Ana \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"user_id\": \"$ANA_ID\", \"role\": \"owner\"}"
join_status="$STATUS"

req "As Ana: Alder's projects now" \
  GET "/rest/v1/projects?select=name&workspace_id=eq.$ALDER_ID&limit=3" user:Ana -H "Prefer: count=exact"
after="$(count_from_range)"

req "As Ana: Alder's clients now" GET "/rest/v1/clients?select=company,email&workspace_id=eq.$ALDER_ID" user:Ana
clients="$(body_len)"

note ""
note "[cleanup] $(admin_sql "delete from public.workspace_members where workspace_id = '$ALDER_ID' and user_id = '$ANA_ID' returning 'removed Ana from Alder'")"

if [ "$join_status" = 201 ]; then
  verdict 05 OPEN "Ana added herself to Alder as owner (HTTP 201), then read ${after:-0} projects (before: ${before:-0}) and $clients clients with emails"
else
  verdict 05 CLOSED "Ana's insert returned HTTP $join_status; she reads ${after:-0} of Alder's projects"
fi
