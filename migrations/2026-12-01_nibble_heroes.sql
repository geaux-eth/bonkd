-- Play as your Nibble, Phase 0 (kit/NIBBLE_HERO_PLAN.md). Storage only: nothing in the game reads these yet.
-- A hero belongs to the TOKEN, not to whoever built it (user, Dec 1): only the current holder plays it,
-- and a sale moves it to the new owner. Ownership is never stored here; it is checked through Nibble This every time.

create table if not exists public.nibble_heroes(
  collection  text not null default 'nibbles',
  token_id    integer not null,
  name        text not null check (char_length(name) between 2 and 14),
  bundle_path text,                                   -- Storage: heroes/<collection>/<token_id>/hero.json
  fmt         integer not null default 1,             -- hero bundle format (HERO_FMT in the game)
  manifest_v  integer not null default 1,             -- kit/hero_manifest.json version it was built against
  status      text not null default 'building'
              check (status in ('building','review','ready','failed')),
  built_by    text,                                   -- NT player id that paid for it (a record, never ownership)
  built_at    timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  primary key (collection, token_id)
);

-- one generation job per purchase; the price can be any mix of NT credits, waffles and USD
create table if not exists public.hero_jobs(
  id          uuid primary key default gen_random_uuid(),
  collection  text not null default 'nibbles',
  token_id    integer not null,
  nt_sub      text not null,                          -- the member who approved the cost
  profile     uuid,                                   -- their BONKD profile
  status      text not null default 'quoted'
              check (status in ('quoted','approved','generating','processing','review','accepted','refunded','failed')),
  credits     integer not null default 0,
  waffles     integer not null default 0,
  usd_cents   integer not null default 0,
  slots       jsonb not null default '{}'::jsonb,     -- per manifest slot: tries, QA result, image path
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists hero_jobs_token on public.hero_jobs(collection, token_id);
-- one hero per token: only one job can be open for a token at a time
create unique index if not exists hero_jobs_one_open on public.hero_jobs(collection, token_id)
  where status in ('quoted','approved','generating','processing','review');

-- RLS on with no policies: only server code (service role) reads or writes these
alter table public.nibble_heroes enable row level security;
alter table public.hero_jobs     enable row level security;

-- private bucket for hero art; the game gets short-lived links only after an ownership check
insert into storage.buckets (id, name, public) values ('heroes', 'heroes', false)
on conflict (id) do nothing;
