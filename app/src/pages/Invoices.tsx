import { useQuery } from "@tanstack/react-query";
import { toast } from "sonner";
import { supabase } from "@/integrations/supabase/client";
import { Button } from "@/components/ui/button";
import { useWorkspace } from "@/hooks/useWorkspace";
import { invoicePdfUrl, renderInvoicePdf, uploadInvoicePdf } from "@/lib/pdf";
import { formatMoney } from "@/lib/utils";

export default function Invoices() {
  const { data: membership } = useWorkspace();
  const workspace = membership?.workspaces;
  const isStaff = membership?.role === "owner" || membership?.role === "staff";

  const { data: invoices = [] } = useQuery({
    queryKey: ["invoices", workspace?.id],
    enabled: !!workspace,
    queryFn: async () => {
      const { data, error } = await supabase
        .from("invoices")
        .select("*, clients(company)")
        .eq("workspace_id", workspace!.id)
        .order("issued_on", { ascending: false });
      if (error) throw error;
      return data;
    },
  });

  const generatePdf = async (invoice: (typeof invoices)[number]) => {
    try {
      const pdf = await renderInvoicePdf({
        number: invoice.number,
        studio: workspace!.name,
        client: invoice.clients?.company ?? "",
        amount_cents: invoice.amount_cents,
        currency: invoice.currency,
        issued_on: invoice.issued_on,
        due_on: invoice.due_on,
      });
      const path = await uploadInvoicePdf(workspace!.id, invoice.number, pdf);
      await supabase.from("invoices").update({ pdf_path: path }).eq("id", invoice.id);
      toast.success("PDF ready");
    } catch (error) {
      toast.error((error as Error).message);
    }
  };

  return (
    <div className="space-y-4">
      <h1 className="text-2xl font-semibold">Invoices</h1>
      <table className="w-full rounded-lg border bg-background text-sm">
        <thead>
          <tr className="text-left text-muted-foreground">
            <th className="p-3">Number</th>
            <th className="p-3">Client</th>
            <th className="p-3">Amount</th>
            <th className="p-3">Status</th>
            <th className="p-3" />
          </tr>
        </thead>
        <tbody>
          {invoices.map((invoice) => (
            <tr key={invoice.id} className="border-t">
              <td className="p-3 font-medium">{invoice.number}</td>
              <td className="p-3">{invoice.clients?.company}</td>
              <td className="p-3">{formatMoney(invoice.amount_cents, invoice.currency)}</td>
              <td className="p-3 capitalize">{invoice.status}</td>
              <td className="p-3 text-right">
                {invoice.pdf_path && (
                  <a href={invoicePdfUrl(invoice.pdf_path)} target="_blank" rel="noreferrer" className="text-primary underline">
                    Download PDF
                  </a>
                )}
                {isStaff && (
                  <Button variant="ghost" size="sm" onClick={() => generatePdf(invoice)}>
                    Generate PDF
                  </Button>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
