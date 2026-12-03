#!/usr/bin/env bash
# Finding 4. The messages table has RLS off. Checklist item 1.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "4. The messages table has row level security off (checklist item 1)"
project_id="$(admin_sql "select md5('alder-project-1')::uuid")"

req "Signed out: read messages between studios and their clients" \
  GET "/rest/v1/messages?select=body,created_at,workspace_id&order=created_at&limit=3" anon \
  -H "Prefer: count=exact"
read_count="$(count_from_range)"

req "Signed out: post a message into an Alder project, signed as Maya, Alder's owner" \
  POST "/rest/v1/messages?select=id,sender_id,body" anon \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"project_id\": \"$project_id\", \"sender_id\": \"11111111-1111-4111-8111-111111111111\", \"body\": \"Posted signed out by the audit script.\"}"
insert_status="$STATUS"
new_id="$(jq -r '.[0].id // empty' "$LAST_BODY" 2>/dev/null)"

delete_status="-"
if [ -n "$new_id" ]; then
  req "Signed out: delete it again" DELETE "/rest/v1/messages?id=eq.$new_id" anon -H "Prefer: return=representation"
  delete_status="$STATUS"
fi

if [ "${read_count:-0}" != 0 ] || [ "$insert_status" = 201 ]; then
  verdict 04 OPEN "signed out read $read_count messages, posted one as Maya (HTTP $insert_status) and deleted it (HTTP $delete_status)"
else
  verdict 04 CLOSED "signed out read ${read_count:-0} messages; the post returned HTTP $insert_status"
fi
