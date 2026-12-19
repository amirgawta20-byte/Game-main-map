extends PhoenixScreen

var _attempt: Label
var _spin: Control

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.02, 0.8)
	UiFactory.fill(dim)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var box := UiFactory.vbox(10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(box)
	_spin = preload("res://ui/components/LoadingIndicator.tscn").instantiate()
	_spin.custom_minimum_size = Vector2(64, 64)
	box.add_child(_spin)
	box.add_child(UiFactory.label("RECONNECTING", 36))
	_attempt = UiFactory.muted("Attempt 1", 16)
	_attempt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_attempt)
	var cancel := UiFactory.button("CANCEL", "danger")
	cancel.pressed.connect(func() -> void:
		UIManager.apply_connection({"status": "lost", "message": "Reconnect cancelled.", "mock": bool(UIState.connection.get("mock", false))})
	)
	box.add_child(cancel)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _attempt:
		_attempt.text = "Attempt %s" % str(UIState.connection.get("attempt", 1))
		if bool(UIState.connection.get("mock", false)):
			_attempt.text += "   ·   DEMO"
