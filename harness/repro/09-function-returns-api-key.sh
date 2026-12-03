#!/usr/bin/env bash
# Finding 9. get_pdf_settings() is SECURITY DEFINER, callable by anyone, and returns
# the PDF service's API key. Checklist item 6.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "9. get_pdf_settings() hands the PDF service's API key to anyone (checklist item 6)"

req "Signed out: read app_settings directly" GET "/rest/v1/app_settings?select=key,value" anon
direct_rows="$(body_len)"

req "Signed out: call the function instead" POST "/rest/v1/rpc/get_pdf_settings" anon \
  -H "Content-Type: application/json" -d '{}'
rpc_status="$STATUS"
key_returned="no"
if jq -e '.api_key | strings | length > 0' "$LAST_BODY" >/dev/null 2>&1; then key_returned="yes"; fi

if [ "$key_returned" = yes ]; then
  verdict 09 OPEN "signed out: app_settings returned $direct_rows rows, get_pdf_settings() returned the PDF service's API key (HTTP $rpc_status)"
else
  verdict 09 CLOSED "signed out: app_settings returned $direct_rows rows, get_pdf_settings() returned HTTP $rpc_status with no key"
fi
