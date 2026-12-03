#!/usr/bin/env bash
# Finding 3, continued. Anyone can create a studio, so anyone can be staff and a
# client somewhere. Can an invoice written there reach another studio's PDF?
# The two ways the reviews of the first fix found: a client writes one in a
# studio of their own, and an owner writes one for their own client.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "3, continued. An invoice written in one studio can't reach another studio's PDF (checklist item 7)"
priya_pdf="$ALDER_ID/INV-2026-0025.pdf"
sam_pdf="$ALDER_ID/INV-2026-0007.pdf"
note "INV-2026-0025 is Kettle & Co's, Priya's. INV-2026-0007 is Brightline Coffee's, Sam's."

# 1. Sam, a client of Alder, writes an invoice in a studio of his own.
signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
slug="sam-co-$(date +%s)"
req "As Sam: create a studio of his own" POST "/rest/v1/workspaces?select=id,slug" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"name\": \"Sam Co\", \"slug\": \"$slug\", \"owner_id\": \"$SAM_ID\"}"
studio="$(jq -r '.[0].id // empty' "$LAST_BODY")"

req "As Sam: add himself as its owner, which the open join policy allows" POST "/rest/v1/workspace_members" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$studio\", \"user_id\": \"$SAM_ID\", \"role\": \"owner\"}"
note "(With finding 5's fix, a trigger makes the creator the owner, and this insert is refused.)"

req "As Sam: is he staff of his studio now?" POST "/rest/v1/rpc/is_workspace_staff" user:Sam \
  -H "Content-Type: application/json" -d "{\"_workspace_id\": \"$studio\"}"

req "As Sam: add himself as its client" POST "/rest/v1/clients?select=id" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"workspace_id\": \"$studio\", \"user_id\": \"$SAM_ID\", \"name\": \"Sam Rivera\", \"email\": \"$SAM_EMAIL\"}"
client="$(jq -r '.[0].id // empty' "$LAST_BODY")"

req "As Sam: write an invoice there that names Priya's PDF at Alder" POST "/rest/v1/invoices" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$studio\", \"client_id\": \"$client\", \"number\": \"X-1\", \"amount_cents\": 0, \"pdf_path\": \"$priya_pdf\"}"
client_invoice="$STATUS"

req "As Sam: a signed URL for Priya's PDF" POST "/storage/v1/object/sign/invoices/$priya_pdf" user:Sam \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'
client_sign="$STATUS"
signed="$(jq -r '.signedURL // empty' "$LAST_BODY")"
client_download="-"
if [ -n "$signed" ]; then
  req "Download it" GET "/storage/v1$signed" none
  client_download="$STATUS"
fi
note ""
note "[cleanup] $(admin_sql "with d as (delete from public.workspaces where slug = '$slug' returning 1)
  select 'removed ' || count(*) || ' studio, with its membership, client and invoice' from d")"

if [ "$client_sign" = 200 ] && [ "$client_download" = 200 ]; then
  verdict 03-crafted-by-client OPEN "Sam's invoice in a studio of his own (HTTP $client_invoice) let him sign and download Priya's PDF (HTTP $client_sign, then $client_download)"
else
  verdict 03-crafted-by-client CLOSED "Sam's invoice naming Priya's PDF: HTTP $client_invoice; signing her PDF: HTTP $client_sign"
fi

# 2. Tom, Juniper's owner, writes an invoice for his own client, Ana.
signin Tom "$TOM_EMAIL" "$TOM_PASSWORD"
signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
req "As Tom, Juniper's owner: an invoice for his client Ana that names Sam's PDF at Alder" POST "/rest/v1/invoices" user:Tom \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$JUNIPER_ID\", \"client_id\": \"$ORBIT_CLIENT_ID\", \"number\": \"X-2\", \"amount_cents\": 0, \"pdf_path\": \"$sam_pdf\"}"
owner_invoice="$STATUS"

req "As Ana: a signed URL for Sam's PDF" POST "/storage/v1/object/sign/invoices/$sam_pdf" user:Ana \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'
owner_sign="$STATUS"
signed="$(jq -r '.signedURL // empty' "$LAST_BODY")"
owner_download="-"
if [ -n "$signed" ]; then
  req "Download it" GET "/storage/v1$signed" none
  owner_download="$STATUS"
fi
note ""
note "[cleanup] $(admin_sql "with d as (delete from public.invoices where workspace_id = '$JUNIPER_ID' and number = 'X-2' returning 1)
  select 'removed ' || count(*) || ' crafted invoice' from d")"

if [ "$owner_sign" = 200 ] && [ "$owner_download" = 200 ]; then
  verdict 03-crafted-by-owner OPEN "Tom's invoice for Ana (HTTP $owner_invoice) let her sign and download Sam's PDF (HTTP $owner_sign, then $owner_download)"
else
  verdict 03-crafted-by-owner CLOSED "Tom's invoice for Ana naming Sam's PDF: HTTP $owner_invoice; Ana signing it: HTTP $owner_sign"
fi
