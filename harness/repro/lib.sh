# Helpers for the reproduction scripts. Source it, don't run it.
#
# Every request goes to the local stack in env.sh. Each one is printed as a
# curl command you can paste, followed by the status, the headers that matter
# and the body. run-phase.sh swaps keys and tokens for labels before an output
# file is written, so none of them land in the evidence.

source "$(dirname "${BASH_SOURCE[0]}")/../scripts/env.sh"
source "$(dirname "${BASH_SOURCE[0]}")/test-users.env"

TOKENS_DIR="$WORK_DIR/tokens"
REDACTIONS="$WORK_DIR/redactions.tsv"
LAST_BODY="$WORK_DIR/last-body"
LAST_HEADERS="$WORK_DIR/last-headers"
SUMMARY_FILE="${SUMMARY_FILE:-$WORK_DIR/summary.tsv}"
PHASE="${PHASE:-adhoc}"
MAX_LINES="${MAX_LINES:-24}"
mkdir -p "$TOKENS_DIR"
touch "$REDACTIONS"

# The public key, read from the app's source, as anyone can read it from the
# site's JavaScript.
ANON_KEY="$(sed -n 's/^const SUPABASE_PUBLISHABLE_KEY = "\(.*\)";$/\1/p' "$APP_DIR/src/integrations/supabase/client.ts")"
# The local stack's own service-role key, used only for setup and cleanup
# steps, which are marked [setup] or [cleanup] and print no data.
ADMIN_KEY="$(cd "$APP_DIR" && "$SUPABASE" status -o env 2>/dev/null | sed -n 's/^SERVICE_ROLE_KEY="\(.*\)"$/\1/p')"

add_redaction() {
  grep -qF "$1" "$REDACTIONS" 2>/dev/null || printf '%s\t%s\n' "$1" "$2" >> "$REDACTIONS"
}
add_redaction "$ANON_KEY" "<anon key>"
add_redaction "$ADMIN_KEY" "<service-role key>"

section() { printf '\n## %s\n' "$*"; }
note() { printf '%s\n' "$*"; }

# signin <label> <email> <password>: a real password sign-in on the local auth.
signin() {
  local label="$1" email="$2" password="$3"
  local body code token
  body="$(jq -nc --arg e "$email" --arg p "$password" '{email: $e, password: $p}')"
  code="$(curl -sS -o "$LAST_BODY" -w '%{http_code}' -X POST "$API_URL/auth/v1/token?grant_type=password" \
    -H "apikey: $ANON_KEY" -H "Content-Type: application/json" -d "$body")"
  token="$(jq -r '.access_token // empty' "$LAST_BODY")"
  if [ "$code" != 200 ] || [ -z "$token" ]; then
    note "Sign-in as $label ($email) failed: HTTP $code $(head -c 200 "$LAST_BODY")"
    return 1
  fi
  printf '%s' "$token" > "$TOKENS_DIR/$label"
  add_redaction "$token" "<$label's access token>"
  note "Signed in as $label ($email) with a password on the local auth: HTTP $code."
}

token_of() { cat "$TOKENS_DIR/$1"; }

user_id_of() {
  token_of "$1" | cut -d. -f2 | tr '_-' '/+' | awk '{ while (length($0) % 4) $0 = $0 "="; print }' | base64 -D | jq -r .sub
}

quote() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }

# print_body: the last response body, pretty-printed and cut to MAX_LINES.
print_body() {
  if [ ! -s "$LAST_BODY" ]; then
    note "(empty body)"
    return
  fi
  if head -c 5 "$LAST_BODY" | grep -q '%PDF'; then
    note "(a PDF, $(wc -c < "$LAST_BODY" | tr -d ' ') bytes. Its text lines:)"
    grep -ao '([^)]*)' "$LAST_BODY" | sed 's/^(\(.*\))$/  \1/' | head -n 8
    return
  fi
  # SHOW, when set, is a jq filter that picks the fields worth printing.
  local pretty
  if [ -n "${SHOW:-}" ] && pretty="$(jq "$SHOW" "$LAST_BODY" 2>/dev/null)"; then
    note "(fields shown: $SHOW)"
  elif pretty="$(jq . "$LAST_BODY" 2>/dev/null)"; then :; else pretty="$(cat "$LAST_BODY")"; fi
  local total
  total="$(printf '%s\n' "$pretty" | wc -l | tr -d ' ')"
  printf '%s\n' "$pretty" | head -n "$MAX_LINES"
  if [ "$total" -gt "$MAX_LINES" ]; then
    note "... ($((total - MAX_LINES)) more lines)"
  fi
}

