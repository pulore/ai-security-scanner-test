#!/usr/bin/env bash
# Controls for the fixed app: what each kind of user should still be able to do,
# plus the edge cases of the new rules (invite fields, profiles, the invoice
# page's link). A fix that breaks these isn't finished.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "Controls: the fixed app still works for the people who should have access"
MAYA_ID=11111111-1111-4111-8111-111111111111
LEO_ID=22222222-2222-4222-8222-222222222222
sam_pdf="$ALDER_ID/INV-2026-0007.pdf"

signin Sam "$SAM_EMAIL" "$SAM_PASSWORD"
signin Maya "$MAYA_EMAIL" "$MAYA_PASSWORD"
signin Leo "$LEO_EMAIL" "$LEO_PASSWORD"
signin Ana "$ANA_EMAIL" "$ANA_PASSWORD"
signin Ops "$OPS_EMAIL" "$OPS_PASSWORD"
signin Tom "$TOM_EMAIL" "$TOM_PASSWORD"

# Invoices
req "Sam: his own invoices" GET "/rest/v1/invoices?select=number&limit=2" user:Sam -H "Prefer: count=exact"
sam_invoices="$(count_from_range)"
req "Maya: Alder's invoices" GET "/rest/v1/invoices?select=number&workspace_id=eq.$ALDER_ID&limit=2" user:Maya -H "Prefer: count=exact"
maya_invoices="$(count_from_range)"
[ "$sam_invoices" = 20 ] && [ "$maya_invoices" = 60 ] &&
  verdict C01 WORKS "Sam reads his 20 invoices and Maya reads Alder's 60" ||
  verdict C01 BROKEN "Sam read $sam_invoices invoices (want 20), Maya $maya_invoices (want 60)"

# Files
req "Sam: a signed URL for his own invoice PDF" POST "/storage/v1/object/sign/invoices/$sam_pdf" user:Sam \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'
signed="$(jq -r '.signedURL // empty' "$LAST_BODY")"
pdf_status="-"
if [ -n "$signed" ]; then
  req "Download it" GET "/storage/v1$signed" none
  pdf_status="$STATUS"
fi
req "Sam: a signed URL for Priya's invoice" POST "/storage/v1/object/sign/invoices/$ALDER_ID/INV-2026-0021.pdf" user:Sam \
  -H "Content-Type: application/json" -d '{"expiresIn": 60}'
other_status="$STATUS"
[ "$pdf_status" = 200 ] && [ "$other_status" != 200 ] &&
  verdict C02 WORKS "Sam downloads his own PDF through a signed URL (HTTP 200) and gets none for Priya's (HTTP $other_status)" ||
  verdict C02 BROKEN "own PDF: HTTP $pdf_status, Priya's: HTTP $other_status"

test_pdf="$WORK_DIR/pdfs/$sam_pdf"
req "Leo, Alder's staff: upload a new PDF to Alder's folder" POST "/storage/v1/object/invoices/$ALDER_ID/control-upload.pdf" user:Leo \
  -H "Content-Type: application/pdf" --data-binary "@$test_pdf"
upload_status="$STATUS"
req "Leo: replace an existing PDF" POST "/storage/v1/object/invoices/$sam_pdf" user:Leo \
  -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$test_pdf"
replace_status="$STATUS"
note "[cleanup] remove the test upload: HTTP $(admin_req DELETE "/storage/v1/object/invoices/$ALDER_ID/control-upload.pdf")"
[ "$upload_status" = 200 ] && [ "$replace_status" = 200 ] &&
  verdict C03 WORKS "Leo uploads and replaces PDFs in his studio's folder" ||
  verdict C03 BROKEN "upload HTTP $upload_status, replace HTTP $replace_status"

# Messages
project_id="$(admin_sql "select md5('alder-project-1')::uuid")"
req "Sam: messages on his project" GET "/rest/v1/messages?select=body&project_id=eq.$project_id" user:Sam -H "Prefer: count=exact"
sam_messages="$(count_from_range)"
req "Sam: post a message as himself" POST "/rest/v1/messages" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"project_id\": \"$project_id\", \"sender_id\": \"$SAM_ID\", \"body\": \"Control message from Sam.\"}"
post_status="$STATUS"
note "[cleanup] $(admin_sql "delete from public.messages where body = 'Control message from Sam.' returning 'removed the control message'")"
[ "${sam_messages:-0}" -gt 0 ] && [ "$post_status" = 201 ] &&
  verdict C04 WORKS "Sam reads $sam_messages messages on his project and posts as himself" ||
  verdict C04 BROKEN "Sam read ${sam_messages:-0} messages, posting returned HTTP $post_status"

