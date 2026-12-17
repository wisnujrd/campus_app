const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const origins = new Set((Deno.env.get("KAMPUSONE_WEB_ORIGINS") ??
  "http://localhost:3000,http://127.0.0.1:3000").split(","));

async function api(path: string, token: string, key: string, body?: object) {
  return await fetch(url + path, {
    method: body ? "POST" : "GET",
    headers: { apikey: key, Authorization: "Bearer " + token, "Content-Type": "application/json" },
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(10000),
  });
}

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  const headers = new Headers({
    "Content-Type": "application/json",
    "Cache-Control": "no-store",
    "Vary": "Origin",
  });
  const reply = (status: number, data: object) =>
    new Response(JSON.stringify(data), { status, headers });
  if (origin && !origins.has(origin)) return reply(403, { error: "origin_denied" });
  if (origin) headers.set("Access-Control-Allow-Origin", origin);
  if (request.method === "OPTIONS") {
    headers.set("Access-Control-Allow-Methods", "POST, OPTIONS");
    headers.set("Access-Control-Allow-Headers", "authorization, apikey, content-type, x-client-info");
    return new Response(null, { status: 204, headers });
  }
  if (request.method !== "POST") return reply(405, { error: "method_denied" });
  const token = /^Bearer (\S+)$/.exec(request.headers.get("authorization") ?? "")?.[1];
  if (!token) return reply(401, { error: "session_required" });

  try {
    const auth = await api("/auth/v1/user", token, anonKey);
    if (!auth.ok) return reply(401, { error: "session_required" });
    const { id: actor } = await auth.json();
    if (typeof actor !== "string" || !uuid.test(actor)) return reply(401, { error: "session_required" });
    const profile = await api("/rest/v1/profiles?select=role,active&id=eq." + actor, token, anonKey);
    if (!profile.ok) return reply(403, { error: "admin_required" });
    const [caller] = await profile.json();
    if (caller?.role !== "admin" || caller.active !== true) return reply(403, { error: "admin_required" });

    const raw = await request.text();
    if (raw.length > 8192) return reply(413, { error: "payload_too_large" });
    let body;
    try { body = JSON.parse(raw); } catch { return reply(400, { error: "invalid_input" }); }
    if (!body || typeof body !== "object" || Array.isArray(body)) return reply(400, { error: "invalid_input" });
    const operation = body.operation;
    const allowed: Record<string, string[]> = {
      create: ["operation", "requestId", "email", "password", "role", "name", "program", "identifier", "cohort"],
      edit: ["operation", "id", "name", "program", "identifier", "cohort"],
      status: ["operation", "id", "active"],
    };
    if (!Object.hasOwn(allowed, operation) || Object.keys(body).some((key) => !allowed[operation].includes(key))) {
      return reply(400, { error: "invalid_input" });
    }
    const fields: Record<string, unknown> = { actor_id: actor, operation };
    if (operation !== "create") {
      if (typeof body.id !== "string" || !uuid.test(body.id)) return reply(400, { error: "invalid_input" });
      fields.account_id = body.id;
    }
    if (operation === "status") {
      if (typeof body.active !== "boolean") return reply(400, { error: "invalid_input" });
      fields.enabled = body.active;
    } else {
      const name = typeof body.name === "string" ? body.name.trim() : "";
      const identifier = typeof body.identifier === "string" ? body.identifier.trim() : "";
      if (!name || name.length > 150 || !identifier || identifier.length > 40 ||
          typeof body.program !== "string" || !uuid.test(body.program) ||
          (body.cohort != null && (!Number.isInteger(body.cohort) || body.cohort < 1900 || body.cohort > 2200))) {
        return reply(400, { error: "invalid_input" });
      }
      Object.assign(fields, { account_name: name, identifier, program: body.program, cohort: body.cohort ?? null });
    }
    const rpc = (params: object) => api("/rest/v1/rpc/manage_campus_account", serviceKey, serviceKey, params);
    if (operation === "create") {
      const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
      if (!emailPattern.test(email) || email.length > 254 || typeof body.password !== "string" ||
          body.password.length < 12 || new TextEncoder().encode(body.password).length > 72 ||
          typeof body.requestId !== "string" || !uuid.test(body.requestId) ||
          !["student", "lecturer"].includes(body.role) || (body.role === "student" && !body.cohort)) {
        return reply(400, { error: "invalid_input" });
      }
      const claim = { actor_id: actor, account_email: email, request_id: body.requestId };
      const lookup = await rpc({ ...claim, operation: "find" });
      if (!lookup.ok) return reply(403, { error: "account_lookup_failed" });
      let id = await lookup.json();
      if (!id) {
        const created = await api("/auth/v1/admin/users", serviceKey, serviceKey, {
          email, password: body.password, email_confirm: true,
          app_metadata: { campus_request: body.requestId, campus_actor: actor },
        });
        if (created.ok) {
          id = (await created.json()).id;
        } else if ([422, 409].includes(created.status)) {
          const replay = await rpc({ ...claim, operation: "find" });
          id = replay.ok ? await replay.json() : null;
          if (!id) return reply(409, { error: "duplicate_email" });
        } else {
          return reply(503, { error: "account_provisioning_unavailable" });
        }
      }
      Object.assign(fields, claim, { operation: "provision", account_id: id, account_role: body.role });
    }
    const result = await rpc(fields);
    if (result.ok) return reply(200, { id: await result.json() });
    const { code } = await result.json().catch(() => ({}));
    if (code === "42501") return reply(403, { error: "admin_required" });
    // An Auth account without an application profile has no RLS access.
    // Its server-owned request marker permits safe retry without deleting a concurrent success.
    if (code === "23505") return reply(409, { error: "duplicate_identifier" });
    if (["23503", "23514", "23502"].includes(code)) return reply(400, { error: "invalid_account_data" });
    return reply(503, { error: "account_provisioning_unavailable" });
  } catch {
    return reply(503, { error: "backend_unavailable" });
  }
});
