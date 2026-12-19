-- RLS smoke test. Run against a LOCAL or throwaway project, never production:
--   supabase db reset && psql "$DB_URL" -f supabase/tests/rls_smoke.sql
-- Everything runs inside a transaction that is rolled back. Any failed expectation raises.
begin;

insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'a@test.local', '{"username":"Alpha_One"}'),
  ('00000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'b@test.local', '{"username":"alpha_one"}'),
  ('00000000-0000-0000-0000-0000000000c3', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'c@test.local', '{"username":"x"}');

create or replace function pg_temp.as_user(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', uid::text, true);
  execute 'set local role authenticated';
end $$;

create or replace function pg_temp.expect_fail(stmt text, label text) returns void language plpgsql as $$
begin
  begin
    execute stmt;
  exception when others then
    return;   -- failed as required
  end;
  raise exception 'EXPECTED FAILURE BUT SUCCEEDED: %', label;
end $$;

create or replace function pg_temp.expect_count(stmt text, want bigint, label text) returns void language plpgsql as $$
declare got bigint;
begin
  execute 'select count(*) from (' || stmt || ') q' into got;
  if got <> want then raise exception 'COUNT MISMATCH for %: wanted %, got %', label, want, got; end if;
end $$;

-- 1. Trigger created rows; username clash and bad username fall back to generated names.
reset role;
select pg_temp.expect_count($$select 1 from public.profiles where id = '00000000-0000-0000-0000-0000000000a1' and username = 'Alpha_One'$$, 1, 'A keeps requested username');
select pg_temp.expect_count($$select 1 from public.profiles where id = '00000000-0000-0000-0000-0000000000b2' and username like 'player\_%'$$, 1, 'B (case-insensitive clash) gets generated name');
select pg_temp.expect_count($$select 1 from public.profiles where id = '00000000-0000-0000-0000-0000000000c3' and username like 'player\_%'$$, 1, 'C (invalid name) gets generated name');
select pg_temp.expect_count($$select 1 from public.player_stats$$, 3, 'stats rows created');
select pg_temp.expect_count($$select 1 from public.player_wallets$$, 3, 'wallet rows created');

-- 2. Player A
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.expect_count($$select 1 from public.player_stats$$, 1, 'A sees only own stats');
select pg_temp.expect_count($$select 1 from public.player_wallets$$, 1, 'A sees only own wallet');
select pg_temp.expect_count($$select 1 from public.profiles$$, 3, 'A sees public identity of all');
select pg_temp.expect_fail($$select last_login_at from public.profiles$$, 'last_login_at unreadable');
select pg_temp.expect_fail($$update public.player_stats set kills = 999$$, 'A cannot edit stats');
select pg_temp.expect_fail($$update public.player_wallets set soft_currency = 999999$$, 'A cannot edit wallet');
select pg_temp.expect_fail($$update public.profiles set username = 'Hacker' where id = '00000000-0000-0000-0000-0000000000a1'$$, 'A cannot change username');
select pg_temp.expect_fail($$insert into public.matches (mode, map_id) values ('TDM', 'm')$$, 'A cannot create matches');
select pg_temp.expect_fail($$select * from public.admin_users$$, 'A cannot read admin_users');
select pg_temp.expect_fail($$insert into public.admin_users (user_id, role) values ('00000000-0000-0000-0000-0000000000a1', 'admin')$$, 'A cannot self-promote');
select pg_temp.expect_fail($$delete from public.profiles where id = '00000000-0000-0000-0000-0000000000a1'$$, 'A cannot delete profile');
select pg_temp.expect_fail($$select public.apply_match_result(gen_random_uuid(), '00000000-0000-0000-0000-0000000000a1', 'win', 1, 0, 1, 0, 100)$$, 'A cannot call apply_match_result');
update public.profiles set display_name = 'Ace' where id = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.expect_count($$select 1 from public.profiles where display_name = 'Ace'$$, 1, 'A can edit own display_name');
update public.profiles set display_name = 'Pwned' where id = '00000000-0000-0000-0000-0000000000b2';
select pg_temp.expect_count($$select 1 from public.profiles where display_name = 'Pwned'$$, 0, 'A cannot edit B display_name (0 rows)');
insert into public.player_loadouts (user_id, operator_id, loadout) values ('00000000-0000-0000-0000-0000000000a1', 'ng_fade', '{"primary":"M4A1"}');
select pg_temp.expect_fail($$insert into public.player_loadouts (user_id, loadout) values ('00000000-0000-0000-0000-0000000000b2', '{}')$$, 'A cannot write B loadout');
select pg_temp.expect_fail($$insert into public.player_loadouts (user_id, loadout) values ('00000000-0000-0000-0000-0000000000a1', '[]')$$, 'loadout must be an object');

-- 3. Anonymous visitor
reset role;
set local role anon;
select pg_temp.expect_fail($$select * from public.profiles$$, 'anon cannot read profiles');

-- 4. Server path works for service_role and updates progression
reset role;
set local role service_role;
insert into public.matches (id, mode, map_id) values ('11111111-1111-1111-1111-111111111111', 'TDM', 'test_map');
select public.apply_match_result('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-0000000000a1', 'win', 50, 40, 12, 5, 1300);
reset role;
select pg_temp.expect_count($$select 1 from public.player_stats where user_id = '00000000-0000-0000-0000-0000000000a1' and level = 2 and xp = 300 and xp_to_next = 1250 and kills = 12 and wins = 1 and matches_played = 1$$, 1, 'level-up and stats applied');

select 'RLS smoke test passed' as result;
rollback;
