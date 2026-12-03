import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Opens an invoice from the link in the invoice email: /i/:workspace/:number
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const { workspace, number } = await req.json();

    if (!workspace || !number) {
      return new Response(JSON.stringify({ error: "workspace and number are required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    const { data: studio, error: studioError } = await supabase
      .from("workspaces")
      .select("id, name")
      .eq("slug", workspace)
      .single();

    if (studioError || !studio) {
      throw new Error("Studio not found");
    }

    const { data: invoice, error: invoiceError } = await supabase
      .from("invoices")
      .select("id, number, amount_cents, currency, status, issued_on, due_on, pdf_path, clients(name, company, email)")
      .eq("workspace_id", studio.id)
      .eq("number", number)
      .single();

    if (invoiceError || !invoice) {
      throw new Error("Invoice not found");
    }

    const { data: signed } = await supabase.storage.from("invoices").createSignedUrl(invoice.pdf_path, 60 * 60);

    return new Response(JSON.stringify({ studio: studio.name, invoice, pdfUrl: signed?.signedUrl ?? null }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("invoice-pdf error:", error);
    return new Response(JSON.stringify({ error: error.message }), {
      status: 404,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
