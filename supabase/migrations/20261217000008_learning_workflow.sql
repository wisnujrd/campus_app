begin;

alter table public.assignments alter column meeting_id drop not null;
alter table public.assignments add foreign key(class_id) references public.course_classes(id);
alter table public.class_announcements alter column meeting_id drop not null;
alter table public.class_announcements add foreign key(class_id) references public.course_classes(id);
alter table public.attachment_objects
  add column learning_class_id uuid references public.course_classes(id),
  add column learning_assignment_id uuid,
  add foreign key(learning_assignment_id,learning_class_id) references public.assignments(id,class_id);

create function campus_private.learning_file_matches(file_id uuid, bucket_name text, target uuid, assignment uuid)
returns boolean language sql stable set search_path='' as $$
  select exists(select 1 from public.attachment_objects f where f.id=file_id
    and f.owner_id=campus_private.actor() and f.bucket=bucket_name
    and f.learning_class_id=target and f.learning_assignment_id is not distinct from assignment)
$$;

create function public.learning_class_list() returns jsonb
language sql stable security definer set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'code',co.code,'title',co.name,
    'section',c.section,'credits',co.credits,
    'assignments',(select count(*) from public.assignments a where a.class_id=c.id
      and (campus_private.teaches(c.id) or a.published_at<=statement_timestamp())),
    'materials',(select count(*) from public.learning_materials m where m.class_id=c.id
      and (campus_private.teaches(c.id) or m.published_at<=statement_timestamp())),
    'pending',(select count(*) from public.assignment_submissions x where x.class_id=c.id
      and x.graded_at is null and campus_private.teaches(c.id)),
    'completed',(select count(*) from public.learning_progress p join public.learning_materials m on m.id=p.material_id
      where p.class_id=c.id and m.published_at<=statement_timestamp()
        and campus_private.owns_enrollment(p.enrollment_id)),
    'latest_material',(select m.title from public.learning_materials m where m.class_id=c.id
      and m.published_at<=statement_timestamp() order by m.published_at desc limit 1),
    'latest_announcement',(select a.title from public.class_announcements a where a.class_id=c.id
      and a.published_at<=statement_timestamp() order by a.published_at desc limit 1),
    'next_deadline',(select min(a.due_at) from public.assignments a where a.class_id=c.id
      and a.published_at<=statement_timestamp() and a.due_at>statement_timestamp()))
    order by co.name,c.section),'[]'::jsonb)
  from public.course_classes c join public.courses co on co.id=c.course_id
  where campus_private.teaches(c.id) or campus_private.enrolled(c.id)
$$;

create function campus_private.learning_file_info(file_id uuid) returns jsonb
language sql stable set search_path='' as $$
  select jsonb_build_object('id',id,'name',filename,'size',size_bytes)
  from public.attachment_objects where id=file_id
$$;

