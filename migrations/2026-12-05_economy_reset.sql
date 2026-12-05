-- APPLIED Dec 5 2026 (user: "Reset the waffles and hide our leaderboard. We should only be using NIBBLETHIS leaderboards from now on").
-- plans/economy_reset.md: smaller jackpots, new prices, every wallet back to 0. Supers owned, lives, levels reached (best),
-- progress, rewards already paid and badges all stay. A backup of the board is kept in waffle_board_backup_20261205.
create table if not exists public.waffle_board_backup_20261205 as table public.waffle_board;
alter table public.waffle_board_backup_20261205 enable row level security;   -- no policies: nobody reads it from the client
revoke all on public.waffle_board_backup_20261205 from anon, authenticated;

do $$
declare f text; d text;
begin
  foreach f in array array['public.bank_waffles(jsonb,integer,integer,text)','public.bank_replay(jsonb,integer,integer,text)','public.submit_run(jsonb,integer,integer,text)'] loop
    d := pg_get_functiondef(f::regprocedure);
    if position('"tree":5000, "barrow":2000' in d) = 0 and position('"tree":5000,"barrow":2000' in d) = 0 then raise exception 'values not found in %', f; end if;
    d := replace(d, '"tree":5000,"barrow":2000,"truck":10000,"lotto":25000', '"tree":1000,"barrow":500,"truck":2000,"lotto":5000');
    execute d;
  end loop;
  d := pg_get_functiondef('public.buy_item(text)'::regprocedure);
  if position('{"ivy":2500,"porcu":5000,"beam":10000,"beans":25000}' in d) = 0 then raise exception 'prices not found'; end if;
  execute replace(d, '{"ivy":2500,"porcu":5000,"beam":10000,"beans":25000}', '{"ivy":5000,"porcu":15000,"beam":40000,"beans":100000}');
  d := pg_get_functiondef('public.buy_life()'::regprocedure);
  if position('price constant bigint := 1000;' in d) = 0 then raise exception 'life price not found'; end if;
  execute replace(d, 'price constant bigint := 1000;', 'price constant bigint := 2500;');
end $$;

update public.waffle_board set waffles = 0, bought = 0, bonus = 0, spent = 0, updated_at = now();
update public.run_saves set data = data || jsonb_build_object('w', 0, 'c', '{}'::jsonb);
