extends PhoenixScreen

var _row: HBoxContainer
var _detail: Label
var _selected := ""

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.6)
	body.add_child(UiFactory.header("OPERATORS", "main_menu"))
	_detail = UiFactory.muted("The roster arrives from the game. Selecting an operator sends a request; it does not change the authoritative loadout by itself.", 14)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_detail)
	var scroll := UiFactory.scroll()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_row = UiFactory.hbox(12)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_row)
	var confirm := UiFactory.button("CONFIRM OPERATOR", "primary")
	confirm.pressed.connect(func() -> void:
		if _selected != "":
			UIManager.request_operator_selection.emit(_selected)
			UIManager.notify("Operator request sent.")
	)
	body.add_child(confirm)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _row == null:
		return
	for child in _row.get_children():
		child.queue_free()
	if UIState.operators.is_empty():
		_row.add_child(UiFactory.muted("Waiting for the operator list.", 16))
		return
	_selected = UIState.selected_operator_id
	for op in UIState.operators:
		var card := UiFactory.panel(str(op.get("id", "")) != _selected)
		card.custom_minimum_size = Vector2(220, 280)
		var box := UiFactory.vbox(6)
		card.add_child(box)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(0, 160)
		swatch.clip_contents = true
		swatch.color = Color.from_string(str(op.get("color", "#3d4a2a")), Color(0.24, 0.3, 0.18))
		box.add_child(swatch)
		var portrait_path := str(op.get("portrait", ""))
		if portrait_path != "" and ResourceLoader.exists(portrait_path):
			var tex := load(portrait_path) as Texture2D
			if tex != null:
				var shot := TextureRect.new()
				shot.texture = tex
				shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				shot.set_anchors_preset(Control.PRESET_FULL_RECT)
				shot.offset_left = 0
				shot.offset_top = 0
				shot.offset_right = 0
				shot.offset_bottom = 0
				swatch.add_child(shot)
		box.add_child(UiFactory.muted(str(op.get("role", "OPERATOR")), 12))
		box.add_child(UiFactory.label(str(op.get("name", "Soldier")), 22))
		box.add_child(UiFactory.muted(str(op.get("motto", "")), 13))
		if op.has("ability"):
			var ability: Dictionary = op["ability"]
			box.add_child(UiFactory.muted(str(ability.get("name", "Ability")) + " — " + str(ability.get("summary", "")), 12))
		if bool(op.get("mock", false)):
			box.add_child(UiFactory.mock_banner("DEMO OPERATOR"))
		var pick := UiFactory.button("SELECT", "primary" if str(op.get("id")) == _selected else "ghost")
		var id := str(op.get("id", ""))
		pick.pressed.connect(func() -> void:
			_selected = id
			UIState.selected_operator_id = id
			refresh()
		)
		box.add_child(pick)
		_row.add_child(card)
