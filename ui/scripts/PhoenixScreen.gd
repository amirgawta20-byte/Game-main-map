extends Control
class_name PhoenixScreen
## Base screen. Subclasses build landscape UI in _build() and read UIState in refresh().

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0
	_build()
	refresh()

func _build() -> void:
	pass

func on_enter(_payload: Dictionary) -> void:
	pass

func on_exit() -> void:
	pass

func refresh() -> void:
	pass

func watch_state() -> void:
	if not UIState.changed.is_connected(_on_state):
		UIState.changed.connect(_on_state)

func _on_state(_key: String) -> void:
	if is_inside_tree():
		refresh()

func stop_watch() -> void:
	if UIState.changed.is_connected(_on_state):
		UIState.changed.disconnect(_on_state)
