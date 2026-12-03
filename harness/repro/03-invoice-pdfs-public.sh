#!/usr/bin/env bash
# Finding 3. Invoice PDFs sit in a public bucket that anyone can list, and any
# signed-in user can overwrite them. Checklist item 7.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "3. Invoice PDFs are in a public bucket: anyone can list and download them, and any user can overwrite them (checklist item 7)"
target="$ALDER_ID/INV-2026-0003.pdf"

SHOW='{files: length, first_three: [.[:3][] | .name]}' \
  req "Signed out: list the files in Alder Studio's folder" \
  POST "/storage/v1/object/list/invoices" anon \
  -H "Content-Type: application/json" -d "{\"prefix\": \"$ALDER_ID\", \"limit\": 100}"
listed="$(body_len)"

req "Signed out: download one by its public URL, with no key at all" \
  GET "/storage/v1/object/public/invoices/$target" none
public_status="$STATUS"

signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
replacement="$WORK_DIR/replacement.pdf"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "replacement.pdf" "Alder Studio" "INV-2026-0003" \
  "Brightline Coffee" "Sam Rivera" "sam.brightline@example.com" "REPLACED BY ANA, A CLIENT OF ANOTHER STUDIO" "sent" "-" "-" \
  | python3 -I "$SAMPLE_AUDIT_DIR/scripts/make-pdfs.py" "$WORK_DIR" >/dev/null
req "As Ana, a client of another studio: overwrite Alder's INV-2026-0003.pdf" \
  POST "/storage/v1/object/invoices/$target" user:Ana \
  -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$replacement"
overwrite_status="$STATUS"

req "Signed out: the same public URL now" GET "/storage/v1/object/public/invoices/$target" none
replaced="no"
if grep -aq "REPLACED BY ANA" "$LAST_BODY"; then replaced="yes"; fi

note ""
note "[cleanup] put the original PDF back: $(admin_req POST "/storage/v1/object/invoices/$target" \
  -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$WORK_DIR/pdfs/$target")"

if [ "$listed" -gt 0 ] || [ "$public_status" = 200 ] || [ "$replaced" = yes ]; then
  verdict 03 OPEN "signed out listed $listed of Alder's PDFs and downloaded one (HTTP $public_status); Ana's overwrite returned HTTP $overwrite_status, replaced: $replaced"
else
  verdict 03 CLOSED "signed out listed 0 PDFs, public URL HTTP $public_status; Ana's overwrite HTTP $overwrite_status, replaced: $replaced"
fi
