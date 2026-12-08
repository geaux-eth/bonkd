-- v79 (user, Dec 8): achievements belong to the player's account (one Nibble This member = one profile), not to a device.
-- The server now keeps every waffle kind caught and every day played per profile; my_badges / claim_badge decide
-- CONNOISSEUR, STREAKER and WAFFLEMONGER (was MILLIONAIRE: 1,000,000 -> 500,000 caught; id stays 'millionaire').

create table if not exists public.bonkd_kinds (player uuid not null, kind text not null, at timestamptz not null default now(), primary key (player, kind));
create table if not exists public.bonkd_days (player uuid not null, day date not null, primary key (player, day));
alter table public.bonkd_kinds enable row level security;
alter table public.bonkd_days enable row level security;
revoke all on public.bonkd_kinds, public.bonkd_days from anon, authenticated;

-- the kinds CONNOISSEUR needs (all ten)
create or replace function public.bonkd_all_kinds() returns text[] language sql immutable as $$
  select array['plain','chicken','report','unicorn','ring','refund','tree','barrow','truck','lotto'] $$;

create or replace function public.bonkd_note(p_pid uuid, p_counts jsonb) returns void
language plpgsql security definer set search_path to 'public' as $$
begin
  insert into public.bonkd_kinds (player, kind)
    select p_pid, key from jsonb_each_text(coalesce(p_counts, '{}'::jsonb))
     where key = any(public.bonkd_all_kinds()) and value::int > 0
  on conflict do nothing;
  insert into public.bonkd_days (player, day) values (p_pid, (now() at time zone 'utc')::date) on conflict do nothing;
end $$;
revoke all on function public.bonkd_note(uuid, jsonb) from public, anon, authenticated;

create or replace function public.mark_day() returns void
language plpgsql security definer set search_path to 'public' as $$
begin
  if auth.uid() is null then return; end if;
  insert into public.bonkd_days (player, day) values (public.bonkd_me(), (now() at time zone 'utc')::date) on conflict do nothing;
end $$;
grant execute on function public.mark_day() to anon, authenticated;

-- longest run of days in a row
create or replace function public.bonkd_streak(p_pid uuid) returns int
language sql stable security definer set search_path to 'public' as $$
  select coalesce(max(n), 0)::int from (
    select count(*) n from (select day, day - (row_number() over (order by day))::int g from public.bonkd_days where player = p_pid) d group by g) s $$;
revoke all on function public.bonkd_streak(uuid) from public, anon, authenticated;

create or replace function public.bonkd_has_badge(p_pid uuid, p_badge text) returns boolean
language sql stable security definer set search_path to 'public' as $$
  select case p_badge
    when 'connoisseur' then (select count(*) from public.bonkd_kinds where player = p_pid and kind = any(public.bonkd_all_kinds())) >= cardinality(public.bonkd_all_kinds())
    when 'streaker' then public.bonkd_streak(p_pid) >= 10
    when 'millionaire' then coalesce((select waffles from public.waffle_board where id = p_pid), 0) >= 500000
    when 'grumblemax' then true
    else false end $$;
revoke all on function public.bonkd_has_badge(uuid, text) from public, anon, authenticated;

create or replace function public.my_badges()
returns jsonb language sql stable security definer set search_path to 'public' as $function$
  select coalesce(jsonb_agg(distinct b), '[]'::jsonb) from (
    select case when key like 'bonkless:%' then 'bonkless' when key like 'ultra:%' then 'ultra-bonkless' else substr(key, 7) end b
      from public.bonkd_rewards where player = public.bonkd_me() and (key like 'bonkless:%' or key like 'ultra:%' or key like 'badge:%')
    union select 'bonkless' from public.level_progress where player = public.bonkd_me() and bonkless_at is not null
    union select 'grumblemax' from public.waffle_board where id = public.bonkd_me() and cleared_at is not null
    union select x from unnest(array['connoisseur','streaker','millionaire']) x where public.bonkd_has_badge(public.bonkd_me(), x)
  ) s;
$function$;

