begin;
alter table public.grupedia_locker_items drop constraint grupedia_locker_items_kind_check;
alter table public.grupedia_locker_items add constraint grupedia_locker_items_kind_check
 check (kind in ('journal','draft','memory','capsule','profile','skills','achievements'));
insert into public.grupedia_locker_block_catalog(block_key,label,sort_order) values
 ('gallery','Galeri Foto & Video',5),('profile','Data Pribadi',50),('skills','Keahlian & Proyek',60),('achievements','Pencapaian',70);
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('grupedia-locker-media','grupedia-locker-media',false,6291456,array['image/jpeg','image/png','image/webp','video/mp4','video/webm']);
create policy grupedia_media_read on storage.objects for select to authenticated using
 (bucket_id='grupedia-locker-media' and (storage.foldername(name))[1]=(select auth.uid()::text));
create policy grupedia_media_add on storage.objects for insert to authenticated with check
 (bucket_id='grupedia-locker-media' and (storage.foldername(name))[1]=(select auth.uid()::text));
create policy grupedia_media_remove on storage.objects for delete to authenticated using
 (bucket_id='grupedia-locker-media' and (storage.foldername(name))[1]=(select auth.uid()::text));
commit;
