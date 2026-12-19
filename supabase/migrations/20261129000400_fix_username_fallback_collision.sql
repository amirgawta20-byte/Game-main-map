-- Found by supabase/tests/rls_smoke.sql on the live project: the generated fallback
-- username used only the first 10 hex characters of the user id, so two signups could
-- collide and fail. Now: a 13-character fallback, and a bounded retry with random
-- suffixes if any username is taken (including a race between two signups).
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  wanted    text := nullif(trim(new.raw_user_meta_data ->> 'username'), '');
  candidate text;
  attempts  integer := 0;
begin
  if wanted is not null and wanted !~ '^[A-Za-z0-9_]{3,20}$' then
    wanted := null;
  end if;
  candidate := coalesce(wanted, 'player_' || substr(replace(new.id::text, '-', ''), 1, 13));
  loop
    begin
      insert into public.profiles (id, username) values (new.id, candidate);
      exit;
    exception when unique_violation then
      attempts := attempts + 1;
      if attempts > 8 then
        raise;
      end if;
      candidate := 'player_' || substr(md5(random()::text || clock_timestamp()::text || new.id::text), 1, 13);
    end;
  end loop;
  insert into public.player_stats (user_id)   values (new.id);
  insert into public.player_wallets (user_id) values (new.id);
  return new;
end $$;
revoke all on function public.handle_new_user() from public, anon, authenticated;
