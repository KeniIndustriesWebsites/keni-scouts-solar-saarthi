-- Admin-managed downloadable leader resources.
alter table public.content add column resource_path text not null default ''
  constraint resource_path_format check (resource_path='' or (kind='resource' and resource_path ~ '^[a-f0-9-]{36}/[a-f0-9-]{36}\.(pdf|docx|txt)$'));
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('resource-files','resource-files',false,10485760,array['application/pdf','application/vnd.openxmlformats-officedocument.wordprocessingml.document','text/plain'])
on conflict(id) do update set public=false,file_size_limit=10485760,allowed_mime_types=array['application/pdf','application/vnd.openxmlformats-officedocument.wordprocessingml.document','text/plain'];
create policy "admins upload resources" on storage.objects for insert to authenticated with check (bucket_id='resource-files' and (select private.is_admin()) and (storage.foldername(name))[1]=(select auth.uid())::text and name ~ '^[a-f0-9-]{36}/[a-f0-9-]{36}\.(pdf|docx|txt)$');
create policy "published resource files" on storage.objects for select to anon,authenticated using (bucket_id='resource-files' and exists(select 1 from public.content c where c.kind='resource' and c.published and c.resource_path=name));
create policy "admins inspect resource files" on storage.objects for select to authenticated using (bucket_id='resource-files' and (select private.is_admin()));
create policy "admins remove resource files" on storage.objects for delete to authenticated using (bucket_id='resource-files' and (select private.is_admin()));
