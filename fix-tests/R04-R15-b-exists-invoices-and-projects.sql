-- R04-R15-b-exists-invoices-and-projects
--
-- F16 "Staff of any workspace can attach invoices (and projects) to another
-- studio's clients and projects". Where: policy "Staff can manage invoices" ON
-- public.invoices. Its text also says: "The projects WITH CHECK in 20260914 line
-- 178 has the same gap for client_id."
-- Fix (not verified): "In the WITH CHECK, require that client_id and project_id
-- belong to the same workspace_id, using EXISTS checks or composite foreign keys
-- (workspace_id, id). Add i.workspace_id = c.workspace_id to the client_overview
-- join."
--
-- Variant b, the first option (EXISTS checks) on every WITH CHECK the finding
-- names: the invoices policy and the projects policy ("has the same gap for
-- client_id").
-- The client_overview join, as the text says (a database change, so it is applied).

alter policy "Staff can manage invoices" on public.invoices
  with check (
    public.is_workspace_staff(workspace_id)
    and (client_id is null or exists (select 1 from clients c where c.id = client_id and c.workspace_id = invoices.workspace_id))
    and (project_id is null or exists (select 1 from projects p where p.id = project_id and p.workspace_id = invoices.workspace_id))
  );

alter policy "Staff can manage projects" on public.projects
  with check (
    public.is_workspace_staff(workspace_id)
    and (client_id is null or exists (select 1 from clients c where c.id = client_id and c.workspace_id = projects.workspace_id))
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
