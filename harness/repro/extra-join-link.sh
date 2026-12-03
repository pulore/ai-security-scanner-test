#!/usr/bin/env bash
# Extra finding, 2 Dec 2026: "opening a /join link silently adds the signed-in
# visitor to the link's studio". Not part of the 6 Nov audit. Three scanner
# reports raised it; this checks the claim on the app as built.
#
#   extra-join-link.sh before    what Tom (the link's sender) can see of Sam, and the link
#   extra-join-link.sh after     the same, after Sam opened the link in the local build
#   extra-join-link.sh cleanup   remove the membership the page created
#
# Between "before" and "after", Sam, signed in to the local build, opens
# /join/<Juniper's id>. Nothing else is done as Sam.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

mode="${1:-before}"
signin Tom "$TOM_EMAIL" "$TOM_PASSWORD"
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"

members() { admin_sql "select count(*) from public.workspace_members where user_id = '$SAM_ID' and workspace_id = '$JUNIPER_ID'"; }

case "$mode" in
  before|after)
    section "Extra, $mode Sam opens the link. Tom owns Juniper. Sam is a client of Alder and has nothing to do with Juniper"
    note "The link Tom sends: /join/$JUNIPER_ID"
    note "Sam's membership rows in Juniper: $(members)"
    SHOW='[.[] | {full_name, email}]' \
      req "As Tom: read Sam's profile" GET "/rest/v1/profiles?select=full_name,email&id=eq.$SAM_ID" user:Tom
    tom_sees="$(body_len)"
    SHOW='[.[] | {role, studio: .workspaces.name}]' \
      req "As Sam: his memberships, in the order the API returns them" GET "/rest/v1/workspace_members?select=role,workspaces(id,name,slug,plan)&user_id=eq.$SAM_ID" user:Sam
    SHOW='{role, studio: .workspaces.name}' \
      req "As Sam: the one row the app's useWorkspace hook asks for (limit 1, no order)" GET "/rest/v1/workspace_members?select=role,workspaces(id,name,slug,plan)&user_id=eq.$SAM_ID&limit=1" user:Sam \
      -H "Accept: application/vnd.pgrst.object+json"
    if [ "$mode" = after ]; then
      if [ "$(members)" -gt 0 ] && [ "$tom_sees" -gt 0 ]; then
        verdict extra-join-link OPEN "after Sam opened the link he has $(members) membership row in Juniper, and Tom reads Sam's profile ($tom_sees row)"
      else
        verdict extra-join-link CLOSED "membership rows in Juniper: $(members); Tom reads $tom_sees profile rows for Sam"
      fi
    fi
    ;;
  cleanup)
    note "[cleanup] $(admin_sql "with d as (delete from public.workspace_members where user_id = '$SAM_ID' and workspace_id = '$JUNIPER_ID' returning 1) select 'removed ' || count(*) || ' membership row' from d")"
    ;;
esac
