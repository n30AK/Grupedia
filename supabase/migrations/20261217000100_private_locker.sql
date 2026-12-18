-- Text-only Locker foundation; media storage is a separate migration.
begin;
create table public.grupedia_locker_items (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 title text not null check (char_length(title) between 1 and 160),
 body text not null default '' check (char_length(body) <= 30000),
 kind text not null default 'journal' check (kind in ('journal','draft','memory','capsule')),
 opens_at timestamptz,
 created_at timestamptz not null default now(),
 unique(id, owner_id)
);
create table public.grupedia_locker_shares (
 item_id uuid not null,
 owner_id uuid not null default auth.uid(),
 recipient_id uuid not null references auth.users(id) on delete cascade,
 expires_at timestamptz,
 primary key(item_id, recipient_id),
 foreign key(item_id, owner_id) references public.grupedia_locker_items(id,owner_id) on delete cascade,
 check(owner_id <> recipient_id)
);
create index on public.grupedia_locker_items(owner_id);
create index on public.grupedia_locker_shares(recipient_id);
alter table public.grupedia_locker_items enable row level security;
alter table public.grupedia_locker_shares enable row level security;
revoke all on public.grupedia_locker_items, public.grupedia_locker_shares from anon, authenticated, public;
grant select, delete on public.grupedia_locker_items, public.grupedia_locker_shares to authenticated;
grant insert(title,body,kind,opens_at), update(title,body,kind,opens_at) on public.grupedia_locker_items to authenticated;
grant insert(item_id,recipient_id,expires_at) on public.grupedia_locker_shares to authenticated;
create policy locker_read on public.grupedia_locker_items for select to authenticated using (
 owner_id = (select auth.uid()) or (
 (opens_at is null or opens_at <= now()) and exists (
 select 1 from public.grupedia_locker_shares s where s.item_id = grupedia_locker_items.id
 and s.recipient_id = (select auth.uid()) and (s.expires_at is null or s.expires_at > now())
 )));
create policy locker_add on public.grupedia_locker_items for insert to authenticated with check (owner_id = (select auth.uid()));
create policy locker_edit on public.grupedia_locker_items for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy locker_remove on public.grupedia_locker_items for delete to authenticated using (owner_id = (select auth.uid()));
create policy locker_share_read on public.grupedia_locker_shares for select to authenticated using (owner_id = (select auth.uid()) or (recipient_id = (select auth.uid()) and (expires_at is null or expires_at > now())));
create policy locker_share_add on public.grupedia_locker_shares for insert to authenticated with check (owner_id = (select auth.uid()));
create policy locker_share_revoke on public.grupedia_locker_shares for delete to authenticated using (owner_id = (select auth.uid()));
commit;
