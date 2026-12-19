# UI integration contract

Project Phoenix / Warzone Nigeria. Godot 4.4.

Copy `res://ui` into the game. Do not copy `res://demo`. The demo is the only place mock services live.

The UI never writes authoritative match, inventory, or account state. It emits `request_*` signals. The game answers with `UIManager.apply_*()`.

## Autoloads

Register these before any screen opens. `UIState` must be listed first because `UIManager` reads it.

```
UIState="*res://ui/scripts/UIState.gd"
UIManager="*res://ui/scripts/UIManager.gd"
```

Keep the project theme, or merge `res://ui/themes/MilitaryTheme.tres` into the game theme.

```
window/size/viewport_width=1920
window/size/viewport_height=1080
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=4
```

`orientation=4` is sensor landscape. There is no portrait layout.

## Hosts

The game (or `demo/DemoMain.gd`) calls:

```
UIManager.register_hosts(screen_host, overlay_host, toast_host)
```

Each host is an empty full-rect `Control`. `UIManager.go(screen_id)` instances the scene into `screen_host`. Pause, respawn, connection, and reconnect go into `overlay_host`.

## Screen ids

| id | scene |
| --- | --- |
| splash | `res://ui/scenes/SplashScreen.tscn` |
| loading | `res://ui/scenes/LoadingScreen.tscn` |
| login | `res://ui/scenes/LoginScreen.tscn` |
| otp | `res://ui/scenes/OTPScreen.tscn` |
| main_menu | `res://ui/scenes/MainMenu.tscn` |
| matchmaking | `res://ui/scenes/MatchmakingScreen.tscn` |
| lobby | `res://ui/scenes/MultiplayerLobby.tscn` |
| operators | `res://ui/scenes/OperatorSelection.tscn` |
| loadout | `res://ui/scenes/LoadoutScreen.tscn` |
| profile | `res://ui/scenes/PlayerProfile.tscn` |
| photo | `res://ui/scenes/ProfilePhotoScreen.tscn` |
| friends | `res://ui/scenes/FriendsScreen.tscn` |
| graphics | `res://ui/scenes/GraphicsSettings.tscn` |
| device | `res://ui/scenes/DeviceOptimization.tscn` |
| audio | `res://ui/scenes/AudioSettings.tscn` |
| touch | `res://ui/scenes/TouchControlsScreen.tscn` |
| match_loading | `res://ui/scenes/MatchLoading.tscn` |
| hud | `res://ui/scenes/GameplayHUD.tscn` |
| pause | `res://ui/scenes/PauseMenu.tscn` |
| respawn | `res://ui/scenes/RespawnScreen.tscn` |
| results | `res://ui/scenes/MatchResults.tscn` |
| connection | `res://ui/scenes/ConnectionError.tscn` |
| reconnect | `res://ui/scenes/ReconnectScreen.tscn` |

Boot flow the game should drive: `go("splash")`, then `go("loading")`, then push progress with `UIManager.set_boot(0.0 to 1.0, status)`, then `go("login")` or `go("main_menu")` after session restore.

## Adapters

Extend these and call `connect_ui()` once. Do not put Supabase keys, OAuth client secrets, or tokens in `res://ui`.

- `res://ui/integration/AuthAdapter.gd`
- `res://ui/integration/MatchFlowAdapter.gd`
- `res://ui/integration/ProfileAdapter.gd`
- `res://ui/integration/SettingsAdapter.gd`
- `res://ui/integration/DeviceCapabilityService.gd`

`DeviceCapabilityService` is not an adapter with empty handlers. Add it as a node. It probes `OS` and `RenderingServer`, then benchmarks frame time. Snapdragon 732G / Adreno 618 (`sm7150`, Adreno 618) is classified as a mid-range target. The conservative preset is 70% render scale and a 30 FPS cap until the benchmark measures otherwise. A chipset name never grants 1080p60.

## Signals the UI emits

Connect on `UIManager`, or override the adapter handlers.

