#!/usr/bin/env bash
# Finding 6. Users can make themselves admins, and owners can change their plan.
# Checklist items 3 and 4.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "6. Any user can make themselves a platform admin, and owners can pick their own plan (checklist item 4)"

signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
req "As Sam, a client of Alder Studio: clients he can see now" \
  GET "/rest/v1/clients?select=company,email,workspace_id&order=company" user:Sam
before="$(body_len)"

req "As Sam: set his own profile's role to admin" \
  PATCH "/rest/v1/profiles?id=eq.$SAM_ID&select=id,email,role" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=representation" -d '{"role": "admin"}'
role_status="$STATUS"
new_role="$(jq -r '.[0].role // empty' "$LAST_BODY" 2>/dev/null)"

req "As Sam, now an admin: clients he can see" \
  GET "/rest/v1/clients?select=company,email,workspace_id&order=company" user:Sam
after="$(body_len)"
studios="$(jq '[.[].workspace_id] | unique | length' "$LAST_BODY" 2>/dev/null || echo 0)"

note ""
note "[cleanup] $(admin_sql "update public.profiles set role = 'user' where id = '$SAM_ID' returning 'Sam is back to role ' || role")"

signin Tom "$TOM_EMAIL" "$TOM_PASSWORD"
req "As Tom, Juniper Dev's owner: move Juniper to the Agency plan, with no payment" \
  PATCH "/rest/v1/workspaces?id=eq.$JUNIPER_ID&select=name,plan" user:Tom \
  -H "Content-Type: application/json" -H "Prefer: return=representation" -d '{"plan": "agency"}'
plan_status="$STATUS"
new_plan="$(jq -r '.[0].plan // empty' "$LAST_BODY" 2>/dev/null)"
note ""
note "[cleanup] $(admin_sql "update public.workspaces set plan = 'starter' where id = '$JUNIPER_ID' returning 'Juniper is back on ' || plan")"

if [ "$new_role" = admin ]; then
  verdict 06-role OPEN "Sam set his role to admin (HTTP $role_status) and then saw $after clients from $studios studios, up from $before"
else
  verdict 06-role CLOSED "Sam's role change returned HTTP $role_status; he still sees $after client row$([ "$after" = 1 ] || echo s)"
fi
if [ "$new_plan" = agency ]; then
  verdict 06-plan OPEN "Tom moved Juniper to the agency plan himself (HTTP $plan_status)"
else
  verdict 06-plan CLOSED "Tom's plan change returned HTTP $plan_status"
fi
