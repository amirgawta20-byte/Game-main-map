# Supabase backend

Use a **dedicated project** for Phoenix. Keep separate projects for development and production; the client picks one through `config/supabase.cfg`.

## Tables (`supabase/migrations`)

| Table | Purpose | Client access |
|---|---|---|
| `profiles` | Public identity: username (unique, case-insensitive), display name, avatar path, timestamps. Email stays in `auth.users`. | Read public columns of all players; update own `display_name`, `avatar_path` only |
| `player_stats` | Level, XP, kills, deaths, wins, losses, matches | Read own row. No writes |
| `player_wallets` | Soft and premium currency | Read own row. No writes |
| `player_loadouts` | Chosen operator and loadout (JSON, 4 KB cap) | Read, insert, update own row. Server must still validate unlocks |
| `matches` | One row per match | Read matches you played. No writes |
| `match_players` | Per-player result | Read own rows. No writes |
| `admin_users` | Staff roles | None (RLS on, no policies, no grants) |

Passwords are never stored by Phoenix; Supabase Auth hashes them. Deleting an auth user cascades to profile, stats, wallet and loadout; `match_players.user_id` becomes null so history survives.

## Security model

Two layers, grants first: every table's default grants are revoked, then only the needed operations and **columns** are granted, then RLS restricts rows. Players cannot change `username`, stats, wallets, match data or staff roles, and cannot read `last_login_at`. `apply_match_result()` records a result and levels the player up; only `service_role` can execute it. The service-role key lives on the game server and nowhere else.

`supabase/tests/rls_smoke.sql` asserts each of those claims inside a rolled-back transaction. It passes on the live `project-phoenix` project (eu-west-2) after migration 4. Re-run it after any change to grants or policies, and treat a failure as a blocker. The security advisor's two remaining notes are intentional: `admin_users` has RLS and no policies, and `touch_last_login()` is callable by signed-in players but only edits their own row.

## Auth settings to apply in the dashboard

Menu names change; look for the equivalent.
1. **Email provider on; Confirm email on.** The client also refuses any session whose email is unconfirmed.
2. **Minimum password length 8.**
3. **Email templates:** paste `supabase/templates/confirm_signup.html` and `recovery.html`. They show `{{ .Token }}` (a 6-digit code) instead of a link, so mobile needs no deep links. Keep code length at 6.
4. **Custom SMTP.** The built-in sender is heavily limited and, as far as I know, restricted to team addresses. Check current Supabase docs; real players need your own SMTP provider.
5. **Rate limits and CAPTCHA.** Review per-hour email limits and enable CAPTCHA protection before launch. The client shows a friendly message on rate-limit errors.
6. Disable providers you do not use. Add Google/Facebook only when you build them.

## Keys

| Key | Where | Notes |
|---|---|---|
| Project URL | `config/supabase.cfg` | public |
| anon / publishable key | `config/supabase.cfg` | public by design; safe only because RLS is on |
| service_role / `sb_secret_` | game server environment only | `SupabaseConfig` refuses to load it in the client |
| JWT secret / JWKS | game server | to verify player tokens on connect |

## Applying migrations

Using the Supabase CLI: `supabase link --project-ref <ref>` then `supabase db push`. Or paste each file into the SQL editor in order. Do not run destructive changes on production without a backup and your approval.

## Not built yet

Friends and invites (needs a `friendships` table and Realtime), leaderboards (needs a public stats view or RPC), account deletion flow, push notifications, anti-abuse tables.
