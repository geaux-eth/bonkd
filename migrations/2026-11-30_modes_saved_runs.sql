-- v73: play modes (Lightly Toasted / Golden Brown / Burnt to a Crisp / secret Charcoal) and saved runs (Continue)
-- Waffle multipliers are applied on the server: toasted .5, golden 1, burnt 1.5, charcoal 2 (charcoal only after
-- beating GRUMBLEMAX on Burnt or Charcoal; otherwise it pays like Burnt). p_mode defaults to golden, so older
-- clients that don't send it keep working unchanged.

alter table public.waffle_board add column if not exists burnt_cleared_at timestamptz;

create or replace function public.bonkd_mult(p_mode text, pid uuid) returns numeric
language sql stable security definer set search_path to 'public' as $$
  select case coalesce(p_mode, 'golden')
    when 'toasted' then 0.5
    when 'burnt' then 1.5
    when 'charcoal' then case when exists (select 1 from public.waffle_board where id = pid and burnt_cleared_at is not null) then 2.0 else 1.5 end
    else 1.0 end;
$$;
revoke all on function public.bonkd_mult(text, uuid) from public, anon, authenticated;

drop function if exists public.bank_waffles(jsonb, integer, integer);
create function public.bank_waffles(p_counts jsonb, p_level integer, p_seconds integer, p_mode text default 'golden')
 returns waffle_board language plpgsql security definer set search_path to 'public' as $function$
declare
  uid uuid := auth.uid(); pid uuid;
  vals jsonb := '{"plain":5,"chicken":25,"report":100,"unicorn":250,"ring":1000,"refund":500,"tree":5000,"barrow":2000,"truck":10000,"lotto":25000}';
  k text; n int; total bigint := 0; plain_n int := 0; special_n int := 0; cleared int; r public.waffle_board;
begin
  if uid is null then raise exception 'not signed in'; end if;
  pid := public.bonkd_me();
  if p_level is null or p_level < 1 or p_level > 500 then raise exception 'level out of range'; end if;
  if p_seconds is null or p_seconds < 0 or p_seconds > 14400 then raise exception 'time out of range'; end if;
  cleared := p_level;
  if p_seconds < (cleared - 1) * 8 then raise exception 'too fast'; end if;
  for k, n in select key, value::int from jsonb_each_text(coalesce(p_counts, '{}'::jsonb)) loop
    if not (vals ? k) or n < 0 or n > 1000 then raise exception 'unknown waffle'; end if;
    total := total + n * (vals->>k)::int;
    if k = 'plain' then plain_n := n; else special_n := special_n + n; end if;
  end loop;
  if plain_n > cleared * 5 + p_seconds / 5 + 1 then raise exception 'too many waffles'; end if;
  if special_n > cleared * 2 + p_seconds / 30 + 1 then raise exception 'too many special waffles'; end if;
  if coalesce((p_counts->>'lotto')::int, 0) > 1 + special_n / 40 then raise exception 'too lucky'; end if;
  if coalesce((p_counts->>'truck')::int, 0) > 1 + special_n / 10 then raise exception 'too lucky'; end if;
  total := round(total * public.bonkd_mult(p_mode, pid));
  insert into public.waffle_board as b (id, waffles, best, runs, updated_at) values (pid, total, p_level, 0, now())
  on conflict (id) do update set waffles = b.waffles + excluded.waffles, best = greatest(b.best, excluded.best), updated_at = now()
  returning * into r;
  return r;
end; $function$;

drop function if exists public.submit_run(jsonb, integer, integer);
create function public.submit_run(p_counts jsonb, p_level integer, p_seconds integer, p_mode text default 'golden')
 returns waffle_board language plpgsql security definer set search_path to 'public' as $function$
declare
  uid uuid := auth.uid(); pid uuid;
  vals jsonb := '{"plain":5,"chicken":25,"report":100,"unicorn":250,"ring":1000,"refund":500,"tree":5000,"barrow":2000,"truck":10000,"lotto":25000}';
  k text; n int; total bigint := 0; plain_n int := 0; special_n int := 0; cleared int; r public.waffle_board;
