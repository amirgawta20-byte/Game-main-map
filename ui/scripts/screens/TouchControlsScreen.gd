extends PhoenixScreen

var _pad: TouchControls
var _hint: Label

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_street.jpg", 0.55)
	var top := UiFactory.header("TOUCH CONTROLS", "graphics")
	body.add_child(top)
	_hint = UiFactory.muted("Drag each control. Landscape only. Saving sends the layout to the game; it does not move the soldier.", 14)
	body.add_child(_hint)
	var frame := UiFactory.panel(true)
	UiFactory.expand(frame)
	body.add_child(frame)
	_pad = preload("res://ui/components/TouchControls.tscn").instantiate() as TouchControls
	_pad.edit_mode = true
	_pad.set_layout(UIState.touch_layout)
	_pad.layout_changed.connect(func(layout: Dictionary) -> void: UIState.touch_layout = layout)
	frame.add_child(_pad)
	var row := UiFactory.hbox(8)
	body.add_child(row)
	var save := UiFactory.button("SAVE LAYOUT", "primary")
	save.pressed.connect(func() -> void:
		UIManager.request_touch_layout_save.emit(UIState.touch_layout.duplicate(true))
		UIManager.notify("Touch layout save requested.")
	)
	row.add_child(save)
	var reset := UiFactory.button("RESET", "danger")
	reset.pressed.connect(func() -> void:
		UIState.touch_layout = TouchLayout.default()
		_pad.set_layout(UIState.touch_layout)
	)
	row.add_child(reset)

func on_enter(_payload: Dictionary) -> void:
	if _pad:
		_pad.set_layout(UIState.touch_layout)
