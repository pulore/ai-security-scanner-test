import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";

export default function Pricing() {
  const { data: plans = [] } = useQuery({
    queryKey: ["plans"],
    queryFn: async () => {
      const { data, error } = await supabase.from("plans").select("*").order("sort_order");
      if (error) throw error;
      return data;
    },
  });

  return (
    <div className="container grid gap-6 py-16 md:grid-cols-3">
      {plans.map((plan) => (
        <Card key={plan.id}>
          <CardHeader>
            <CardTitle>{plan.name}</CardTitle>
          </CardHeader>
          <CardContent className="space-y-1 text-sm text-muted-foreground">
            <p>{plan.seat_limit} team seats</p>
            <p>{plan.client_limit ? `${plan.client_limit} clients` : "Unlimited clients"}</p>
            <p>{plan.storage_gb} GB of files</p>
          </CardContent>
        </Card>
      ))}
    </div>
  );
}
