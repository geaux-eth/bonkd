-- Store prices (user, Dec 18): supers cheaper, lives priced by the game's mode.
-- Ivy 2,500 · Porcu-Popper 5,000 · Booster Beam 10,000 · Mega Beans 15,000 (Milk & Cookies 20,000 joins when it ships).
-- Lives: Lightly Toasted 1,000 · Golden Brown 1,500 · Burnt / Charcoal 2,000 · tournaments 2,000.

create or replace function public.buy_item(p_item text)
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid;
  prices jsonb := '{"ivy":2500,"porcu":5000,"beam":10000,"beans":15000}';
  price bigint;
  r public.waffle_board;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  if not (prices ? p_item) then return jsonb_build_object('ok', false, 'reason', 'bad_item'); end if;
  price := (prices->>p_item)::bigint;
  select * into r from public.waffle_board where id = pid for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', 0); end if;
  if p_item = any(r.owned) then
    return jsonb_build_object('ok', true, 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'owned', to_jsonb(r.owned));
  end if;
  if r.waffles + r.bought + r.bonus - r.spent < price then
    return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', r.waffles + r.bought + r.bonus - r.spent);
  end if;
  update public.waffle_board set spent = spent + price, owned = array_append(owned, p_item), updated_at = now()
   where id = pid returning * into r;
  return jsonb_build_object('ok', true, 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'owned', to_jsonb(r.owned));
end;
$function$;

-- Bought lives only work in the mode they were bought in (user, Dec 18): per-mode counts in lives_m
-- ({"toasted":n,"golden":n,"burnt":n,"charcoal":n,"tour":n}); lives stays the day's total for old clients.
alter table public.waffle_board add column if not exists lives_m jsonb not null default '{}'::jsonb;
-- today's existing bought lives were bought before modes mattered: they become Golden Brown lives
update public.waffle_board set lives_m = jsonb_build_object('golden', lives)
 where lives > 0 and lives_day = (now() at time zone 'utc')::date;

create or replace function public.bonkd_jsum(a jsonb, b jsonb) returns jsonb language sql immutable as $$
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) from (
    select k, sum(v::numeric)::int as v
      from (select key k, value v from jsonb_each_text(coalesce(a,'{}'::jsonb))
            union all select key, value from jsonb_each_text(coalesce(b,'{}'::jsonb))) x
     group by k) y
$$;

create or replace function public.bonkd_lmode(p_mode text) returns text language sql immutable as $$
  select case when p_mode in ('toasted','golden','burnt','charcoal','tour') then p_mode else 'golden' end
$$;

drop function if exists public.buy_life();
create or replace function public.buy_life(p_mode text default 'golden')
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid; r public.waffle_board; today date := (now() at time zone 'utc')::date;
  midnight timestamptz := (today::timestamp at time zone 'utc'); nxt timestamptz := ((today + 1)::timestamp at time zone 'utc');
  recent int; cap constant int := 10; m text := public.bonkd_lmode(p_mode); lm jsonb;
  price bigint := case public.bonkd_lmode(p_mode) when 'toasted' then 1000 when 'burnt' then 2000 when 'charcoal' then 2000 when 'tour' then 2000 else 1500 end;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  select * into r from public.waffle_board where id = pid for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', 0, 'lives', 0, 'lives_m', '{}'::jsonb, 'today', 0); end if;
  if r.lives_day is distinct from today then r.lives := 0; r.lives_m := '{}'::jsonb; end if;
  select count(*) into recent from unnest(r.life_buys) b where b >= midnight;
  if recent >= cap then
    return jsonb_build_object('ok', false, 'reason', 'limit', 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'lives_m', r.lives_m, 'today', recent, 'next', nxt);
  end if;
  if r.waffles + r.bought + r.bonus - r.spent < price then
    return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'lives_m', r.lives_m, 'today', recent, 'next', nxt);
  end if;
  lm := jsonb_set(r.lives_m, array[m], to_jsonb(coalesce((r.lives_m->>m)::int, 0) + 1));
  update public.waffle_board
     set spent = spent + price, lives = r.lives + 1, lives_m = lm, lives_day = today, updated_at = now(),
         life_buys = array_append(array(select b from unnest(life_buys) b where b >= midnight), now())
   where id = pid returning * into r;
  return jsonb_build_object('ok', true, 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'lives_m', r.lives_m, 'today', recent + 1, 'next', nxt, 'price', price);
end $function$;
revoke execute on function public.buy_life(text) from public, anon;
grant execute on function public.buy_life(text) to authenticated;

