# Architecture

```
            +-----------------------+       signals (request_*)       +----------------------+
 Screens -->|      UIManager        |-------------------------------->|  Adapters / services |
 (ui/)      |  go, back, notify     |<--------------------------------|  Supabase*, Local*,  |
            |  apply_* snapshots    |       apply_* (state in)        |  NetworkSession      |
            +----------+------------+                                 +----------+-----------+
                       |  mirrors                                                |
                  +----v----+                                          +---------v----------+
                  | UIState |  presentation mirror, never authoritative | GameSession, Map,  |
                  +---------+                                          | server, Supabase   |
                                                                       +--------------------+
```

## Rules

1. **The UI only emits requests and renders snapshots.** It never grants score, inventory, session validity or match state. `UIState` is a mirror.
2. **Screens are PhoenixScreens** built in code with `UiFactory`. Lifecycle: `_build`, `on_enter(payload)`, `refresh()`, `on_exit()`.
3. **Navigation is owned by `UIManager`.** `go(id)` mounts a screen; overlays (pause, respawn, connection, reconnect) sit above. Non-public screens redirect to login without a session. `back()` handles Android back and Escape.
4. **Adapters are the only place that talks to a service.** Signals are the contract (see `ui/integration/UIIntegrationContract.md`). New signals in this overhaul are additive: `request_email_verify`, `request_email_resend`, `request_password_update`.
5. **Tokens never enter `UIState`.** `SupabaseAuthService` keeps them privately and exposes `access_token()` for the network layer.
6. **Motion goes through `Motion`.** It uses alpha, scale and tint only (containers own position) and respects `UIState.reduce_motion`.

## Boot sequence the game should follow

1. Add `UIState`, `UIManager` autoloads (already in `project.godot`).
2. Register hosts: `UIManager.register_hosts(screens, overlays, toasts)`.
3. Create `SupabaseAuthService`, `SupabaseProfileService`, `LocalSettingsService`; call `connect_ui()` on each.
4. `UIManager.go("splash")`, then `loading` with `set_boot()`, then `main_menu` if `await auth.restore_session()` else `login`.
5. Create `GameSession`, set `world_root`, and a `NetworkSessionBase` subclass; call `bind_ui()`.

## Data flow for sign-in

`LoginScreen` validates, sets busy and emits `request_login("email", {...})` -> `SupabaseAuthService` calls GoTrue -> on a **confirmed** email it loads the profile, calls `apply_profile`, then `apply_session` -> `LoginScreen.refresh()` sees a session and calls `go("main_menu")`. Unconfirmed accounts are sent to `verify_email` and never receive a session.