begin
  if uid is null then raise exception 'not signed in'; end if;
  pid := public.bonkd_me();
  if p_level is null or p_level < 1 or p_level > 500 then raise exception 'level out of range'; end if;
  if p_seconds is null or p_seconds < 0 or p_seconds > 14400 then raise exception 'time out of range'; end if;
  cleared := p_level - 1;
  if p_seconds < cleared * 8 then raise exception 'too fast'; end if;
  for k, n in select key, value::int from jsonb_each_text(coalesce(p_counts, '{}'::jsonb)) loop
    if not (vals ? k) or n < 0 or n > 1000 then raise exception 'unknown waffle'; end if;
    total := total + n * (vals->>k)::int;
    if k = 'plain' then plain_n := n; else special_n := special_n + n; end if;
  end loop;
  if plain_n > cleared * 5 + p_seconds / 5 + 1 then raise exception 'too many waffles'; end if;
  if special_n > cleared * 2 + p_seconds / 30 + 1 then raise exception 'too many special waffles'; end if;
  if coalesce((p_counts->>'lotto')::int, 0) > 1 + special_n / 40 then raise exception 'too lucky'; end if;
  if coalesce((p_counts->>'truck')::int, 0) > 1 + special_n / 10 then raise exception 'too lucky'; end if;
  total := round(total * public.bonkd_mult(p_mode, pid));
  select * into r from public.waffle_board where id = pid for update;
  if found and r.last_run_at > now() - interval '10 seconds' then raise exception 'slow down'; end if;
  insert into public.waffle_board as b (id, waffles, best, runs, last_run_at, updated_at) values (pid, total, p_level, 1, now(), now())
  on conflict (id) do update set waffles = b.waffles + excluded.waffles, best = greatest(b.best, excluded.best),
    runs = b.runs + 1, last_run_at = now(), updated_at = now()
  returning * into r;
  insert into public.waffle_runs (player, waffles, level) values (pid, total, p_level);
  return r;
end; $function$;

drop function if exists public.bank_replay(jsonb, integer, integer);
create function public.bank_replay(p_counts jsonb, p_level integer, p_seconds integer, p_mode text default 'golden')
 returns waffle_board language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid;
  vals jsonb := '{"plain":5,"chicken":25,"report":100,"unicorn":250,"ring":1000,"refund":500,"tree":5000,"barrow":2000,"truck":10000,"lotto":25000}';
  k text; n int; total bigint := 0; plain_n int := 0; special_n int := 0; reached int; r public.waffle_board;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  pid := public.bonkd_me();
  if p_level is null or p_level < 1 or p_level > 31 then raise exception 'level out of range'; end if;
  if p_seconds is null or p_seconds < 0 or p_seconds > 3600 then raise exception 'time out of range'; end if;
  select greatest(coalesce(b.best, 0), coalesce((select max(level) from public.level_progress where player = pid), 0) + 1,
                  case when b.cleared_at is not null then 31 else 0 end)
    into reached from public.waffle_board b where b.id = pid;
  if coalesce(reached, 0) < p_level then raise exception 'level not reached'; end if;
  for k, n in select key, value::int from jsonb_each_text(coalesce(p_counts, '{}'::jsonb)) loop
    if not (vals ? k) or n < 0 or n > 400 then raise exception 'unknown waffle'; end if;
    total := total + n * (vals->>k)::int;
    if k = 'plain' then plain_n := n; else special_n := special_n + n; end if;
  end loop;
  if plain_n > 15 + p_seconds / 5 then raise exception 'too many waffles'; end if;
  if special_n > 6 + p_seconds / 30 then raise exception 'too many special waffles'; end if;
  if coalesce((p_counts->>'lotto')::int, 0) > 1 then raise exception 'too lucky'; end if;
  if coalesce((p_counts->>'truck')::int, 0) > 1 then raise exception 'too lucky'; end if;
  total := round(total * public.bonkd_mult(p_mode, pid));
  update public.waffle_board set waffles = waffles + total, updated_at = now() where id = pid returning * into r;
  return r;
end; $function$;

-- BONKLESS / ULTRA BONKLESS only count on Golden Brown or harder: a Lightly Toasted clear records the level but never a bonkless
drop function if exists public.record_level(integer, integer, integer);
create function public.record_level(p_level integer, p_bonks integer, p_seconds integer, p_mode text default 'golden')
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid; r public.waffle_board; setting int; paid bigint := 0; got jsonb := '[]'::jsonb; n bigint; maxlv int; all5 int; clean boolean;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  if p_level is null or p_level < 1 or p_level > 31 then return jsonb_build_object('ok', false, 'reason', 'bad_level'); end if;
  if p_bonks is null or p_bonks < 0 or p_bonks > 99 then return jsonb_build_object('ok', false, 'reason', 'bad_bonks'); end if;
  if p_seconds is null or p_seconds < 8 then return jsonb_build_object('ok', false, 'reason', 'too_fast'); end if;
  clean := p_bonks = 0 and coalesce(p_mode, 'golden') <> 'toasted';
  insert into public.waffle_board (id) values (pid) on conflict (id) do nothing;
  select coalesce(max(level), 0) into maxlv from public.level_progress where player = pid;
  select * into r from public.waffle_board where id = pid;
  if p_level > greatest(maxlv, coalesce(r.best, 0)) + 1 then return jsonb_build_object('ok', false, 'reason', 'not_reached'); end if;
  insert into public.level_progress as lp (player, level, clears, best_bonks, bonkless_at)
  values (pid, p_level, 1, case when coalesce(p_mode, 'golden') = 'toasted' then greatest(p_bonks, 1) else p_bonks end, case when clean then now() end)
  on conflict (player, level) do update
    set clears = lp.clears + 1, best_bonks = least(lp.best_bonks, excluded.best_bonks),
        bonkless_at = coalesce(lp.bonkless_at, excluded.bonkless_at);
  if clean then
    setting := case when p_level = 31 then 7 else (p_level - 1) / 5 + 1 end;
    n := public.bonkd_pay(pid, 'bonkless:' || p_level, case when p_level = 31 then 1000 else 100 * setting end);
    if n > 0 then paid := paid + n; got := got || jsonb_build_object('key', 'bonkless', 'level', p_level, 'amount', n); end if;
    if p_level <= 30 then
      select count(*) into all5 from public.level_progress
       where player = pid and bonkless_at is not null and level between (setting - 1) * 5 + 1 and setting * 5;
      if all5 = 5 then
        n := public.bonkd_pay(pid, 'ultra:' || setting, 1000 * setting);
        if n > 0 then paid := paid + n; got := got || jsonb_build_object('key', 'ultra-bonkless', 'setting', setting, 'amount', n); end if;
      end if;
    end if;
  end if;
  select * into r from public.waffle_board where id = pid;
  return jsonb_build_object('ok', true, 'paid', paid, 'got', got, 'wallet', r.waffles + r.bought + r.bonus - r.spent);
