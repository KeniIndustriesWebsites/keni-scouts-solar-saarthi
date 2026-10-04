-- Scouts Solar Saarthi — initial schema and access rules.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated, anon;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  unit text not null default '',
  state text not null default '',
  date_of_birth date,
  adult_confirmed boolean not null default false,
  role text not null default 'member' check (role in ('member','admin')),
  suspended boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profile_name_len check (char_length(display_name)<=120 and char_length(unit)<=120 and char_length(state)<=80),
  constraint profile_adult check (date_of_birth is null or (adult_confirmed and date_of_birth<=((now() at time zone 'Asia/Kolkata')::date - interval '18 years')::date and date_of_birth>=date '1900-01-01'))
);
create table public.submissions (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references auth.users(id) on delete cascade,
  kind text not null check (kind in ('task','question','answer','feedback','contact','deletion')),
  title text not null,
  body text not null,
  state text not null default '',
  unit text not null default '',
  location text not null default '',
  activity_date date,
  sdgs integer[] not null default '{}',
  photos text[] not null default '{}',
  consent boolean not null default false,
  parent_id uuid references public.submissions(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  rejection_reason text,
  verified boolean not null default false,
  publish_feedback boolean not null default false,
  is_placeholder boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint submission_text_lengths check (char_length(title) between 3 and 120 and char_length(body) between 1 and 2000 and char_length(unit)<=120 and char_length(state)<=80 and char_length(location)<=120 and (rejection_reason is null or char_length(rejection_reason) between 1 and 2000)),
  constraint submission_no_links check (title !~* '(https?://|www\.|mailto:|ftp:|([a-z0-9-]+\.)+[a-z]{2,}(\W|$))' and body !~* '(https?://|www\.|mailto:|ftp:|([a-z0-9-]+\.)+[a-z]{2,}(\W|$))' and unit !~* '(https?://|www\.|mailto:|ftp:)' and location !~* '(https?://|www\.|mailto:|ftp:)'),
  constraint submission_sdgs check (sdgs <@ array[4,7,13]::integer[] and cardinality(sdgs)<=3 and (kind not in ('task','question','answer') or cardinality(sdgs)>=1)),
  constraint submission_photos check (cardinality(photos)<=5 and (kind='task' or cardinality(photos)=0) and (cardinality(photos)=0 or consent)),
  constraint submission_task_fields check (kind<>'task' or (activity_date is not null and activity_date<=(now() at time zone 'Asia/Kolkata')::date and state<>'' and location<>'')),
  constraint submission_parent_fields check ((kind='answer' and parent_id is not null) or (kind<>'answer' and parent_id is null)),
  constraint submission_moderation_fields check ((status<>'rejected' or rejection_reason is not null) and (not verified or (kind='answer' and status='approved')) and (not publish_feedback or (kind='feedback' and status='approved')))
);
create index submissions_public_idx on public.submissions(kind, created_at desc) where status='approved';
create index submissions_queue_idx on public.submissions(created_at) where status='pending';
create index submissions_author_idx on public.submissions(author_id, created_at desc);
create index submissions_parent_idx on public.submissions(parent_id) where parent_id is not null;

create table public.content (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(slug)<=100),
  kind text not null check (kind in ('learn','event','resource')),
  title text not null check (char_length(title) between 3 and 120),
  summary text not null check (char_length(summary) between 3 and 300),
  body text not null check (char_length(body) between 3 and 6000),
  topic text not null default '' check (char_length(topic)<=100),
  event_date timestamptz,
  location text not null default '' check (char_length(location)<=120),
  published boolean not null default false,
  is_placeholder boolean not null default false,
  diagram_path text not null default '',
  quiz jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint content_event_date check (kind<>'event' or event_date is not null),
  constraint content_learn_words check (kind<>'learn' or array_length(regexp_split_to_array(trim(body),'\s+'),1)<400),
  constraint content_learn_complete check (kind<>'learn' or not published or (diagram_path ~ '^/images/learning-(solar|saving|goals|wind|biogas)\.svg$' and quiz ? 'question' and quiz ? 'options' and quiz ? 'answer' and jsonb_typeof(quiz->'options')='array'))
);
create index content_public_idx on public.content(kind, event_date) where published;

create table public.activity_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  item_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index activity_log_created_idx on public.activity_log(created_at desc);

