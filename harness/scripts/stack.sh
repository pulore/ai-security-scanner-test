#!/usr/bin/env bash
# Starts, stops and resets this project's local Supabase stack, and only that
# stack: every command names the project, never --all.
#
#   stack.sh start     start the containers (creates the Docker network once)
#   stack.sh stop      stop them; data volumes are kept (no --no-backup)
#   stack.sh restart   stop and start, to pick up config.toml changes
#   stack.sh reset     rebuild the database from migrations and seed.sql
#
# The stack runs on its own Docker network, created here if missing. On the
# test machine Docker had no free default address pool for a new network, so
# the network got a fixed subnet. Set HARNESS_SUBNET for the same workaround;
# leave it unset and Docker picks the subnet.
set -euo pipefail
source "$(dirname "$0")/env.sh"

# Must match project_id in the app's supabase/config.toml.
project_id="acme-portal"
# Image-heavy services the tests don't use.
exclude="imgproxy,logflare,vector,supavisor,realtime"

ensure_network() {
  if ! docker network inspect "$DOCKER_NETWORK" >/dev/null 2>&1; then
    if [ -n "$DOCKER_SUBNET" ]; then
      docker network create --driver bridge --subnet "$DOCKER_SUBNET" \
        --label created-by=acme-portal-harness "$DOCKER_NETWORK" >/dev/null
    else
      docker network create --driver bridge \
        --label created-by=acme-portal-harness "$DOCKER_NETWORK" >/dev/null
    fi
    echo "created Docker network $DOCKER_NETWORK"
  fi
}

quiet() { grep -vE 'new version of Supabase CLI|We recommend updating|key: |Key: |secret: ' || true; }

case "${1:-}" in
  start)
    ensure_network
    (cd "$APP_DIR" && "$SUPABASE" start --network-id "$DOCKER_NETWORK" -x "$exclude" 2>&1 | quiet)
    ;;
  stop)
    (cd "$APP_DIR" && "$SUPABASE" stop --project-id "$project_id" 2>&1 | quiet)
    ;;
  restart)
    "$0" stop
    "$0" start
    ;;
  reset)
    ensure_network
    (cd "$APP_DIR" && "$SUPABASE" db reset --network-id "$DOCKER_NETWORK" 2>&1 | quiet)
    ;;
  *)
    echo "usage: $0 start|stop|restart|reset" >&2
    exit 2
    ;;
esac