end $function$;

-- beating GRUMBLEMAX on Burnt to a Crisp (or Charcoal) unlocks Charcoal
drop function if exists public.mark_cleared();
create function public.mark_cleared(p_mode text default 'golden') returns jsonb
language plpgsql security definer set search_path to 'public' as $function$
declare pid uuid;
begin
  if auth.uid() is null then return jsonb_build_object('ok', false, 'reason', 'signed_out'); end if;
  pid := public.bonkd_me();
  insert into public.waffle_board (id) values (pid) on conflict (id) do nothing;
  update public.waffle_board set cleared_at = coalesce(cleared_at, now()),
    burnt_cleared_at = case when p_mode in ('burnt', 'charcoal') then coalesce(burnt_cleared_at, now()) else burnt_cleared_at end,
    updated_at = now() where id = pid;
  return jsonb_build_object('ok', true);
end $function$;

-- saved runs (Continue): one per profile, good for 12 hours
create table if not exists public.run_saves (player uuid primary key, data jsonb not null, saved_at timestamptz not null default now());
alter table public.run_saves enable row level security;

create or replace function public.save_run(p_data jsonb) returns jsonb
language plpgsql security definer set search_path to 'public' as $$
begin
  if auth.uid() is null then return jsonb_build_object('ok', false); end if;
  if octet_length(p_data::text) > 8000 then return jsonb_build_object('ok', false, 'reason', 'too_big'); end if;
  insert into public.run_saves (player, data, saved_at) values (public.bonkd_me(), p_data, now())
  on conflict (player) do update set data = excluded.data, saved_at = now();
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.my_run() returns jsonb
language sql stable security definer set search_path to 'public' as $$
  select coalesce((select data from public.run_saves where player = public.bonkd_me() and saved_at > now() - interval '12 hours'), 'null'::jsonb);
$$;

create or replace function public.clear_run() returns jsonb
language plpgsql security definer set search_path to 'public' as $$
begin
  if auth.uid() is null then return jsonb_build_object('ok', false); end if;
  delete from public.run_saves where player = public.bonkd_me();
  return jsonb_build_object('ok', true);
end $$;

-- my_profile also reports whether Charcoal is unlocked
create or replace function public.my_profile()
 returns jsonb language sql stable security definer set search_path to 'public' as $function$
  select coalesce(
    (select jsonb_build_object('id', b.id, 'nick', b.nick, 'pfp', b.pfp, 'waffles', b.waffles, 'best', b.best, 'runs', b.runs,
                               'wallet', b.waffles + b.bought + b.bonus - b.spent, 'bought', b.bought, 'bonus', b.bonus, 'owned', to_jsonb(b.owned),
                               'lives', b.lives,
                               'lives_today', (select count(*) from unnest(b.life_buys) x where x > now() - interval '24 hours'),
                               'lives_next', (select min(x) + interval '24 hours' from unnest(b.life_buys) x where x > now() - interval '24 hours'),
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

revoke all on function public.bank_waffles(jsonb, integer, integer, text) from public, anon;
revoke all on function public.submit_run(jsonb, integer, integer, text) from public, anon;
revoke all on function public.bank_replay(jsonb, integer, integer, text) from public, anon;
revoke all on function public.record_level(integer, integer, integer, text) from public, anon;
revoke all on function public.mark_cleared(text) from public, anon;
revoke all on function public.save_run(jsonb) from public, anon;
revoke all on function public.my_run() from public, anon;
revoke all on function public.clear_run() from public, anon;
grant execute on function public.bank_waffles(jsonb, integer, integer, text) to authenticated;
grant execute on function public.submit_run(jsonb, integer, integer, text) to authenticated;
grant execute on function public.bank_replay(jsonb, integer, integer, text) to authenticated;
grant execute on function public.record_level(integer, integer, integer, text) to authenticated;
grant execute on function public.mark_cleared(text) to authenticated;
grant execute on function public.save_run(jsonb) to authenticated;
grant execute on function public.my_run() to authenticated;
grant execute on function public.clear_run() to authenticated;
