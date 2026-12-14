const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
};

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const upstreamBase = (env.HF_SPACE_URL || "").replace(/\/+$/, "");
    if (!upstreamBase || upstreamBase.includes("YOUR_HF_USERNAME")) {
      return new Response(
        JSON.stringify({ error: "HF_SPACE_URL is not configured in wrangler.toml" }),
        { status: 500, headers: { "Content-Type": "application/json", ...CORS_HEADERS } }
      );
    }

    const targetUrl = `${upstreamBase}${url.pathname}${url.search}`;
    const headers = new Headers(request.headers);
    headers.delete("host");

    const upstreamResp = await fetch(targetUrl, {
      method: request.method,
      headers,
      body: request.method === "GET" || request.method === "HEAD" ? undefined : request.body,
      redirect: "follow",
    });

    const respHeaders = new Headers(upstreamResp.headers);
    for (const [k, v] of Object.entries(CORS_HEADERS)) {
      respHeaders.set(k, v);
    }

    return new Response(upstreamResp.body, {
      status: upstreamResp.status,
      statusText: upstreamResp.statusText,
      headers: respHeaders,
    });
  },

  async scheduled(_event, env, ctx) {
    const upstreamBase = (env.HF_SPACE_URL || "").replace(/\/+$/, "");
    if (!upstreamBase || upstreamBase.includes("YOUR_HF_USERNAME")) return;

    ctx.waitUntil(
      fetch(`${upstreamBase}/health`, {
        method: "GET",
        headers: { "User-Agent": "Cloudflare-KeepAlive/1.0" },
      }).catch(() => null)
    );
  },
};
