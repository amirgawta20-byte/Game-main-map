-- Project Phoenix: core schema
-- Passwords and emails live in auth.users (managed by Supabase Auth). They are never copied here.
-- Everything in this file is additive and idempotent where practical.

create table if not exists public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  username      text not null,
  display_name  text,
  avatar_path   text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  last_login_at timestamptz,
  constraint profiles_username_format    check (username ~ '^[A-Za-z0-9_]{3,20}$'),
  constraint profiles_display_name_len   check (display_name is null or char_length(display_name) between 1 and 24),
  constraint profiles_avatar_path_format check (avatar_path is null or avatar_path ~ '^[0-9a-f-]{36}/avatar\.(png|jpg)$')
);
comment on table public.profiles is 'Public player identity. One row per auth user. last_login_at is private (no client read grant).';
create unique index if not exists profiles_username_lower_key on public.profiles (lower(username));

create table if not exists public.player_stats (
  user_id        uuid primary key references public.profiles (id) on delete cascade,
  level          integer not null default 1    check (level >= 1),
  xp             integer not null default 0    check (xp >= 0),
  xp_to_next     integer not null default 1000 check (xp_to_next > 0),
  kills          integer not null default 0    check (kills >= 0),
  deaths         integer not null default 0    check (deaths >= 0),
  wins           integer not null default 0    check (wins >= 0),
  losses         integer not null default 0    check (losses >= 0),
  matches_played integer not null default 0    check (matches_played >= 0),
  updated_at     timestamptz not null default now()
);
comment on table public.player_stats is 'Server-controlled progression. Clients may read their own row; only service_role writes.';

create table if not exists public.player_wallets (
  user_id          uuid primary key references public.profiles (id) on delete cascade,
  soft_currency    bigint not null default 0 check (soft_currency >= 0),
  premium_currency bigint not null default 0 check (premium_currency >= 0),
  updated_at       timestamptz not null default now()
);
comment on table public.player_wallets is 'Server-controlled economy. Clients may read their own row; only service_role writes.';

create table if not exists public.player_loadouts (
  user_id     uuid primary key references public.profiles (id) on delete cascade,
  operator_id text check (operator_id is null or operator_id ~ '^[a-z0-9_]{1,40}$'),
  loadout     jsonb not null default '{}'::jsonb
              check (jsonb_typeof(loadout) = 'object' and octet_length(loadout::text) <= 4096),
  updated_at  timestamptz not null default now()
);
comment on table public.player_loadouts is 'Player-chosen operator and loadout. The match server must validate unlocks at join time; never trust this blindly.';

create table if not exists public.matches (
  id         uuid primary key default gen_random_uuid(),
  mode       text not null,
  map_id     text not null,
  status     text not null default 'in_progress' check (status in ('in_progress', 'completed', 'aborted')),
  server_id  text,
  started_at timestamptz not null default now(),
  ended_at   timestamptz,
  created_at timestamptz not null default now()
);
comment on table public.matches is 'Written only by the game server (service_role).';
create index if not exists matches_ended_at_idx on public.matches (ended_at desc);

create table if not exists public.match_players (
  id             uuid primary key default gen_random_uuid(),
  match_id       uuid not null references public.matches (id) on delete cascade,
  user_id        uuid references public.profiles (id) on delete set null,
  result         text not null check (result in ('win', 'loss', 'draw', 'left')),
  team_score     integer not null default 0,
  opponent_score integer not null default 0,
  kills          integer not null default 0 check (kills >= 0),
  deaths         integer not null default 0 check (deaths >= 0),
  created_at     timestamptz not null default now(),
  unique (match_id, user_id)
);
comment on table public.match_players is 'Per-player match result. Written only by the game server. user_id is nulled if the account is deleted.';
create index if not exists match_players_user_idx on public.match_players (user_id, created_at desc);

-- Staff roles. Deliberately not a column on profiles, so a player can never edit it.
create table if not exists public.admin_users (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  role       text not null check (role in ('admin', 'moderator')),
  created_at timestamptz not null default now()
);
comment on table public.admin_users is 'No client access at all. Managed from the dashboard or service_role.';
