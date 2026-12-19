-- Project Phoenix: triggers and server-only functions.
-- SECURITY DEFINER functions pin search_path to '' and fully qualify every object.

create or replace function public.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at        before update on public.profiles        for each row execute function public.set_updated_at();
drop trigger if exists player_stats_set_updated_at on public.player_stats;
create trigger player_stats_set_updated_at    before update on public.player_stats    for each row execute function public.set_updated_at();
drop trigger if exists player_wallets_set_updated_at on public.player_wallets;
create trigger player_wallets_set_updated_at  before update on public.player_wallets  for each row execute function public.set_updated_at();
drop trigger if exists player_loadouts_set_updated_at on public.player_loadouts;
create trigger player_loadouts_set_updated_at before update on public.player_loadouts for each row execute function public.set_updated_at();

-- A new auth user gets a profile, stats and wallet. The requested username
-- (raw_user_meta_data.username) is used only if valid and free; otherwise a
-- generated one is assigned, so signup never fails on a name clash.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  wanted   text := nullif(trim(new.raw_user_meta_data ->> 'username'), '');
  fallback text := 'player_' || substr(replace(new.id::text, '-', ''), 1, 10);
begin
  begin
    if wanted is null or wanted !~ '^[A-Za-z0-9_]{3,20}$' then
      wanted := fallback;
    end if;
    insert into public.profiles (id, username) values (new.id, wanted);
  exception when unique_violation then
    insert into public.profiles (id, username) values (new.id, fallback);
  end;
  insert into public.player_stats (user_id)   values (new.id);
  insert into public.player_wallets (user_id) values (new.id);
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users for each row execute function public.handle_new_user();

revoke all on function public.set_updated_at()  from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;

-- Called by the client after sign-in. Touches only the caller's own row.
create or replace function public.touch_last_login() returns void
language sql security definer set search_path = '' as $$
  update public.profiles set last_login_at = now() where id = (select auth.uid());
$$;
revoke all on function public.touch_last_login() from public, anon;
grant execute on function public.touch_last_login() to authenticated;

-- XP curve in one place: 1000 for level 1, +250 per level.
create or replace function public.xp_for_next_level(p_level integer) returns integer
language sql immutable set search_path = '' as $$
  select 1000 + (greatest(p_level, 1) - 1) * 250;
$$;

-- Records one player's result and updates progression atomically.
-- Callable ONLY by the game server using the service_role key (kept server-side).
create or replace function public.apply_match_result(
  p_match_id uuid, p_user_id uuid, p_result text,
  p_team_score integer, p_opponent_score integer,
  p_kills integer, p_deaths integer, p_xp_gained integer
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  s public.player_stats%rowtype;
begin
  if p_result not in ('win', 'loss', 'draw', 'left') then
    raise exception 'invalid result %', p_result;
  end if;
  insert into public.match_players (match_id, user_id, result, team_score, opponent_score, kills, deaths)
  values (p_match_id, p_user_id, p_result, p_team_score, p_opponent_score, greatest(p_kills, 0), greatest(p_deaths, 0));

  select * into s from public.player_stats where user_id = p_user_id for update;
  if not found then
    raise exception 'no stats row for user %', p_user_id;
  end if;
  s.xp := s.xp + greatest(p_xp_gained, 0);
  while s.xp >= s.xp_to_next loop
    s.xp := s.xp - s.xp_to_next;
    s.level := s.level + 1;
    s.xp_to_next := public.xp_for_next_level(s.level);
  end loop;
  update public.player_stats set
    level = s.level, xp = s.xp, xp_to_next = s.xp_to_next,
    kills = kills + greatest(p_kills, 0),
    deaths = deaths + greatest(p_deaths, 0),
    wins = wins + (p_result = 'win')::int,
    losses = losses + (p_result = 'loss')::int,
    matches_played = matches_played + 1
  where user_id = p_user_id;
end $$;
revoke all on function public.apply_match_result(uuid, uuid, text, integer, integer, integer, integer, integer) from public, anon, authenticated;
grant execute on function public.apply_match_result(uuid, uuid, text, integer, integer, integer, integer, integer) to service_role;