drop function if exists public.use_life();
create or replace function public.use_life(p_mode text default 'golden')
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare pid uuid; r public.waffle_board; today date := (now() at time zone 'utc')::date; m text := public.bonkd_lmode(p_mode);
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  update public.waffle_board
     set lives = greatest(lives - 1, 0), lives_m = jsonb_set(lives_m, array[m], to_jsonb((lives_m->>m)::int - 1)), updated_at = now()
   where id = pid and lives_day = today and coalesce((lives_m->>m)::int, 0) > 0 returning * into r;
  if not found then return jsonb_build_object('ok', false, 'reason', 'none', 'lives', 0); end if;
  return jsonb_build_object('ok', true, 'lives', r.lives, 'lives_m', r.lives_m);
end $function$;
revoke execute on function public.use_life(text) from public, anon;
grant execute on function public.use_life(text) to authenticated;

create or replace function public.my_profile()
 returns jsonb language sql stable security definer set search_path to 'public' as $function$
  select coalesce(
    (select jsonb_build_object('id', b.id, 'nick', b.nick, 'pfp', b.pfp, 'waffles', b.waffles, 'best', b.best, 'runs', b.runs,
                               'wallet', b.waffles + b.bought + b.bonus - b.spent, 'bought', b.bought, 'bonus', b.bonus, 'owned', to_jsonb(b.owned),
                               'lives', case when b.lives_day = (now() at time zone 'utc')::date then b.lives else 0 end,
                               'lives_m', case when b.lives_day = (now() at time zone 'utc')::date then b.lives_m else '{}'::jsonb end,
                               'lives_today', (select count(*) from unnest(b.life_buys) x where x >= ((now() at time zone 'utc')::date::timestamp at time zone 'utc')),
                               'lives_next', ((((now() at time zone 'utc')::date + 1)::timestamp) at time zone 'utc'),
                               'cleared', b.cleared_at is not null,
                               'charcoal', b.burnt_cleared_at is not null,
                               'devices', 1 + (select count(*) from public.profile_devices d where d.profile = b.id),
                               'legends', coalesce((select jsonb_agg(t.legend order by t.ends_at) from public.tournaments t
                                                     where t.legend is not null
                                                       and exists (select 1 from public.waffle_runs w
                                                                    where w.player = b.id and w.created_at between t.starts_at and t.ends_at)), '[]'::jsonb))
       from public.waffle_board b where b.id = public.bonkd_me()),
    '{}'::jsonb);
$function$;

-- merges keep the per-mode lives
CREATE OR REPLACE FUNCTION public.absorb_merge(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  me uuid; src public.waffle_board; dst public.waffle_board; dup bigint;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  me := public.bonkd_me();
  select * into src from public.waffle_board
   where move_code = upper(trim(coalesce(p_code, ''))) and move_expires > now() for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'bad_code'); end if;
  if src.id = me then return jsonb_build_object('ok', true); end if;
  select * into dst from public.waffle_board where id = me for update;
  if not found then
    insert into public.waffle_board (id, nick, pfp, waffles, best, runs, updated_at)
    values (me, null, src.pfp, 0, 0, 0, now()) returning * into dst;
  end if;
  select coalesce(sum(a.amount), 0) into dup from public.bonkd_rewards a
   where a.player = src.id and exists (select 1 from public.bonkd_rewards b where b.player = me and b.key = a.key);
  update public.waffle_board set nick = null, move_code = null, move_expires = null where id = src.id;
  update public.waffle_board
     set waffles = dst.waffles + src.waffles, best = greatest(dst.best, src.best), runs = dst.runs + src.runs,
         bought = coalesce(dst.bought,0) + coalesce(src.bought,0), spent = coalesce(dst.spent,0) + coalesce(src.spent,0),
         bonus = coalesce(dst.bonus,0) + coalesce(src.bonus,0) - dup,
         lives = coalesce(dst.lives,0) + coalesce(src.lives,0),
         lives_m = public.bonkd_jsum(case when dst.lives_day = (now() at time zone 'utc')::date then dst.lives_m else '{}'::jsonb end, case when src.lives_day = (now() at time zone 'utc')::date then src.lives_m else '{}'::jsonb end), lives_day = greatest(dst.lives_day, src.lives_day),
         owned = array(select distinct x from unnest(coalesce(dst.owned,'{}') || coalesce(src.owned,'{}')) x),
         nick = coalesce(dst.nick, src.nick), pfp = coalesce(dst.pfp, src.pfp),
         cleared_at = coalesce(dst.cleared_at, src.cleared_at),
         updated_at = now()
   where id = me returning * into dst;
  update public.waffle_runs set player = me where player = src.id;
  update public.level_progress lp
     set clears = lp.clears + d.clears, best_bonks = least(lp.best_bonks, d.best_bonks),
         first_clear = least(lp.first_clear, d.first_clear), bonkless_at = coalesce(lp.bonkless_at, d.bonkless_at)
    from public.level_progress d
   where lp.player = me and d.player = src.id and d.level = lp.level;
  update public.level_progress set player = me
   where player = src.id and level not in (select level from public.level_progress where player = me);
  update public.bonkd_rewards set player = me
   where player = src.id and key not in (select key from public.bonkd_rewards where player = me);
  update public.waffle_board set waffles = 0, best = 0, runs = 0, bought = 0, spent = 0, bonus = 0, lives = 0, lives_m = '{}'::jsonb, owned = '{}' where id = src.id;
  perform public.bonkd_move_marks(src.id, me);
  update public.profile_devices set profile = me where profile = src.id;
  insert into public.profile_devices (device, profile) values (src.id, me)
  on conflict (device) do update set profile = excluded.profile, linked_at = now();
  return jsonb_build_object('ok', true, 'nick', dst.nick, 'waffles', dst.waffles);
