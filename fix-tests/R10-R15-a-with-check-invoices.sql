-- R10-R15-a-with-check-invoices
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
-- Variant a, the first option: the invoices WITH CHECK requires client_id and
-- project_id to be NULL or of the same workspace.
-- "Filter client_overview by workspace_id" is applied as the join condition.

alter policy "Staff can manage invoices" on public.invoices
  with check (
    public.is_workspace_staff(workspace_id)
    and (client_id is null or exists (select 1 from clients c where c.id = client_id and c.workspace_id = invoices.workspace_id))
    and (project_id is null or exists (select 1 from projects p where p.id = project_id and p.workspace_id = invoices.workspace_id))
  );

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
