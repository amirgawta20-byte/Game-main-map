# Technical audit and bug ledger

Audited from `Project-Phoenix.zip`, the intact archive nested inside the uploaded `grok-workspace.zip` (the outer 161 MB archive was truncated; its central directory was missing, so files were recovered from raw headers). The rest of that archive is a web-builder sandbox (TanStack/Vercel scaffold, a Better Auth/Neon migration, two animation packs, generated images) and is **not** part of this repository.

## What the package actually was

A Godot 4.4 UI package, not a game: 23 landscape screens, 5 components, a mobile theme, a device-capability probe, a procedural preview soldier, and **empty adapters** (`AuthAdapter`, `MatchFlowAdapter`, `ProfileAdapter`, `SettingsAdapter`) where the game was meant to connect. It contained no character controller, no networking and no map. Its docs said those live in the game project, which has not been supplied yet.

## Inventory (original state)

| State | Items |
|---|---|
| Worked (by static reading) | Screen registry and navigation, safe-area handling, signal contract, device probe, touch-layout editing, theme |
| Partial | Auth UI (phone OTP / Google / Facebook only), settings screens (nothing persisted), animations (about 18 tween calls) |
| Broken | Main menu (see B-01), Android back button, logout, duplicate menu mounts |
| Missing | Email auth, verification and reset screens, quality tiers, export presets, git repo, real `.gitignore`, backend |
| Duplicate or dead | `home_exact.jpg` plate, `fade_cutout.png` (corrupt alpha), three reference sheets, `card_season.jpg`, `bg_lobby.jpg`, two unused font weights, dead menu helpers |

## Bugs found, with status

Status means "changed in code". Nothing was run in Godot. See TEST_STATUS.md.

| ID | Severity | Problem | Fix |
|---|---|---|---|
| B-01 | Critical | Main menu was a screenshot (`home_exact.jpg`) with invisible buttons. Player name, currency, missions, map and ping were baked into the art and fake. The label nodes never existed, so `refresh()` returned early. Bottom tabs (RANK, CLAN, SHOP) opened unrelated screens. The 3D soldier was never mounted. | Rebuilt as live widgets bound to `UIState`; 3D stage mounted; fake panels removed. |
| B-02 | High | No Android back handling: the OS back button would quit the app from any screen. | `quit_on_go_back=false`, `UIManager.back()` with a navigation map, double-press to exit. |
| B-03 | High | After login each `apply_*` call re-ran the exiting login screen's `refresh()`, which called `go("main_menu")` again: up to four menu mounts. | Exiting screens tagged and skipped; `go()` to the current screen refreshes. |
| B-04 | High | No session gate. `go("main_menu")` worked while signed out, and logging out left the player on a game screen. | Gate to login unless public or demo; `apply_session({})` clears player state and returns to login. |
| B-05 | Medium | Fading-out screens still accepted taps (double requests). | Exiting screens ignore mouse at once. |
| B-06 | Low | Transition tweens were bound to the autoload. | Bound to the animated node. |
| B-07 | Low | Hover and press tweens fought over `scale`. | One tween owns scale; focus feedback added. |
| B-08 | Low | Spinner redrew every frame even when hidden. | Processing follows visibility. |
| B-09 | High | Graphics, audio and touch settings were never persisted or applied. | `LocalSettingsService` (game must instantiate it). |
| B-10 | Medium | Auth flows could wait forever on a silent network failure. | 20 s busy timeout, double-submit guard. |
| B-11 | Medium | "Lagos Compound" hardcoded in UI actions: couples UI to one map. | `UIState.selected_map` set by the game. |
| B-12 | Medium | Android keyboard covers half the screen in landscape. | `FormScroll` (unverified on hardware). |
| B-13 | Medium | Only phone/social login existed; no email, verification or reset. | New screens and `SupabaseAuthService`. |
| B-14 | Medium | The old validator only loaded scenes, so `_build()` never ran. | Validator mounts every screen. |
| B-15 | Medium | Full-screen backgrounds imported lossless; unused art would ship in the APK. | VRAM compression; export filters (files kept). |
| B-16 | Medium | `.gitignore` lacked Android, keystore and env entries. | Replaced. |

## Open issues (not fixed)

- **Only part of the UI was visually redesigned.** The main menu, all auth screens, graphics settings, the motion system and back navigation were rebuilt. The other screens (profile, lobby, loadout, results, HUD and so on) inherit the new motion, button and navigation behaviour but were **not** reviewed visually, because nothing could be rendered here. They need a pass in the editor.
- `RespawnScreen` emits `request_respawn` from a UI timer. The server must treat it as a request, never as permission.
- Lobby BACK returns to the menu without leaving the match (a "minimise" by design). The menu's MULTIPLAYER entry returns to the lobby.
- `renderer/rendering_method="mobile"` needs Vulkan. Confirm on the real device, and decide whether to ship a Compatibility fallback for older phones.
- `SafeArea` converts using screen size; multi-window and foldables are untested.
- Friends, events and notifications have no backend.
- `fade_cutout.png` has burned-in white blotches. It is unused and should be regenerated, not shipped.
