const assert = require('node:assert/strict');
const { setTimeout: delay } = require('node:timers/promises');

async function observe(api, anon, token) {
  const topic = 'realtime:attendance-verification';
  const ws = new WebSocket(
    api.replace(/^http:/, 'ws:') + '/realtime/v1/websocket?vsn=1.0.0&apikey=' +
      encodeURIComponent(anon),
  );
  const events = [];
  try {
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error('Realtime join timeout')), 12000);
      ws.addEventListener('error', () => {
        clearTimeout(timer);
        reject(new Error('Realtime socket failed'));
      }, { once: true });
      ws.addEventListener('open', () => ws.send(JSON.stringify({
        topic, event: 'phx_join', ref: '1',
        payload: { access_token: token, config: { postgres_changes: [
          { event: 'INSERT', schema: 'public', table: 'attendance_sessions' },
          { event: 'UPDATE', schema: 'public', table: 'attendance_sessions' },
          { event: 'INSERT', schema: 'public', table: 'attendance_records' },
        ] } },
      })));
      ws.addEventListener('message', ({ data }) => {
        const entry = JSON.parse(data);
        if (entry.event === 'system' && entry.payload.extension === 'postgres_changes' &&
            entry.payload.status === 'ok') {
          clearTimeout(timer);
          resolve();
        }
        if (entry.event === 'phx_reply' && entry.ref === '1') {
          if (entry.payload.status !== 'ok' ||
              entry.payload.response.postgres_changes?.length !== 3) {
            clearTimeout(timer);
            reject(new Error('Realtime rejected the attendance subscriptions'));
          }
        }
        if (entry.event === 'postgres_changes') events.push(entry.payload.data);
      });
    });
  } catch (error) {
    ws.close();
    throw error;
  }
  let ref = 1;
  let closed = false;
  const heartbeat = setInterval(() => ws.send(JSON.stringify({
    topic: 'phoenix', event: 'heartbeat', payload: {}, ref: String(++ref),
  })), 15000);
  return {
    events,
    close() {
      if (closed) return;
      closed = true;
      clearInterval(heartbeat);
      ws.close();
    },
  };
}

async function waitFor(predicate, label) {
  for (let attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await delay(100);
  }
  assert.fail('Realtime did not receive ' + label);
}

