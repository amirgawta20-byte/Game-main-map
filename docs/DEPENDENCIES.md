# Dependencies

Runtime

- Godot 4.4 or newer. Validated with Godot 4.4.1.stable official, Linux headless.
- No Godot plugins or AssetLib packages.
- Fonts bundled under `ui/assets/fonts`:
  - Rajdhani (Bold, Medium, SemiBold) — SIL Open Font License 1.1
  - Barlow Condensed (Medium, SemiBold) — SIL Open Font License 1.1
- Photographic plates in `ui/assets/backgrounds` and `ui/assets/references` are the project’s supplied references. Do not replace them with generated stand-ins.

The game project supplies, outside this package

- Android export templates and the release keystore
- Supabase project, Google OAuth client, Facebook Login app
- The existing multiplayer stack and character controller
- The rigged soldier passed into `MenuSoldier.attach_external_rig()`

This package does not download those at editor startup.
