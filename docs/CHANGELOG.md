# Changelog

## 0.1.0 - overhaul of the delivered UI package
- Fixed: main menu rebuilt as live UI (was a screenshot with invisible buttons and fake data).
- Fixed: Android back handling, duplicate menu mounts, signed-out access, logout routing, input during transitions, button tween conflicts, spinner processing while hidden.
- Added: email sign-in, registration, 6-digit verification, password reset; validation, busy timeout, keyboard avoidance.
- Added: Motion helpers (reduce-motion aware), Low/Medium/High graphics tiers, settings persistence service.
- Added: Supabase client services and SQL (schema, RLS with column grants, triggers, server-only result function, avatar bucket).
- Added: MapContract, GameSession, NetworkSessionBase; unit tests and a live-mount validator; Android export presets; hardened `.gitignore`.
- Changed: the hardcoded map name is now `UIState.selected_map`; 2D MSAA off; background textures VRAM-compressed.
- Moved: original package docs under `docs/`.
