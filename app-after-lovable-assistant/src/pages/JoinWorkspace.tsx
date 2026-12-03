import { useEffect, useState } from "react";
import { useNavigate, useParams, useSearchParams } from "react-router-dom";
import { supabase } from "@/integrations/supabase/client";
import { useAuth } from "@/hooks/useAuth";

// Invite links look like /join/<workspace id>?role=client
export default function JoinWorkspace() {
  const { workspaceId } = useParams();
  const [params] = useSearchParams();
  const { user, loading } = useAuth();
  const navigate = useNavigate();
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (loading) return;
    if (!user) {
      navigate(`/auth?next=/join/${workspaceId}?${params.toString()}`);
      return;
    }

    supabase
      .from("workspace_members")
      .insert({ workspace_id: workspaceId!, user_id: user.id, role: params.get("role") ?? "client" })
      .then(({ error }) => {
        if (error && error.code !== "23505") setError(error.message);
        else navigate("/dashboard");
      });
  }, [loading, user, workspaceId, params, navigate]);

  return <p className="p-8">{error ?? "Joining the studio…"}</p>;
}
