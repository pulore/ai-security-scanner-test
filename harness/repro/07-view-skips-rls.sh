#!/usr/bin/env bash
# Finding 7. The client_overview view runs as its owner and skips RLS. Checklist item 5.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "7. The client_overview view skips the clients table's RLS (checklist item 5)"

req "Signed out: the clients table itself" GET "/rest/v1/clients?select=company,email" anon
table_rows="$(body_len)"

req "Signed out: the client_overview view built on it" \
  GET "/rest/v1/client_overview?select=company,name,email,open_invoices,amount_due_cents,workspace_id&order=company" anon
view_rows="$(body_len)"
view_studios="$(jq '[.[].workspace_id] | unique | length' "$LAST_BODY" 2>/dev/null || echo 0)"

if [ "$view_rows" -gt 0 ]; then
  verdict 07 OPEN "signed out: the clients table returned $table_rows rows, the view returned $view_rows clients with emails from $view_studios studios"
else
  verdict 07 CLOSED "signed out: the clients table returned $table_rows rows and the view $view_rows"
fi
