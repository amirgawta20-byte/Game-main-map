extends PhoenixScreen

var _list: VBoxContainer
var _title: Label
var _map: Label
var _count: Label
var _banner: Label
var _chat: VBoxContainer

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.55)
	body.add_child(UiFactory.header("MULTIPLAYER LOBBY", "main_menu"))
	_banner = UiFactory.mock_banner("")
	body.add_child(_banner)
	var row := UiFactory.hbox(12)
	UiFactory.expand(row)
	body.add_child(row)
	var info := UiFactory.panel(false)
	info.custom_minimum_size = Vector2(280, 0)
	row.add_child(info)
	var info_box := UiFactory.vbox(6)
	info.add_child(info_box)
	_title = UiFactory.label("TEAM DEATHMATCH", 26)
	_map = UiFactory.muted("Map pending", 16)
	_count = UiFactory.label("0 / 0", 20, Color(0.89, 0.7, 0.24))
	info_box.add_child(_title)
	info_box.add_child(_map)
	info_box.add_child(_count)
	info_box.add_child(UiFactory.muted("Map art is a reference plate. The playable map stays in the game project.", 13))
	var roster_panel := UiFactory.panel(false)
	roster_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(roster_panel)
	var roster := UiFactory.vbox(6)
	roster_panel.add_child(roster)
	roster.add_child(UiFactory.muted("SQUAD", 12))
	var scroll := UiFactory.scroll()
	roster.add_child(scroll)
	_list = UiFactory.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var side := UiFactory.vbox(8)
	side.custom_minimum_size = Vector2(280, 0)
	row.add_child(side)
	var chat_panel := UiFactory.panel(true)
	UiFactory.expand(chat_panel)
	side.add_child(chat_panel)
	var chat_box := UiFactory.vbox(4)
	chat_panel.add_child(chat_box)
	chat_box.add_child(UiFactory.muted("TEAM VOICE  ·  TEXT MIRROR", 12))
	_chat = UiFactory.vbox(2)
	chat_box.add_child(_chat)
	var start := UiFactory.button("START", "primary")
	start.custom_minimum_size = Vector2(0, 56)
	start.pressed.connect(func() -> void: UIManager.request_start_match.emit())
	side.add_child(start)
	var leave := UiFactory.button("LEAVE LOBBY", "danger")
	leave.pressed.connect(func() -> void: UIManager.request_leave_match.emit())
	side.add_child(leave)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _list == null:
		return
	var lobby := UIState.lobby
	_title.text = str(lobby.get("mode", "WAITING"))
	_map.text = str(lobby.get("map", "Map will arrive with the lobby snapshot"))
	var players: Array = lobby.get("players", [])
	_count.text = "%d / %s" % [players.size(), str(lobby.get("capacity", "—"))]
	_banner.text = "DEMO ROSTER — not a live server" if bool(lobby.get("mock", false)) else ""
	for child in _list.get_children():
		child.queue_free()
	if players.is_empty():
		_list.add_child(UiFactory.muted("No players yet. The multiplayer service has not pushed a roster.", 14))
	else:
		var card_scene := preload("res://ui/components/PlayerCard.tscn")
		for player in players:
			var card := card_scene.instantiate()
			_list.add_child(card)
			card.setup(player)
	for child in _chat.get_children():
		child.queue_free()
	var lines: Array = lobby.get("chat", [])
	if lines.is_empty():
		_chat.add_child(UiFactory.muted("Voice lines appear here when the game pushes them.", 13))
	else:
		for line in lines:
			_chat.add_child(UiFactory.muted("%s: %s" % [line.get("name", ""), line.get("text", "")], 14))
