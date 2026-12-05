-- APPLIED Dec 5 2026 (user: "Make everything live").
-- User, Dec 1: bought lives expire at the daily reset (midnight GMT), so holding Nibbles is the real bonus.
-- The 10-a-day buy limit also follows the GMT day (was a rolling 24 hours).
alter table public.waffle_board add column if not exists lives_day date;
-- lives bought before the switch count as today's, so they last until tonight's reset instead of vanishing now
update public.waffle_board set lives_day = (now() at time zone 'utc')::date where lives > 0 and lives_day is null;

create or replace function public.buy_life()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid; r public.waffle_board; today date := (now() at time zone 'utc')::date;
  midnight timestamptz := (today::timestamp at time zone 'utc'); nxt timestamptz := ((today + 1)::timestamp at time zone 'utc');
  recent int; price constant bigint := 1000; cap constant int := 10;   -- price becomes 2,500 with the economy reset
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  select * into r from public.waffle_board where id = pid for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', 0, 'lives', 0, 'today', 0); end if;
  if r.lives_day is distinct from today then r.lives := 0; end if;
  select count(*) into recent from unnest(r.life_buys) b where b >= midnight;
  if recent >= cap then
    return jsonb_build_object('ok', false, 'reason', 'limit', 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'today', recent, 'next', nxt);
  end if;
  if r.waffles + r.bought + r.bonus - r.spent < price then
    return jsonb_build_object('ok', false, 'reason', 'not_enough', 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'today', recent, 'next', nxt);
  end if;
  update public.waffle_board
     set spent = spent + price, lives = r.lives + 1, lives_day = today, updated_at = now(),
         life_buys = array_append(array(select b from unnest(life_buys) b where b >= midnight), now())
   where id = pid returning * into r;
  return jsonb_build_object('ok', true, 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'today', recent + 1, 'next', nxt);
end $function$;

create or replace function public.use_life()
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare pid uuid; r public.waffle_board; today date := (now() at time zone 'utc')::date;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  update public.waffle_board set lives = lives - 1, updated_at = now()
   where id = pid and lives > 0 and lives_day = today returning * into r;
  if not found then return jsonb_build_object('ok', false, 'reason', 'none', 'lives', 0); end if;
  return jsonb_build_object('ok', true, 'lives', r.lives);
end $function$;

create or replace function public.my_profile()
returns jsonb language sql stable security definer set search_path to 'public' as $function$
  select coalesce(
    (select jsonb_build_object('id', b.id, 'nick', b.nick, 'pfp', b.pfp, 'waffles', b.waffles, 'best', b.best, 'runs', b.runs,
                               'wallet', b.waffles + b.bought + b.bonus - b.spent, 'bought', b.bought, 'bonus', b.bonus, 'owned', to_jsonb(b.owned),
                               'lives', case when b.lives_day = (now() at time zone 'utc')::date then b.lives else 0 end,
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