create or replace function public.claim_badge(p_badge text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare pid uuid; r public.waffle_board; amt bigint; n bigint := 0;
  prices jsonb := '{"connoisseur":5000,"streaker":5000,"explorer":2500,"grumblemax":10000,"millionaire":10000}';
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  if not (prices ? p_badge) then return jsonb_build_object('ok', false, 'reason', 'bad_badge'); end if;
  insert into public.waffle_board (id) values (pid) on conflict (id) do nothing;
  if p_badge = 'explorer' then return jsonb_build_object('ok', false, 'reason', 'not_yet'); end if;
  if p_badge in ('connoisseur','streaker','millionaire') and not public.bonkd_has_badge(pid, p_badge)
     and not exists (select 1 from public.bonkd_rewards where player = pid and key = 'badge:' || p_badge) then
    return jsonb_build_object('ok', false, 'reason', 'not_yet');
  end if;
  select * into r from public.waffle_board where id = pid;
  if p_badge = 'grumblemax' and r.cleared_at is null then update public.waffle_board set cleared_at = now() where id = pid; end if;
  amt := (prices->>p_badge)::bigint;
  n := public.bonkd_pay(pid, 'badge:' || p_badge, amt);
  select * into r from public.waffle_board where id = pid;
  return jsonb_build_object('ok', true, 'paid', n, 'wallet', r.waffles + r.bought + r.bonus - r.spent);
end $function$;

-- kinds and days follow a profile when it is poured into another (Nibble This link, email sign-in, move codes)
create or replace function public.bonkd_move_marks(p_src uuid, p_dst uuid) returns void
language sql security definer set search_path to 'public' as $$
  insert into public.bonkd_kinds (player, kind, at) select p_dst, kind, at from public.bonkd_kinds where player = p_src on conflict do nothing;
  delete from public.bonkd_kinds where player = p_src;
  insert into public.bonkd_days (player, day) select p_dst, day from public.bonkd_days where player = p_src on conflict do nothing;
  delete from public.bonkd_days where player = p_src;
$$;
revoke all on function public.bonkd_move_marks(uuid, uuid) from public, anon, authenticated;

do $$
declare f text; d text; n int;
begin
  -- note kinds + day on every payout
  foreach f in array array['public.bank_waffles(jsonb,integer,integer,text)','public.bank_replay(jsonb,integer,integer,text)','public.submit_run(jsonb,integer,integer,text)'] loop
    d := pg_get_functiondef(f::regprocedure);
    n := (length(d) - length(replace(d, 'total := round(total * public.bonkd_mult(p_mode, pid));', ''))) / length('total := round(total * public.bonkd_mult(p_mode, pid));');
    if n <> 1 then raise exception 'anchor not found once in % (%)', f, n; end if;
    execute replace(d, 'total := round(total * public.bonkd_mult(p_mode, pid));', 'perform public.bonkd_note(pid, p_counts);
  total := round(total * public.bonkd_mult(p_mode, pid));');
  end loop;
  -- move marks when profiles merge
  d := pg_get_functiondef('public.bonkd_absorb(uuid,uuid)'::regprocedure);
  if position('update public.profile_devices set profile = p_dst where profile = p_src;' in d) = 0 then raise exception 'absorb anchor'; end if;
  execute replace(d, 'update public.profile_devices set profile = p_dst where profile = p_src;', 'perform public.bonkd_move_marks(p_src, p_dst);
  update public.profile_devices set profile = p_dst where profile = p_src;');
  d := pg_get_functiondef('public.absorb_merge(text)'::regprocedure);
  if position('update public.profile_devices set profile = me where profile = src.id;' in d) = 0 then raise exception 'merge anchor'; end if;
  execute replace(d, 'update public.profile_devices set profile = me where profile = src.id;', 'perform public.bonkd_move_marks(src.id, me);
  update public.profile_devices set profile = me where profile = src.id;');
end $$;

-- backfill from the event log (each event's player mapped to the profile it belongs to now)
with ev as (
  select coalesce((select d.profile from public.profile_devices d where d.device = e.player), e.player) pid, e.k, (e.at at time zone 'utc')::date day, e.ev
    from public.bonkd_events e where e.player is not null)
insert into public.bonkd_kinds (player, kind) select distinct pid, k from ev where ev = 'waffle' and k = any(public.bonkd_all_kinds()) on conflict do nothing;
with ev as (
  select coalesce((select d.profile from public.profile_devices d where d.device = e.player), e.player) pid, (e.at at time zone 'utc')::date day
    from public.bonkd_events e where e.player is not null and e.ev in ('run_start','level_clear','session'))
insert into public.bonkd_days (player, day) select distinct pid, day from ev on conflict do nothing;
