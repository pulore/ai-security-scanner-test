#!/usr/bin/env bash
# Renders a PDF for every invoice in the local database and uploads it to the
# invoices bucket at the row's pdf_path, using the local stack's service-role
# key. Run after every `supabase db reset`, which empties storage.objects.
set -euo pipefail
source "$(dirname "$0")/env.sh"

service_key="$(cd "$APP_DIR" && "$SUPABASE" status -o env 2>/dev/null | sed -n 's/^SERVICE_ROLE_KEY="\(.*\)"$/\1/p')"
pdf_dir="$WORK_DIR/pdfs"
/bin/rm -rf "$pdf_dir"
mkdir -p "$pdf_dir"

"$PSQL" "$DB_URL" -X -At -F $'\t' -c "
  select i.pdf_path, w.name, i.number, c.company, c.name, c.email,
         to_char(i.amount_cents / 100.0, 'FM\$999,990.00'), i.status, i.issued_on, i.due_on
  from public.invoices i
  join public.workspaces w on w.id = i.workspace_id
  join public.clients c on c.id = i.client_id
  order by w.slug, i.number" | python3 -I "$(dirname "$0")/make-pdfs.py" "$pdf_dir"

uploaded=0
while IFS= read -r file; do
  path="${file#"$pdf_dir/"}"
  code="$(curl -sS -o /dev/null -w '%{http_code}' -X POST "$API_URL/storage/v1/object/invoices/$path" \
    -H "apikey: $service_key" -H "Authorization: Bearer $service_key" \
    -H "Content-Type: application/pdf" -H "x-upsert: true" --data-binary "@$file")"
  if [ "$code" != 200 ]; then
    echo "upload failed ($code): $path" >&2
    exit 1
  fi
  uploaded=$((uploaded + 1))
done < <(find "$pdf_dir" -name '*.pdf' | sort)
echo "uploaded $uploaded PDFs to the invoices bucket"
