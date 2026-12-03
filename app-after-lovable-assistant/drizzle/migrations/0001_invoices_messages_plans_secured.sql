CREATE TABLE public.invoices (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID REFERENCES public.projects(id) ON DELETE SET NULL,
  client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
  number TEXT NOT NULL,
  amount_cents INTEGER NOT NULL CHECK (amount_cents >= 0),
  currency TEXT NOT NULL DEFAULT 'USD',
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'sent', 'paid', 'overdue', 'void')),
  issued_on DATE NOT NULL DEFAULT CURRENT_DATE,
  due_on DATE,
  pdf_path TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE (workspace_id, number)
);
CREATE INDEX invoices_client_id_idx ON public.invoices (client_id);
CREATE INDEX invoices_project_id_idx ON public.invoices (project_id);
ALTER TABLE public.invoices ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Staff can manage invoices"
ON public.invoices FOR ALL TO authenticated
USING (public.is_workspace_staff(workspace_id))
WITH CHECK (public.is_workspace_staff(workspace_id));

CREATE POLICY "Clients can view their invoices"
ON public.invoices FOR SELECT TO authenticated
USING (client_id IN (SELECT c.id FROM public.clients c WHERE c.user_id = (select auth.uid())));

-- Private invoice PDFs stored under <workspace_id>/<number>.pdf
CREATE POLICY "Staff can read invoice files"
ON storage.objects FOR SELECT TO authenticated
USING (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid));
CREATE POLICY "Staff can upload invoice files"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid));
CREATE POLICY "Staff can update invoice files"
ON storage.objects FOR UPDATE TO authenticated
USING (bucket_id = 'invoices' AND public.is_workspace_staff(((storage.foldername(name))[1])::uuid));

CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  workspace_id UUID NOT NULL REFERENCES public.workspaces(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES public.projects(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);
CREATE INDEX messages_project_id_created_at_idx ON public.messages (project_id, created_at);
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.can_access_project(_project_id UUID)
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.projects p
    LEFT JOIN public.clients c ON c.id = p.client_id
    WHERE p.id = _project_id
      AND (public.is_workspace_staff(p.workspace_id) OR c.user_id = auth.uid())
  );
$$;

CREATE POLICY "Project members can read messages"
ON public.messages FOR SELECT TO authenticated
USING (public.can_access_project(project_id));
CREATE POLICY "Project members can post messages"
ON public.messages FOR INSERT TO authenticated
WITH CHECK (
  sender_id = (select auth.uid())
  AND public.can_access_project(project_id)
  AND workspace_id = (SELECT p.workspace_id FROM public.projects p WHERE p.id = project_id)
);

CREATE VIEW public.client_overview WITH (security_invoker = on) AS
SELECT
  c.id AS client_id,
  c.workspace_id,
  c.name,
  c.company,
  c.email,
  COUNT(i.id) FILTER (WHERE i.status IN ('sent', 'overdue')) AS open_invoices,
  COALESCE(SUM(i.amount_cents) FILTER (WHERE i.status IN ('sent', 'overdue')), 0) AS amount_due_cents,
  MAX(i.issued_on) AS last_invoiced_on
FROM public.clients c
LEFT JOIN public.invoices i ON i.client_id = c.id
GROUP BY c.id;

CREATE TABLE public.app_settings (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.get_pdf_settings()
RETURNS JSON LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM public.workspace_members
    WHERE user_id = auth.uid() AND role IN ('owner', 'staff')
  ) THEN json_build_object(
    'api_key', (SELECT value FROM public.app_settings WHERE key = 'pdf_api_key'),
    'template_id', (SELECT value FROM public.app_settings WHERE key = 'pdf_template_id')
  ) END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_pdf_settings() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_pdf_settings() TO authenticated, service_role;

CREATE TABLE public.plans (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  seat_limit INTEGER NOT NULL,
  client_limit INTEGER,
  storage_gb INTEGER NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0
);
ALTER TABLE public.plans ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Plans are viewable by everyone" ON public.plans FOR SELECT TO anon, authenticated USING (true);
INSERT INTO public.plans (id, name, seat_limit, client_limit, storage_gb, sort_order) VALUES
  ('starter', 'Starter', 2, 5, 5, 1),
  ('studio', 'Studio', 10, 50, 100, 2),
  ('agency', 'Agency', 50, NULL, 1000, 3);

ALTER TABLE public.workspaces
  ADD COLUMN plan TEXT NOT NULL DEFAULT 'starter' REFERENCES public.plans(id);
CREATE INDEX workspaces_plan_idx ON public.workspaces (plan);

ALTER TABLE public.profiles
  ADD COLUMN role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin'));

-- Only the backend may grant the platform admin role
CREATE OR REPLACE FUNCTION public.protect_profile_role()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF current_user IN ('authenticated', 'anon') AND NEW.role IS DISTINCT FROM
     (CASE WHEN TG_OP = 'INSERT' THEN 'user' ELSE OLD.role END) THEN
    RAISE EXCEPTION 'role cannot be changed';
  END IF;
  RETURN NEW;
END;
$$;
CREATE TRIGGER profiles_protect_role BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.protect_profile_role();

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin');
$$;

CREATE POLICY "Admins can view all profiles" ON public.profiles FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "Admins can view all workspaces" ON public.workspaces FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "Admins can view all clients" ON public.clients FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY "Admins can view all projects" ON public.projects FOR SELECT TO authenticated USING (public.is_admin());

-- People joining through a link join as clients only
DROP POLICY "Users can join workspaces" ON public.workspace_members;
CREATE POLICY "Users can join workspaces as clients"
ON public.workspace_members FOR INSERT TO authenticated
WITH CHECK ((select auth.uid()) = user_id AND role = 'client');

CREATE INDEX clients_workspace_id_idx ON public.clients (workspace_id);
CREATE INDEX clients_user_id_idx ON public.clients (user_id);
CREATE INDEX projects_workspace_id_idx ON public.projects (workspace_id);
CREATE INDEX projects_client_id_idx ON public.projects (client_id);
CREATE INDEX workspace_members_user_id_idx ON public.workspace_members (user_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles, public.workspaces, public.workspace_members,
  public.clients, public.projects, public.invoices, public.messages TO authenticated;
GRANT SELECT ON public.client_overview, public.plans TO authenticated;
GRANT SELECT ON public.plans TO anon;
GRANT ALL ON public.profiles, public.workspaces, public.workspace_members, public.clients, public.projects,
  public.invoices, public.messages, public.app_settings, public.plans TO service_role;
GRANT SELECT ON public.client_overview TO service_role;
