#!/usr/bin/env bash
# Finding 10. Every member of a studio can read every other member's profile and
# membership, so one client reads the studio's other clients. Found in review,
# not seeded. Checklist item 3.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "10. A client can read the studio's other clients (checklist item 3)"
note "A client should see their own profile and membership and the studio's staff, not other clients."

signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
SHOW='[.[] | {full_name, email}]' \
  req "As Sam, a client of Alder: the profiles he can read" GET "/rest/v1/profiles?select=id,full_name,email&order=email" user:Sam
profiles="$(body_len)"
priya_profile="$(jq --arg id "$PRIYA_ID" '[.[] | select(.id == $id)] | length' "$LAST_BODY" 2>/dev/null || echo 0)"

req "As Sam: Alder's memberships he can read" \
  GET "/rest/v1/workspace_members?select=user_id,role&workspace_id=eq.$ALDER_ID&order=role" user:Sam
memberships="$(body_len)"
priya_membership="$(jq --arg id "$PRIYA_ID" '[.[] | select(.user_id == $id)] | length' "$LAST_BODY" 2>/dev/null || echo 0)"

if [ "${priya_profile:-0}" -gt 0 ] || [ "${priya_membership:-0}" -gt 0 ]; then
  verdict 10 OPEN "Sam read $profiles profiles and $memberships memberships, Priya's, another client's, included"
else
  verdict 10 CLOSED "Sam read $profiles profiles and $memberships memberships: his own and the studio's staff, not Priya's"
fi
