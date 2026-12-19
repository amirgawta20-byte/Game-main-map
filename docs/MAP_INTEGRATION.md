# Integrating the battlefield map

No map exists in this repository and none was invented. When you send the map, do this in order.

## Inspect first (before touching anything)

Scenes and root node types, scripts and autoloads they expect, assets and import settings (textures, meshes, audio), scale (1 unit = 1 m?), collision layers and masks against the player controller, navigation data, lighting and environment (mobile renderer limits), draw-call and triangle budgets for an Adreno 618 class GPU, and any name clashes with this project's classes or autoloads. Report conflicts before merging; do not overwrite existing systems.

## What the map must provide

Its root script extends `MapContract` (or a thin adapter scene wraps it): `map_id`, `display_name`, `supported_modes`, `get_spawn_points(team)`, `get_bounds()`, `prepare()`, `release()`.

## What is already in place

| Need | Where |
|---|---|
| Loading screen with progress | `GameSession.begin_match()` drives `UIManager.apply_match_loading()` |
| Map shown in UI | `UIManager.apply_selected_map(info)`; no UI hardcodes a map name |
| HUD hand-off | `apply_match_loading({"status":"ready"})` opens the HUD |
| Pause | `GameSession.set_paused()`; online matches keep simulating |
| Results | `GameSession.end_match(results)` |
| Player controller, weapons, audio buses | Game project. UI talks through `apply_hud`, `request_*` signals and `LocalSettingsService` |
| Multiplayer session | `NetworkSessionBase` seam (no transport yet) |

## Per-map resource rules

Load through `GameSession` (threaded). Anything large and map-specific is freed in `MapContract.release()`. Do not register map code as an autoload.
