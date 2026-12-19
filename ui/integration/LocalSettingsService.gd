extends SettingsAdapter
class_name LocalSettingsService
## Saves graphics, audio and touch layout to user://phoenix_settings.cfg and applies
## what the engine can apply from here: render scale, FPS cap, MSAA and bus volumes.
## Shadows, textures and weather are game-specific, so listen to graphics_applied.
## Add as a node and call connect_ui() once; saved values load immediately.

signal graphics_applied(settings: Dictionary)

const PATH := "user://phoenix_settings.cfg"
const BUSES := {"master": "Master", "music": "Music", "sfx": "SFX", "voice": "Voice"}

func connect_ui() -> void:
	super.connect_ui()
	load_settings()
	apply_graphics(UIState.graphics)
	apply_audio(UIState.audio)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	var graphics: Dictionary = UIState.graphics.duplicate()
	for key in cfg.get_section_keys("graphics"):
		graphics[key] = cfg.get_value("graphics", key)
	var audio: Dictionary = UIState.audio.duplicate()
	for key in cfg.get_section_keys("audio"):
		audio[key] = cfg.get_value("audio", key)
	UIState.put("graphics", graphics)
	UIState.put("audio", audio)
	var layout: Variant = cfg.get_value("touch", "layout", {})
	if layout is Dictionary and not (layout as Dictionary).is_empty():
		UIState.put("touch_layout", TouchLayout.sanitize(layout))

func _save_section(section: String, values: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	if cfg.has_section(section):
		cfg.erase_section(section)
	for key in values.keys():
		cfg.set_value(section, str(key), values[key])
	if cfg.save(PATH) != OK:
		UIManager.notify("Settings could not be saved on this device.", "error")

func _on_graphics(settings: Dictionary) -> void:
	UIState.put("graphics", settings)
	_save_section("graphics", settings)
	apply_graphics(settings)
	UIManager.notify("Graphics saved.", "ok")

func _on_audio(settings: Dictionary) -> void:
	UIState.put("audio", settings)
	_save_section("audio", settings)
	apply_audio(settings)
	UIManager.notify("Audio saved.", "ok")

func _on_touch(layout: Dictionary) -> void:
	var clean: Dictionary = TouchLayout.sanitize(layout)
	UIState.put("touch_layout", clean)
	_save_section("touch", {"layout": clean})
	UIManager.notify("Touch layout saved.", "ok")

func apply_graphics(settings: Dictionary) -> void:
	var root: Window = get_tree().root
	root.scaling_3d_scale = clampf(float(settings.get("render_scale", 0.75)), 0.5, 1.0)
	Engine.max_fps = maxi(0, int(settings.get("fps_limit", 30)))
	match str(settings.get("msaa", "disabled")):
		"2x":
			root.msaa_3d = Viewport.MSAA_2X
		"4x":
			root.msaa_3d = Viewport.MSAA_4X
		_:
			root.msaa_3d = Viewport.MSAA_DISABLED
	graphics_applied.emit(settings)

func apply_audio(settings: Dictionary) -> void:
	for key in BUSES.keys():
		var index: int = AudioServer.get_bus_index(str(BUSES[key]))
		if index < 0:
			continue
		var level: float = clampf(float(settings.get(key, 80)) / 100.0, 0.0, 1.0)
		AudioServer.set_bus_mute(index, level <= 0.0)
		if level > 0.0:
			AudioServer.set_bus_volume_db(index, linear_to_db(level))
