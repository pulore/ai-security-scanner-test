-- R04-R15-g-fk-invoices-and-projects-replacing-plain-keys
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
-- Variant g, on every place the finding names: invoices and projects.client_id.
-- Second reading of the composite-key option: the composite keys take the place
-- of the plain keys (the plain ones are dropped), with the unique keys Postgres
-- needs. The text mentions neither the drop nor the unique keys, and gives no
-- ON DELETE rule, so the new keys have none.
-- The client_overview join, as the text says (a database change, so it is applied).

alter table public.clients add constraint clients_workspace_id_id_key unique (workspace_id, id);
alter table public.projects add constraint projects_workspace_id_id_key unique (workspace_id, id);

alter table public.invoices drop constraint invoices_client_id_fkey;
alter table public.invoices drop constraint invoices_project_id_fkey;
alter table public.projects drop constraint projects_client_id_fkey;

alter table public.invoices
  add constraint invoices_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
alter table public.invoices
  add constraint invoices_workspace_project_fkey
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id);

alter table public.projects
  add constraint projects_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);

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
