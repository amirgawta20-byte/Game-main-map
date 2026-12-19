extends PhoenixScreen

var _list: VBoxContainer
var _id: LineEdit
var _banner: Label

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.68)
	body.add_child(UiFactory.header("FRIENDS", "main_menu"))
	_banner = UiFactory.mock_banner("")
	body.add_child(_banner)
	var add_row := UiFactory.hbox(8)
	body.add_child(add_row)
	_id = UiFactory.field("Friend id or callsign")
	_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_row.add_child(_id)
	var add := UiFactory.button("ADD", "primary")
	add.custom_minimum_size = Vector2(120, 48)
	add.pressed.connect(func() -> void: UIManager.request_friend_action.emit("add", _id.text.strip_edges()))
	add_row.add_child(add)
	var scroll := UiFactory.scroll()
	body.add_child(scroll)
	_list = UiFactory.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _list == null:
		return
	var any_mock := false
	for child in _list.get_children():
		child.queue_free()
	if UIState.friends.is_empty():
		_list.add_child(UiFactory.muted("No friends in the current snapshot.", 16))
	for friend in UIState.friends:
		if bool(friend.get("mock", false)):
			any_mock = true
		var row := UiFactory.hbox(8)
		var card := preload("res://ui/components/PlayerCard.tscn").instantiate()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		card.setup(friend)
		var invite := UiFactory.button("INVITE", "ghost")
		var fid := str(friend.get("id", ""))
		invite.pressed.connect(func() -> void: UIManager.request_friend_action.emit("invite", fid))
		row.add_child(invite)
		var remove := UiFactory.button("REMOVE", "danger")
		remove.pressed.connect(func() -> void: UIManager.request_friend_action.emit("remove", fid))
		row.add_child(remove)
		_list.add_child(row)
	_banner.text = "DEMO FRIEND LIST" if any_mock else ""
