# Project Phoenix

Landscape-first Godot 4.4 mobile shooter client (working title *Warzone Nigeria*). This repository holds the interface package, the online account layer (Supabase), the contracts the battlefield map and multiplayer server will plug into, and the Android export configuration.

> **Status in one line:** UI, email authentication, the database schema and the Android presets are written and statically checked. **None of it has been run in Godot, against a live Supabase project, or on a phone yet.** Multiplayer gameplay is **not** implemented. See [docs/TEST_STATUS.md](docs/TEST_STATUS.md).

## First run

1. Install Godot **4.4.x** (4.4.1 was the last version the original package was validated on).
2. Import `project.godot`, let the editor import assets once (or run `godot --headless --import`).
3. Press Play. `res://demo/DemoMain.tscn` wires **mock** services that never touch a network. The demo email code is `123456`.
4. Run the checks:
   ```bash
   python3 tools/static_check.py            # no engine needed
   GODOT=/path/to/godot tools/run_validate.sh   # headless: mounts every screen + unit tests
   ```

## Connect Supabase (real accounts)

1. Create a **dedicated** Supabase project for Phoenix (do not reuse another product's project).
2. Apply `supabase/migrations/*.sql` in order, then run `supabase/tests/rls_smoke.sql` on a throwaway or local database.
3. Configure Auth as described in [docs/BACKEND.md](docs/BACKEND.md) (email confirmation on, 6-digit codes, templates from `supabase/templates/`, custom SMTP).
4. Copy `config/supabase.cfg.example` to `config/supabase.cfg` and fill in the **URL and public anon/publishable key only**. The file is git-ignored. The client refuses to load a `service_role` or `sb_secret_` key.
5. In your boot scene:
   ```gdscript
   var auth := SupabaseAuthService.new(); add_child(auth); auth.connect_ui()
   var profiles := SupabaseProfileService.new(); add_child(profiles); profiles.connect_ui(); profiles.bind(auth)
   var settings := LocalSettingsService.new(); add_child(settings); settings.connect_ui()
   UIManager.go("main_menu" if await auth.restore_session() else "login")
   ```

## Build an Android APK

See [docs/ANDROID.md](docs/ANDROID.md). Short version: install the Godot export templates, point Editor Settings at your Android SDK and JDK, choose **Android Debug (APK)** in Project > Export. Release signing uses environment variables; keystores are git-ignored and must never be committed.

## Repository map

| Path | What it is |
|---|---|
| `ui/` | The interface package: screens, components, theme, `UIManager`, adapters |
| `ui/integration/supabase/` | Supabase auth, profile, HTTP, config guard, session store |
| `game/contracts/` | `MapContract`, `GameSession`, `NetworkSessionBase`: seams for the map and server |
| `demo/` | Mock services, validators, unit tests. **Do not ship `demo/` in a release.** |
| `supabase/` | Migrations, RLS smoke test, email templates |
| `tools/` | Static checker and headless validation runner |
| `docs/` | Architecture, backend, multiplayer, map integration, Android, audit, status |

## Branching

`main` is always importable. Work on `feat/*` or `fix/*` branches and merge by pull request. Never force-push `main`. Do not commit `config/supabase.cfg`, keystores, `.env*`, `export_credentials.cfg` or build output; `.gitignore` covers them.
