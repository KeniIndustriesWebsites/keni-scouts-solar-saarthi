-- Run against an isolated PostgreSQL database after the migration and seed.
begin;
alter table storage.objects enable row level security;
insert into auth.users(id,raw_user_meta_data) values
('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','{"display_name":"Adult One","date_of_birth":"1990-01-01","adult_confirmed":true,"state":"Karnataka"}'),
('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','{"display_name":"Adult Two","date_of_birth":"1991-01-01","adult_confirmed":true,"state":"Kerala"}'),
('cccccccc-cccc-4ccc-8ccc-cccccccccccc','{"display_name":"Admin","date_of_birth":"1990-01-01","adult_confirmed":true,"state":"Karnataka"}');
update public.profiles set role='admin' where id='cccccccc-cccc-4ccc-8ccc-cccccccccccc';
do $$ begin
 begin
   insert into auth.users(id,raw_user_meta_data) values ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','{"date_of_birth":"2015-01-01","adult_confirmed":true}');
   raise exception 'Underage account was created';
 exception when others then if sqlerrm='Underage account was created' then raise; end if; end;
 begin
   insert into auth.users(id,raw_user_meta_data) values ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee','{"date_of_birth":"1990-01-01"}');
   raise exception 'Account without adult confirmation was created';
 exception when others then if sqlerrm='Account without adult confirmation was created' then raise; end if; end;
end $$;

set role authenticated;
set request.jwt.claim.sub='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
insert into public.submissions(id,author_id,kind,title,body,state,unit,location,activity_date,sdgs)
values('aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','task','Pending test task','A safe activity with adult supervision.','Karnataka','Sample unit','Bengaluru','2026-09-20',array[7]);
do $$ begin
 if (select status from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa') <> 'pending' then raise exception 'Author cannot see own pending item'; end if;
end $$;
insert into storage.objects(bucket_id,name) values('task-photos','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa.jpg');
-- Direct publication must be rejected even if the API is bypassed.
do $$ begin
 begin
   insert into public.submissions(author_id,kind,title,body,state,location,activity_date,sdgs,status)
   values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','task','Bypass attempt','Should never publish directly.','Karnataka','Bengaluru','2026-09-20',array[7],'approved');
   raise exception 'Member published directly';
 exception when others then
   if sqlerrm='Member published directly' then raise; end if;
 end;
end $$;

set request.jwt.claim.sub='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
do $$ begin
 if exists(select 1 from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa') then raise exception 'Other member saw pending task'; end if;
end $$;
set role anon;
do $$ begin
 if exists(select 1 from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa') then raise exception 'Visitor saw pending task'; end if;
 if exists(select 1 from storage.objects where bucket_id='task-photos' and name like 'aaaaaaaa-%') then raise exception 'Visitor saw pending photo'; end if;
 if (select count(*) from public.submissions where kind='task')<>3 then raise exception 'Visitor did not see exactly 3 seeded tasks'; end if;
end $$;
set role authenticated;
set request.jwt.claim.sub='cccccccc-cccc-4ccc-8ccc-cccccccccccc';
update public.submissions set status='approved', photos=array['aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa/aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa.jpg'], consent=true where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa';
update public.submissions set body='An admin clarified the safety guidance.' where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa';
do $$ begin
 if not exists(select 1 from public.activity_log where item_id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa' and action='submission_approved') then raise exception 'Moderation was not logged'; end if;
 if not exists(select 1 from public.activity_log where item_id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa' and action='submission_edited') then raise exception 'Admin edit was not logged'; end if;
end $$;
set role anon;
do $$ begin
 if not exists(select 1 from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa') then raise exception 'Visitor cannot see approved task'; end if;
 if not exists(select 1 from storage.objects where bucket_id='task-photos' and name like 'aaaaaaaa-%') then raise exception 'Visitor cannot see approved photo'; end if;
end $$;
set role authenticated;
set request.jwt.claim.sub='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
update public.submissions set body='Updated with a new observation.' where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa';
do $$ begin
 if (select status from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa')<>'pending' then raise exception 'Approved edit did not return to queue'; end if;
end $$;
set role anon;
do $$ begin
 if exists(select 1 from public.submissions where id='aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa') then raise exception 'Visitor saw edited pending task'; end if;
 if exists(select 1 from public.submissions where kind='feedback') then raise exception 'Visitor saw private feedback'; end if;
end $$;
reset role;
set request.jwt.claim.sub='cccccccc-cccc-4ccc-8ccc-cccccccccccc';
set role authenticated;
insert into public.content(slug,kind,title,summary,body,topic,resource_path,published) values('test-resource','resource','Test leader guide','A sample guide to share','Example resource content.','Leader guide','cccccccc-cccc-4ccc-8ccc-cccccccccccc/aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa.txt',false);
insert into storage.objects(bucket_id,name) values('resource-files','cccccccc-cccc-4ccc-8ccc-cccccccccccc/aaaaaaaa-1111-4111-8111-aaaaaaaaaaaa.txt');
set role anon;
do $$ begin if exists(select 1 from storage.objects where bucket_id='resource-files') then raise exception 'Visitor saw draft resource file'; end if; end $$;
set role authenticated;
update public.content set published=true where slug='test-resource';
set role anon;
do $$ begin if not exists(select 1 from storage.objects where bucket_id='resource-files') then raise exception 'Visitor cannot see published resource file'; end if; end $$;
reset role;
rollback;