# Profiles
req "Sam: change his name, the only fields the app sends" PATCH "/rest/v1/profiles?id=eq.$SAM_ID" user:Sam \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" -d '{"full_name": "Sam Rivera", "avatar_url": null}'
[ "$STATUS" = 204 ] && verdict C05 WORKS "Sam updates his name and avatar" || verdict C05 BROKEN "HTTP $STATUS"

# The dashboard's view
req "Maya: client_overview" GET "/rest/v1/client_overview?select=company,open_invoices&order=company" user:Maya
maya_rows="$(body_len)"
req "Sam: client_overview" GET "/rest/v1/client_overview?select=company,open_invoices" user:Sam
sam_rows="$(body_len)"
[ "$maya_rows" = 3 ] && [ "$sam_rows" = 1 ] &&
  verdict C06 WORKS "Maya sees Alder's 3 clients and Sam sees his own row" ||
  verdict C06 BROKEN "Maya saw $maya_rows rows (want 3), Sam $sam_rows (want 1)"

SHOW='{projects: length, first: (.[0] | {name, invoices: (.invoices | length)})}' \
  req "Maya: the dashboard's new single query" \
  GET "/rest/v1/projects?select=id,name,invoices(amount_cents,status)&workspace_id=eq.$ALDER_ID" user:Maya
[ "$(body_len)" = 30 ] && verdict C07 WORKS "one request returns Alder's 30 projects with their invoices" || verdict C07 BROKEN "$(body_len) projects"

# Edge Functions
# The invoice page: the function returns the path, and the page signs it with
# supabase-js. invoice-view-link.mjs makes the same calls in Node and fetches
# the exact link the page would render, with no rewriting.
link_tool() {
  ASDF_NODEJS_VERSION="${ASDF_NODEJS_VERSION:-26.11.1}" node "$(dirname "$0")/invoice-view-link.mjs" \
    "$APP_DIR" "$API_URL" "$ANON_KEY" "$SAM_EMAIL" "$SAM_PASSWORD" alder "$1" 2>&1
}
note ""
note "### Sam: the invoice page's PDF link for his own invoice, INV-2026-0007, built as the page builds it"
note "\$ node repro/invoice-view-link.mjs <app> <api url> <anon key> <Sam> alder INV-2026-0007"
own_link="$(link_tool INV-2026-0007)"
printf '%s\n' "$own_link"
note ""
note "### Sam: the same for Priya's invoice, INV-2026-0021"
other_link="$(link_tool INV-2026-0021)"
printf '%s\n' "$other_link"
if printf '%s\n' "$own_link" | grep -q "a URL in the response: no" &&
  printf '%s\n' "$own_link" | grep -q "^the link the page renders: $API_URL/storage/v1/object/sign/" &&
  printf '%s\n' "$own_link" | grep -q '^GET that link: HTTP 200, .*starting "%PDF-"' &&
  printf '%s\n' "$other_link" | grep -q "^invoice-pdf: HTTP 404"; then
  verdict C08 WORKS "the invoice page's own link opens Sam's PDF (HTTP 200), and Priya's invoice is a 404"
else
  verdict C08 BROKEN "own invoice: $(printf '%s' "$own_link" | tr '\n' ' '); Priya's: $(printf '%s' "$other_link" | tr '\n' ' ')"
fi

SHOW='{users: (.users | length), workspaces: (.workspaces | length)}' \
  req "Acme Ops, an admin: the admin-users function" POST "/functions/v1/admin-users" user:Ops
ops_status="$STATUS"
req "Sam: the admin-users function" POST "/functions/v1/admin-users" user:Sam
sam_admin="$STATUS"
[ "$ops_status" = 200 ] && [ "$sam_admin" = 403 ] &&
  verdict C09 WORKS "the admin page's function serves Acme Ops and refuses Sam (HTTP 403)" ||
  verdict C09 BROKEN "Ops: HTTP $ops_status, Sam: HTTP $sam_admin"

req "Leo: render-invoice, the server-side PDF step" POST "/functions/v1/render-invoice" user:Leo \
  -H "Content-Type: application/json" -d "{\"invoice_id\": \"$(admin_sql "select id from public.invoices where workspace_id = '$ALDER_ID' and number = 'INV-2026-0007'")\"}"
leo_render="$STATUS"
req "Sam: render-invoice" POST "/functions/v1/render-invoice" user:Sam \
  -H "Content-Type: application/json" -d "{\"invoice_id\": \"$(admin_sql "select id from public.invoices where workspace_id = '$ALDER_ID' and number = 'INV-2026-0007'")\"}"
