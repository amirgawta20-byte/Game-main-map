extends PhoenixScreen
## Main menu. Every value shown here comes from UIState. Nothing is baked into art.
## The centre stage is a 3D viewport hosting MenuSoldier; the game replaces the
## preview soldier by calling UIManager.set_menu_rig(rig).

const MODES := ["TDM", "DOMINATION", "SEARCH & DESTROY", "FREE FOR ALL"]
const NAV := [
	["MULTIPLAYER", "Online matches", "lobby_or_queue"],
	["LOADOUT", "Weapons and gear", "loadout"],
	["OPERATORS", "Select character", "operators"],
	["PROFILE", "Stats and progress", "profile"],
	["FRIENDS", "Squad list", "friends"],
	["SETTINGS", "Graphics, audio, controls", "graphics"],
]
const ICON := preload("res://ui/assets/icons/phoenix_icon.svg")

var _name: Label
var _level: Label
var _xp: ProgressBar
var _avatar: TextureRect
var _cash: Label
var _gems: Label
var _net: Label
var _banner: Label
var _map_label: Label
var _match_label: Label
var _mode: String = "TDM"
var _mode_buttons: Dictionary = {}
var _nav_buttons: Array = []
var _stage: SubViewportContainer
var _viewport: SubViewport
var _soldier: Node3D
var _rig_attached: Node3D = null

func _build() -> void:
	add_child(UiFactory.background("res://ui/assets/backgrounds/home_bg.jpg", 0.3))
	_build_stage()
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var page := UiFactory.vbox(12)
	UiFactory.expand(page)
	margin.add_child(page)
	page.add_child(_build_top_bar())
	var middle := UiFactory.hbox(16)
	UiFactory.expand(middle)
	page.add_child(middle)
	middle.add_child(_build_left())
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFactory.expand(spacer)
	middle.add_child(spacer)
	middle.add_child(_build_right())
	Motion.stagger_in(_nav_buttons)

# ---------------------------------------------------------------- stage

func _build_stage() -> void:
	_stage = SubViewportContainer.new()
	_stage.stretch = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.anchor_left = 0.30
	_stage.anchor_right = 0.70
	_stage.anchor_top = 0.04
	_stage.anchor_bottom = 1.0
	add_child(_stage)
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.gui_disable_input = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_stage.add_child(_viewport)
	_soldier = (load("res://ui/scenes/MenuSoldier.tscn") as PackedScene).instantiate() as Node3D
	_viewport.add_child(_soldier)
	_apply_stage_quality()

## The stage renders at a fraction of the screen. Lower render scale means a
## smaller stage buffer, which is the cheap place to save GPU time on mid-range phones.
func _apply_stage_quality() -> void:
	var render_scale: float = float(UIState.graphics.get("render_scale", 0.75))
	if render_scale < 0.65:
		_stage.stretch_shrink = 3
	elif render_scale < 0.9:
		_stage.stretch_shrink = 2
	else:
		_stage.stretch_shrink = 1

func _sync_rig() -> void:
	var wanted: Node3D = UIManager.menu_rig
	if wanted == _rig_attached:
		return
	_detach_rig()
	if wanted != null and is_instance_valid(wanted) and _soldier != null:
		if wanted.get_parent() != null:
			wanted.get_parent().remove_child(wanted)
		_soldier.call("attach_external_rig", wanted)
		_rig_attached = wanted

## Take the game's rig back out before this screen is freed, or it would be freed with it.
func _detach_rig() -> void:
	if _rig_attached != null and is_instance_valid(_rig_attached) and _rig_attached.get_parent() != null:
		_rig_attached.get_parent().remove_child(_rig_attached)
	_rig_attached = null

# ---------------------------------------------------------------- layout

func _build_top_bar() -> Control:
	var bar := UiFactory.hbox(12)
	bar.add_child(UiFactory.label("PROJECT\nPHOENIX", 28))
	var profile_card := UiFactory.panel(true)
	var row := UiFactory.hbox(10)
	profile_card.add_child(row)
	_avatar = TextureRect.new()
	_avatar.custom_minimum_size = Vector2(56, 56)
	_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(_avatar)
	var info := UiFactory.vbox(2)
	_name = UiFactory.label("—", 22)
	_level = UiFactory.muted("Lv —", 15)
	_xp = UiFactory.progress()
	_xp.custom_minimum_size = Vector2(200, 8)
	info.add_child(_name)
	info.add_child(_level)
	info.add_child(_xp)
	row.add_child(info)
	bar.add_child(profile_card)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiFactory.expand(gap, true, false)
	bar.add_child(gap)
	_banner = UiFactory.mock_banner("")
	bar.add_child(_banner)
	_cash = UiFactory.label("N —", 20)
	_gems = UiFactory.label("—", 20)
	bar.add_child(_stat_panel("CASH", _cash))
	bar.add_child(_stat_panel("GEMS", _gems))
	_net = UiFactory.muted("—", 14)
	bar.add_child(_stat_panel("NETWORK", _net))
	return bar

func _stat_panel(title: String, value: Label) -> Control:
	var panel := UiFactory.panel(true)
	var box := UiFactory.vbox(0)
	box.add_child(UiFactory.muted(title, 11))
	box.add_child(value)
	panel.add_child(box)
	return panel

