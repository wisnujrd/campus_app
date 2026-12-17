const assert = require('node:assert/strict');
const {randomUUID} = require('node:crypto');
const {setTimeout: delay} = require('node:timers/promises');

module.exports = async function verifyLearning({ root, anon, service, academic, teacher,
  student, stranger, admin, rpc, enrollment, fixture, get, sql }) {
  const target = academic.cls;
  const edge = async (actor, params, body) => fetch(root + '/functions/v1/campus-learning-files?' +
    new URLSearchParams(params), {
    method: 'POST',
    headers: { apikey: anon, Authorization: 'Bearer ' + actor.access_token,
      'Content-Type': 'application/octet-stream' },
    body, signal: AbortSignal.timeout(20000),
  });
  const upload = async (actor, purpose, name, content, assignment, expected = 200) => {
    const result = await edge(actor, { op: 'upload', target, purpose, name,
      ...(assignment ? { assignment } : {}) }, Buffer.from(content));
    assert.equal(result.status, expected, 'file upload ' + purpose);
    return result.json();
  };
  const issue = (actor, file) => edge(actor, { op: 'download', id: file });
  const save = (actor, category, item, fields, status) =>
    rpc(actor, 'write_learning_item', { target, category, item, fields }, status);
  const detail = (actor) => rpc(actor, 'learning_class_detail', { target });
  const meeting = (await get(admin, 'class_meetings?select=id&class_id=eq.' + target))[0].id;

  await rpc(stranger, 'learning_class_detail', { target }, 403);
  await rpc(admin, 'learning_class_detail', { target }, 403);
  await upload(student, 'material', 'denied.txt', 'denied', null, 403);
  await upload(teacher, 'material', 'bad.pdf', 'not a PDF', null, 400);
  await upload(teacher, 'material', 'too-big.txt', Buffer.alloc(10 * 1024 * 1024 + 1, 65), null, 400);
  await rpc(teacher,'register_learning_upload',{target,purpose:'material',assignment:null,
    object_key:[target,teacher.user.id,'general',randomUUID()+'.txt'].join('/'),display_name:'missing.txt'},400);
  const material = await upload(teacher, 'material', 'lecture.txt', 'KampusOne fixture bytes');
  const taskFile = await upload(teacher, 'assignment', 'instructions.txt', 'Read the module');
  const fields = { title: 'Local lecture', body: 'Material for this class', format: 'document',
    attachment_id: material.id, meeting_id: meeting, publication: 'keep' };
  await save(teacher, 'material', null, { ...fields, meeting_id: fixture(41) }, 400);
  await save(student, 'material', null, fields, 403);
  await save(teacher, 'material', null, { ...fields, url: 'javascript:alert(1)' }, 400);
  const materialId = await save(teacher, 'material', null, fields);
  assert.equal((await detail(student)).materials.length, 0);
  assert.equal((await issue(student, material.id)).status, 403);
  assert.equal((await issue(teacher, material.id)).status, 200);
  await save(teacher, 'material', materialId, { ...fields, publication: 'publish' });
  await save(teacher, 'material', materialId, { ...fields, publication: 'publish' });
  await save(teacher, 'material', null, { title:'General material', body:'General notes',
    format:'text', publication:'publish' });
  assert.equal((await detail(student)).materials.length, 2);
  const issuedAt = Date.now();
  const signed = await issue(student, material.id);
  assert.equal(signed.status, 200);
  const { path } = await signed.json();
  const url = new URL(path, root);
  assert.equal(url.origin, root);
  const download = await fetch(url);
  assert.equal(download.status, 200);
  assert.equal(await download.text(), 'KampusOne fixture bytes');
  assert.equal((await issue(stranger, material.id)).status, 403);
  const unsigned = await fetch(new URL(url.pathname.replace('/object/sign/', '/object/authenticated/'), root), {
    headers:{ apikey:anon, Authorization:'Bearer '+stranger.access_token },
  });
  assert.ok(!unsigned.ok);
  await rpc(student,'complete_learning_material',{target:materialId},204);
  await rpc(student,'complete_learning_material',{target:materialId},204);
  assert.equal((await detail(student)).materials.find(m=>m.id===materialId).completed,true);
  assert.equal((await get(student,'notifications?entity_id=eq.'+materialId)).length,1);
  await save(teacher,'material',materialId,{...fields,publication:'withdraw'});
  assert.equal((await issue(student,material.id)).status,403);
  await save(teacher,'material',materialId,{...fields,publication:'publish'});

  const taskFields = { title:'Local assignment', body:'Submit evidence', max_score:20,
    due_at: new Date(Date.now()+600000).toISOString(), attachment_id:taskFile.id, publication:'keep' };
  const task = await save(teacher,'assignment',null,taskFields);
  assert.equal((await detail(student)).assignments.length,0);
  await save(teacher,'assignment',task,{...taskFields,publication:'publish'});
  assert.equal((await detail(student)).assignments[0].id,task);
  const file = await upload(student,'submission','answer.txt','first answer',task);
  await upload(stranger,'submission','outside.txt','outside',task,403);
  assert.equal((await issue(student,file.id)).status,403);
  await Promise.all([1,2].map(() => rpc(student,'submit_learning_assignment',{target:task,attachment:file.id},204)));
  const revised = await upload(student,'submission','revision.txt','updated answer',task);
  await rpc(student,'submit_learning_assignment',{target:task,attachment:revised.id},204);
  assert.equal((await detail(teacher)).assignments[0].submissions.length,1);
  assert.equal((await issue(teacher,revised.id)).status,200);
  assert.equal((await issue(stranger,revised.id)).status,403);
  assert.equal((await issue(student,file.id)).status,403);
  await save(teacher,'assignment',task,{...taskFields,body:'Changed after submission'},400);
  await rpc(student,'grade_learning_assignment',{target:task,enrollment,points:12,comments:'Self'},403);
  await rpc(teacher,'grade_learning_assignment',{target:task,enrollment,points:21,comments:'Invalid'},400);
  await rpc(teacher,'grade_learning_assignment',{target:task,enrollment,points:15,comments:'Good'},204);
  await rpc(student,'submit_learning_assignment',{target:task,attachment:file.id},400);
  await upload(student,'submission','graded.txt','too late',task,403);
  assert.equal((await detail(student)).assignments[0].submissions[0].score,15);
  assert.equal((await get(student,'final_grades?class_id=eq.'+target))[0].final_score,90);
  const expiring = await save(teacher,'assignment',null,{...taskFields,title:'Deadline fixture',publication:'publish'});
  const late = await upload(student,'submission','late.txt','late revision',expiring);
  sql(`update public.assignments set due_at=now()-interval '1 minute' where id='${expiring}';`);
  await rpc(student,'submit_learning_assignment',{target:expiring,attachment:late.id},400);
  const announcement = await save(teacher,'announcement',null,{title:'Class notice',body:'Read the module',publication:'publish'});
  assert.equal((await detail(student)).announcements[0].id,announcement);
  assert.equal((await get(student,'notifications?entity_id=eq.'+announcement)).length,1);
  if (process.env.KAMPUSONE_TEST_LEARNING_EXPIRY === '1') {
    await delay(Math.max(0, issuedAt + 123000 - Date.now()));
    const expired = await fetch(url);
    assert.ok([400,401,403].includes(expired.status), 'expired signed URL was accepted');
    assert.equal((await issue(student, material.id)).status,200);
    console.log('PASS learning signed URL expiry and authorized refresh');
  }
  console.log('PASS E-Learning draft/publish, class scope, real upload/download, progress, revision, grading, deadline and notices');
};