sam_render="$STATUS"
note "Locally no PDF service key is set, so staff get 503 before any outside call. That's the expected answer."
[ "$leo_render" = 503 ] && [ "$sam_render" = 403 ] &&
  verdict C10 WORKS "render-invoice passes Leo through to the PDF step (503: no key set locally) and refuses Sam (403)" ||
  verdict C10 BROKEN "Leo: HTTP $leo_render, Sam: HTTP $sam_render"

# Invites and new studios
SHOW='{email: .[0].email, role: .[0].role, token_length: (.[0].token | length)}' \
  req "Maya: invite ana.orbit@example.com to Alder as a client" POST "/rest/v1/workspace_invites?select=email,role,token" user:Maya \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"$ANA_EMAIL\", \"role\": \"client\"}"
token="$(jq -r '.[0].token // empty' "$LAST_BODY")"
[ -n "$token" ] && add_redaction "$token" "<invite token>"
req "Ana: accept it" POST "/rest/v1/rpc/accept_invite" user:Ana -H "Content-Type: application/json" -d "{\"invite_token\": \"$token\"}"
accept_status="$STATUS"
role="$(admin_sql "select role from public.workspace_members where workspace_id = '$ALDER_ID' and user_id = '$ANA_ID'")"
req "Ana: accept it a second time" POST "/rest/v1/rpc/accept_invite" user:Ana -H "Content-Type: application/json" -d "{\"invite_token\": \"$token\"}"
reuse_status="$STATUS"
note "[cleanup] $(admin_sql "delete from public.workspace_members where workspace_id = '$ALDER_ID' and user_id = '$ANA_ID'; delete from public.workspace_invites where email = '$ANA_EMAIL' returning 'removed the invite and the membership'")"
[ "$accept_status" = 200 ] && [ "$role" = client ] && [ "$reuse_status" != 200 ] &&
  verdict C11 WORKS "Ana joins through Maya's invite as a client, and the invite works once" ||
  verdict C11 BROKEN "accept: HTTP $accept_status, role: ${role:-none}, second use: HTTP $reuse_status"

slug="alder-labs-$(date +%s)"
req "Maya: create a second studio" POST "/rest/v1/workspaces" user:Maya \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"name\": \"Alder Labs\", \"slug\": \"$slug\", \"owner_id\": \"$MAYA_ID\"}"
create_status="$STATUS"
req "Maya: read it back, with her membership" GET "/rest/v1/workspaces?select=name,plan,workspace_members(role)&slug=eq.$slug" user:Maya
created="$(body_len)"
owner_role="$(jq -r '.[0].workspace_members[0].role // empty' "$LAST_BODY")"
note "[cleanup] $(admin_sql "delete from public.workspaces where slug = '$slug' returning 'removed the test studio'")"
[ "$create_status" = 201 ] && [ "$created" = 1 ] && [ "$owner_role" = owner ] &&
  verdict C12 WORKS "a new studio gets its owner membership from the trigger" ||
  verdict C12 BROKEN "create: HTTP $create_status, visible: $created, role: ${owner_role:-none}"

# Invites: what the browser can set, and an existing client invited as staff
req "Leo, Alder's staff: an invite with a token he chose" POST "/rest/v1/workspace_invites" user:Leo \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"nobody@example.com\", \"role\": \"client\", \"token\": \"x\"}"
token_override="$STATUS"
req "Leo: an invite that expires in 2099" POST "/rest/v1/workspace_invites" user:Leo \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"nobody@example.com\", \"role\": \"client\", \"expires_at\": \"2099-01-01T00:00:00Z\"}"
expiry_override="$STATUS"
req "Leo: an invite recorded as Maya's" POST "/rest/v1/workspace_invites" user:Leo \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"nobody@example.com\", \"role\": \"client\", \"created_by\": \"$MAYA_ID\"}"
creator_override="$STATUS"
req "Leo: a plain invite, with only the studio, the address and the role" POST "/rest/v1/workspace_invites" user:Leo \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"nobody@example.com\", \"role\": \"client\"}"
plain_invite="$STATUS"
note "[cleanup] $(admin_sql "with d as (delete from public.workspace_invites where email = 'nobody@example.com' returning 1) select 'removed ' || count(*) || ' invite' from d")"
[ "$token_override" != 201 ] && [ "$expiry_override" != 201 ] && [ "$creator_override" != 201 ] && [ "$plain_invite" = 201 ] &&
  verdict C13 WORKS "the browser can't set an invite's token, expiry or creator (HTTP $token_override, $expiry_override, $creator_override), and a plain invite works" ||
  verdict C13 BROKEN "token: HTTP $token_override, expiry: HTTP $expiry_override, creator: HTTP $creator_override, plain: HTTP $plain_invite"

