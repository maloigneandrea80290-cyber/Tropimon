begin;
create table public.tropimon_market(
 id bigint generated always as identity primary key,
 seller uuid not null references auth.users,
 vendor text not null check(vendor ~ '^[A-Za-z0-9_]{3,16}$'),
 item text not null check(length(trim(item)) between 1 and 60),
 category int not null check(category between 1 and 6),
 qty int not null check(qty between 1 and 9999),
 price int not null check(price between 1 and 999999999),
 buyer uuid references auth.users, customer text check(customer ~ '^[A-Za-z0-9_]{3,16}$'),
 check((buyer is null)=(customer is null) and buyer is distinct from seller));
alter table public.tropimon_market enable row level security;
revoke all on public.tropimon_market from public,anon,authenticated;
grant select on public.tropimon_market to anon,authenticated;
grant insert(seller,vendor,item,category,qty,price) on public.tropimon_market to authenticated;
create policy visible on public.tropimon_market for select using(buyer is null or auth.uid() in (seller,buyer));
create policy publication on public.tropimon_market for insert to authenticated with check(seller=auth.uid() and buyer is null);
create function public.tropimon_action(lot bigint,op text,nick text) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();
begin
 if u is null then raise exception 'Connexion requise'; end if;
 if op='reserve' then
 update public.tropimon_market set buyer=u,customer=nick where id=lot and buyer is null and seller<>u;
 elsif op='cancel' then
 update public.tropimon_market set buyer=null,customer=null where id=lot and buyer is not null and u in (seller,buyer);
 elsif op in ('done','remove') then
 delete from public.tropimon_market where seller=u and id=lot and (buyer is null)=(op='remove');
 else raise exception 'Action inconnue'; end if;
 if not found then raise exception 'Lot indisponible'; end if;
end $$;
revoke all on function public.tropimon_action(bigint,text,text) from public,anon;
grant execute on function public.tropimon_action(bigint,text,text) to authenticated;
commit;
