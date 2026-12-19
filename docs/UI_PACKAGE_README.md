# Project Phoenix UI

Landscape interface for Warzone Nigeria, a Nigerian military multiplayer shooter in Godot 4.

This folder is the package another developer imports. It is not a second game.

## Open the demonstration

1. Install Godot 4.4 or newer (validated on 4.4.1 stable).
2. Import this folder as a project (`project.godot`).
3. Press Play. The window is landscape, 1920×1080, stretched.
4. Walk the screens, or use the SCREENS list at the bottom right.

`res://demo` wires mock services so buttons move. Those mocks are labeled. They do not contact Supabase, Google, Facebook, or a match server.

## Import into the game

1. Copy `res://ui` only. Leave `res://demo` behind.
2. Add the autoloads in this order:

```
UIState="*res://ui/scripts/UIState.gd"
UIManager="*res://ui/scripts/UIManager.gd"
```

3. Set the handheld orientation to sensor landscape.
4. Extend the adapters in `res://ui/integration` and call `connect_ui()`.
5. Read `res://ui/integration/UIIntegrationContract.md` before wiring signals.

The main menu center is a `SubViewport` with `MenuSoldier.tscn`: a procedural rig and an idle `AnimationPlayer`. Call `attach_external_rig()` with the game’s existing soldier. Do not swap that viewport for a still image.

## Headless check

```
godot --headless --path . --script res://demo/validate.gd --quit
```

Exit 0 means the theme loaded, every script compiled, and every screen instantiated.

## Layout

```
ui/scenes          one scene per screen
ui/scripts         UIManager, UIState, screen scripts
ui/components      buttons, cards, touch controls, spinner
ui/integration     adapters, device benchmark, this contract
ui/themes          MilitaryTheme.tres
ui/assets          reference plates, Rajdhani, Barlow Condensed
demo               standalone mock services only
```

## Not included

Android export templates, the map, the character controller, the multiplayer server, and provider credentials. No phone in this environment was used to measure Snapdragon 732G frame time. The device screen starts that chipset at 70% render scale and 30 FPS until a benchmark on the device says otherwise.