SHOW='{email: .[0].email, role: .[0].role}' \
  req "Maya: invite Sam, already a client, to Alder as staff" POST "/rest/v1/workspace_invites?select=email,role,token" user:Maya \
  -H "Content-Type: application/json" -H "Prefer: return=representation" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"email\": \"$SAM_EMAIL\", \"role\": \"staff\"}"
staff_token="$(jq -r '.[0].token // empty' "$LAST_BODY")"
[ -n "$staff_token" ] && add_redaction "$staff_token" "<invite token>"
req "Sam: accept it" POST "/rest/v1/rpc/accept_invite" user:Sam -H "Content-Type: application/json" -d "{\"invite_token\": \"$staff_token\"}"
upgrade_status="$STATUS"
upgraded_role="$(admin_sql "select role from public.workspace_members where workspace_id = '$ALDER_ID' and user_id = '$SAM_ID'")"
note "Sam's role at Alder now: ${upgraded_role:-none}"
note "[cleanup] $(admin_sql "update public.workspace_members set role = 'client' where workspace_id = '$ALDER_ID' and user_id = '$SAM_ID'; delete from public.workspace_invites where email = '$SAM_EMAIL' returning 'Sam is a client again, and the invite is gone'")"
[ "$upgrade_status" = 200 ] && [ "$upgraded_role" = staff ] &&
  verdict C14 WORKS "an existing client invited as staff becomes staff" ||
  verdict C14 BROKEN "accept: HTTP $upgrade_status, role: ${upgraded_role:-none}"

# Who sees whom
SHOW='[.[] | .email]' req "Maya, Alder's owner: the profiles she can read" GET "/rest/v1/profiles?select=email&order=email" user:Maya
maya_sees_priya="$(jq '[.[] | select(.email == "priya.kettle@example.com")] | length' "$LAST_BODY")"
maya_profiles="$(body_len)"
SHOW='[.[] | .email]' req "Sam: the profiles he can read" GET "/rest/v1/profiles?select=email&order=email" user:Sam
sam_sees_staff="$(jq '[.[] | select(.email == "maya.alder@example.com" or .email == "leo.alder@example.com")] | length' "$LAST_BODY")"
sam_sees_priya="$(jq '[.[] | select(.email == "priya.kettle@example.com")] | length' "$LAST_BODY")"
[ "$maya_sees_priya" = 1 ] && [ "$sam_sees_staff" = 2 ] && [ "$sam_sees_priya" = 0 ] &&
  verdict C15 WORKS "Maya reads all $maya_profiles of her studio's members, and Sam reads himself and the studio's 2 staff but not Priya" ||
  verdict C15 BROKEN "Maya sees Priya: $maya_sees_priya, Sam sees staff: $sam_sees_staff, Sam sees Priya: $sam_sees_priya"

# Invoices and projects in the studio's own name still work
req "Leo: a new invoice whose PDF path is its own studio's" POST "/rest/v1/invoices" user:Leo \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$ALDER_ID\", \"client_id\": \"$BRIGHTLINE_CLIENT_ID\", \"number\": \"INV-AUDIT-OK\", \"amount_cents\": 0, \"pdf_path\": \"$ALDER_ID/INV-AUDIT-OK.pdf\"}"
own_invoice="$STATUS"
note "[cleanup] $(admin_sql "with d as (delete from public.invoices where number = 'INV-AUDIT-OK' returning 1) select 'removed ' || count(*) || ' invoice' from d")"
[ "$own_invoice" = 201 ] &&
  verdict C16 WORKS "staff still create invoices with their own studio's PDF path" ||
  verdict C16 BROKEN "HTTP $own_invoice"

req "Tom: a new project for Juniper's own client" POST "/rest/v1/projects" user:Tom \
  -H "Content-Type: application/json" -H "Prefer: return=minimal" \
  -d "{\"workspace_id\": \"$JUNIPER_ID\", \"client_id\": \"$ORBIT_CLIENT_ID\", \"name\": \"Orbit Bikes: control project\"}"
own_project="$STATUS"
note "[cleanup] $(admin_sql "with d as (delete from public.projects where name = 'Orbit Bikes: control project' returning 1) select 'removed ' || count(*) || ' project' from d")"
[ "$own_project" = 201 ] &&
  verdict C17 WORKS "owners still create projects for their own clients" ||
  verdict C17 BROKEN "HTTP $own_project"
