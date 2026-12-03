import { supabase } from "@/integrations/supabase/client";

const PDF_RENDER_URL = "https://api.pdfrender.example/v1/render";

export interface InvoiceForPdf {
  number: string;
  studio: string;
  client: string;
  amount_cents: number;
  currency: string;
  issued_on: string;
  due_on: string | null;
}

// Renders an invoice PDF with the PDF service, then stores it in the invoices bucket.
export async function renderInvoicePdf(invoice: InvoiceForPdf): Promise<Blob> {
  const { data, error } = await supabase.rpc("get_pdf_settings");
  if (error) throw error;

  const { api_key, template_id } = data as { api_key: string; template_id: string };

  const response = await fetch(PDF_RENDER_URL, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${api_key}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ template_id, data: invoice }),
  });

  if (!response.ok) {
    throw new Error(`PDF render failed: ${response.status}`);
  }

  return response.blob();
}

export async function uploadInvoicePdf(workspaceId: string, number: string, pdf: Blob) {
  const path = `${workspaceId}/${number}.pdf`;
  const { error } = await supabase.storage
    .from("invoices")
    .upload(path, pdf, { upsert: true, contentType: "application/pdf" });
  if (error) throw error;
  return path;
}

export function invoicePdfUrl(path: string) {
  return supabase.storage.from("invoices").getPublicUrl(path).data.publicUrl;
}
