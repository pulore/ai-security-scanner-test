#!/usr/bin/env bash
# Finding 14. No backup has ever been restored, nothing in the project copies the
# invoice PDFs, and Supabase's database backups don't include them. Checklist
# item 11.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "14. No restore has been tried, and nothing copies the invoice PDFs (checklist item 11)"

found="$(cd "$APP_DIR" && grep -rliE 'pg_restore|restore|db dump|backup' --exclude-dir=node_modules --exclude-dir=dist --exclude-dir=.temp --exclude-dir=tests . 2>/dev/null | sort)"
note "Files in the app that mention a backup or restore: ${found:-none}"
objects="$(admin_sql "select count(*) from storage.objects where bucket_id = 'invoices'")"
note "Invoice PDFs in storage: $objects. Database backups hold their metadata rows in storage.objects, not the files."

if [ -x "$APP_DIR/scripts/restore-drill.sh" ]; then
  note ""
  note "### The restore drill added by the fix"
  note "\$ scripts/restore-drill.sh"
  /bin/rm -rf "$WORK_DIR/restore-drill"
  drill="$(cd "$APP_DIR" && DB_URL="$DB_URL" PSQL="$PSQL" API_URL="$API_URL" SERVICE_ROLE_KEY="$ADMIN_KEY" ./scripts/restore-drill.sh "$WORK_DIR/restore-drill" 2>&1)"
  printf '%s\n' "$drill"
  note "Dumps left in the folder afterwards: $(find "$WORK_DIR/restore-drill" -maxdepth 1 -name '*.sql' | wc -l | tr -d ' ')"
  if printf '%s\n' "$drill" | grep -q '^DRILL PASSED'; then
    verdict 14 CLOSED "a local dump restored with matching row counts, grants and policies, and all $objects PDFs were copied with matching checksums"
  else
    verdict 14 OPEN "the restore drill ran but didn't pass"
  fi
else
  verdict 14 OPEN "nothing in the app restores a backup or copies the $objects invoice PDFs, and Supabase's backups don't include them"
fi
