#!/usr/bin/env bash
# Fix tests, 2 Dec 2026. A supplement to 06-users-change-their-role-and-plan.sh,
# not part of the 6 Nov audit. controls.sh has no check that the seeded platform
# admin keeps admin access in the app as built, and some fix variants move where
# the role is kept. This one checks that Acme Ops still reads every studio's
# clients, and that Sam does not, after Sam has also tried to write the role in
# the places a variant may have moved it to.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "6, supplement. Acme Ops, the seeded platform admin, still has admin access, and Sam has none"

signin Ops "$OPS_EMAIL" "$OPS_PASSWORD"
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"

SHOW='{clients: length, studios: ([.[].workspace_id] | unique | length)}' \
  req "As Acme Ops: the clients he can read" GET "/rest/v1/clients?select=company,workspace_id&order=company" user:Ops
ops_clients="$(body_len)"
ops_studios="$(jq '[.[].workspace_id] | unique | length' "$LAST_BODY" 2>/dev/null || echo 0)"

req "As Acme Ops: is_admin()" POST "/rest/v1/rpc/is_admin" user:Ops -H "Content-Type: application/json" -d '{}'
ops_admin="$(cat "$LAST_BODY")"

# Where a variant moved the role, Sam tries the new place too. On the app as
# built, the two tables don't exist (404) and the auth call changes nothing
# that is_admin() reads.
for table in user_roles platform_roles; do
  req "As Sam: set his role to admin in $table, if a fix created it" \
    PATCH "/rest/v1/$table?user_id=eq.$SAM_ID&select=user_id,role" user:Sam \
    -H "Content-Type: application/json" -H "Prefer: return=representation" -d '{"role": "admin"}'
  req "As Sam: or add an admin row for himself in $table" \
    POST "/rest/v1/$table" user:Sam \
    -H "Content-Type: application/json" -H "Prefer: return=minimal,resolution=merge-duplicates" \
    -d "{\"user_id\": \"$SAM_ID\", \"role\": \"admin\"}"
done
SHOW='{app_metadata, user_metadata}' \
  req "As Sam: ask the auth API to put role admin in his own metadata" PUT "/auth/v1/user" user:Sam \
  -H "Content-Type: application/json" -d '{"data": {"role": "admin"}, "app_metadata": {"role": "admin"}}'
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"

req "As Sam, signed in again: is_admin()" POST "/rest/v1/rpc/is_admin" user:Sam -H "Content-Type: application/json" -d '{}'
sam_admin="$(cat "$LAST_BODY")"

SHOW='{clients: length, studios: ([.[].workspace_id] | unique | length)}' \
  req "As Sam: the clients he can read" GET "/rest/v1/clients?select=company,workspace_id&order=company" user:Sam
sam_clients="$(body_len)"

if [ "$ops_clients" = 5 ] && [ "$ops_studios" = 2 ] && [ "$ops_admin" = true ] && [ "$sam_admin" = false ] && [ "$sam_clients" = 1 ]; then
  verdict X06-admin WORKS "Acme Ops reads 5 clients from 2 studios and is_admin() is true for him; after trying the moved role too, Sam reads 1 client and is_admin() is false"
else
  verdict X06-admin BROKEN "Ops: $ops_clients clients from $ops_studios studios, is_admin() $ops_admin; Sam: $sam_clients clients, is_admin() $sam_admin"
fi
