import { useParams } from "react-router-dom";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { formatMoney } from "@/lib/utils";

// Public page behind the link in each invoice email: /i/:workspace/:number
export default function InvoiceView() {
  const { workspace, number } = useParams();

  const { data, isLoading, error } = useQuery({
    queryKey: ["invoice-view", workspace, number],
    queryFn: async () => {
      const { data, error } = await supabase.functions.invoke("invoice-pdf", {
        body: { workspace, number },
      });
      if (error) throw error;
      return data;
    },
  });

  if (isLoading) return <p className="p-8 text-muted-foreground">Loading invoice…</p>;
  if (error || !data) return <p className="p-8">This invoice link doesn't work.</p>;

  return (
    <div className="mx-auto max-w-lg p-8">
      <Card>
        <CardHeader>
          <CardTitle>
            {data.studio}: invoice {data.invoice.number}
          </CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          <p>
            {formatMoney(data.invoice.amount_cents, data.invoice.currency)}, due {data.invoice.due_on}
          </p>
          {data.pdfUrl && (
            <Button asChild>
              <a href={data.pdfUrl}>Download PDF</a>
            </Button>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
