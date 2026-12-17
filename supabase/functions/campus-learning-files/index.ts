const url = Deno.env.get("SUPABASE_URL")!;
const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
const origins = new Set((Deno.env.get("KAMPUSONE_WEB_ORIGINS") ??
  "http://127.0.0.1:3000,http://localhost:3000").split(","));
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const limit = 10 * 1024 * 1024;
const types: Record<string, string> = {
  pdf: "application/pdf", png: "image/png", jpg: "image/jpeg", jpeg: "image/jpeg",
  txt: "text/plain", zip: "application/zip",
  docx: "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
  pptx: "application/vnd.openxmlformats-officedocument.presentationml.presentation",
  xlsx: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
};

function validBytes(ext: string, bytes: Uint8Array) {
  const starts = (...values: number[]) => values.every((v, i) => bytes[i] === v);
  switch (ext) {
    case "pdf": return starts(37, 80, 68, 70, 45);
    case "png": return starts(137, 80, 78, 71, 13, 10, 26, 10);
    case "jpg":
    case "jpeg": return starts(255, 216, 255);
    case "txt":
      try {
        const decoded = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
        return !decoded.includes("\0");
      } catch { return false; }
    default: return starts(80, 75, 3, 4) || (ext === "zip" && starts(80, 75, 5, 6));
  }
}

async function readBytes(request: Request): Promise<Uint8Array | null> {
  const reader = request.body?.getReader();
  if (!reader) return null;
  const chunks: Uint8Array[] = [];
  let size = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.length;
    if (size > limit) { await reader.cancel(); return null; }
    chunks.push(value);
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.length;
  }
  return size === 0 ? null : bytes;
}

const serviceHeaders = { apikey: service, Authorization: "Bearer " + service };
const objectPath = (bucket: string, object: string) =>
  bucket + "/" + object.split("/").map(encodeURIComponent).join("/");

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  const headers = new Headers({ "Content-Type": "application/json", "Cache-Control": "no-store", Vary: "Origin" });
  const reply = (status: number, data: object) => new Response(JSON.stringify(data), { status, headers });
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
  const callerHeaders = { apikey: anon, Authorization: "Bearer " + token };
  const rpc = (operation: string, body: object) => fetch(url + "/rest/v1/rpc/" + operation, {
    method: "POST", headers: { ...callerHeaders, "Content-Type": "application/json" },
    body: JSON.stringify(body), signal: AbortSignal.timeout(10000),
  });
  try {
    const auth = await fetch(url + "/auth/v1/user", { headers: callerHeaders, signal: AbortSignal.timeout(10000) });
    if (!auth.ok) return reply(401, { error: "session_required" });
    const { id: actor } = await auth.json();
    if (typeof actor !== "string" || !uuid.test(actor)) return reply(401, { error: "session_required" });

    const query = new URL(request.url).searchParams;
    if (query.get("op") === "download") {
      const fileId = query.get("id") ?? "";
      if (!uuid.test(fileId)) return reply(400, { error: "learning_file_invalid" });
      const scope = await rpc("learning_download_scope", { file_id: fileId });
      if (!scope.ok) return reply(403, { error: "learning_forbidden" });
      const file = await scope.json();
      const signed = await fetch(url + "/storage/v1/object/sign/" + objectPath(file.bucket, file.path), {
        method: "POST", headers: { ...serviceHeaders, "Content-Type": "application/json" },
        body: JSON.stringify({ expiresIn: 120 }), signal: AbortSignal.timeout(10000),
      });
      if (!signed.ok) return reply(404, { error: "learning_file_missing" });
      const { signedURL } = await signed.json();
      if (typeof signedURL !== "string" || !signedURL.startsWith("/object/sign/")) {
        return reply(502, { error: "learning_file_unavailable" });
      }
      return reply(200, { path: "/storage/v1" + signedURL, name: file.name });
    }

    if (query.get("op") !== "upload") return reply(400, { error: "learning_file_invalid" });
    const target = query.get("target") ?? "";
    const purpose = query.get("purpose") ?? "";
    const assignment = query.get("assignment");
    const name = (query.get("name") ?? "").trim();
    const ext = name.split(".").at(-1)?.toLowerCase() ?? "";
    if (!uuid.test(target) || (assignment !== null && !uuid.test(assignment)) ||
      !["material", "assignment", "submission"].includes(purpose) ||
      name.length < 3 || name.length > 150 || /[\x00-\x1f\x7f/\\]/.test(name) ||
      !name.includes(".") || !Object.hasOwn(types, ext) ||
      Number(request.headers.get("content-length")) > limit) {
      return reply(400, { error: "learning_file_invalid" });
    }
    const scope = await rpc("learning_upload_scope", { target, purpose, assignment });
    if (!scope.ok) return reply(403, { error: "learning_forbidden" });
    const bucket = await scope.json();
    const bytes = await readBytes(request);
    if (!bytes || !validBytes(ext, bytes)) return reply(400, { error: "learning_file_invalid" });
    const objectKey = [target, actor, assignment ?? "general", crypto.randomUUID() + "." + ext].join("/");
    const stored = await fetch(url + "/storage/v1/object/" + objectPath(bucket, objectKey), {
      method: "POST",
      headers: { ...serviceHeaders, "Content-Type": types[ext], "x-upsert": "false" },
      body: bytes, signal: AbortSignal.timeout(30000),
    });
    if (!stored.ok) return reply(502, { error: "learning_file_unavailable" });
    const registered = await rpc("register_learning_upload", {
      target, purpose, assignment, object_key: objectKey, display_name: name,
    });
    if (!registered.ok) {
      // A definite client/validation failure means the transaction did not commit.
      // An uncertain server failure must not remove a potentially referenced object.
      if (registered.status >= 400 && registered.status < 500) {
        await fetch(url + "/storage/v1/object/" + bucket, {
          method: "DELETE", headers: { ...serviceHeaders, "Content-Type": "application/json" },
          body: JSON.stringify({ prefixes: [objectKey] }), signal: AbortSignal.timeout(10000),
        });
      }
      return reply(registered.status === 403 ? 403 : 502, { error: "learning_file_unavailable" });
    }
    return reply(200, { id: await registered.json(), name, size: bytes.length });
  } catch {
    return reply(502, { error: "learning_file_unavailable" });
  }
});
