# Test report

Date: 2026-10-30

Engine: Godot 4.4.1.stable.official.49a5bc7b6

Command:

```
godot --headless --path phoenix-ui --script res://demo/validate.gd --quit
```

Result: exit 0, `FAILURES 0`.

Checked

- `MilitaryTheme.tres` loads as a Theme resource.
- Every `.gd` file under the project recompiled, including `UIManager.gd`, `LoadingIndicator.gd`, `MatchmakingScreen.gd`, and `LoadoutScreen.gd` (these three had previously failed type inference).
- All 23 screen scenes instantiated and kept their scripts.
- Autoload order is `UIState` then `UIManager`.

Not checked

- No Android handset was attached. Snapdragon 732G / Adreno 618 was not frame-timed on hardware.
- No Google, Facebook, or Supabase project was configured. The demo adapters do not pretend otherwise.
- The procedural menu soldier was not captured from a GPU viewport in this environment. The scene, materials, and `preview/idle` animation compiled and are instantiated with the main menu.

The interactive page in the browser is a landscape review of the same screens. It is not the Godot package and it is not the multiplayer game.
