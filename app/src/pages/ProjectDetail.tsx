import { useState } from "react";
import { useParams } from "react-router-dom";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useAuth } from "@/hooks/useAuth";

export default function ProjectDetail() {
  const { id } = useParams();
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [body, setBody] = useState("");

  const { data: project } = useQuery({
    queryKey: ["project", id],
    queryFn: async () => {
      const { data, error } = await supabase.from("projects").select("*, clients(name, company)").eq("id", id!).single();
      if (error) throw error;
      return data;
    },
  });

  const { data: messages = [] } = useQuery({
    queryKey: ["messages", id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("messages")
        .select("id, body, created_at, sender_id")
        .eq("project_id", id!)
        .order("created_at");
      if (error) throw error;
      return data;
    },
  });

  const send = async () => {
    if (!body.trim() || !project) return;
    await supabase.from("messages").insert({
      project_id: project.id,
      workspace_id: project.workspace_id,
      sender_id: user!.id,
      body,
    });
    setBody("");
    queryClient.invalidateQueries({ queryKey: ["messages", id] });
  };

  return (
    <div className="space-y-6">
      <h1 className="text-2xl font-semibold">{project?.name}</h1>
      <ul className="space-y-3">
        {messages.map((message) => (
          <li key={message.id} className="rounded-lg border bg-background p-4 text-sm">
            {message.body}
          </li>
        ))}
      </ul>
      <div className="flex gap-2">
        <Input value={body} onChange={(event) => setBody(event.target.value)} placeholder="Write a message" />
        <Button onClick={send}>Send</Button>
      </div>
    </div>
  );
}
