extends ScrollContainer
class_name FormScroll
## Scroll container for forms. Keeps the focused field visible above the Android
## virtual keyboard, which in landscape covers about half the screen.
## Add the form's VBox with set_content(). Untested on hardware: verify on a phone.

var _pad: Control
var _last_kb: int = -1

func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_process(DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD))

func set_content(content: Control) -> void:
	var wrapper := VBoxContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_child(content)
	_pad = Control.new()
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(_pad)
	add_child(wrapper)

func _process(_delta: float) -> void:
	if _pad == null:
		return
	var kb: int = DisplayServer.virtual_keyboard_get_height()
	if kb == _last_kb:
		return
	_last_kb = kb
	var window_h: float = maxf(1.0, float(DisplayServer.window_get_size().y))
	var scale_y: float = get_viewport().get_visible_rect().size.y / window_h
	_pad.custom_minimum_size = Vector2(0.0, float(kb) * scale_y)
	await get_tree().process_frame
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null and is_ancestor_of(focus):
		ensure_control_visible(focus)