| signal | arguments | what the game should do |
| --- | --- | --- |
| `request_login` | `method: String`, `payload: Dictionary` | `method` is `phone`, `register`, `google`, or `facebook`. Phone payload may include `phone`. Register payload may include `name` and `phone`. Start the real provider. Do not treat the click as a session. |
| `request_otp` | `phone_e164: String` | Send the OTP. On accept, the UI is already on `otp`, or call `UIManager.go("otp")`. |
| `request_otp_verify` | `phone_e164: String`, `code: String` | Check the code. Success: `apply_session` + `apply_profile` and `go("main_menu")`. Failure: `apply_auth_error`. |
| `request_account_recovery` | `identifier: String` | Start recovery. Tell the player with `UIManager.notify`. |
| `request_logout` | none | Clear the server session, then `apply_session({})` and `go("login")`. |
| `request_profile_photo` | `bytes: PackedByteArray`, `mime: String` | Upload. On success build an `Image` and `apply_photo`. |
| `request_profile_update` | `profile: Dictionary` | Persist editable profile fields. Push the saved row with `apply_profile`. |
| `request_friend_action` | `action: String`, `friend_id: String` | `action` is `invite`, `add`, or `remove`. Push `apply_friends`. |
| `request_matchmaking` | `mode: String`, `options: Dictionary` | Ask the existing matchmaker. `options` may contain `source`, `quick`, or `map`. Push `apply_matchmaking` while searching. |
| `cancel_matchmaking` | none | Cancel the search. Push a cancelled snapshot. |
| `request_join_match` | `match_id: String`, `password: String` | Join by id. Password may be empty. |
| `request_create_match` | `options: Dictionary` | `mode` and `map`. The UI does not open a socket. |
| `request_start_match` | none | Host pressed start. The server decides when the match exists. |
| `request_leave_match` | none | Leave lobby or match. Then `go("main_menu")` when the server agrees. |
| `request_operator_selection` | `operator_id: String` | Store the choice. Do not swap the gameplay pawn from the UI. |
| `request_loadout_save` | `loadout: Dictionary` | Persist. Echo with `apply_loadout`. |
| `request_graphics_update` | `settings: Dictionary` | Apply on the renderer. Keys: `render_scale`, `fps_limit` (`0` means uncapped), `shadows`, `textures`, `weather`, `msaa`, `preset`. |
| `request_audio_update` | `settings: Dictionary` | Keys: `master`, `music`, `sfx`, `voice` (0–100), `voice_chat` (bool). |
| `request_touch_layout_save` | `layout: Dictionary` | Normalized anchors. See `TouchLayout.gd`. |
| `request_respawn` | none | Ask the character controller to respawn. The UI only closes the overlay when `apply_respawn({active:false})` arrives. |
| `request_return_to_lobby` | none | Leave the match and return to the lobby snapshot. |
| `request_benchmark` | none | Optional. The device screen also calls `DeviceCapabilityService.start_benchmark()` directly when that node exists. |

`screen_changed(screen_id)` is informational. Do not use it as permission to spawn players.

## Snapshots the game pushes

