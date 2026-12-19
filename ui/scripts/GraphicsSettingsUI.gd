extends PhoenixScreen

var _scale: HSlider
var _scale_label: Label
var _fps: OptionButton
var _shadows: OptionButton
var _textures: OptionButton
var _weather: OptionButton
var _msaa: OptionButton
var _preset: Label
var _tier: String = ""
var _tier_buttons: Dictionary = {}

## Quality tiers fill the controls below; nothing is applied until APPLY is pressed.
## These are starting points, not performance promises: profile on the target device.
const TIERS := {
	"low": {"render_scale": 0.6, "fps_limit": 30, "shadows": "off", "textures": "low", "weather": "off", "msaa": "disabled"},
	"medium": {"render_scale": 0.75, "fps_limit": 30, "shadows": "low", "textures": "medium", "weather": "low", "msaa": "disabled"},
	"high": {"render_scale": 0.9, "fps_limit": 60, "shadows": "medium", "textures": "high", "weather": "medium", "msaa": "2x"},
}

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_street.jpg", 0.72)
	body.add_child(UiFactory.header("GRAPHICS", "main_menu"))
	var links := UiFactory.hbox(8)
	body.add_child(links)
	for pair in [["DEVICE", "device"], ["AUDIO", "audio"], ["TOUCH CONTROLS", "touch"]]:
		var b := UiFactory.button(pair[0], "ghost")
		var target := str(pair[1])
		b.pressed.connect(func() -> void: UIManager.go(target))
		links.add_child(b)
	var tiers := UiFactory.hbox(8)
	tiers.add_child(UiFactory.muted("QUALITY", 13))
	for tier_name in ["low", "medium", "high"]:
		var tier: String = str(tier_name)
		var tb := UiFactory.button(tier.to_upper(), "ghost")
		tb.custom_minimum_size = Vector2(120, 44)
		tb.pressed.connect(_choose_tier.bind(tier))
		_tier_buttons[tier] = tb
		tiers.add_child(tb)
	body.add_child(tiers)
	_preset = UiFactory.muted("Preset follows the device service. Nothing here is applied until you press Apply.", 14)
	_preset.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_preset)
	var card := UiFactory.panel(false)
	body.add_child(card)
	var form := UiFactory.vbox(8)
	card.add_child(form)
	_scale = UiFactory.slider(0.5, 1.0, float(UIState.graphics.get("render_scale", 0.75)), 0.05)
	_scale_label = UiFactory.label("75%", 16)
	_scale.value_changed.connect(func(v: float) -> void: _scale_label.text = "%d%%" % int(round(v * 100.0)))
	var scale_row := UiFactory.row_setting("Render scale", _scale)
	scale_row.add_child(_scale_label)
	form.add_child(scale_row)
	_fps = _options(["30", "40", "60", "0"])
	form.add_child(UiFactory.row_setting("FPS limit  (0 = uncapped)", _fps))
	_shadows = _options(["off", "low", "medium", "high"])
	form.add_child(UiFactory.row_setting("Shadows", _shadows))
	_textures = _options(["low", "medium", "high"])
	form.add_child(UiFactory.row_setting("Textures", _textures))
	_weather = _options(["off", "low", "medium"])
	form.add_child(UiFactory.row_setting("Weather", _weather))
	_msaa = _options(["disabled", "2x", "4x"])
	form.add_child(UiFactory.row_setting("MSAA", _msaa))
	_scale.value_changed.connect(func(_v: float) -> void: _clear_tier())
	for option in [_fps, _shadows, _textures, _weather, _msaa]:
		(option as OptionButton).item_selected.connect(func(_i: int) -> void: _clear_tier())
	var apply := UiFactory.button("APPLY GRAPHICS", "primary")
	apply.pressed.connect(_apply)
	form.add_child(apply)

func _choose_tier(tier: String) -> void:
	var values: Dictionary = TIERS[tier]
	_scale.value = float(values["render_scale"])
	_select(_fps, str(int(values["fps_limit"])))
	_select(_shadows, str(values["shadows"]))
	_select(_textures, str(values["textures"]))
	_select(_weather, str(values["weather"]))
	_select(_msaa, str(values["msaa"]))
	_set_tier(tier)
	UIManager.notify("%s quality loaded. Press APPLY GRAPHICS to use it." % tier.to_upper())

func _set_tier(tier: String) -> void:
	_tier = tier
	for key in _tier_buttons.keys():
		_tier_buttons[key].set("variant", "primary" if key == tier else "ghost")

func _clear_tier() -> void:
	if _tier != "":
		_set_tier("")

func _options(items: Array) -> OptionButton:
	var node := OptionButton.new()
	node.custom_minimum_size = Vector2(180, 40)
	for item in items:
		node.add_item(str(item))
	return node

func _select(node: OptionButton, value: String) -> void:
	for i in node.item_count:
		if node.get_item_text(i) == value:
			node.select(i)
			return

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	_sync_controls()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	var rec: Dictionary = UIState.graphics_recommendation
	if rec.is_empty():
		_preset.text = "No recommendation yet. Open Device optimization and run the benchmark."
	else:
		_preset.text = "%s — %s" % [rec.get("preset", "preset"), rec.get("reason", "")]

func _sync_controls() -> void:
	var g := UIState.graphics
	_scale.value = float(g.get("render_scale", 0.75))
	_select(_fps, str(int(g.get("fps_limit", 30))))
	_select(_shadows, str(g.get("shadows", "low")))
	_select(_textures, str(g.get("textures", "medium")))
	_select(_weather, str(g.get("weather", "low")))
	_select(_msaa, str(g.get("msaa", "disabled")))
	var saved: String = str(g.get("preset", ""))
	_set_tier(saved if TIERS.has(saved) else "")

func _apply() -> void:
	var settings := {
		"preset": _tier if _tier != "" else "manual",
		"render_scale": _scale.value,
		"fps_limit": int(_fps.get_item_text(_fps.selected)),
		"shadows": _shadows.get_item_text(_shadows.selected),
		"textures": _textures.get_item_text(_textures.selected),
		"weather": _weather.get_item_text(_weather.selected),
		"msaa": _msaa.get_item_text(_msaa.selected),
	}
	UIState.graphics = settings
	UIManager.request_graphics_update.emit(settings)
	UIManager.notify("Graphics update requested.")
