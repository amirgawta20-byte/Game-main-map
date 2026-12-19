extends PhoenixScreen
## Mobile landscape HUD. Touch output is signals only — the character controller is not in this package.

var _ally: Label
var _enemy: Label
var _timer: Label
var _health: ProgressBar
var _ammo: Label
var _feed: VBoxContainer
var _objective: Label
var _pad: TouchControls
var _move_readout: Label

func _build() -> void:
	add_child(UiFactory.background("res://ui/assets/backgrounds/bg_street.jpg", 0.15))
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root)
	_pad = preload("res://ui/components/TouchControls.tscn").instantiate() as TouchControls
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.set_layout(UIState.touch_layout)
	_pad.move_vector.connect(func(v: Vector2) -> void:
		if _move_readout:
			_move_readout.text = "MOVE  %.2f, %.2f" % [v.x, v.y]
	)
	_pad.action_pressed.connect(func(action: String, pressed: bool) -> void:
		UIManager.notify("%s %s" % [action.to_upper(), "down" if pressed else "up"])
	)
	root.add_child(_pad)
	var top := UiFactory.hbox(16)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 56
	root.add_child(top)
	_ally = UiFactory.label("32", 28, Color(0.45, 0.75, 1))
	_timer = UiFactory.label("04:18", 22)
	_enemy = UiFactory.label("28", 28, Color(1, 0.45, 0.4))
	top.add_child(_ally)
	var grow := Control.new()
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(grow)
	top.add_child(_timer)
	var grow2 := Control.new()
	grow2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(grow2)
	top.add_child(_enemy)
	var pause := UiFactory.button("II", "ghost")
	pause.custom_minimum_size = Vector2(56, 44)
	pause.pressed.connect(func() -> void: UIManager.open_overlay("pause"))
	top.add_child(pause)
	var left := UiFactory.vbox(4)
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_top = -90
	left.offset_right = 280
	left.offset_bottom = -8
	root.add_child(left)
	_health = UiFactory.progress()
	_health.max_value = 100
	left.add_child(_health)
	_ammo = UiFactory.label("30 / 120", 20)
	left.add_child(_ammo)
	_objective = UiFactory.muted("Objective feed", 13)
	left.add_child(_objective)
	_move_readout = UiFactory.muted("MOVE  0, 0", 12)
	left.add_child(_move_readout)
	_feed = UiFactory.vbox(2)
	_feed.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_feed.offset_top = 64
	_feed.offset_left = 8
	_feed.offset_right = 320
	root.add_child(_feed)
	var map_frame := UiFactory.panel(true)
	map_frame.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_frame.offset_left = -150
	map_frame.offset_top = 64
	map_frame.offset_right = -8
	map_frame.offset_bottom = 200
	root.add_child(map_frame)
	map_frame.add_child(UiFactory.muted("MINIMAP\nTexture is supplied by the game.", 12))
	if UIState.demo_tools:
		var demo := UiFactory.hbox(6)
		demo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		demo.offset_top = -48
		demo.offset_bottom = -8
		root.add_child(demo)
		var die := UiFactory.button("DEMO DEATH", "danger")
		die.pressed.connect(func() -> void: UIManager.apply_respawn({"active": true, "killer": "NaijaSniper", "seconds": 5, "mock": true}))
		demo.add_child(die)
		var end := UiFactory.button("DEMO RESULT", "ghost")
		end.pressed.connect(func() -> void: UIManager.apply_match_results({"result": "victory", "mode": "Team Deathmatch", "ally": 50, "enemy": 42, "mock": true, "mvp": UIState.profile.get("name", "You"), "kills": 12, "deaths": 4}))
		demo.add_child(end)
		var drop := UiFactory.button("DEMO DISCONNECT", "ghost")
		drop.pressed.connect(func() -> void: UIManager.apply_connection({"status": "lost", "message": "Lost the match server.", "attempt": 0, "mock": true}))
		demo.add_child(drop)

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	if _pad:
		_pad.set_layout(UIState.touch_layout)

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _ally == null:
		return
	var hud := UIState.hud
	_ally.text = str(hud.get("ally", "—"))
	_enemy.text = str(hud.get("enemy", "—"))
	_timer.text = str(hud.get("time", "--:--"))
	_health.value = float(hud.get("health", 0))
	_ammo.text = "%s / %s" % [hud.get("mag", "—"), hud.get("reserve", "—")]
	_objective.text = str(hud.get("objective", ""))
	for child in _feed.get_children():
		child.queue_free()
	for line in hud.get("feed", []):
		_feed.add_child(UiFactory.muted(str(line), 13))
