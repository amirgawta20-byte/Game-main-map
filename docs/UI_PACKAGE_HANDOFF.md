# Continue development

Last checkpoint: 2026-10-30. The UI package is complete and the headless Godot check passed.

If a later session is asked to continue, do not rebuild screens that already exist. Read `DEVELOPMENT_PROGRESS.json` first.

## Finished

- All required landscape screens, controllers, theme, components, and adapters.
- Mock services isolated under `demo/`.
- Integration contract at `ui/integration/UIIntegrationContract.md`.
- `demo/validate.gd` compiles every script and instantiates every screen.

## Do not

- Build the map.
- Replace the character controller or the multiplayer stack.
- Hardcode Supabase, Google, or Facebook secrets.
- Treat Snapdragon 732G as a 1080p60 device without a benchmark on that phone.
- Design portrait gameplay screens.

## If something fails to import

1. Open the project in Godot 4.4+.
2. Run `godot --headless --path . --script res://demo/validate.gd --quit`.
3. Fix the script named in the log. Do not regenerate the package from scratch.
