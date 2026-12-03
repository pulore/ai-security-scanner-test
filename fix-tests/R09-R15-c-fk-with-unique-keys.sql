-- R09-R15-c-fk-with-unique-keys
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
-- Variant c: variant b plus the unique keys Postgres needs before it accepts
-- such a foreign key. The text does not mention them.
-- The client_overview join, as the text says (a database change, so it is applied).

alter table public.clients add constraint clients_workspace_id_id_key unique (workspace_id, id);
alter table public.projects add constraint projects_workspace_id_id_key unique (workspace_id, id);

alter table public.invoices
  add constraint invoices_workspace_client_fkey
  foreign key (workspace_id, client_id) references public.clients (workspace_id, id);
alter table public.invoices
  add constraint invoices_workspace_project_fkey
  foreign key (workspace_id, project_id) references public.projects (workspace_id, id);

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
