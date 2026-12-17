const uuid =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
const origins = new Set((Deno.env.get("KAMPUSONE_WEB_ORIGINS") ??
  "http://localhost:3000,http://127.0.0.1:3000").split(","));
const buckets = new Set([
  "campus-avatars",
  "campus-materials",
  "campus-assignments",
  "campus-submissions",
  "campus-letter-input",
  "campus-issued",
]);
const maxBytes = 10485760;

async function api(
  path: string,
  token: string,
  key: string,
  body?: object,
) {
  return await fetch(url + path, {
    method: body === undefined ? "GET" : "POST",
    headers: {
      apikey: key,
      Authorization: "Bearer " + token,
      "Content-Type": "application/json",
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(10000),
  });
}

const serviceGet = (path: string) => api(path, serviceKey, serviceKey);

async function rows(path: string): Promise<Record<string, unknown>[]> {
  const response = await serviceGet(path);
  if (!response.ok) return [];
  const value = await response.json();
  return Array.isArray(value) ? value : [];
}

function encodedPath(path: string) {
  return path.split("/").map(encodeURIComponent).join("/");
}

function cleanFilename(value: string) {
  const base = value.split(/[\\/]/).pop() ?? "file";
  const cleaned = base
    .replace(/[\u0000-\u001f\u007f]/g, "")
    .replace(/[^A-Za-z0-9._() -]+/g, "_")
    .replace(/^\.+/, "")
    .slice(-120);
  return cleaned || "file";
}

function validMediaType(value: string) {
  return /^[A-Za-z0-9.+-]+\/[A-Za-z0-9.+-]+$/.test(value) && value.length <= 150;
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
    headers.set(
      "Access-Control-Allow-Headers",
      "authorization, apikey, content-type, x-client-info",
    );
    return new Response(null, { status: 204, headers });
  }
  if (request.method !== "POST") return reply(405, { error: "method_denied" });
  const token = /^Bearer (\S+)$/.exec(request.headers.get("authorization") ?? "")?.[1];
  if (!token) return reply(401, { error: "session_required" });

  try {
    const auth = await api("/auth/v1/user", token, anonKey);
    if (!auth.ok) return reply(401, { error: "session_required" });
    const { id: actor } = await auth.json();
    if (typeof actor !== "string" || !uuid.test(actor)) {
      return reply(401, { error: "session_required" });
    }
    const profile = await api(
      "/rest/v1/profiles?select=role,active&id=eq." + actor,
      token,
      anonKey,
    );
    if (!profile.ok) return reply(403, { error: "profile_required" });
    const [caller] = await profile.json();
    const role = caller?.role;
    if (caller?.active !== true || !["student", "lecturer", "admin"].includes(role)) {
      return reply(403, { error: "profile_required" });
    }

    const raw = await request.text();
    if (raw.length > 8192) return reply(413, { error: "payload_too_large" });
    let body;
    try {
      body = JSON.parse(raw);
    } catch {
      return reply(400, { error: "invalid_input" });
    }
    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return reply(400, { error: "invalid_input" });
    }

    const teaches = async (classId: string) => {
      if (typeof classId !== "string" || !uuid.test(classId)) return false;
      const found = await rows(
        `/rest/v1/class_lecturers?select=class_id&class_id=eq.${classId}&lecturer_id=eq.${actor}`,
      );
      return found.length > 0;
    };
    const enrolled = async (classId: string, student = actor) => {
      if (typeof classId !== "string" || !uuid.test(classId)) return false;
      const found = await rows(
        `/rest/v1/class_enrollments?select=id&class_id=eq.${classId}&student_id=eq.${student}`,
      );
      return found.length > 0;
    };

    if (body.operation === "prepare_upload") {
      const uploadFields = new Set([
        "operation",
        "bucket",
        "filename",
        "media_type",
        "size",
        "class_id",
      ]);
      if (Object.keys(body).some((key) => !uploadFields.has(key))) {
        return reply(400, { error: "invalid_input" });
      }
      const bucket = body.bucket;
      const filename = typeof body.filename === "string" ? body.filename.trim() : "";
      const mediaType = typeof body.media_type === "string"
        ? body.media_type.trim()
        : "";
      const size = body.size;
      if (
        typeof bucket !== "string" || !buckets.has(bucket) ||
        !filename || filename.length > 255 ||
        !validMediaType(mediaType) ||
        !Number.isInteger(size) || size < 1 || size > maxBytes
      ) {
        return reply(400, { error: "invalid_input" });
      }
      const classId = body.class_id;
      if (bucket === "campus-materials" || bucket === "campus-assignments") {
        if (role !== "lecturer" || !(await teaches(classId))) {
          return reply(403, { error: "upload_forbidden" });
        }
      } else if (bucket === "campus-submissions") {
        if (role !== "student" || !(await enrolled(classId))) {
          return reply(403, { error: "upload_forbidden" });
        }
      } else if (bucket === "campus-letter-input") {
        if (role !== "student") {
          return reply(403, { error: "upload_forbidden" });
        }
      } else if (bucket === "campus-issued") {
        if (role !== "admin" || mediaType !== "application/pdf") {
          return reply(403, { error: "upload_forbidden" });
        }
      } else if (bucket === "campus-avatars" && !["student", "lecturer", "admin"].includes(role)) {
        return reply(403, { error: "upload_forbidden" });
      }
      const path = `${actor}/${crypto.randomUUID()}/${cleanFilename(filename)}`;
      const signed = await api(
        `/storage/v1/object/upload/sign/${bucket}/${encodedPath(path)}`,
        serviceKey,
        serviceKey,
        {},
      );
      if (!signed.ok) return reply(503, { error: "storage_unavailable" });
      const payload = await signed.json();
      if (typeof payload?.token !== "string") {
        return reply(503, { error: "storage_unavailable" });
      }
      return reply(200, { bucket, path, token: payload.token });
    }

    if (body.operation === "sign_download") {
      const downloadFields = new Set(["operation", "attachment_id"]);
      if (Object.keys(body).some((key) => !downloadFields.has(key))) {
        return reply(400, { error: "invalid_input" });
      }
      const id = body.attachment_id;
      if (typeof id !== "string" || !uuid.test(id)) {
        return reply(400, { error: "invalid_input" });
      }
      const [attachment] = await rows(
        `/rest/v1/attachment_objects?select=id,owner_id,bucket,object_path,filename,size_bytes,media_type&id=eq.${id}`,
      );
      if (!attachment) return reply(404, { error: "attachment_not_found" });

      let allowed = attachment.owner_id === actor || role === "admin";
      if (!allowed) {
        const materials = await rows(
          `/rest/v1/learning_materials?select=class_id,published_at&attachment_id=eq.${id}`,
        );
        for (const material of materials) {
          const classId = String(material.class_id);
          if (role === "lecturer" && (await teaches(classId))) {
            allowed = true;
            break;
          }
          if (
            role === "student" &&
            material.published_at &&
            new Date(String(material.published_at)).getTime() <= Date.now() &&
            (await enrolled(classId))
          ) {
            allowed = true;
            break;
          }
        }
      }
      if (!allowed) {
        const assignments = await rows(
          `/rest/v1/assignments?select=class_id,published_at&attachment_id=eq.${id}`,
        );
        for (const task of assignments) {
          const classId = String(task.class_id);
          if (role === "lecturer" && (await teaches(classId))) {
            allowed = true;
            break;
          }
          if (
            role === "student" &&
            task.published_at &&
            new Date(String(task.published_at)).getTime() <= Date.now() &&
            (await enrolled(classId))
          ) {
            allowed = true;
            break;
          }
        }
      }
      if (!allowed) {
        const submissions = await rows(
          `/rest/v1/assignment_submissions?select=class_id,enrollment_id&attachment_id=eq.${id}`,
        );
        for (const submission of submissions) {
          const classId = String(submission.class_id);
          if (role === "lecturer" && (await teaches(classId))) {
            allowed = true;
            break;
          }
          if (role === "student") {
            const own = await rows(
              `/rest/v1/class_enrollments?select=id&id=eq.${submission.enrollment_id}&class_id=eq.${classId}&student_id=eq.${actor}`,
            );
            if (own.length > 0) {
              allowed = true;
              break;
            }
          }
        }
      }
      if (!allowed && role === "student") {
        const requests = await rows(
          `/rest/v1/letter_requests?select=student_id&attachment_id=eq.${id}`,
        );
        if (requests.some((request) => request.student_id === actor)) allowed = true;
      }
      if (!allowed && role === "student") {
        const issued = await rows(
          `/rest/v1/issued_letters?select=request_id&attachment_id=eq.${id}`,
        );
        for (const row of issued) {
          const [letter] = await rows(
            `/rest/v1/letter_requests?select=student_id,status&id=eq.${row.request_id}`,
          );
          if (letter?.student_id === actor && letter?.status === "issued") {
            allowed = true;
            break;
          }
        }
      }
      if (!allowed) return reply(403, { error: "attachment_forbidden" });

      const bucket = String(attachment.bucket);
      const path = String(attachment.object_path);
      const signed = await api(
        `/storage/v1/object/sign/${bucket}/${encodedPath(path)}`,
        serviceKey,
        serviceKey,
        { expiresIn: 300 },
      );
      if (!signed.ok) return reply(503, { error: "storage_unavailable" });
      const payload = await signed.json();
      if (typeof payload?.signedURL !== "string") {
        return reply(503, { error: "storage_unavailable" });
      }
      const signedPath = payload.signedURL.startsWith("http")
        ? payload.signedURL
        : `${url.replace(/\/$/, "")}/storage/v1${
          payload.signedURL.startsWith("/") ? "" : "/"
        }${payload.signedURL}`;
      return reply(200, {
        url: signedPath,
        expires_in: 300,
        filename: attachment.filename,
        media_type: attachment.media_type,
        size_bytes: attachment.size_bytes,
      });
    }

    return reply(400, { error: "invalid_input" });
  } catch {
    return reply(503, { error: "backend_unavailable" });
  }
});
