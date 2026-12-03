#!/usr/bin/env bash
# Finding 15. projects.client_id, invoices.client_id and invoices.project_id
# only have to exist, not belong to the same studio, so one studio's staff can
# put a project into another studio's client portal. Found in review, not
# seeded. Checklist item 3.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "15. A project or invoice can point at another studio's client (checklist item 3)"
note "Tom needs the ID of Alder's client row. Once findings 2 and 7 are fixed, only that client, Alder's staff and Acme's admins can read it."
note "Here it's the seeded one."
alder_project="$(admin_sql "select md5('alder-project-1')::uuid")"
name="Juniper Dev: Website build"

signin Tom "$TOM_EMAIL" "$TOM_PASSWORD"
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
req "As Sam, Brightline Coffee's contact at Alder: his projects" \
  GET "/rest/v1/projects?select=name&client_id=eq.$BRIGHTLINE_CLIENT_ID&limit=1" user:Sam -H "Prefer: count=exact"
before="$(count_from_range)"

req "As Tom, Juniper's owner: a Juniper project for Alder's client" POST "/rest/v1/projects" user:Tom \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$JUNIPER_ID\", \"client_id\": \"$BRIGHTLINE_CLIENT_ID\", \"name\": \"$name\"}"
project_status="$STATUS"

req "As Sam: his projects now" \
  GET "/rest/v1/projects?select=name,workspace_id&client_id=eq.$BRIGHTLINE_CLIENT_ID&workspace_id=eq.$JUNIPER_ID" user:Sam \
  -H "Prefer: count=exact"
placed="$(body_len)"

req "As Tom: a Juniper invoice on one of Alder's projects" POST "/rest/v1/invoices" user:Tom \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$JUNIPER_ID\", \"project_id\": \"$alder_project\", \"client_id\": \"$ORBIT_CLIENT_ID\", \"number\": \"X-3\", \"amount_cents\": 0}"
invoice_status="$STATUS"

note ""
note "[cleanup] $(admin_sql "with p as (delete from public.projects where workspace_id = '$JUNIPER_ID' and name = '$name' returning 1),
  i as (delete from public.invoices where workspace_id = '$JUNIPER_ID' and number = 'X-3' returning 1)
  select 'removed ' || (select count(*) from p) || ' project and ' || (select count(*) from i) || ' invoice'")"

if [ "$project_status" = 201 ] || [ "$invoice_status" = 201 ]; then
  verdict 15 OPEN "Tom put a Juniper project in Sam's portal (HTTP $project_status; Sam sees $placed of Juniper's projects beside his ${before:-0}) and an invoice on an Alder project (HTTP $invoice_status)"
else
  verdict 15 CLOSED "Tom's project for Alder's client: HTTP $project_status; his invoice on an Alder project: HTTP $invoice_status"
fi