create function public.learning_class_detail(target uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare teacher boolean := coalesce(campus_private.teaches(target),false);
begin
  if not teacher and not coalesce(campus_private.enrolled(target),false) then
    raise exception 'learning_forbidden' using errcode='42501';
  end if;
  return jsonb_build_object(
    'server_now',statement_timestamp(),
    'meetings',coalesce((select jsonb_agg(to_jsonb(m) order by m.number)
      from public.class_meetings m where m.class_id=target),'[]'::jsonb),
    'materials',coalesce((select jsonb_agg(to_jsonb(m)||jsonb_build_object(
      'file',campus_private.learning_file_info(m.attachment_id),
      'completed',exists(select 1 from public.learning_progress p
        where p.material_id=m.id and campus_private.owns_enrollment(p.enrollment_id)))
      order by m.published_at desc nulls first,m.title)
      from public.learning_materials m where m.class_id=target
        and (teacher or m.published_at<=statement_timestamp())),'[]'::jsonb),
    'assignments',coalesce((select jsonb_agg(to_jsonb(a)||jsonb_build_object(
      'file',campus_private.learning_file_info(a.attachment_id),
      'submissions',coalesce((select jsonb_agg(to_jsonb(x)||jsonb_build_object(
        'file',campus_private.learning_file_info(x.attachment_id)) order by x.submitted_at)
        from public.assignment_submissions x where x.assignment_id=a.id
          and (teacher or campus_private.owns_enrollment(x.enrollment_id))),'[]'::jsonb))
      order by a.due_at) from public.assignments a where a.class_id=target
        and (teacher or a.published_at<=statement_timestamp())),'[]'::jsonb),
    'announcements',coalesce((select jsonb_agg(to_jsonb(a) order by a.published_at desc nulls first)
      from public.class_announcements a where a.class_id=target
        and (teacher or a.published_at<=statement_timestamp())),'[]'::jsonb),
    'roster',case when teacher then coalesce((select jsonb_agg(jsonb_build_object(
      'id',e.id,'name',p.full_name,'nim',s.nim) order by p.full_name)
      from public.class_enrollments e join public.profiles p on p.id=e.student_id
      join public.students s on s.id=e.student_id where e.class_id=target),'[]'::jsonb)
      else '[]'::jsonb end);
end
$$;

create function public.write_learning_item(target uuid, category text, item uuid, fields jsonb)
returns uuid language plpgsql security definer set search_path='' as $$
declare
  result uuid := coalesce(item, gen_random_uuid());
  label text := btrim(fields->>'title');
  detail text := btrim(fields->>'body');
  action text := coalesce(fields->>'publication','keep');
  published timestamptz;
  meeting uuid := (fields->>'meeting_id')::uuid;
  attachment uuid := (fields->>'attachment_id')::uuid;
  previous_attachment uuid;
  format text := fields->>'format';
  link text := nullif(btrim(fields->>'url'),'');
  due timestamptz := (fields->>'due_at')::timestamptz;
  maximum numeric := (fields->>'max_score')::numeric;
  old_task public.assignments%rowtype;
  event text;
begin
  if not coalesce(campus_private.teaches(target),false) then
    raise exception 'learning_forbidden' using errcode='42501';
  end if;
  if (length(label) between 1 and 150 and length(detail) between 1 and 12000
    and action in ('keep','publish','withdraw')) is not true
  then raise exception 'learning_invalid' using errcode='22023'; end if;

  if category='material' then
    if item is not null then
      select published_at,attachment_id into published,previous_attachment
      from public.learning_materials where id=item and class_id=target for update;
      if not found then raise exception 'learning_forbidden' using errcode='42501'; end if;
    end if;
    if meeting is not null and not exists(select 1 from public.class_meetings where id=meeting and class_id=target) then
      raise exception 'learning_meeting_scope' using errcode='23514';
    end if;
    if attachment is not null and attachment is distinct from previous_attachment
       and not campus_private.learning_file_matches(attachment,'campus-materials',target,null) then
      raise exception 'learning_file_scope' using errcode='42501';
    end if;
    if (format in ('text','document','link','video')) is not true or
       (link is not null and (length(link)>2048 or link !~ '^https?://[^[:space:]/]+')) or
       (format in ('link','video') and link is null) or
       (format='document' and attachment is null) then
      raise exception 'learning_invalid' using errcode='22023';
    end if;
    insert into public.learning_materials(id,class_id,meeting_id,title,description,kind,external_url,attachment_id,published_at)
      values(result,target,meeting,label,detail,format,link,attachment,
        case action when 'publish' then coalesce(published,clock_timestamp()) when 'keep' then published end)
      on conflict(id) do update set meeting_id=excluded.meeting_id,title=excluded.title,
        description=excluded.description,kind=excluded.kind,external_url=excluded.external_url,
        attachment_id=excluded.attachment_id,published_at=excluded.published_at;
    event := 'learningPublished';
  elsif category='assignment' then
    if item is not null then
      select * into old_task from public.assignments where id=item and class_id=target for update;
      if not found then raise exception 'learning_forbidden' using errcode='42501'; end if;
      published := old_task.published_at;
    end if;
    if attachment is not null and attachment is distinct from old_task.attachment_id
      and not campus_private.learning_file_matches(attachment,'campus-assignments',target,null) then
      raise exception 'learning_file_scope' using errcode='42501';
    end if;
    if due is null or (maximum > 0 and maximum <= 999999) is not true
      or (action='publish' and published is null and due<=clock_timestamp())
    then raise exception 'learning_invalid' using errcode='22023'; end if;
    if exists(select 1 from public.assignment_submissions where assignment_id=item)
      and (detail is distinct from old_task.instructions or maximum is distinct from old_task.max_score
        or attachment is distinct from old_task.attachment_id or due<old_task.due_at or action='withdraw')
    then raise exception 'learning_assignment_locked' using errcode='23514'; end if;
    insert into public.assignments(id,class_id,title,instructions,max_score,due_at,attachment_id,published_at)
      values(result,target,label,detail,maximum,due,attachment,
        case action when 'publish' then coalesce(published,clock_timestamp()) when 'keep' then published end)
      on conflict(id) do update set title=excluded.title,instructions=excluded.instructions,
        max_score=excluded.max_score,due_at=excluded.due_at,attachment_id=excluded.attachment_id,
        published_at=excluded.published_at;
    if published is not null and due is distinct from old_task.due_at then
      insert into public.notifications(recipient_id,category,event_key,entity_id,payload,dedupe_key)
        select e.student_id,'learning','deadline',result,jsonb_build_object('class_id',target),
          'learning-deadline:'||result||':'||extract(epoch from due)
        from public.class_enrollments e where e.class_id=target on conflict(recipient_id,dedupe_key) do nothing;
    end if;
    event := 'learningAssignment';
  elsif category='announcement' then
    if item is not null then
      select published_at into published from public.class_announcements where id=item and class_id=target for update;
      if not found then raise exception 'learning_forbidden' using errcode='42501'; end if;
    end if;
    insert into public.class_announcements(id,class_id,title,body,published_at)
      values(result,target,label,detail,
        case action when 'publish' then coalesce(published,clock_timestamp()) when 'keep' then published end)
      on conflict(id) do update set title=excluded.title,body=excluded.body,published_at=excluded.published_at;
    event := 'learningAnnouncement';
  else raise exception 'learning_invalid' using errcode='22023';
  end if;
  if action='publish' and published is null then
    insert into public.notifications(recipient_id,category,event_key,entity_id,payload,dedupe_key)
      select e.student_id,'learning',event,result,jsonb_build_object('class_id',target),event||':'||result
      from public.class_enrollments e where e.class_id=target on conflict(recipient_id,dedupe_key) do nothing;
  end if;
  return result;
end
$$;

create function public.complete_learning_material(target uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
  insert into public.learning_progress(material_id,enrollment_id,class_id)
    select m.id,e.id,m.class_id from public.learning_materials m
    join public.class_enrollments e on e.class_id=m.class_id
    where m.id=target and m.published_at<=clock_timestamp() and campus_private.owns_enrollment(e.id)
    on conflict do nothing;
  if not found and not exists(select 1 from public.learning_progress p
      join public.learning_materials m on m.id=p.material_id and m.published_at<=clock_timestamp()
      where p.material_id=target and campus_private.owns_enrollment(p.enrollment_id))
  then raise exception 'learning_forbidden' using errcode='42501'; end if;
end
$$;

create function public.submit_learning_assignment(target uuid, attachment uuid) returns void
language plpgsql security definer set search_path='' as $$
declare task public.assignments%rowtype; enrollment uuid;
begin
  -- All task edits, grading, and submissions take the task lock first.
  select * into task from public.assignments where id=target for update;
  select e.id into enrollment from public.class_enrollments e
    where e.class_id=task.class_id and campus_private.owns_enrollment(e.id);
  if enrollment is null or not campus_private.learning_file_matches(attachment,'campus-submissions',task.class_id,target)
  then raise exception 'learning_forbidden' using errcode='42501'; end if;
  if exists(select 1 from public.assignment_submissions where assignment_id=target and enrollment_id=enrollment and attachment_id=attachment) then return; end if;
  if task.published_at is null or task.published_at>clock_timestamp() or task.due_at<=clock_timestamp()
  then raise exception 'assignment_closed' using errcode='23514'; end if;
  insert into public.assignment_submissions(assignment_id,enrollment_id,class_id,attachment_id)
    values(target,enrollment,task.class_id,attachment)
    on conflict(assignment_id,enrollment_id) do update set attachment_id=excluded.attachment_id;
end
$$;

create function public.grade_learning_assignment(target uuid, enrollment uuid, points numeric, comments text) returns void
language plpgsql security definer set search_path='' as $$
declare task public.assignments%rowtype; recipient uuid;
begin
  select * into task from public.assignments where id=target for update;
  if not coalesce(campus_private.teaches(task.class_id),false) then
    raise exception 'learning_forbidden' using errcode='42501';
  end if;
  if (points between 0 and task.max_score and length(coalesce(comments,''))<=4000) is not true then
    raise exception 'learning_invalid' using errcode='22023';
  end if;
  update public.assignment_submissions set score=points,feedback=btrim(comments),graded_at=clock_timestamp()
    where assignment_id=target and enrollment_id=enrollment and graded_at is null;
  if not found then raise exception 'submission_graded' using errcode='23514'; end if;
  select student_id into recipient from public.class_enrollments where id=enrollment;
  perform campus_private.emit_notice(recipient,'learning','feedback',target,
    jsonb_build_object('class_id',task.class_id),'learning-feedback:'||target||':'||enrollment);
  insert into public.audit_logs(actor_id,action,entity_id,details)
    values(campus_private.actor(),'learning.grade',target,jsonb_build_object('enrollment_id',enrollment));
end
$$;

revoke all on function campus_private.learning_file_matches(uuid,text,uuid,uuid),
  campus_private.learning_file_info(uuid) from public,anon,authenticated,service_role;
revoke all on function public.learning_class_list(), public.learning_class_detail(uuid),
  public.write_learning_item(uuid,text,uuid,jsonb), public.complete_learning_material(uuid),
  public.submit_learning_assignment(uuid,uuid),public.grade_learning_assignment(uuid,uuid,numeric,text)
  from public,anon,authenticated,service_role;
grant execute on function public.learning_class_list(), public.learning_class_detail(uuid),
  public.write_learning_item(uuid,text,uuid,jsonb), public.complete_learning_material(uuid),
  public.submit_learning_assignment(uuid,uuid),public.grade_learning_assignment(uuid,uuid,numeric,text) to authenticated;
commit;
