#!/usr/bin/env bash
# Finding 19. Anyone can read the plans table. Leave alone: it's the public price list.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "19. Anyone can read the plans table (leave alone)"
req "Signed out: read the plans the pricing page shows" GET "/rest/v1/plans?select=id,name,seat_limit,client_limit,storage_gb&order=sort_order" anon
verdict 19 OK "signed out read $(body_len) plans: names and limits that the pricing page shows anyway"
