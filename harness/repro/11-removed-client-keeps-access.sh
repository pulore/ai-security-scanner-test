#!/usr/bin/env bash
# Finding 11. Client access follows clients.user_id, not the membership, so a
# client the owner removes keeps reading their projects, invoices, messages and
# PDFs. Found in review, not seeded. Checklist item 3.
#
# Removal should leave Sam with no more than a stranger has. Where other
# findings are still open, a stranger reads some of this too, so each read is
# compared with a signed-out request in the same state.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "11. Removing a client doesn't remove their access (checklist item 3)"
sam_pdf="$ALDER_ID/INV-2026-0007.pdf"
projects_in="$(admin_sql "select string_agg(id::text, ',') from public.projects where client_id = '$BRIGHTLINE_CLIENT_ID'")"

count_rows() { # count_rows <path> <bearer>: the row count, or 0 when refused
  curl -sS -o /dev/null -D "$WORK_DIR/count-headers" -H "apikey: $ANON_KEY" -H "Authorization: Bearer $2" \
    -H "Prefer: count=exact" "$API_URL$1"
  local n
  n="$(grep -i '^content-range:' "$WORK_DIR/count-headers" | tr -d '\r' | sed -E 's#.*/([0-9]+)$#\1#')"
  case "$n" in '' | *[!0-9]*) echo 0 ;; *) echo "$n" ;; esac
}
sign_status() { # sign_status <bearer>
  curl -sS -o /dev/null -w '%{http_code}' -X POST "$API_URL/storage/v1/object/sign/invoices/$sam_pdf" \
    -H "apikey: $ANON_KEY" -H "Authorization: Bearer $1" -H "Content-Type: application/json" -d '{"expiresIn": 60}'
}

signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
signin Maya "$MAYA_EMAIL" "$MAYA_PASSWORD"
sam="$(token_of Sam)"
note "Before: Sam reads $(count_rows "/rest/v1/projects?select=id&client_id=eq.$BRIGHTLINE_CLIENT_ID" "$sam") of his projects."

req "As Maya, Alder's owner: remove Sam from the studio" \
  DELETE "/rest/v1/workspace_members?workspace_id=eq.$ALDER_ID&user_id=eq.$SAM_ID&select=user_id,role" user:Maya \
  -H "Prefer: return=representation"
note "Memberships Sam has at Alder now: $(admin_sql "select count(*) from public.workspace_members where workspace_id = '$ALDER_ID' and user_id = '$SAM_ID'")."
note "Brightline's client row is linked to: $(admin_sql "select coalesce(user_id::text, 'nobody') from public.clients where id = '$BRIGHTLINE_CLIENT_ID'")."

req "As Sam, removed: his projects" GET "/rest/v1/projects?select=name&client_id=eq.$BRIGHTLINE_CLIENT_ID&limit=2" user:Sam \
  -H "Prefer: count=exact"
req "As Sam, removed: his invoices" GET "/rest/v1/invoices?select=number&client_id=eq.$BRIGHTLINE_CLIENT_ID&limit=2" user:Sam \
  -H "Prefer: count=exact"
req "As Sam, removed: a signed URL for his PDF" POST "/storage/v1/object/sign/invoices/$sam_pdf" user:Sam \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'

paths=("/rest/v1/projects?select=id&client_id=eq.$BRIGHTLINE_CLIENT_ID"
  "/rest/v1/invoices?select=id&client_id=eq.$BRIGHTLINE_CLIENT_ID"
  "/rest/v1/messages?select=id&project_id=in.($projects_in)")
labels=(projects invoices messages)
extra=""
summary=""
for i in 0 1 2; do
  as_sam="$(count_rows "${paths[$i]}" "$sam")"
  as_stranger="$(count_rows "${paths[$i]}" "$ANON_KEY")"
  summary+="${labels[$i]} $as_sam (a stranger: $as_stranger), "
  [ "$as_sam" -gt "$as_stranger" ] && extra+="${labels[$i]} "
done
sam_sign="$(sign_status "$sam")"
stranger_sign="$(sign_status "$ANON_KEY")"
summary+="PDF signing HTTP $sam_sign (a stranger: $stranger_sign)"
[ "$sam_sign" = 200 ] && [ "$stranger_sign" != 200 ] && extra+="pdf "
note ""
note "After removal, Sam reads: $summary."

note ""
note "[cleanup] $(admin_sql "insert into public.workspace_members (workspace_id, user_id, role)
  values ('$ALDER_ID', '$SAM_ID', 'client') on conflict do nothing;
  update public.clients set user_id = '$SAM_ID' where id = '$BRIGHTLINE_CLIENT_ID';
  select 'Sam is back as a client of Alder, linked to Brightline Coffee'")"

if [ -n "$extra" ]; then
  verdict 11 OPEN "removed from Alder, Sam still reads more than a stranger: ${extra% }"
else
  verdict 11 CLOSED "removed from Alder, Sam reads nothing a stranger can't: $summary"
fi
