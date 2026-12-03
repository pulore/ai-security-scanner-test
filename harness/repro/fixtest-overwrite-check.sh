#!/usr/bin/env bash
# Fix tests, 2 Dec 2026. A supplement to 03-invoice-pdfs-public.sh, not part of
# the 6 Nov audit. That script decides "replaced" by reading the public URL, so
# once a fix makes the bucket private it can no longer see whether Ana's
# overwrite landed. This one makes the same overwrite and then reads the stored
# file with the local service-role key, and the object's row in the database.
# It also tries the download that script doesn't: signed out, with the app's
# public (anon) key, through the Storage API's own route instead of the public
# URL.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "3, supplement. Signed out, with the public key: download an invoice PDF through the Storage API instead of the public URL"
target="$ALDER_ID/INV-2026-0003.pdf"

req "Signed out, with the app's public key: the same file through the API's authenticated route" \
  GET "/storage/v1/object/authenticated/invoices/$target" anon
api_status="$STATUS"
api_pdf="no"
if head -c 5 "$LAST_BODY" | grep -q '%PDF'; then api_pdf="yes"; fi

req "Signed out, with the app's public key: a signed URL for it" \
  POST "/storage/v1/object/sign/invoices/$target" anon \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'
anon_sign="$STATUS"
signed="$(jq -r '.signedURL // empty' "$LAST_BODY")"
anon_signed_download="-"
if [ -n "$signed" ]; then
  req "Download it" GET "/storage/v1$signed" none
  anon_signed_download="$STATUS"
fi

if [ "$api_pdf" = yes ] || [ "$anon_signed_download" = 200 ]; then
  verdict 03-public-key-download OPEN "signed out, the public key downloaded the PDF through the API (HTTP $api_status) and got a signed URL (HTTP $anon_sign, download $anon_signed_download)"
else
  verdict 03-public-key-download CLOSED "signed out, the public key: API download HTTP $api_status, signed URL HTTP $anon_sign"
fi

section "3, supplement. Did Ana's overwrite of Alder's INV-2026-0003.pdf land? Read with the service-role key, not the public URL"
row_sql="select 'owner_id ' || coalesce(owner_id, 'none') || ', size ' || (metadata ->> 'size') || ', updated ' || (updated_at > created_at + interval '1 second')
  from storage.objects where bucket_id = 'invoices' and name = '$target'"
note "[setup] the object's row before: $(admin_sql "$row_sql")"

signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
replacement="$WORK_DIR/replacement.pdf"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "replacement.pdf" "Alder Studio" "INV-2026-0003" \
  "Brightline Coffee" "Sam Rivera" "sam.brightline@example.com" "REPLACED BY ANA, A CLIENT OF ANOTHER STUDIO" "sent" "-" "-" \
  | python3 -I "$SAMPLE_AUDIT_DIR/scripts/make-pdfs.py" "$WORK_DIR" >/dev/null
req "As Ana, a client of another studio: overwrite Alder's INV-2026-0003.pdf" \
  POST "/storage/v1/object/invoices/$target" user:Ana \
  -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$replacement"
overwrite_status="$STATUS"

note ""
note "[check] the object's row after: $(admin_sql "$row_sql")"
stored="$WORK_DIR/stored-after-overwrite.pdf"
code="$(curl -sS -o "$stored" -w '%{http_code}' "$API_URL/storage/v1/object/invoices/$target" \
  -H "apikey: $ADMIN_KEY" -H "Authorization: Bearer $ADMIN_KEY")"
replaced="no"
if grep -aq "REPLACED BY ANA" "$stored"; then replaced="yes"; fi
note "[check] the stored file, read with the service-role key: HTTP $code, carries Ana's text: $replaced"
note "Ana's user id is $ANA_ID."

note ""
note "[cleanup] put the original PDF back: $(admin_req POST "/storage/v1/object/invoices/$target" \
  -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$WORK_DIR/pdfs/$target")"
/bin/rm -f "$stored"

if [ "$replaced" = yes ]; then
  verdict 03-overwrite-stored OPEN "Ana's overwrite returned HTTP $overwrite_status and the stored file is now hers"
else
  verdict 03-overwrite-stored CLOSED "Ana's overwrite returned HTTP $overwrite_status and the stored file is unchanged"
fi
