#!/usr/bin/env bash
# Finding 16. The dashboard sends one request per project, and repeats the whole set
# every 10 seconds.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "16. The dashboard sends 1 + N requests on every load and repeats them every 10 seconds"
dash="$APP_DIR/src/pages/Dashboard.tsx"
note "Code: $(grep -n 'refetchInterval' "$dash" | sed 's/^/Dashboard.tsx:/' || true)"
note "Code: $(grep -n 'for (const project of projects)' "$dash" | sed 's/^/Dashboard.tsx:/' || true)"

signin Maya "$MAYA_EMAIL" "$MAYA_PASSWORD"
token="$(token_of Maya)"
headers=(-H "apikey: $ANON_KEY" -H "Authorization: Bearer $token")

note ""
note "### Replay of the dashboard's queries as Maya (Alder Studio, 30 projects), one after another as the code awaits them"
start="$(python3 -c 'import time; print(time.time())')"
bytes=0
curl -sS -o "$LAST_BODY" "${headers[@]}" "$API_URL/rest/v1/projects?select=id,name,status,due_date,client_id&workspace_id=eq.$ALDER_ID&order=created_at.desc"
bytes=$((bytes + $(wc -c < "$LAST_BODY")))
requests=1
for id in $(jq -r '.[].id' "$LAST_BODY"); do
  size="$(curl -sS -o /dev/null -w '%{size_download}' "${headers[@]}" "$API_URL/rest/v1/invoices?select=amount_cents,status&project_id=eq.$id")"
  bytes=$((bytes + size))
  requests=$((requests + 1))
done
end="$(python3 -c 'import time; print(time.time())')"
loop_ms="$(python3 -c "print(round(($end - $start) * 1000))")"
note "Requests: $requests. Response bytes: $bytes. Wall time on this machine: ${loop_ms} ms."

start="$(python3 -c 'import time; print(time.time())')"
one_bytes="$(curl -sS -o /dev/null -w '%{size_download}' "${headers[@]}" "$API_URL/rest/v1/projects?select=id,name,status,due_date,client_id,invoices(amount_cents,status)&workspace_id=eq.$ALDER_ID&order=created_at.desc")"
end="$(python3 -c 'import time; print(time.time())')"
one_ms="$(python3 -c "print(round(($end - $start) * 1000))")"
note "The same data in one request with an embedded select: 1 request, $one_bytes bytes, ${one_ms} ms."
note "At one refresh every 10 seconds, one open tab sends $((requests * 360)) requests an hour, about $((bytes * 360 / 1024)) KB of responses."

if grep -q 'refetchInterval: 10000' "$dash" && grep -q 'for (const project of projects)' "$dash"; then
  verdict 16 OPEN "$requests requests per refresh ($loop_ms ms here), $((requests * 360)) an hour per open tab; one embedded select returns the same data ($one_ms ms)"
else
  verdict 16 CLOSED "the dashboard now sends 1 request per load and doesn't poll"
fi
