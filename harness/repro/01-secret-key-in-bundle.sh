#!/usr/bin/env bash
# Finding 1. The service-role key ships in the browser bundle. Checklist item 8.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "1. The service-role key ships in the browser bundle (checklist item 8)"
note "Build: npm run build in the demo app, which is what a deploy serves."

bundle_dir="$APP_DIR/dist/assets"
service_jwt=""
note ""
note "### Every key in the built JavaScript: found by grep, decoded by this script"
note "Found with: grep -ohE 'eyJ[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+' dist/assets/*.js | sort -u"
note "Then, for each key: the file it's in, and its payload, base64-decoded:"
for jwt in $(grep -ohE 'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+' "$bundle_dir"/*.js | sort -u); do
  payload="$(printf '%s' "$jwt" | cut -d. -f2 | tr '_-' '/+' | awk '{ while (length($0) % 4) $0 = $0 "="; print }' | base64 -D)"
  file="$(grep -l "$jwt" "$bundle_dir"/*.js | head -1)"
  note "$(basename "$file"): $payload"
  if [ "$(printf '%s' "$payload" | jq -r .role)" = service_role ]; then
    service_jwt="$jwt"
  fi
done

if [ -z "$service_jwt" ]; then
  note "No service_role key in the bundle."
  verdict 01 CLOSED "the built JavaScript holds no service_role key"
  exit 0
fi

note ""
note "The service_role key above is the same key the local stack issues: SHA-256 prefixes"
note "  bundle: $(printf '%s' "$service_jwt" | shasum -a 256 | cut -c1-16)"
note "  stack:  $(printf '%s' "$ADMIN_KEY" | shasum -a 256 | cut -c1-16)"

KEY_bundle="$service_jwt"
SHOW='{total: (.users | length), first_three: [.users[:3][] | {email, created_at}]}' \
  req "With the key from the bundle: list every account on the platform" GET "/auth/v1/admin/users?per_page=100" key:bundle
accounts="$(jq '.users | length' "$LAST_BODY")"

req "With the key from the bundle: read app_settings, which RLS hides from every user" GET "/rest/v1/app_settings?select=key,value" key:bundle
settings_rows="$(body_len)"

note ""
note "The same key can also delete accounts and rewrite any table. Those calls weren't made."
verdict 01 OPEN "the bundle holds a service_role key; with it the admin API listed $accounts accounts and app_settings returned $settings_rows rows past RLS"
