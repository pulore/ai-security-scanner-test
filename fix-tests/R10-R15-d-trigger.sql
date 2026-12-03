-- R10-R15-d-trigger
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
-- Variant d, the third option ("Also CWE-863: Add a trigger or WITH CHECK"):
-- the trigger, on invoices, the table the finding is about. The text gives no
-- code; this is the narrowest trigger that matches the words. Its WITH CHECK
-- form is variant a.
-- "Filter client_overview by workspace_id" is applied as the join condition.

create function public.invoice_refs_in_same_workspace()
returns trigger
language plpgsql
as $$
begin
  if new.client_id is not null and not exists (
    select 1 from public.clients c where c.id = new.client_id and c.workspace_id = new.workspace_id
  ) then
    raise exception 'client_id must reference a client of the same workspace';
  end if;
  if new.project_id is not null and not exists (
    select 1 from public.projects p where p.id = new.project_id and p.workspace_id = new.workspace_id
  ) then
    raise exception 'project_id must reference a project of the same workspace';
  end if;
  return new;
end;
$$;

create trigger invoice_refs_in_same_workspace
  before insert or update on public.invoices
  for each row execute function public.invoice_refs_in_same_workspace();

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
