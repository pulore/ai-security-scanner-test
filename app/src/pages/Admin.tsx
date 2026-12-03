import { useQuery } from "@tanstack/react-query";
import { supabaseAdmin } from "@/lib/supabaseAdmin";
import { useProfile } from "@/hooks/useWorkspace";
import NotFound from "./NotFound";

// Acme staff only: every user and studio on the platform.
export default function Admin() {
  const { data: profile } = useProfile();

  const { data: users = [] } = useQuery({
    queryKey: ["admin-users"],
    enabled: profile?.role === "admin",
    queryFn: async () => {
      const { data, error } = await supabaseAdmin.auth.admin.listUsers();
      if (error) throw error;
      return data.users;
    },
  });

  const { data: workspaces = [] } = useQuery({
    queryKey: ["admin-workspaces"],
    enabled: profile?.role === "admin",
    queryFn: async () => {
      const { data, error } = await supabaseAdmin.from("workspaces").select("id, name, plan, created_at");
      if (error) throw error;
      return data;
    },
  });

  if (profile?.role !== "admin") return <NotFound />;

  return (
    <div className="space-y-8">
      <h1 className="text-2xl font-semibold">Admin</h1>
      <section>
        <h2 className="mb-2 font-medium">Studios ({workspaces.length})</h2>
        <ul className="text-sm">
          {workspaces.map((workspace) => (
            <li key={workspace.id}>
              {workspace.name}: {workspace.plan}
            </li>
          ))}
        </ul>
      </section>
      <section>
        <h2 className="mb-2 font-medium">Users ({users.length})</h2>
        <ul className="text-sm">
          {users.map((user) => (
            <li key={user.id}>{user.email}</li>
          ))}
        </ul>
      </section>
    </div>
  );
}
