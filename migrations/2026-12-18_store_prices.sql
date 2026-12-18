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

drop function if exists public.buy_life();
create or replace function public.buy_life(p_mode text default 'golden')
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid; r public.waffle_board; today date := (now() at time zone 'utc')::date;
  midnight timestamptz := (today::timestamp at time zone 'utc'); nxt timestamptz := ((today + 1)::timestamp at time zone 'utc');
  recent int; cap constant int := 10;
  price bigint := case p_mode when 'toasted' then 1000 when 'burnt' then 2000 when 'charcoal' then 2000 when 'tour' then 2000 else 1500 end;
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
  return jsonb_build_object('ok', true, 'wallet', r.waffles + r.bought + r.bonus - r.spent, 'lives', r.lives, 'today', recent + 1, 'next', nxt, 'price', price);
end $function$;
revoke execute on function public.buy_life(text) from public, anon;
grant execute on function public.buy_life(text) to authenticated;

-- Refund (user): obts bought 3 lives at 2,500 on the hard modes; the new hard-mode price is 2,000, so 3 x 500 back.
update public.waffle_board set spent = spent - 1500, updated_at = now() where nick = 'obts' and spent >= 1500;
