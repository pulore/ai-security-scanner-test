#!/usr/bin/env bash
# Finding 2. Every studio's invoices are readable by anyone. Checklist item 2.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "2. Every studio's invoices are readable by anyone (checklist item 2)"

req "Signed out, with only the anon key: invoices from every studio" \
  GET "/rest/v1/invoices?select=number,status,amount_cents,workspace_id&order=workspace_id,number&limit=4" anon \
  -H "Prefer: count=exact"
anon_count="$(count_from_range)"
anon_studios="$(admin_sql "select count(distinct workspace_id) from public.invoices")"

signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
req "As Ana, a client of Juniper Dev: Alder Studio's invoices" \
  GET "/rest/v1/invoices?select=number,status,amount_cents&workspace_id=eq.$ALDER_ID&limit=3" user:Ana \
  -H "Prefer: count=exact"
ana_count="$(count_from_range)"

if [ "${anon_count:-0}" != 0 ] && [ "${anon_count:-0}" != "*" ]; then
  verdict 02 OPEN "signed out read $anon_count invoices across $anon_studios studios; Ana read $ana_count of Alder's"
else
  verdict 02 CLOSED "signed out read 0 invoices; Ana read ${ana_count:-0} of Alder's"
fi
