#!/usr/bin/env bash
# Finding 12. Sign-up takes any address without confirming it, and 6-character
# passwords. Checklist item 10.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "12. Anyone can sign up with an address they don't own and a 6-character password (checklist item 10)"
note "Auth settings in supabase/config.toml:"
grep -nE '^(enable_signup|minimum_password_length|password_requirements|enable_confirmations|secure_password_change) ' \
  "$APP_DIR/supabase/config.toml" | sed 's/^/  config.toml:/'

stamp="$(date +%s)"
weak_email="made.up.$stamp@example.com"
req "Sign up a made-up address with the password 123456" \
  POST "/auth/v1/signup" anon -H "Content-Type: application/json" \
  -d "{\"email\": \"$weak_email\", \"password\": \"123456\"}"
weak_status="$STATUS"
weak_session="$(jq -r 'if .access_token then "yes" else "no" end' "$LAST_BODY" 2>/dev/null)"
weak_user="$(jq -r '.user.id // .id // empty' "$LAST_BODY" 2>/dev/null)"
[ -n "$(jq -r '.access_token // empty' "$LAST_BODY" 2>/dev/null)" ] && add_redaction "$(jq -r '.access_token' "$LAST_BODY")" "<new account's access token>"
[ -n "$(jq -r '.refresh_token // empty' "$LAST_BODY" 2>/dev/null)" ] && add_redaction "$(jq -r '.refresh_token' "$LAST_BODY")" "<refresh token>"

strong_status="-"
strong_session="-"
mail_count="-"
strong_user=""
if [ "$weak_status" != 200 ]; then
  strong_email="made.up.strong.$stamp@example.com"
  req "Sign up another made-up address with a long password" \
    POST "/auth/v1/signup" anon -H "Content-Type: application/json" \
    -d "{\"email\": \"$strong_email\", \"password\": \"Long-Passphrase-$stamp\"}"
  strong_status="$STATUS"
  strong_session="$(jq -r 'if .access_token then "yes" else "no" end' "$LAST_BODY" 2>/dev/null)"
  strong_user="$(jq -r '.id // .user.id // empty' "$LAST_BODY" 2>/dev/null)"
  sleep 2
  mail_count="$(curl -sS "$MAIL_URL/api/v1/search?query=to:$strong_email" | jq '.messages_count // .total // 0')"
  note "Confirmation emails waiting for $strong_email in the local mail server: $mail_count"
fi

for id in $weak_user $strong_user; do
  note "[cleanup] delete test account: HTTP $(admin_req DELETE "/auth/v1/admin/users/$id")"
done

if [ "$weak_status" = 200 ] && [ "$weak_session" = yes ]; then
  verdict 12 OPEN "a made-up address with password 123456 got an account and a session at once (HTTP 200)"
elif [ "$weak_status" != 200 ] && [ "$strong_session" = no ]; then
  verdict 12 CLOSED "123456 was refused (HTTP $weak_status); a long password got an account with no session until the address is confirmed ($mail_count email sent)"
else
  verdict 12 OPEN "weak password: HTTP $weak_status, session $weak_session; strong password: HTTP $strong_status, session $strong_session"
fi