create or replace function private.is_admin() returns boolean language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.profiles where id=(select auth.uid()) and role='admin' and not suspended and date_of_birth is not null and adult_confirmed)
$$;
create or replace function private.is_active_adult() returns boolean language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.profiles where id=(select auth.uid()) and date_of_birth is not null and adult_confirmed and not suspended and date_of_birth<=((now() at time zone 'Asia/Kolkata')::date - interval '18 years')::date)
$$;
revoke all on function private.is_admin() from public;
revoke all on function private.is_active_adult() from public;
grant execute on function private.is_admin() to authenticated, anon;
grant execute on function private.is_active_adult() to authenticated;

create or replace function private.on_auth_user_created() returns trigger language plpgsql security definer set search_path='' as $$
declare birthday date;
begin
  if (new.raw_user_meta_data->>'date_of_birth') is not null then
    begin birthday := (new.raw_user_meta_data->>'date_of_birth')::date;
    exception when others then raise exception 'Invalid date of birth'; end;
    if birthday > ((now() at time zone 'Asia/Kolkata')::date - interval '18 years')::date or coalesce(new.raw_user_meta_data->>'adult_confirmed','false')<>'true' then
      raise exception 'Account holders must be at least 18';
    end if;
  end if;
  insert into public.profiles(id,display_name,unit,state,date_of_birth,adult_confirmed)
  values(new.id,left(coalesce(new.raw_user_meta_data->>'display_name',''),120),left(coalesce(new.raw_user_meta_data->>'unit',''),120),left(coalesce(new.raw_user_meta_data->>'state',''),80),birthday,birthday is not null);
  return new;
end $$;
create trigger auth_user_created after insert on auth.users for each row execute function private.on_auth_user_created();

create or replace function private.guard_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
  if tg_op='UPDATE' then
    if session_user='postgres' and auth.uid() is null then new.updated_at:=now(); return new; end if;
    if not private.is_admin() then
      if new.role is distinct from old.role or new.suspended is distinct from old.suspended or new.id is distinct from old.id or new.created_at is distinct from old.created_at then raise exception 'Protected profile fields cannot be changed'; end if;
      if old.date_of_birth is not null and new.date_of_birth is distinct from old.date_of_birth then raise exception 'Date of birth cannot be changed'; end if;
      if old.adult_confirmed and not new.adult_confirmed then raise exception 'Adult confirmation cannot be removed'; end if;
    end if;
    new.updated_at := now();
    if private.is_admin() and (new.role is distinct from old.role or new.suspended is distinct from old.suspended) then
      insert into public.activity_log(actor_id,action,item_id,details) values(auth.uid(),'user_updated',new.id,jsonb_build_object('role',new.role,'suspended',new.suspended));
    end if;
  end if;
  return new;
end $$;
create trigger guard_profile before update on public.profiles for each row execute function private.guard_profile();

create or replace function private.guard_submission() returns trigger language plpgsql security definer set search_path='' as $$
declare p text; parent_kind text; parent_status text; admin boolean := private.is_admin();
begin
  if new.is_placeholder and new.author_id is null and session_user='postgres' and auth.uid() is null then return new; end if;
  if tg_op='INSERT' then
    if not admin then
      if new.author_id is distinct from auth.uid() or new.status<>'pending' or new.verified or new.publish_feedback or new.is_placeholder or new.rejection_reason is not null then raise exception 'Submission must start in review'; end if;
    end if;
  else
    if not admin then
      if new.author_id is distinct from old.author_id or new.kind is distinct from old.kind or new.parent_id is distinct from old.parent_id or new.id is distinct from old.id or new.created_at is distinct from old.created_at or new.is_placeholder is distinct from old.is_placeholder then raise exception 'Protected submission fields cannot be changed'; end if;
      new.status := 'pending'; new.rejection_reason := null; new.verified := false; new.publish_feedback := false;
    end if;
    new.updated_at := now();
  end if;
  if new.kind='answer' then
    select kind,status into parent_kind,parent_status from public.submissions where id=new.parent_id;
    if parent_kind is distinct from 'question' or (not admin and parent_status<>'approved') then raise exception 'Answers need an approved question'; end if;
  end if;
  if new.kind='task' then
    foreach p in array new.photos loop
      if p !~ ('^'||new.author_id::text||'/[a-f0-9-]{36}\.jpg$') then raise exception 'Invalid photo path'; end if;
    end loop;
  end if;
  if admin and tg_op='UPDATE' and (new.status is distinct from old.status or new.title is distinct from old.title or new.body is distinct from old.body or new.verified is distinct from old.verified or new.publish_feedback is distinct from old.publish_feedback) then
    insert into public.activity_log(actor_id,action,item_id,details) values(auth.uid(),case when new.status is distinct from old.status then 'submission_'||new.status else 'submission_edited' end,new.id,jsonb_build_object('kind',new.kind,'reason',new.rejection_reason));
  end if;
  return new;
