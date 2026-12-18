-- APPLIED Dec 18 as migration "milk_cookies_store_item": buy_item gains milk (20,000) and refuses it after Jan 7 2027 UTC.
CREATE OR REPLACE FUNCTION public.buy_item(p_item text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  pid uuid;
  prices jsonb := '{"ivy":2500,"porcu":5000,"beam":10000,"beans":15000,"milk":20000}';
  price bigint;
  r public.waffle_board;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  if not (prices ? p_item) then return jsonb_build_object('ok', false, 'reason', 'bad_item'); end if;
  -- Milk & Cookies is on sale only through Jan 6 2027 (owned forever once bought)
  if p_item = 'milk' and now() >= timestamptz '2027-01-07 00:00:00+00' then return jsonb_build_object('ok', false, 'reason', 'off_sale'); end if;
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
