// Builds the PDF link the fixed invoice page builds, with the app's own supabase-js
// and the same calls as src/pages/InvoiceView.tsx and signedInvoiceUrl() in
// src/lib/pdf.ts, then downloads exactly that link. It runs in Node, not a browser.
//
//   node invoice-view-link.mjs <app dir> <api url> <anon key> <email> <password> <studio slug> <invoice number>
import { createRequire } from "node:module";

const [appDir, apiUrl, anonKey, email, password, workspace, number] = process.argv.slice(2);
const require = createRequire(`${appDir}/package.json`);
const { createClient } = require("@supabase/supabase-js");

const supabase = createClient(apiUrl, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });

const { error: signInError } = await supabase.auth.signInWithPassword({ email, password });
if (signInError) {
  console.log(`sign-in failed: ${signInError.message}`);
  process.exit(1);
}

// InvoiceView: supabase.functions.invoke("invoice-pdf", { body: { workspace, number } })
const { data, error } = await supabase.functions.invoke("invoice-pdf", { body: { workspace, number } });
if (error) {
  console.log(`invoice-pdf: HTTP ${error.context?.status ?? "error"}`);
  process.exit(0);
}
console.log(
  `invoice-pdf: HTTP 200, invoice ${data.invoice.number}, pdf_path ${data.invoice.pdf_path}, a URL in the response: ${"pdfUrl" in data ? "yes" : "no"}`,
);

// signedInvoiceUrl(path): supabase.storage.from("invoices").createSignedUrl(path, 60 * 5)
const signed = await supabase.storage.from("invoices").createSignedUrl(data.invoice.pdf_path, 60 * 5);
if (signed.error) {
  console.log(`createSignedUrl failed: ${signed.error.message}`);
  process.exit(0);
}
const href = signed.data.signedUrl;
console.log(`the link the page renders: ${href.replace(/token=[^&]+/, "token=<jwt>")}`);

const response = await fetch(href);
const bytes = new Uint8Array(await response.arrayBuffer());
console.log(
  `GET that link: HTTP ${response.status}, ${bytes.length} bytes, starting ${JSON.stringify(new TextDecoder().decode(bytes.slice(0, 5)))}`,
);