end $function$;

CREATE OR REPLACE FUNCTION public.bonkd_absorb(p_src uuid, p_dst uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare src public.waffle_board; dst public.waffle_board; dup bigint;
begin
  if p_src = p_dst then return; end if;
  insert into public.waffle_board (id) values (p_dst) on conflict (id) do nothing;
  select * into src from public.waffle_board where id = p_src for update;
  select * into dst from public.waffle_board where id = p_dst for update;
  if src.id is not null then
    select coalesce(sum(a.amount), 0) into dup from public.bonkd_rewards a
     where a.player = p_src and exists (select 1 from public.bonkd_rewards b where b.player = p_dst and b.key = a.key);
    update public.waffle_board set nick = null, move_code = null, move_expires = null where id = p_src;
    update public.waffle_board
       set waffles = dst.waffles + src.waffles, best = greatest(dst.best, src.best), runs = dst.runs + src.runs,
           bought = coalesce(dst.bought,0) + coalesce(src.bought,0), spent = coalesce(dst.spent,0) + coalesce(src.spent,0),
           bonus = coalesce(dst.bonus,0) + coalesce(src.bonus,0) - dup,
           lives = coalesce(dst.lives,0) + coalesce(src.lives,0),
         lives_m = public.bonkd_jsum(case when dst.lives_day = (now() at time zone 'utc')::date then dst.lives_m else '{}'::jsonb end, case when src.lives_day = (now() at time zone 'utc')::date then src.lives_m else '{}'::jsonb end), lives_day = greatest(dst.lives_day, src.lives_day),
           owned = array(select distinct x from unnest(coalesce(dst.owned,'{}') || coalesce(src.owned,'{}')) x),
           nick = coalesce(dst.nick, src.nick), pfp = coalesce(dst.pfp, src.pfp),
           cleared_at = coalesce(dst.cleared_at, src.cleared_at),
           burnt_cleared_at = coalesce(dst.burnt_cleared_at, src.burnt_cleared_at),
           updated_at = now()
     where id = p_dst;
    update public.waffle_runs set player = p_dst where player = p_src;
    update public.level_progress lp
       set clears = lp.clears + d.clears, best_bonks = least(lp.best_bonks, d.best_bonks),
           first_clear = least(lp.first_clear, d.first_clear), bonkless_at = coalesce(lp.bonkless_at, d.bonkless_at)
      from public.level_progress d
     where lp.player = p_dst and d.player = p_src and d.level = lp.level;
    update public.level_progress set player = p_dst
     where player = p_src and level not in (select level from public.level_progress where player = p_dst);
    update public.bonkd_rewards set player = p_dst
     where player = p_src and key not in (select key from public.bonkd_rewards where player = p_dst);
    update public.waffle_board set waffles = 0, best = 0, runs = 0, bought = 0, spent = 0, bonus = 0, lives = 0, lives_m = '{}'::jsonb, owned = '{}' where id = p_src;
  end if;
  perform public.bonkd_move_marks(p_src, p_dst);
  update public.profile_devices set profile = p_dst where profile = p_src;
  insert into public.profile_devices (device, profile) values (p_src, p_dst)
  on conflict (device) do update set profile = excluded.profile, linked_at = now();
  update public.nt_players set profile = p_dst where profile = p_src;
  update public.run_saves set player = p_dst where player = p_src and not exists (select 1 from public.run_saves where player = p_dst);
  delete from public.run_saves where player = p_src;
end $function$;

-- Refund (user): obts bought 3 lives at 2,500 on the hard modes; the new hard-mode price is 2,000, so 3 x 500 back.
update public.waffle_board set spent = spent - 1500, updated_at = now() where nick = 'obts' and spent >= 1500;
