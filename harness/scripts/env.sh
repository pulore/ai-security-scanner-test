# Shared settings for every script in this folder. Source it, don't run it.
# Everything runs against the local Supabase stack this project starts. No
# other host is contacted.
#
# Adapted for this repository's layout: the app is ../app, and working files
# (tokens, PDFs, last responses, saved outputs) go to harness/.work/, which is
# git-ignored. The settings below can each be set in the environment.

# The harness folder. The attack scripts know it under its original name.
SAMPLE_AUDIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$(cd "$SAMPLE_AUDIT_DIR/.." && pwd)"

APP_DIR="${HARNESS_APP:-$REPO_DIR/app}"
WORK_DIR="${HARNESS_WORK:-$SAMPLE_AUDIT_DIR/.work}"
mkdir -p "$WORK_DIR"

# The tests ran on Supabase CLI 2.31.4. Newer CLIs refuse the [inbucket]
# section of the app's supabase/config.toml, so point SUPABASE_BIN at 2.31.4.
SUPABASE="${SUPABASE_BIN:-supabase}"
PSQL="${PSQL_BIN:-psql}"

# The Docker network the stack runs on. stack.sh creates it if it is missing.
# HARNESS_SUBNET is optional: set it (for example 10.231.9.0/24) only when
# Docker has no free address pool left for a new network.
DOCKER_NETWORK="${HARNESS_NETWORK:-acme-portal-harness}"
DOCKER_SUBNET="${HARNESS_SUBNET:-}"

API_URL="http://127.0.0.1:55321"
DB_URL="postgresql://postgres:postgres@127.0.0.1:55322/postgres"
STUDIO_URL="http://127.0.0.1:55323"
MAIL_URL="http://127.0.0.1:55324"

export SAMPLE_AUDIT_DIR REPO_DIR WORK_DIR APP_DIR SUPABASE PSQL DOCKER_NETWORK DOCKER_SUBNET API_URL DB_URL STUDIO_URL MAIL_URL
