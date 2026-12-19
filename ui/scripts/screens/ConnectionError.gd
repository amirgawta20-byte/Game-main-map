extends PhoenixScreen

var _message: Label

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.04, 0.78)
	UiFactory.fill(dim)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var card := UiFactory.panel(false)
	card.custom_minimum_size = Vector2(460, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	margin.add_child(card)
	var box := UiFactory.vbox(8)
	card.add_child(box)
	box.add_child(UiFactory.muted("CONNECTION", 13))
	box.add_child(UiFactory.label("LINK LOST", 40, Color(1, 0.45, 0.38)))
	_message = UiFactory.muted("The match server stopped responding.", 15)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_message)
	var retry := UiFactory.button("RECONNECT", "primary")
	retry.pressed.connect(func() -> void: UIManager.apply_connection({"status": "reconnect", "attempt": 1, "message": "Trying the match server again."}))
	box.add_child(retry)
	var menu := UiFactory.button("RETURN TO MENU", "danger")
	menu.pressed.connect(func() -> void:
		UIManager.apply_connection({"status": "idle", "message": ""})
		UIManager.request_leave_match.emit()
		UIManager.go("main_menu")
	)
	box.add_child(menu)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _message == null:
		return
	_message.text = str(UIState.connection.get("message", "The match server stopped responding."))
	if bool(UIState.connection.get("mock", false)):
		_message.text += "  ·  DEMO"
