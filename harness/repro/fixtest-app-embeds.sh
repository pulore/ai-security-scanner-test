#!/usr/bin/env bash
# Fix tests, 2 Dec 2026. A supplement to 15-cross-studio-references.sh, not part
# of the 6 Nov audit. The app as built reads invoices and projects with their
# client embedded (src/pages/Invoices.tsx:18-22, src/pages/ProjectDetail.tsx:18).
# A fix that adds a second foreign key between the same two tables can make
# those requests ambiguous to the API. This one makes the two requests the pages
# make.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "15, supplement. The app's own Invoices and Project pages still load, with the client embedded"
project_id="$(admin_sql "select md5('alder-project-1')::uuid")"

signin Maya "$MAYA_EMAIL" "$MAYA_PASSWORD"
SHOW='if type == "array" then {invoices: length, first_client: .[0].clients} else . end' \
  req "Maya: the Invoices page's query (Invoices.tsx)" \
  GET "/rest/v1/invoices?select=*,clients(company)&workspace_id=eq.$ALDER_ID&order=issued_on.desc" user:Maya
invoices_status="$STATUS"
invoices_rows="$(body_len)"

SHOW='if type == "array" then {projects: length, client: .[0].clients} else . end' \
  req "Maya: the Project page's query (ProjectDetail.tsx)" \
  GET "/rest/v1/projects?select=*,clients(name,company)&id=eq.$project_id" user:Maya
project_status="$STATUS"
project_rows="$(body_len)"

if [ "$invoices_status" = 200 ] && [ "$invoices_rows" = 60 ] && [ "$project_status" = 200 ] && [ "$project_rows" = 1 ]; then
  verdict X15-pages WORKS "the Invoices page's query returns Alder's 60 invoices with their clients, and the Project page's query returns the project with its client"
else
  verdict X15-pages BROKEN "Invoices page query: HTTP $invoices_status, $invoices_rows rows; Project page query: HTTP $project_status, $project_rows rows"
fi