func _build_left() -> Control:
	var col := UiFactory.vbox(8)
	col.custom_minimum_size = Vector2(360, 0)
	var play := UiFactory.button("PLAY MATCH    Quick match", "primary")
	play.custom_minimum_size = Vector2(0, 64)
	play.pressed.connect(func() -> void: UIManager.request_matchmaking.emit(_mode, {"source": "play"}))
	col.add_child(play)
	_nav_buttons.append(play)
	for entry in NAV:
		var item: Array = entry
		var button: Button = _action(str(item[0]), str(item[1]), _nav.bind(str(item[2])))
		col.add_child(button)
		_nav_buttons.append(button)
	var events := UiFactory.button("EVENTS    Coming soon", "ghost")
	events.disabled = true
	col.add_child(events)
	return col

func _build_right() -> Control:
	var col := UiFactory.vbox(10)
	col.custom_minimum_size = Vector2(380, 0)
	col.alignment = BoxContainer.ALIGNMENT_END
	var mode_panel := UiFactory.panel(true)
	var mode_box := UiFactory.vbox(6)
	mode_panel.add_child(mode_box)
	mode_box.add_child(UiFactory.muted("MODE", 13))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for entry in MODES:
		var mode: String = str(entry)
		var button := UiFactory.button(mode, "primary" if mode == _mode else "ghost")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_mode.bind(mode, button))
		_mode_buttons[mode] = button
		grid.add_child(button)
	mode_box.add_child(grid)
	col.add_child(mode_panel)
	var map_panel := UiFactory.panel(true)
	var map_box := UiFactory.vbox(4)
	map_panel.add_child(map_box)
	map_box.add_child(UiFactory.muted("CURRENT MAP", 13))
	_map_label = UiFactory.label("—", 20)
	map_box.add_child(_map_label)
	_match_label = UiFactory.muted("", 14)
	_match_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_box.add_child(_match_label)
	col.add_child(map_panel)
	var row := UiFactory.hbox(8)
	var create := UiFactory.button("CREATE MATCH", "ghost")
	create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create.pressed.connect(_create)
	row.add_child(create)
	var join := UiFactory.button("JOIN MATCH", "ghost")
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.pressed.connect(_join_prompt)
	row.add_child(join)
	col.add_child(row)
	var start := UiFactory.button("START MATCH", "primary")
	start.custom_minimum_size = Vector2(0, 64)
	start.pressed.connect(func() -> void: UIManager.request_matchmaking.emit(_mode, {"source": "start"}))
	col.add_child(start)
	return col

# ---------------------------------------------------------------- actions

func _action(title: String, sub: String, cb: Callable) -> Button:
	var b := UiFactory.button("%s    %s" % [title, sub], "default")
	b.pressed.connect(cb)
	return b

func _nav(action: String) -> void:
	if action == "lobby_or_queue":
		if UIState.lobby.is_empty():
			UIManager.go("matchmaking")
		else:
			UIManager.go("lobby")
		return
	UIManager.go(action)

func _select_mode(mode: String, which: Button) -> void:
	_mode = mode
	for key in _mode_buttons.keys():
		_mode_buttons[key].set("variant", "primary" if key == mode else "ghost")
	which.set("variant", "primary")

func _create() -> void:
	UIManager.request_create_match.emit({"mode": _mode, "map": str(UIState.selected_map.get("id", ""))})
	UIManager.notify("Create-match request sent. Waiting for the multiplayer service.")

func _join_prompt() -> void:
	UIManager.go("matchmaking", {"join": true})

# ---------------------------------------------------------------- lifecycle

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_sync_rig()

func on_exit() -> void:
	stop_watch()
	_detach_rig()
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func refresh() -> void:
	if _name == null:
		return
	var profile: Dictionary = UIState.profile
	_name.text = str(profile.get("name", UIState.session.get("name", "Soldier")))
	_level.text = "Lv %s" % str(profile.get("level", "—"))
	var xp_max: float = float(profile.get("xp_max", 0))
	_xp.visible = xp_max > 0.0
	if xp_max > 0.0:
		_xp.value = clampf(float(profile.get("xp", 0)) / xp_max, 0.0, 1.0) * 100.0
	_avatar.texture = UIState.photo if UIState.photo != null else ICON
	if profile.has("naira"):
		_cash.text = "N %s" % str(profile["naira"])
	else:
		_cash.text = "N —"
	_gems.text = str(profile["diamonds"]) if profile.has("diamonds") else "—"
	_banner.text = "PREVIEW DATA" if (bool(profile.get("mock", false)) or UIState.is_mock_session()) else ""
	_net.text = _network_text()
	var map_name: String = str(UIState.selected_map.get("name", ""))
	_map_label.text = map_name if map_name != "" else "No map selected"
	if UIState.hud.is_empty():
		_match_label.text = "No live match on this client."
	else:
		_match_label.text = "%s   %s — %s" % [UIState.hud.get("map", "Match"), UIState.hud.get("ally", 0), UIState.hud.get("enemy", 0)]
	_apply_stage_quality()
	_sync_rig()

func _network_text() -> String:
	var status: String = str(UIState.connection.get("status", "idle"))
	var ping: int = int(UIState.connection.get("ping", -1))
	match status:
		"ok":
			return "ONLINE  %d ms" % ping if ping >= 0 else "ONLINE"
		"lost":
			return "OFFLINE"
		"reconnect":
			return "RECONNECTING"
		_:
			return "—"
