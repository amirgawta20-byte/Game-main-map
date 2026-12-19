extends PhoenixScreen

var _name: LineEdit
var _stats: Label
var _history: VBoxContainer
var _portrait: TextureRect
var _banner: Label

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.66)
	body.add_child(UiFactory.header("PLAYER PROFILE", "main_menu"))
	_banner = UiFactory.mock_banner("")
	body.add_child(_banner)
	var row := UiFactory.hbox(16)
	UiFactory.expand(row)
	body.add_child(row)
	var left := UiFactory.panel(false)
	left.custom_minimum_size = Vector2(320, 0)
	row.add_child(left)
	var id_box := UiFactory.vbox(8)
	left.add_child(id_box)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	id_box.add_child(_portrait)
	_name = UiFactory.field("Callsign")
	id_box.add_child(_name)
	var save := UiFactory.button("SAVE PROFILE", "primary")
	save.pressed.connect(func() -> void:
		var next := UIState.profile.duplicate(true)
		next["name"] = _name.text.strip_edges()
		UIManager.request_profile_update.emit(next)
	)
	id_box.add_child(save)
	var photo := UiFactory.button("CHANGE PHOTO", "default")
	photo.pressed.connect(func() -> void: UIManager.go("photo"))
	id_box.add_child(photo)
	var logout := UiFactory.button("LOG OUT", "danger")
	logout.pressed.connect(func() -> void: UIManager.request_logout.emit())
	id_box.add_child(logout)
	var right := UiFactory.panel(false)
	UiFactory.expand(right)
	row.add_child(right)
	var stats_box := UiFactory.vbox(8)
	right.add_child(stats_box)
	_stats = UiFactory.label("—", 20)
	stats_box.add_child(_stats)
	stats_box.add_child(UiFactory.muted("MATCH HISTORY", 12))
	var scroll := UiFactory.scroll()
	stats_box.add_child(scroll)
	_history = UiFactory.vbox(4)
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_history)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _name == null:
		return
	var profile := UIState.profile
	if not _name.has_focus():
		_name.text = str(profile.get("name", ""))
	_stats.text = "Lv %s    K %s    D %s    K/D %s" % [profile.get("level", "—"), profile.get("kills", "—"), profile.get("deaths", "—"), UIState.kd_text() if profile.has("kills") else "—"]
	_banner.text = "DEMO PROFILE" if bool(profile.get("mock", false)) else ""
	_portrait.texture = UIState.photo
	for child in _history.get_children():
		child.queue_free()
	var history: Array = profile.get("history", [])
	if history.is_empty():
		_history.add_child(UiFactory.muted("No matches recorded yet.", 14))
	else:
		for item in history:
			_history.add_child(UiFactory.muted("%s   %s   %s" % [item.get("map", ""), item.get("result", ""), item.get("score", "")], 15))
