import { Link } from "react-router-dom";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { useWorkspace } from "@/hooks/useWorkspace";
import { formatMoney } from "@/lib/utils";

export default function Dashboard() {
  const { data: membership } = useWorkspace();
  const workspace = membership?.workspaces;

  const { data: projects = [], isLoading } = useQuery({
    queryKey: ["dashboard-projects", workspace?.id],
    enabled: !!workspace,
    refetchInterval: 10000,
    queryFn: async () => {
      const { data: projects, error } = await supabase
        .from("projects")
        .select("id, name, status, due_date, client_id")
        .eq("workspace_id", workspace!.id)
        .order("created_at", { ascending: false });
      if (error) throw error;

      const withTotals = [];
      for (const project of projects) {
        const { data: invoices } = await supabase
          .from("invoices")
          .select("amount_cents, status")
          .eq("project_id", project.id);

        const outstanding = (invoices ?? [])
          .filter((invoice) => invoice.status === "sent" || invoice.status === "overdue")
          .reduce((sum, invoice) => sum + invoice.amount_cents, 0);

        withTotals.push({ ...project, outstanding, invoiceCount: invoices?.length ?? 0 });
      }
      return withTotals;
    },
  });

  const { data: clients = [] } = useQuery({
    queryKey: ["client-overview", workspace?.id],
    enabled: !!workspace,
    queryFn: async () => {
      const { data, error } = await supabase.from("client_overview").select("*").eq("workspace_id", workspace!.id);
      if (error) throw error;
      return data;
    },
  });

  if (isLoading) return <p className="text-muted-foreground">Loading…</p>;

  return (
    <div className="space-y-8">
      <h1 className="text-2xl font-semibold">{workspace?.name}</h1>

      <section className="grid gap-4 md:grid-cols-3">
        {clients.map((client) => (
          <Card key={client.client_id}>
            <CardHeader>
              <CardTitle className="text-base">{client.company}</CardTitle>
            </CardHeader>
            <CardContent className="text-sm text-muted-foreground">
              {client.open_invoices} open invoices, {formatMoney(client.amount_due_cents)} due
            </CardContent>
          </Card>
        ))}
      </section>

      <section className="space-y-2">
        <h2 className="text-lg font-medium">Projects</h2>
        <ul className="divide-y rounded-lg border bg-background">
          {projects.map((project) => (
            <li key={project.id} className="flex items-center justify-between p-4">
              <Link to={`/projects/${project.id}`} className="font-medium hover:underline">
                {project.name}
              </Link>
              <span className="text-sm text-muted-foreground">
                {project.invoiceCount} invoices, {formatMoney(project.outstanding)} outstanding
              </span>
            </li>
          ))}
        </ul>
      </section>
    </div>
  );
}
