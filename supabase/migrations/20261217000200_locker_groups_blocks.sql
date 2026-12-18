-- Requires 20261217000100_private_locker.sql. Apply in staging first.
begin;
create table public.grupedia_groups (
 id uuid primary key default gen_random_uuid(),
 name text not null check (char_length(name) between 1 and 120)
);
create table public.grupedia_group_memberships (
 group_id uuid not null references public.grupedia_groups on delete cascade,
 user_id uuid not null references auth.users on delete cascade,
 active boolean not null default true,
 primary key(group_id,user_id)
);
alter table public.grupedia_groups enable row level security;
alter table public.grupedia_group_memberships enable row level security;
revoke all on public.grupedia_groups, public.grupedia_group_memberships from public, anon, authenticated;
-- Managed by trusted backend only until an admin membership workflow is built.
alter table public.grupedia_locker_shares add column group_id uuid references public.grupedia_groups on delete cascade;
-- Existing unscoped shares stop granting access; owners can revoke and reissue them.
create function public.grupedia_locker_group_allowed(p_group uuid, p_owner uuid, p_recipient uuid)
returns boolean language sql stable security definer set search_path = '' as $$
 select coalesce((select auth.uid()) in (p_owner,p_recipient),false)
 and exists (select 1 from public.grupedia_group_memberships where group_id=p_group and user_id=p_owner and active)
 and exists (select 1 from public.grupedia_group_memberships where group_id=p_group and user_id=p_recipient and active);
$$;
revoke all on function public.grupedia_locker_group_allowed(uuid,uuid,uuid) from public, anon, authenticated;
grant execute on function public.grupedia_locker_group_allowed(uuid,uuid,uuid) to authenticated;
grant insert(group_id) on public.grupedia_locker_shares to authenticated;
alter policy locker_share_add on public.grupedia_locker_shares with check (
 owner_id=(select auth.uid()) and group_id is not null
 and public.grupedia_locker_group_allowed(group_id,owner_id,recipient_id));
alter policy locker_share_read on public.grupedia_locker_shares using (
 owner_id=(select auth.uid()) or (recipient_id=(select auth.uid())
 and (expires_at is null or expires_at > now())
 and public.grupedia_locker_group_allowed(group_id,owner_id,recipient_id)));

-- Menu definitions are data; adding a block needs no new column.
create table public.grupedia_locker_block_catalog (
 block_key text primary key check (block_key ~ '^[a-z][a-z0-9_]{0,39}$'),
 label text not null check (char_length(label) between 1 and 80),
 enabled boolean not null default true,
 sort_order integer not null default 0
);
insert into public.grupedia_locker_block_catalog(block_key,label,sort_order) values
 ('journal','Jurnal Pribadi',10),('draft','Draf Karya',20),('memory','Kenangan',30),('capsule','Museum Masa Depan',40);
create table public.grupedia_locker_block_preferences (
 owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 block_key text not null references public.grupedia_locker_block_catalog(block_key),
 hidden boolean not null default false,
 sort_order integer,
 primary key(owner_id,block_key)
);
alter table public.grupedia_locker_block_catalog enable row level security;
alter table public.grupedia_locker_block_preferences enable row level security;
revoke all on public.grupedia_locker_block_catalog, public.grupedia_locker_block_preferences from public, anon, authenticated;
grant select on public.grupedia_locker_block_catalog to authenticated;
grant select,delete on public.grupedia_locker_block_preferences to authenticated;
grant insert(block_key,hidden,sort_order),update(hidden,sort_order) on public.grupedia_locker_block_preferences to authenticated;
create policy locker_catalog_list on public.grupedia_locker_block_catalog for select to authenticated using (enabled);
create policy locker_preferences_own on public.grupedia_locker_block_preferences for all to authenticated using (owner_id=(select auth.uid())) with check (owner_id=(select auth.uid()));
commit;
