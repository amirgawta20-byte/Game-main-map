extends PhoenixScreen

var _headline: Label
var _score: Label
var _detail: Label
var _player: AnimationPlayer

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.55)
	var box := UiFactory.vbox(8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(box)
	_headline = UiFactory.label("VICTORY", 72, Color(0.4, 1, 0.55))
	_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_headline)
	_score = UiFactory.label("—", 36)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_score)
	_detail = UiFactory.muted("", 16)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_detail)
	var row := UiFactory.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var again := UiFactory.button("PLAY AGAIN", "primary")
	again.pressed.connect(func() -> void: UIManager.request_matchmaking.emit(str(UIState.results.get("mode", "TDM")), {"again": true}))
	row.add_child(again)
	var lobby := UiFactory.button("RETURN TO LOBBY", "default")
	lobby.pressed.connect(func() -> void: UIManager.request_return_to_lobby.emit())
	row.add_child(lobby)
	var menu := UiFactory.button("MAIN MENU", "ghost")
	menu.pressed.connect(func() -> void: UIManager.go("main_menu"))
	row.add_child(menu)
	_player = AnimationPlayer.new()
	add_child(_player)

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	_play_banner()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _headline == null:
		return
	var result := str(UIState.results.get("result", "victory")).to_lower()
	var victory := result == "victory" or result == "win"
	_headline.text = "VICTORY" if victory else "DEFEAT"
	_headline.add_theme_color_override("font_color", Color(0.45, 1, 0.55) if victory else Color(1, 0.35, 0.3))
	_score.text = "%s    %s - %s" % [UIState.results.get("mode", "MATCH"), UIState.results.get("ally", 0), UIState.results.get("enemy", 0)]
	_detail.text = "MVP %s    K %s    D %s%s" % [UIState.results.get("mvp", "—"), UIState.results.get("kills", "—"), UIState.results.get("deaths", "—"), "    ·    DEMO RESULT" if bool(UIState.results.get("mock", false)) else ""]

func _play_banner() -> void:
	if _player.has_animation("ui/stamp"):
		_player.play("ui/stamp")
		return
	var anim := Animation.new()
	anim.length = 0.45
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(".:scale"))
	anim.track_insert_key(idx, 0.0, Vector2(0.86, 0.86))
	anim.track_insert_key(idx, 0.45, Vector2.ONE)
	var lib := AnimationLibrary.new()
	lib.add_animation("stamp", anim)
	_player.add_animation_library("ui", lib)
	pivot_offset = size * 0.5
	_player.play("ui/stamp")