| method | dictionary | effect |
| --- | --- | --- |
| `set_boot(progress, status)` | progress 0–1 | Updates the loading screen. |
| `apply_session(session)` | empty dict clears it. Suggested keys: `user_id`, `provider`, `name`, `mock` | Unlocks the menu copy. A session does not by itself change screens. |
| `apply_auth_error({message})` | | Toast plus the login/OTP error line. |
| `apply_profile(profile)` | `name`, `level`, `xp`, `xp_max`, `kills`, `deaths`, `naira`, `diamonds`, `history` | Menu, profile. |
| `apply_photo(image)` | `Image` or empty | Profile portrait. |
| `apply_friends(list)` | array of `{id, name, level, status}` | Friends list. |
| `apply_operators(list)` | array of `{id, name, role, motto}` | Operator cards. |
| `apply_loadout(loadout)` | `primary`, `secondary`, `grenade`, `equipment`, `weapons[]` with `slot` | Loadout screen. |
| `apply_matchmaking(state)` | `status` of `searching`, `found`, `cancelled`; `detail`; `progress` 0–1 | `found` opens the lobby. |
| `apply_lobby(state)` | `open`, `mode`, `map`, `players[]`, `chat[]` | Opens the lobby when `open` is true. |
| `apply_match_loading(state)` | `status` `loading` or `ready`, `map`, `mode`, `detail`, `progress` | `ready` opens the HUD. This package does not load a map. |
| `apply_hud(state)` | `in_match`, `ally`, `enemy`, `time`, `health`, `mag`, `reserve`, `objective`, `feed` | Opens the HUD when `in_match` is true. |
| `apply_respawn(state)` | `active`, optional `killer`, `seconds` | `active` opens the overlay. |
| `apply_match_results(state)` | `victory`, `mode`, `score`, `mvp` | Closes overlays and opens results. |
| `apply_connection(state)` | `status` of `ok`, `idle`, `lost`, `reconnect`; `message`; `attempt` | Opens or closes the connection overlays. |
| `apply_device_probe(probe)` | output of `DeviceCapabilityService.probe()` | Device screen. Do not invent missing keys. |
| `apply_graphics_recommendation(rec)` | preset dictionary from the service | Shown until the player applies it. |
| `apply_benchmark(state)` | `running`, `samples`, `avg_fps` | Progress line. |

Mark demo rows with `mock: true` only inside `res://demo`. The menu shows a preview banner when that flag or `session.mock` is set.

## Menu soldier

`res://ui/scenes/MenuSoldier.tscn` is a procedural preview rig with an `AnimationPlayer` library `preview/idle`. It is not the gameplay character.

From the game, after the main menu exists:

```
var viewport := current_menu.get_node(".../SoldierViewport")
var soldier := viewport.get_node("MenuSoldier")
soldier.attach_external_rig(your_existing_rig.duplicate())
```

`attach_external_rig` parents the rig under `ExternalRigMount` and hides the procedural mesh. Do not replace `MenuSoldier` with a `TextureRect`.

## Touch layout

`TouchLayout.default()` and `TouchLayout.sanitize(layout)`.

Each control is `{x, y, scale}` in 0–1 viewport space: `move`, `look`, `fire`, `ads`, `jump`, `crouch`, `reload`, `grenade`, `interact`.

`TouchControls` emits `move_vector(Vector2)`, `look_vector(Vector2)`, and `action_pressed(action, pressed)`. Wire those to the existing controller. Do not read them back as authority.

## Operator ability: Dust Veil

Operator id `ng_fade` (callsign Fade). Rules live in `res://ui/scripts/FadeAbility.gd`. The UI does not turn the pawn invisible by itself.

- Invisible for 3.2 seconds
- Only when health is under 50 and more than 2 enemies are inside 4 meters
- Then 80 seconds before it can trigger again

```
if FadeAbility.try_trigger(hp, enemies_within_4m, cooldown_left):
    cooldown_left = FadeAbility.COOLDOWN
    # hide the pawn for FadeAbility.DURATION
```

## What this package will not do

- Build or stream the map
- Spawn peers or replace the multiplayer stack
- Move the character controller
- Call Supabase, Google, or Facebook
- Claim a measured FPS for a phone it has not benchmarked

## Additions in the overhaul (additive; nothing above changed)

Signals: `request_email_verify(email, code)`, `request_email_resend(email)`, `request_password_update(email, code, new_password)`. `request_login` also carries methods `"email"` and `"email_register"`.

Screens: `verify_email`, `reset_password`.

Calls into the UI: `apply_auth_flow(flow, message)` (flows `verify_email`, `recovery_sent`, `password_updated`), `apply_selected_map(map)`, `set_menu_rig(rig)`, `back()`.

State: `UIState.auth_methods` (default `["email"]`), `selected_map`, `reduce_motion`, `haptics`, `has_session()`.

Rules: non-public screens redirect to login without a session; `apply_session({})` clears player state and returns to login.
