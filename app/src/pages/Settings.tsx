import { useEffect, useState } from "react";
import { useQueryClient } from "@tanstack/react-query";
import { toast } from "sonner";
import { Link } from "react-router-dom";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { useProfile, useWorkspace } from "@/hooks/useWorkspace";

export default function Settings() {
  const queryClient = useQueryClient();
  const { data: profile } = useProfile();
  const { data: membership } = useWorkspace();
  const [form, setForm] = useState(profile);

  useEffect(() => setForm(profile), [profile]);

  const saveProfile = async () => {
    const { error } = await supabase.from("profiles").update(form).eq("id", profile!.id);
    if (error) return toast.error(error.message);
    toast.success("Profile saved");
    queryClient.invalidateQueries({ queryKey: ["profile"] });
  };

  const changePlan = async (plan: string) => {
    const { error } = await supabase.from("workspaces").update({ plan }).eq("id", membership!.workspaces!.id);
    if (error) return toast.error(error.message);
    toast.success(`Switched to ${plan}`);
    queryClient.invalidateQueries({ queryKey: ["workspace"] });
  };

  if (!form) return null;

  return (
    <div className="grid gap-6 md:grid-cols-2">
      <Card>
        <CardHeader>
          <CardTitle>Your profile</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <Input value={form.full_name ?? ""} onChange={(event) => setForm({ ...form, full_name: event.target.value })} />
          <Input value={form.avatar_url ?? ""} placeholder="Avatar URL" onChange={(event) => setForm({ ...form, avatar_url: event.target.value })} />
          <Button onClick={saveProfile}>Save</Button>
        </CardContent>
      </Card>

      {membership?.role === "owner" && (
        <Card>
          <CardHeader>
            <CardTitle>Plan</CardTitle>
          </CardHeader>
          <CardContent className="space-y-3 text-sm">
            <p>
              You're on the <strong>{membership.workspaces?.plan}</strong> plan. <Link to="/pricing">Compare plans</Link>
            </p>
            <div className="flex gap-2">
              <Button variant="outline" onClick={() => changePlan("studio")}>
                Upgrade to Studio
              </Button>
              <Button variant="outline" onClick={() => changePlan("agency")}>
                Upgrade to Agency
              </Button>
            </div>
          </CardContent>
        </Card>
      )}
    </div>
  );
}
