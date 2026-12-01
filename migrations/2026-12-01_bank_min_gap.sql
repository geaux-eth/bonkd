-- Anti-cheat (user, Dec 1): level-clear payouts at least 6 seconds apart per player.
-- The fastest real clear on record is 8 s of play (levels 2, 7, 9), plus the clear card and the next
-- level's intro, so no honest player ever hits this. A faked "clear" sent sooner is refused; the
-- game keeps those waffles unbanked and they ride along with the next real clear.
alter table public.waffle_board add column if not exists last_bank_at timestamptz;

create or replace function public.bank_waffles(p_counts jsonb, p_level integer, p_seconds integer, p_mode text default 'golden')
returns waffle_board language plpgsql security definer set search_path to 'public' as $function$
declare
  uid uuid := auth.uid(); pid uuid;
  vals jsonb := '{"plain":5,"chicken":25,"report":100,"unicorn":250,"ring":1000,"refund":500,"tree":5000,"barrow":2000,"truck":10000,"lotto":25000}';
  k text; n int; total bigint := 0; plain_n int := 0; special_n int := 0; cleared int; last timestamptz; r public.waffle_board;
begin
  if uid is null then raise exception 'not signed in'; end if;
  pid := public.bonkd_me();
  select last_bank_at into last from public.waffle_board where id = pid for update;
  if last is not null and last > now() - interval '6 seconds' then raise exception 'too soon'; end if;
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
  insert into public.waffle_board as b (id, waffles, best, runs, updated_at, last_bank_at) values (pid, total, p_level, 0, now(), now())
  on conflict (id) do update set waffles = b.waffles + excluded.waffles, best = greatest(b.best, excluded.best), updated_at = now(), last_bank_at = now()
  returning * into r;
  return r;
end; $function$;

create or replace function public.bank_replay(p_counts jsonb, p_level integer, p_seconds integer, p_mode text default 'golden')
returns waffle_board language plpgsql security definer set search_path to 'public' as $function$
declare
  pid uuid;
  vals jsonb := '{"plain":5,"chicken":25,"report":100,"unicorn":250,"ring":1000,"refund":500,"tree":5000,"barrow":2000,"truck":10000,"lotto":25000}';
  k text; n int; total bigint := 0; plain_n int := 0; special_n int := 0; reached int; last timestamptz; r public.waffle_board;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  pid := public.bonkd_me();
  select last_bank_at into last from public.waffle_board where id = pid for update;
  if last is not null and last > now() - interval '6 seconds' then raise exception 'too soon'; end if;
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
  update public.waffle_board set waffles = waffles + total, updated_at = now(), last_bank_at = now() where id = pid returning * into r;
  return r;
end; $function$;
