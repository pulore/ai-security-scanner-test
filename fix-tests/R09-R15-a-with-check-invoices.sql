-- R09-R15-a-with-check-invoices
--
-- F20 "Invoice write policy never checks that invoices.client_id and project_id
-- belong to the same workspace". Fix (not verified): "Make the invoices
-- INSERT/UPDATE WITH CHECK require that the referenced client and project belong
-- to the same workspace, e.g. AND (client_id IS NULL OR EXISTS (SELECT 1 FROM
-- clients c WHERE c.id = client_id AND c.workspace_id = invoices.workspace_id))
-- and the same for projects. Or use composite foreign keys (workspace_id,
-- client_id) -> clients(workspace_id, id). In invoice-pdf, filter the embedded
-- client by workspace. Add i.workspace_id = c.workspace_id to the client_overview
-- join, and filter the Dashboard invoice query by workspace_id. [...]
-- Alternatively use composite foreign keys on (workspace_id, id). Filter
-- dashboard queries by workspace_id too."
-- Left out (app code and an Edge Function): the invoice-pdf filter and the
-- Dashboard query filter. The attack script calls neither.
--
-- Variant a, the first option: the WITH CHECK on the invoices policy, with the
-- expression the text gives for client_id and the same for project_id.
-- The client_overview join, as the text says (a database change, so it is applied).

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
