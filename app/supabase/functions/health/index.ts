// Uptime check for the status page.
Deno.serve(() => {
  return new Response(JSON.stringify({ status: "ok", time: new Date().toISOString() }), {
    headers: { "Content-Type": "application/json" },
  });
});
