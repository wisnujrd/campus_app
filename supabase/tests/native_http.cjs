const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { execFileSync } = require('node:child_process');
const attendance = require('./attendance_local.cjs');

const api = process.env.KAMPUSONE_LOCAL_API_ORIGIN || 'http://127.0.0.1:54321';
const container = process.env.KAMPUSONE_LOCAL_DB_CONTAINER || 'supabase_db_kampusone-local';
const id = (n) => '00000000-0000-4000-8000-' + String(n).padStart(12, '0');
const service = process.env.KAMPUSONE_LOCAL_SERVICE_KEY;
const anon = process.env.KAMPUSONE_LOCAL_ANON_KEY;

function sql(statement) {
  return execFileSync('docker', [
    'exec', '-i', container, 'psql', '-U', 'postgres', '-d', 'postgres',
    '-XAt', '-v', 'ON_ERROR_STOP=1',
  ], { input: statement, encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'] }).trim();
}

async function request(path, { token = anon, method = 'GET', body, contentType } = {}) {
  const headers = { apikey: token === service ? service : anon, Authorization: 'Bearer ' + token };
  if (body !== undefined) headers['Content-Type'] = contentType || 'application/json';
  return fetch(api + path, {
    method, headers, signal: AbortSignal.timeout(15000),
    body: body === undefined || contentType ? body : JSON.stringify(body),
  });
}

async function ok(path, options) {
  const response = await request(path, options);
  if (!response.ok) {
    const error = await response.json().catch(() => ({}));
    const code = /^[A-Z0-9]{5}$/.test(error.code) ? error.code : '';
    throw new Error(options?.method + ' ' + path + ' returned ' + response.status + ' ' + code);
  }
  return response;
}

async function denied(path, options) {
  const response = await request(path, options);
  assert.ok(response.status === 401 || response.status === 403,
    path + ' expected 401/403, received ' + response.status);
}

async function rows(table, token, query = '') {
  return (await ok('/rest/v1/' + table + '?select=*' + query, { token })).json();
}

async function rpc(name, token, body) {
  const response = await ok('/rest/v1/rpc/' + name, { token, method: 'POST', body });
  return response.status === 204 ? undefined : response.json();
}

async function login(email, password) {
  const result = await (await ok('/auth/v1/token?grant_type=password', {
    method: 'POST', body: { email, password },
  })).json();
  assert.ok(result.access_token && result.refresh_token);
  return result;
}

async function storage(student, other) {
  const buckets = await (await ok('/storage/v1/bucket', { token: service })).json();
  const campusBuckets = buckets.filter((bucket) => bucket.id.startsWith('campus-'));
  assert.deepEqual(campusBuckets.map((bucket) => bucket.id).sort(), [
    'campus-assignments', 'campus-avatars', 'campus-issued', 'campus-letter-input',
    'campus-materials', 'campus-submissions',
  ]);
  for (const bucket of campusBuckets) {
    assert.equal(bucket.public, false);
    assert.equal(Number(bucket.file_size_limit), 10485760);
    if (bucket.id === 'campus-issued') continue;
    const avatar = bucket.id === 'campus-avatars';
    const file = avatar
      ? Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jkrsAAAAASUVORK5CYII=', 'base64')
      : Buffer.from('%PDF-1.4\n% KampusOne local test\n%%EOF');
    const name = id(1) + '/' + id(91) + '/' + randomUUID() + (avatar ? '.png' : '.pdf');
    const object = '/storage/v1/object/' + bucket.id + '/' + name;
    const read = '/storage/v1/object/authenticated/' + bucket.id + '/' + name;
    await ok(object, {
      token: service, method: 'POST', body: file,
      contentType: avatar ? 'image/png' : 'application/pdf',
    });
    try {
      const bytes = Buffer.from(await (await ok(read, { token: service })).arrayBuffer());
      assert.deepEqual(bytes, file);
      for (const token of [anon, student, other]) {
        assert.ok(!(await request(read, { token })).ok, bucket.id + ' exposed private bytes');
      }
    } finally {
      await ok(object, { token: service, method: 'DELETE' });
    }
  }
  const key = id(1) + '/' + id(91) + '/' + randomUUID() + '.pdf';
  const path = '/storage/v1/object/campus-issued/' + key;
  const download = '/storage/v1/object/authenticated/campus-issued/' + key;
  const sign = '/storage/v1/object/sign/campus-issued/' + key;
  const document = '%PDF-1.4\n% KampusOne local test\n%%EOF';
  const upload = { method: 'POST', body: document, contentType: 'application/pdf' };
  assert.ok(!(await request(path, { ...upload, token: student })).ok);
  assert.ok(!(await request(path, {
    ...upload, token: service, contentType: 'text/plain',
  })).ok, 'issued bucket accepted forbidden MIME');
  assert.ok(!(await request(path, {
    ...upload, token: service, body: Buffer.alloc(10485761),
  })).ok, 'issued bucket accepted an oversized object');
  await ok(path, { ...upload, token: service });
  try {
    const updated = document + '\n% update';
    assert.ok(!(await request(path, { ...upload, method: 'PUT', token: other })).ok);
    await ok(path, { ...upload, method: 'PUT', token: service, body: updated });
    assert.equal(await (await ok(download, { token: service })).text(), updated);
    for (const token of [anon, student, other]) {
      assert.ok(!(await request(download, { token })).ok);
      assert.ok(!(await request(sign, {
        token, method: 'POST', body: { expiresIn: 30 },
      })).ok);
    }
    await request(path, { token: other, method: 'DELETE' });
    assert.equal(await (await ok(download, { token: service })).text(), updated);
    sql(`insert into public.attachment_objects(owner_id,bucket,object_path,filename,media_type,size_bytes)
      values('${id(1)}','campus-issued','${key}','fixture.pdf','application/pdf',${Buffer.byteLength(updated)});`);
    assert.equal((await rows('attachment_objects', service, '&object_path=eq.' + key))[0].owner_id, id(1));
    await denied('/rest/v1/attachment_objects', { token: student });
    await denied('/rest/v1/attachment_objects', { token: other });
    const { signedURL } = await (await ok(sign, {
      token: service, method: 'POST', body: { expiresIn: 2 },
    })).json();
    const signed = new URL('/storage/v1' + signedURL, api);
    assert.equal((await fetch(signed)).status, 200, 'signed read');
    const modified = new URL(signed);
    modified.searchParams.set('token', 'invalid-fixture');
    assert.ok(!(await fetch(modified)).ok, 'modified signed URL was accepted');
    await new Promise((resolve) => setTimeout(resolve, 4000));
    assert.ok(!(await fetch(signed)).ok, 'expired signed URL was accepted');
  } finally {
    sql(`delete from public.attachment_objects where bucket='campus-issued' and object_path='${key}';`);
    await ok(path, { token: service, method: 'DELETE' });
  }
  assert.ok(!(await request(download, { token: service })).ok);
  console.log('PASS six private buckets, upload/update/delete, MIME and signed URL expiry');
}

async function main() {
  assert.ok(service && anon, 'Set local CLI keys in process environment only');
  await denied('/rest/v1/profiles', { token: 'invalid-fixture' });
  const privateSchema = await fetch(api + '/rest/v1/profiles', {
    headers: { apikey: service, Authorization: 'Bearer ' + service, 'Accept-Profile': 'campus_private' },
  });
  assert.equal(privateSchema.status, 406, 'campus_private is exposed');
  const users = [1, 2, 4, 5, 6];
  assert.equal(sql(`select count(*) from auth.users where email like 'stage3-%@kampusone.invalid'
    and coalesce(encrypted_password,'')='' and email_confirmed_at is null;`), '6',
  'Requires a clean synthetic local seed');
  const sessions = [];
  let unprofiled;
  try {
    for (const n of users) {
      const password = randomUUID() + randomUUID();
      const email = 'stage3-' + n + '@kampusone.invalid';
      await ok('/auth/v1/admin/users/' + id(n), {
        token: service, method: 'PUT', body: { password, email_confirm: true },
      });
      const session = await login(email, password);
      sessions.push(session);
      assert.equal(session.user.id, id(n));
    }
    const [student, peer, lecturer, otherLecturer, admin] = sessions.map((s) => s.access_token);
    const password = randomUUID() + randomUUID();
    const email = randomUUID() + '@kampusone.invalid';
    const created = await (await ok('/auth/v1/admin/users', {
      token: service, method: 'POST', body: { email, password, email_confirm: true },
    })).json();
    unprofiled = created.id;
    const missing = (await login(email, password)).access_token;
    assert.deepEqual(await rows('profiles', missing), []);
    assert.deepEqual(await rows('bills', missing), []);
    assert.equal((await (await ok('/auth/v1/user', { token: student })).json()).id, id(1));
    console.log('PASS native Auth, five seeded users, missing profile and session');

    for (const table of ['profiles', 'class_enrollments', 'bills', 'letter_requests', 'notifications']) {
      await denied('/rest/v1/' + table);
    }
    assert.deepEqual((await rows('students', student)).map((row) => row.id), [id(1)]);
    assert.deepEqual((await rows('class_enrollments', student)).map((row) => row.id), [id(71)]);
    assert.deepEqual((await rows('learning_materials', student)).map((row) => row.id), [id(91)]);
    assert.deepEqual(await rows('final_grades', student), []);
    assert.equal((await rows('final_grades', peer)).length, 1);
    assert.deepEqual((await rows('bills', student)).map((row) => row.id), [id(101)]);
    assert.equal((await rows('letter_requests', student)).length, 1);
    assert.ok((await rows('notifications', student)).every((row) => row.recipient_id === id(1)));
    assert.equal((await rows('class_enrollments', lecturer, '&class_id=eq.' + id(31))).length, 2);
    assert.deepEqual(await rows('class_enrollments', otherLecturer, '&class_id=eq.' + id(31)), []);
    assert.deepEqual(await rows('learning_materials', otherLecturer), []);
    assert.deepEqual(await rows('bills', lecturer), []);
    assert.equal((await rows('bills', admin)).length, 2);
    const approval = { target_plan: id(53), decision: 'approved' };
    await denied('/rest/v1/rpc/decide_study_plan', { token: student, method: 'POST', body: approval });
    await denied('/rest/v1/rpc/decide_study_plan', { method: 'POST', body: approval });
    for (const token of [student, lecturer, admin]) {
      const response = await request('/rest/v1/rpc/apply_verified_payment', {
        token, method: 'POST',
        body: { target_payment: id(103), event_key: 'untrusted', outcome: 'success' },
      });
      assert.ok(!response.ok, 'untrusted payment RPC succeeded');
    }
    for (const token of [student, lecturer]) {
      await denied('/rest/v1/profiles?id=eq.' + id(1), {
        token, method: 'PATCH', body: { role: 'admin' },
      });
    }
    await ok('/auth/v1/user', { token: student, method: 'PUT', body: { data: { role: 'admin' } } });
    assert.equal((await rows('profiles', student, '&id=eq.' + id(1)))[0].role, 'student');
    await denied('/rest/v1/grades', { token: student, method: 'POST', body: { score: 100 } });
    await denied('/rest/v1/learning_materials?id=eq.' + id(91), {
      token: otherLecturer, method: 'DELETE',
    });
    assert.equal((await rows('learning_materials', student)).length, 1);
    assert.equal((await rows('study_plans', admin, '&id=eq.' + id(53)))[0].status, 'submitted');
    assert.equal((await rows('bills', admin, '&id=eq.' + id(101)))[0].paid_at, null);
    await rpc('transition_letter', admin, { request: id(111), target: 'review' });
    assert.equal((await rows('letter_requests', student))[0].status, 'review');
    await rpc('mark_notifications_read', student, { target_notice: null });
    assert.ok((await rows('notifications', student)).every((row) => row.read_at));
    sql("update public.profiles set active=false where id='" + id(1) + "';");
    assert.deepEqual(await rows('profiles', student), []);
    assert.deepEqual(await rows('bills', student), []);
    sql("update public.profiles set active=true where id='" + id(1) + "';");
    console.log('PASS PostgREST RLS, role escalation, disabled profile, inbox and mutation boundaries');
    await storage(student, otherLecturer);
    await attendance({ api, anon, student, peer, lecturer, otherLecturer, admin, id, rpc, request, rows, sql });

    const refresh = sessions[0].refresh_token;
    await ok('/auth/v1/logout', { token: student, method: 'POST' });
    assert.ok(!(await request('/auth/v1/token?grant_type=refresh_token', {
      method: 'POST', body: { refresh_token: refresh },
    })).ok, 'logout did not revoke refresh token');
    console.log('PASS logout revokes refresh token');
  } finally {
    if (unprofiled) {
      await ok('/auth/v1/admin/users/' + unprofiled, { token: service, method: 'DELETE' });
    }
    // Credentials and sessions are temporary. Reset the disposable seed before rerunning.
    for (const session of sessions) {
      await request('/auth/v1/logout', { token: session.access_token, method: 'POST' });
    }
  }
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
