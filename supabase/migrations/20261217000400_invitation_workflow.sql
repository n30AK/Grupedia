-- Apply on staging after the Locker group migration.
begin;
create table public.grupedia_group_admins (
 group_id uuid not null, user_id uuid not null, primary key(group_id,user_id),
 foreign key(group_id,user_id) references public.grupedia_group_memberships(group_id,user_id) on delete cascade
);
alter table public.grupedia_group_admins enable row level security;
revoke all on public.grupedia_group_admins from public,anon,authenticated;
create table public.grupedia_invitations (
 id uuid primary key default gen_random_uuid(), group_id uuid not null references public.grupedia_groups on delete cascade,
 owner_id uuid not null default auth.uid() references auth.users on delete cascade,
 theme text not null check(theme in ('botani','batik','confetti','minimal','biru')),
 event_type text not null check(char_length(event_type) between 1 and 60),
 title text not null check(char_length(btrim(title)) between 1 and 90),
 host text not null default '' check(char_length(host)<=100),
 event_at timestamptz not null, zone text not null check(zone in ('WIB','WITA','WIT')),
 venue text not null check(char_length(btrim(venue)) between 1 and 180),
 message text not null default '' check(char_length(message)<=600),
 state text not null default 'submitted' check(state in ('submitted','approved','returned','revoked')),
 review_reason text, reviewed_by uuid references auth.users on delete set null,
 reviewed_at timestamptz, public_token uuid unique, created_at timestamptz not null default now()
);
alter table public.grupedia_invitations enable row level security;
revoke all on public.grupedia_invitations from public,anon,authenticated;
grant select on public.grupedia_invitations to authenticated;
grant insert(group_id,theme,event_type,title,host,event_at,zone,venue,message) on public.grupedia_invitations to authenticated;
create function public.grupedia_invite_role(g uuid, needs_admin boolean)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.grupedia_group_memberships m where m.group_id=g and m.user_id=(select auth.uid()) and m.active and
 (not needs_admin or exists(select 1 from public.grupedia_group_admins a where a.group_id=m.group_id and a.user_id=m.user_id)));
$$;
revoke all on function public.grupedia_invite_role(uuid,boolean) from public,anon,authenticated;
grant execute on function public.grupedia_invite_role(uuid,boolean) to authenticated;
create policy invite_submit on public.grupedia_invitations for insert to authenticated with check(owner_id=(select auth.uid()) and state='submitted' and public.grupedia_invite_role(group_id,false));
create policy invite_read on public.grupedia_invitations for select to authenticated using((owner_id=(select auth.uid()) and public.grupedia_invite_role(group_id,false)) or public.grupedia_invite_role(group_id,true));
create function public.grupedia_review_invite(invite_id uuid, decision text, reason text default null)
returns void language plpgsql security definer set search_path='' as $$
begin
 if decision is null or decision not in ('approved','returned','revoked') or char_length(coalesce(reason,''))>300 or (decision='returned' and nullif(btrim(reason),'') is null) then raise exception 'Invalid decision or reason'; end if;
 update public.grupedia_invitations i set state=decision,review_reason=nullif(btrim(reason),''),reviewed_at=now(),reviewed_by=auth.uid(),public_token=case when decision='approved' then gen_random_uuid() else null end
 where i.id=invite_id and public.grupedia_invite_role(i.group_id,true) and ((i.state='submitted' and decision in ('approved','returned')) or (i.state='approved' and decision='revoked'));
 if not found then raise exception 'Invitation unavailable for this action' using errcode='42501'; end if;
end $$;
revoke all on function public.grupedia_review_invite(uuid,text,text) from public,anon,authenticated;
grant execute on function public.grupedia_review_invite(uuid,text,text) to authenticated;
create function public.grupedia_public_invite(token uuid)
returns table(theme text,event_type text,title text,host text,event_at timestamptz,zone text,venue text,message text)
language sql stable security definer set search_path='' as $$
 select i.theme,i.event_type,i.title,i.host,i.event_at,i.zone,i.venue,i.message from public.grupedia_invitations i where i.public_token=token and i.state='approved';
$$;
revoke all on function public.grupedia_public_invite(uuid) from public,anon,authenticated;
grant execute on function public.grupedia_public_invite(uuid) to anon,authenticated;
commit;
