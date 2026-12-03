#!/usr/bin/env bash
# Finding 17. Policies call auth.uid() once per row, and foreign keys have no
# index. From the advisor's performance lints, which checks.sh saves for each
# phase before this runs. Checklist item 12.
set -uo pipefail
source "$(dirname "$0")/lib.sh"

section "17. Policies run auth.uid() once per row, and foreign keys have no indexes (checklist item 12)"
lints="$SAMPLE_AUDIT_DIR/output/$PHASE/checks/advisor-lints.json"
if [ ! -s "$lints" ]; then
  verdict 17 INFO "no advisor output saved for this phase; run checks.sh first"
  exit 0
fi

note "Performance lints from the local advisor (output/$PHASE/checks/advisor-lints.json):"
jq -r '.[] | select(.categories | index("PERFORMANCE")) | "\(.level)  \(.name)"' "$lints" | sort | uniq -c | sed 's/^/  /'
note ""
note "Policies that call auth.<function>() for every row:"
jq -r '.[] | select(.name == "auth_rls_initplan") | "  " + .detail' "$lints" | sed -E 's/ that re-evaluates.*//' | sort
note ""
note "Foreign keys without an index:"
jq -r '.[] | select(.name == "unindexed_foreign_keys") | "  " + .detail' "$lints" | sed -E 's/ without a covering index.*//' | sort
# The lint also lists foreign keys whose column already leads a composite
# index or the primary key. Count the ones with no index at all directly.
note ""
note "Foreign keys whose columns lead no index, from the database itself:"
uncovered_sql="select format('%s.%s', c.conrelid::regclass, c.conname)
  from pg_constraint c
  where c.contype = 'f' and c.connamespace = 'public'::regnamespace
    and not exists (
      select 1 from pg_index i
      where i.indrelid = c.conrelid and i.indisvalid
        and (string_to_array(i.indkey::text, ' ')::int2[])[1:array_length(c.conkey, 1)] = c.conkey)
  order by 1"
uncovered="$(admin_sql "$uncovered_sql")"
printf '%s\n' "${uncovered:-(none)}" | sed 's/^/  /'
note ""
note "Several permissive policies on one table come from a staff policy beside a client policy, which reads more"
note "clearly than one combined rule. New indexes show as unused until queries reach them."

initplan="$(jq '[.[] | select(.name == "auth_rls_initplan")] | length' "$lints")"
listed="$(jq '[.[] | select(.name == "unindexed_foreign_keys")] | length' "$lints")"
unindexed="$(printf '%s\n' "$uncovered" | grep -c . || true)"
if [ "$initplan" -gt 0 ] || [ "$unindexed" -gt 0 ]; then
  verdict 17 OPEN "$initplan policies call auth.uid() per row; $unindexed foreign keys have no index (the lint lists $listed)"
else
  verdict 17 CLOSED "no per-row auth.uid() calls, and every foreign key leads an index (the lint still lists $listed)"
fi
