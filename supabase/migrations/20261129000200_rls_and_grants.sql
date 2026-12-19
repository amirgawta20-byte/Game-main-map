-- Project Phoenix: Row Level Security and privileges.
-- Two layers: (1) table/column GRANTs say which operations exist at all,
-- (2) RLS policies say which rows. Supabase grants broad defaults, so we revoke first.

alter default privileges in schema public revoke all on tables    from anon, authenticated;
alter default privileges in schema public revoke all on functions from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;

revoke all on table
  public.profiles, public.player_stats, public.player_wallets, public.player_loadouts,
  public.matches, public.match_players, public.admin_users
from anon, authenticated;

alter table public.profiles        enable row level security;
alter table public.player_stats    enable row level security;
alter table public.player_wallets  enable row level security;
alter table public.player_loadouts enable row level security;
alter table public.matches         enable row level security;
alter table public.match_players   enable row level security;
alter table public.admin_users     enable row level security;   -- no policies: nobody but service_role

-- profiles: signed-in players can see public identity columns of everyone
-- (lobbies, friends, leaderboards) and edit only display_name / avatar_path on their own row.
-- last_login_at and updated_at are not granted, so they are unreadable to clients.
grant select (id, username, display_name, avatar_path, created_at) on public.profiles to authenticated;
grant update (display_name, avatar_path)                          on public.profiles to authenticated;
drop policy if exists profiles_select_authenticated on public.profiles;
create policy profiles_select_authenticated on public.profiles
  for select to authenticated using (true);
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- player_stats / player_wallets: read own row only. No client writes.
grant select on public.player_stats   to authenticated;
grant select on public.player_wallets to authenticated;
drop policy if exists player_stats_select_own on public.player_stats;
create policy player_stats_select_own on public.player_stats
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists player_wallets_select_own on public.player_wallets;
create policy player_wallets_select_own on public.player_wallets
  for select to authenticated using (user_id = (select auth.uid()));

-- player_loadouts: read and write own row (no delete).
grant select, insert on public.player_loadouts to authenticated;
grant update (operator_id, loadout) on public.player_loadouts to authenticated;
drop policy if exists player_loadouts_select_own on public.player_loadouts;
create policy player_loadouts_select_own on public.player_loadouts
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists player_loadouts_insert_own on public.player_loadouts;
create policy player_loadouts_insert_own on public.player_loadouts
  for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists player_loadouts_update_own on public.player_loadouts;
create policy player_loadouts_update_own on public.player_loadouts
  for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- match_players / matches: players can read matches they took part in. No client writes.
grant select on public.match_players to authenticated;
grant select on public.matches       to authenticated;
drop policy if exists match_players_select_own on public.match_players;
create policy match_players_select_own on public.match_players
  for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists matches_select_participant on public.matches;
create policy matches_select_participant on public.matches
  for select to authenticated using (
    exists (select 1 from public.match_players mp where mp.match_id = matches.id and mp.user_id = (select auth.uid()))
  );

-- Avatar storage: private bucket, 512 KB, PNG/JPEG. Each player writes only inside their own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 524288, array['image/png', 'image/jpeg'])
on conflict (id) do update
  set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists avatars_read_authenticated on storage.objects;
create policy avatars_read_authenticated on storage.objects
  for select to authenticated using (bucket_id = 'avatars');
drop policy if exists avatars_insert_own on storage.objects;
create policy avatars_insert_own on storage.objects
  for insert to authenticated with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists avatars_update_own on storage.objects;
create policy avatars_update_own on storage.objects
  for update to authenticated
  using      (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists avatars_delete_own on storage.objects;
create policy avatars_delete_own on storage.objects
  for delete to authenticated using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
