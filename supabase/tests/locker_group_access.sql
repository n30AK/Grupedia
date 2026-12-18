-- Pure SQL for Supabase SQL Editor or psql. Run after the migration
-- on a disposable test project; fixture writes roll back.
begin;
insert into auth.users(id) values ('aaaa0000-0000-4000-8000-000000000001'), ('aaaa0000-0000-4000-8000-000000000002');
insert into public.grupedia_groups(id,name) values ('bbbb0000-0000-4000-8000-000000000001','Locker test');
insert into public.grupedia_group_memberships(group_id,user_id) values ('bbbb0000-0000-4000-8000-000000000001','aaaa0000-0000-4000-8000-000000000001'), ('bbbb0000-0000-4000-8000-000000000001','aaaa0000-0000-4000-8000-000000000002');
set local role authenticated;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
insert into public.grupedia_locker_items(title,body) values ('locker-test','private fixture');
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Unshared item visible'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
insert into public.grupedia_locker_shares(group_id,item_id,recipient_id) select 'bbbb0000-0000-4000-8000-000000000001',id, 'aaaa0000-0000-4000-8000-000000000002'::uuid from public.grupedia_locker_items where title='locker-test' and owner_id=auth.uid();
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if not exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Shared item not visible'; end if;
 update public.grupedia_locker_items set body='changed' where title='locker-test';
 if found then raise exception 'Recipient modified item'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
delete from public.grupedia_locker_shares where recipient_id='aaaa0000-0000-4000-8000-000000000002';
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Revoked item visible'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
insert into public.grupedia_locker_shares(group_id,item_id,recipient_id,expires_at)
select 'bbbb0000-0000-4000-8000-000000000001',id,'aaaa0000-0000-4000-8000-000000000002'::uuid,now()-interval '1 minute'
from public.grupedia_locker_items where title='locker-test' and owner_id=auth.uid();
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Expired share still grants access'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
delete from public.grupedia_locker_shares where recipient_id='aaaa0000-0000-4000-8000-000000000002';
update public.grupedia_locker_items set kind='capsule', opens_at=now()+interval '1 day' where title='locker-test';
insert into public.grupedia_locker_shares(group_id,item_id,recipient_id)
select 'bbbb0000-0000-4000-8000-000000000001',id,'aaaa0000-0000-4000-8000-000000000002'::uuid from public.grupedia_locker_items where title='locker-test' and owner_id=auth.uid();
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Unopened capsule visible'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
update public.grupedia_locker_items set opens_at=now()-interval '1 minute' where title='locker-test';
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000002',true);
do $$ begin
 if not exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Opened capsule not visible'; end if;
end $$;
reset role;
update public.grupedia_group_memberships set active=false where user_id='aaaa0000-0000-4000-8000-000000000002';
set local role authenticated;
do $$ begin
 if exists(select 1 from public.grupedia_locker_items where title='locker-test') then raise exception 'Inactive member still has access'; end if;
end $$;
select set_config('request.jwt.claim.sub','aaaa0000-0000-4000-8000-000000000001',true);
delete from public.grupedia_locker_shares where recipient_id='aaaa0000-0000-4000-8000-000000000002';
do $$ begin
 begin
  insert into public.grupedia_locker_shares(group_id,item_id,recipient_id)
  select 'bbbb0000-0000-4000-8000-000000000001',id,'aaaa0000-0000-4000-8000-000000000002' from public.grupedia_locker_items where title='locker-test';
  raise exception 'Share to inactive member accepted';
 exception when insufficient_privilege then null;
 end;
end $$;
select 'LULUS: privasi Locker dan keanggotaan aktif' as hasil;
rollback;
