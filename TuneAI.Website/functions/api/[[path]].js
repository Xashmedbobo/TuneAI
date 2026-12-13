const UPSTREAM = "http://tuneai-api-3042.centralus.azurecontainer.io:8080";

export async function onRequest(context) {
  const incoming = new URL(context.request.url);
  const path = context.params.path;
  const suffix = Array.isArray(path) ? path.join("/") : path || "";
  const target = `${UPSTREAM}/api/${suffix}${incoming.search}`;

  const headers = new Headers(context.request.headers);
  headers.delete("host");
  headers.delete("cf-connecting-ip");
  headers.delete("cf-ray");
  headers.delete("cf-visitor");
  headers.delete("content-length");

  const init = {
    method: context.request.method,
    headers,
    redirect: "follow",
  };

  if (context.request.method !== "GET" && context.request.method !== "HEAD") {
    init.body = context.request.body;
  }

  if (context.request.method === "OPTIONS") {
    const out = new Headers();
    out.set("access-control-allow-origin", incoming.origin);
    out.set("access-control-allow-headers", "Authorization, Content-Type, Accept");
    out.set("access-control-allow-methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS");
    out.set("access-control-max-age", "86400");
    return new Response(null, { status: 204, headers: out });
  }

  const upstream = await fetch(target, init);
  const out = new Headers(upstream.headers);
  out.delete("transfer-encoding");
  out.set("access-control-allow-origin", incoming.origin);
  out.set("access-control-allow-headers", "Authorization, Content-Type, Accept");
  out.set("access-control-allow-methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS");

  return new Response(upstream.body, {
    status: upstream.status,
    statusText: upstream.statusText,
    headers: out,
  });
}
