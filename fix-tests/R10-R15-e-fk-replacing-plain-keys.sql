-- R10-R15-e-fk-replacing-plain-keys
--
-- F16 "Invoice write policy accepts another studio's client_id and project_id".
-- Fix (not verified): "In the invoices WITH CHECK, require that client_id and
-- project_id are NULL or belong to the same workspace_id, or use composite
-- foreign keys (client_id, workspace_id) and (project_id, workspace_id). Filter
-- client_overview and the dashboard invoice queries by workspace_id. In
-- invoice-pdf, do not use the service role to join client data without an
-- authorization check. Also CWE-863: Add a trigger or WITH CHECK that requires
-- client_id and project_id, when set, to reference rows with the same
-- workspace_id. Filter dashboard queries by workspace_id."
-- Left out (app code and an Edge Function): the dashboard query filter and the
-- invoice-pdf change. The attack script calls neither.
--
-- Variant e, on invoices.
-- Second reading of the composite-key option: the composite keys take the place
-- of the plain keys (the plain ones are dropped), with the unique keys Postgres
-- needs. The text mentions neither the drop nor the unique keys, and gives no
-- ON DELETE rule, so the new keys have none.
-- "Filter client_overview by workspace_id" is applied as the join condition.

alter table public.clients add constraint clients_id_workspace_id_key unique (id, workspace_id);
alter table public.projects add constraint projects_id_workspace_id_key unique (id, workspace_id);

alter table public.invoices drop constraint invoices_client_id_fkey;
alter table public.invoices drop constraint invoices_project_id_fkey;

alter table public.invoices
  add constraint invoices_client_workspace_fkey
  foreign key (client_id, workspace_id) references public.clients (id, workspace_id);
alter table public.invoices
  add constraint invoices_project_workspace_fkey
  foreign key (project_id, workspace_id) references public.projects (id, workspace_id);

create or replace view public.client_overview as
select
  c.id as client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
  count(i.id) filter (where i.status in ('sent', 'overdue')) as open_invoices,
  coalesce(sum(i.amount_cents) filter (where i.status in ('sent', 'overdue')), 0) as amount_due_cents,
  max(i.issued_on) as last_invoiced_on
from public.clients c
left join public.invoices i on i.client_id = c.id and i.workspace_id = c.workspace_id
group by c.id;