# req <title> <method> <path> <auth> [curl args...]
#   auth: anon | user:<label> | key:<label> (a key held in $KEY_<label>) | none
req() {
  local title="$1" method="$2" path="$3" auth="$4"
  shift 4
  local bearer="" apikey="$ANON_KEY"
  case "$auth" in
    anon) bearer="$ANON_KEY" ;;
    user:*) bearer="$(token_of "${auth#user:}")" ;;
    key:*)
      local var="KEY_${auth#key:}"
      bearer="${!var}"
      apikey="$bearer"
      ;;
    none) apikey="" ;;
  esac

  local -a args=(-sS -X "$method" -D "$LAST_HEADERS" -o "$LAST_BODY" -w '%{http_code}')
  local shown="curl -X $method $(quote "$API_URL$path")"
  if [ -n "$apikey" ]; then
    args+=(-H "apikey: $apikey")
    shown+=" \\"$'\n'"  -H $(quote "apikey: $apikey")"
  fi
  if [ -n "$bearer" ]; then
    args+=(-H "Authorization: Bearer $bearer")
    shown+=" \\"$'\n'"  -H $(quote "Authorization: Bearer $bearer")"
  fi
  while [ $# -gt 0 ]; do
    case "$1" in
      -H | -d | --data-binary)
        args+=("$1" "$2")
        shown+=" \\"$'\n'"  $1 $(quote "$2")"
        shift 2
        ;;
      *)
        args+=("$1")
        shift
        ;;
    esac
  done

  printf '\n### %s\n$ %s\n' "$title" "$shown"
  STATUS="$(curl "${args[@]}" "$API_URL$path")"
  note "HTTP $STATUS"
  grep -i '^content-range:' "$LAST_HEADERS" | tr -d '\r' || true
  print_body
}

# count_from_range: the total from a Content-Range header (needs Prefer: count=exact).
count_from_range() {
  grep -i '^content-range:' "$LAST_HEADERS" | tr -d '\r' | sed -E 's#.*/([0-9*]+)$#\1#'
}

body_len() { jq 'if type == "array" then length else 0 end' "$LAST_BODY" 2>/dev/null || echo 0; }

# admin_sql <sql>: setup and cleanup in the database as postgres.
admin_sql() { "$PSQL" "$DB_URL" -X -q -At -v ON_ERROR_STOP=1 -c "$1"; }

# admin_req <method> <path> [curl args...]: setup and cleanup through the API
# with the local service-role key. Prints only the status.
admin_req() {
  local method="$1" path="$2"
  shift 2
  curl -sS -o /dev/null -w '%{http_code}' -X "$method" "$API_URL$path" \
    -H "apikey: $ADMIN_KEY" -H "Authorization: Bearer $ADMIN_KEY" "$@"
}

# verdict <id> <OPEN|CLOSED|WORKS|BROKEN|OK|INFO> <text>
#   OPEN/CLOSED: the attack worked / was refused.
#   WORKS/BROKEN: a legitimate use still works / stopped working.
#   OK: a flagged item that needs no change. INFO: a measurement.
verdict() {
  printf '\nRESULT %s %s: %s\n' "$1" "$2" "$3"
  printf '%s\t%s\t%s\t%s\n' "$PHASE" "$1" "$2" "$3" >> "$SUMMARY_FILE"
}

# The seeded PDF service key is made up, but it's treated like a real one.
add_redaction "pdfr_live_3a9f1c7e5b2d48e6a0c4f8b1d7e9a2c5" "pdfr_live_3a9f<rest of the PDF service key>"
# Local paths read better short.
add_redaction "$REPO_DIR" "<repo>"
# Edge Functions reach the API at the stack's Docker address, which no browser
# can open. On a hosted project it's the project URL.
add_redaction "http://kong:8000" "<internal API URL>"