module.exports = async function attendance({ api, anon, student, peer, lecturer,
  otherLecturer, admin, id, rpc, request, rows, sql }) {
  const target = id(31);
  const meeting = 16;
  const form = { target_class: target, meeting_number: meeting,
    duration_minutes: 2, center_lat: -6.2, center_lon: 106.8, radius: 100 };
  const watchers = [];
  let session;
  let createdMeeting;
  const call = (name, token, body) =>
    request('/rest/v1/rpc/' + name, { token, method: 'POST', body });
  const fails = async (name, token, body, message) => {
    const response = await call(name, token, body);
    assert.ok(!response.ok, name + ' unexpectedly succeeded');
    if (message) assert.equal((await response.json()).message, message);
  };
  try {
    for (const actor of [student, peer, lecturer, otherLecturer]) {
      watchers.push(await observe(api, anon, actor));
    }
    const [studentSocket, peerSocket, lecturerSocket, otherSocket] = watchers;
    const seen = (socket, table, type, key) => socket.events.some(
      (e) => e.table === table && e.type === type && e.record?.id === key,
    );
    await fails('open_attendance', anon, form);
    await fails('open_attendance', otherLecturer, form, 'attendance_forbidden');
    await fails('open_attendance', student, form, 'attendance_forbidden');
    await fails('open_attendance', lecturer, { ...form, radius: 0 }, 'attendance_settings');
    await fails('open_attendance', lecturer, { ...form, target_class: id(999) }, 'attendance_forbidden');
    assert.equal(sql(`select count(*) from public.class_meetings where class_id='${target}' and number=${meeting}`), '0');
    await fails('open_attendance', lecturer, form, 'attendance_unplanned');
    createdMeeting = sql(`insert into public.class_meetings(class_id,number,meeting_date,starts_at,ends_at,room_id)
      select class_id,${meeting},least((now() at time zone 'Asia/Jakarta')::date,'2027-01-30'::date),
        starts_at,ends_at,room_id from public.class_schedules where class_id='${target}' limit 1 returning id;`).split('\n')[0];
    sql(`update public.class_meetings set meeting_date=(now() at time zone 'Asia/Jakarta')::date+1 where id='${createdMeeting}';`);
    await fails('open_attendance', lecturer, form, 'attendance_future_meeting');
    sql(`update public.class_meetings set meeting_date=(now() at time zone 'Asia/Jakarta')::date where id='${createdMeeting}';`);
    const opening = await Promise.all([
      call('open_attendance', lecturer, form),
      call('open_attendance', lecturer, form),
    ]);
    assert.equal(opening.filter((r) => r.ok).length, 1);
    session = await opening.find((r) => r.ok).json();
    assert.equal((await opening.find((r) => !r.ok).json()).message, 'attendance_already_open');
    const input = { target_session: session };
    await fails('update_class_meeting', admin, {target:createdMeeting,scheduled_on:'2026-12-18',title:'',summary:''}, 'meeting_history_locked');
    createdMeeting = (await rows('attendance_sessions', lecturer, '&id=eq.' + session))[0].meeting_id;
    await waitFor(() => seen(studentSocket, 'attendance_sessions', 'INSERT', session) &&
      seen(peerSocket, 'attendance_sessions', 'INSERT', session), 'session opening for both students');
    await fails('issue_attendance_qr', student, input, 'attendance_forbidden');
    await fails('issue_attendance_qr', otherLecturer, input, 'attendance_forbidden');
    await fails('close_attendance', otherLecturer, input, 'attendance_forbidden');
    assert.deepEqual(await rows('attendance_sessions', otherLecturer, '&id=eq.' + session), []);
    const qr = await rpc('issue_attendance_qr', lecturer, input);
    const submit = (token, overrides) => ({
      ...input, qr_token: token, gps_lat: -6.2, gps_lon: 106.8,
      accuracy_m: 10, sampled_at: new Date().toISOString(), ...overrides,
    });
    const direct = await request('/rest/v1/attendance_records', {
      token: student, method: 'POST', body: { session_id: session },
    });
    assert.equal(direct.status, 403);
    await fails('record_verified_attendance', student, {
      target_session: session, verified_student: id(1), verified_slot: 0,
      submitted_latitude: -6.2, submitted_longitude: 106.8,
    });
    sql(`update public.profiles set active=false where id='${id(1)}';`);
    try {
      await fails('submit_attendance', student, submit(qr.token), 'attendance_forbidden');
    } finally {
      sql(`update public.profiles set active=true where id='${id(1)}';`);
    }
    await fails('submit_attendance', student, submit(qr.token, { gps_lat: 91 }), 'invalid_location');
    const edgeLatitude = 100 / 6371000 * 180 / Math.PI;
    await fails('submit_attendance', student, submit(qr.token, {
      gps_lat: -6.2 + edgeLatitude * 1.0001,
    }), 'outside_geofence');
    const nearBoundary = { gps_lat: -6.2 + edgeLatitude * 0.9999 };
    const forged = qr.token.slice(0, -1) + (qr.token.endsWith('0') ? '1' : '0');
    await fails('submit_attendance', student, submit(forged), 'attendance_token');
    await fails('submit_attendance', student, submit(qr.token, { accuracy_m: 51 }), 'attendance_accuracy');
    await fails('submit_attendance', student, submit(qr.token, {
      sampled_at: new Date(Date.now() - 60000).toISOString(),
    }), 'attendance_location_age');
    await fails('submit_attendance', student, submit(qr.token, { gps_lat: -6.21 }), 'outside_geofence');
    const crossClass = id(32);
    await fails('submit_attendance', student, submit(qr.token, { target_session: id(94) }),
      'attendance_closed');
    assert.equal(sql(`select count(*) from public.class_meetings where class_id='${crossClass}' and number=${meeting}`), '0');
    sql(`insert into public.class_meetings(class_id,number,meeting_date,starts_at,ends_at,room_id)
      select class_id,16,least((now() at time zone 'Asia/Jakarta')::date,'2027-01-30'::date),
        starts_at,ends_at,room_id from public.class_schedules where class_id='${crossClass}' limit 1;`);
    const otherSession = await rpc('open_attendance', otherLecturer,
      { ...form, target_class: crossClass });
    try {
      await fails('submit_attendance', student, submit(qr.token, {
        target_session: otherSession,
      }), 'not_enrolled');
    } finally {
      sql(`delete from public.notifications where entity_id='${otherSession}';
        delete from public.attendance_sessions where id='${otherSession}';
        delete from public.class_meetings where class_id='${crossClass}' and number=${meeting};`);
    }
    const attempts = await Promise.all([
      call('submit_attendance', student, submit(qr.token, nearBoundary)),
      call('submit_attendance', student, submit(qr.token, nearBoundary)),
    ]);
    assert.equal(attempts.filter((r) => r.ok).length, 1);
    const record = await attempts.find((r) => r.ok).json();
    assert.equal((await attempts.find((r) => !r.ok).json()).message, 'attendance_duplicate');
    await waitFor(() => seen(lecturerSocket, 'attendance_records', 'INSERT', record) &&
      seen(studentSocket, 'attendance_records', 'INSERT', record), 'record for lecturer and owner');
    const report = async (actor) => (await rpc('attendance_overview', actor))
      .classes.find((c) => c.id === target)?.reports.find((r) => r.number === meeting);
    assert.equal((await report(lecturer)).present.length, 1);
    assert.equal((await report(student)).present[0].enrollment_id, id(71));
    assert.deepEqual((await report(peer)).present, []);
    assert.equal(await report(otherLecturer), undefined);
    assert.deepEqual(await rows('attendance_records', peer, '&id=eq.' + record), []);
    await delay(Math.max(0, Date.parse(qr.expires_at) - Date.now()) + 300);
    const next = await rpc('issue_attendance_qr', lecturer, input);
    assert.notEqual(next.token, qr.token);
    await fails('submit_attendance', peer, submit(qr.token), 'expired_qr_slot');
    peerSocket.close();
    const reconnectedPeer = await observe(api, anon, peer);
    watchers.push(reconnectedPeer);
    assert.equal((await report(peer)).session.id, session);
    const peerRecord = await rpc('submit_attendance', peer, submit(next.token));
    await waitFor(() => seen(reconnectedPeer, 'attendance_records', 'INSERT', peerRecord),
      'owner record after reconnect');
    assert.equal((await report(lecturer)).present.length, 2);
    assert.ok(!seen(studentSocket, 'attendance_records', 'INSERT', peerRecord));
    await rpc('close_attendance', lecturer, input);
    await fails('submit_attendance', peer, submit(next.token), 'attendance_closed');
    await waitFor(() => seen(studentSocket, 'attendance_sessions', 'UPDATE', session),
      'session closure');
    assert.ok(!otherSocket.events.some((e) => e.record?.id === session || e.record?.id === record));
    assert.ok(!seen(peerSocket, 'attendance_records', 'INSERT', record));
    const expired = await rpc('open_attendance', lecturer, form);
    assert.deepEqual((await report(lecturer)).present.map(x=>x.enrollment_id).sort(), [id(71),id(72)]);
    await fails('submit_attendance', peer, submit(next.token,{target_session:expired}), 'attendance_token');
    try {
      const expiredInput = { target_session: expired };
      const earlierQr = await rpc('issue_attendance_qr', lecturer, expiredInput);
      sql(`update public.attendance_sessions set starts_at=now()-interval '3 minutes',
        ends_at=now()-interval '1 minute' where id='${expired}';`);
      await fails('issue_attendance_qr', lecturer, expiredInput, 'session_inactive');
      await fails('submit_attendance', student, submit(earlierQr.token, expiredInput), 'session_inactive');
    } finally {
      sql(`delete from public.notifications where entity_id='${expired}';
        delete from public.attendance_sessions where id='${expired}';`);
    }
    console.log('PASS attendance RPC authorization, QR rotation, GPS, contention, history and Realtime RLS');
  } finally {
    for (const watcher of watchers) watcher.close();
    if (session || createdMeeting) {
      sql(`delete from public.notifications where entity_id='${session ?? id(0)}';
        delete from public.attendance_records where session_id='${session ?? id(0)}';
        delete from public.attendance_sessions where id='${session ?? id(0)}';
        ${createdMeeting ? "delete from public.class_meetings where id='" + createdMeeting + "';" : ''}`);
    }
  }
};