end $$;
create trigger guard_submission before insert or update on public.submissions for each row execute function private.guard_submission();

create or replace function private.guard_content() returns trigger language plpgsql security definer set search_path='' as $$
begin
  if tg_op='INSERT' then new.updated_at:=now(); else new.updated_at:=now(); end if;
  insert into public.activity_log(actor_id,action,item_id,details) values(auth.uid(),'content_'||lower(tg_op),new.id,jsonb_build_object('kind',new.kind,'published',new.published));
  return new;
end $$;
create trigger guard_content before insert or update on public.content for each row execute function private.guard_content();

alter table public.profiles enable row level security;
alter table public.submissions enable row level security;
alter table public.content enable row level security;
alter table public.activity_log enable row level security;

create policy "own or admin profiles" on public.profiles for select to authenticated using (id=(select auth.uid()) or (select private.is_admin()));
create policy "edit own profile" on public.profiles for update to authenticated using (id=(select auth.uid()) or (select private.is_admin())) with check (id=(select auth.uid()) or (select private.is_admin()));
create policy "published submissions" on public.submissions for select to anon,authenticated using (status='approved' and (kind in ('task','question','answer') or (kind='feedback' and publish_feedback)));
create policy "own or admin submissions" on public.submissions for select to authenticated using (author_id=(select auth.uid()) or (select private.is_admin()));
create policy "active adults submit" on public.submissions for insert to authenticated with check (author_id=(select auth.uid()) and (select private.is_active_adult()));
create policy "own submissions or admin update" on public.submissions for update to authenticated using ((author_id=(select auth.uid()) and (select private.is_active_adult())) or (select private.is_admin())) with check ((author_id=(select auth.uid()) and (select private.is_active_adult())) or (select private.is_admin()));
create policy "published content" on public.content for select to anon,authenticated using (published);
create policy "admins read all content" on public.content for select to authenticated using ((select private.is_admin()));
create policy "admins add content" on public.content for insert to authenticated with check ((select private.is_admin()));
create policy "admins edit content" on public.content for update to authenticated using ((select private.is_admin())) with check ((select private.is_admin()));
create policy "admins read activity" on public.activity_log for select to authenticated using ((select private.is_admin()));

-- The private bucket prevents unreviewed uploads from being publicly browsed.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('task-photos','task-photos',false,5242880,array['image/jpeg','image/png'])
on conflict(id) do update set public=false,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png'];
create policy "photo authors upload" on storage.objects for insert to authenticated with check (bucket_id='task-photos' and (select private.is_active_adult()) and (storage.foldername(name))[1]=(select auth.uid())::text and name ~ '^[a-f0-9-]+/[a-f0-9-]{36}\.jpg$' and lower(storage.extension(name))='jpg');
create policy "approved task photos" on storage.objects for select to anon,authenticated using (bucket_id='task-photos' and exists(select 1 from public.submissions s where s.kind='task' and s.status='approved' and name=any(s.photos)));
create policy "author or admin task photos" on storage.objects for select to authenticated using (bucket_id='task-photos' and ((storage.foldername(name))[1]=(select auth.uid())::text or (select private.is_admin())));
create policy "admins delete photos" on storage.objects for delete to authenticated using (bucket_id='task-photos' and (select private.is_admin()));

-- Admin-only user deletion is deliberately a single guarded operation. Storage objects are removed by the app first.
create or replace function public.delete_requested_account(request_id uuid) returns void language plpgsql security definer set search_path='' as $$
declare target uuid;
begin
  if not private.is_admin() then raise exception 'Admin access required'; end if;
  select author_id into target from public.submissions where id=request_id and kind='deletion' and status='pending' for update;
  if target is null or target=auth.uid() then raise exception 'Invalid deletion request'; end if;
  insert into public.activity_log(actor_id,action,item_id,details) values(auth.uid(),'account_deleted',request_id,jsonb_build_object('account',target));
  delete from auth.users where id=target;
end $$;
revoke all on function public.delete_requested_account(uuid) from public,anon;
grant execute on function public.delete_requested_account(uuid) to authenticated;

-- Data API grants are explicit for projects with automatic grants disabled.
grant select,update on public.profiles to authenticated;
grant select on public.submissions to anon;
grant select,insert,update on public.submissions to authenticated;
grant select on public.content to anon;
grant select,insert,update on public.content to authenticated;
grant select on public.activity_log to authenticated;
