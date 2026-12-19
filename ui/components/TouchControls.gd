extends Control
class_name TouchControls
## Landscape touch HUD layer. Edit mode drags anchors; play mode emits actions.
## It does not move the character. The character controller listens to signals.

signal layout_changed(layout: Dictionary)
signal action_pressed(action_name: String, pressed: bool)
signal move_vector(vector: Vector2)
signal look_delta(delta: Vector2)

const LABELS := {
	"fire": "FIRE",
	"ads": "ADS",
	"jump": "JUMP",
	"crouch": "CROUCH",
	"reload": "RELOAD",
	"grenade": "NADE",
	"interact": "USE",
}

@export var edit_mode := false

var layout: Dictionary = {}
var _drag_id := ""
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if layout.is_empty():
		layout = TouchLayout.default()
	resized.connect(queue_redraw)

func set_layout(next: Dictionary) -> void:
	layout = TouchLayout.sanitize(next)
	queue_redraw()

func _draw() -> void:
	if layout.is_empty():
		return
	_draw_stick(layout["move"], "MOVE")
	var look: Dictionary = layout["look"]
	var look_center := _point(look)
	var look_r := 78.0 * float(look.get("scale", 1.0))
	draw_arc(look_center, look_r, 0, TAU, 48, Color(1, 1, 1, 0.16), 2.0, true)
	draw_string(ThemeDB.fallback_font, look_center + Vector2(-18, 4), "LOOK", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.45))
	for key in LABELS.keys():
		_draw_button(key)

func _draw_stick(data: Dictionary, caption: String) -> void:
	var center := _point(data)
	var radius := 54.0 * float(data.get("scale", 1.0))
	draw_circle(center, radius, Color(0.02, 0.03, 0.02, 0.45))
	draw_arc(center, radius, 0, TAU, 40, Color(0.89, 0.7, 0.24, 0.85), 2.0, true)
	draw_circle(center, radius * 0.38, Color(0.89, 0.7, 0.24, 0.9))
	draw_string(ThemeDB.fallback_font, center + Vector2(-16, radius + 16), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.95, 0.94, 0.89, 0.8))

func _draw_button(key: String) -> void:
	var data: Dictionary = layout[key]
	var center := _point(data)
	var radius := 28.0 * float(data.get("scale", 1.0))
	draw_circle(center, radius, Color(0.03, 0.04, 0.035, 0.62))
	draw_arc(center, radius, 0, TAU, 32, Color(0.9, 0.9, 0.84, 0.8), 2.0, true)
	var text := str(LABELS[key])
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(ThemeDB.fallback_font, center + Vector2(-width * 0.5, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.96, 0.94, 0.88))

func _point(data: Dictionary) -> Vector2:
	return Vector2(float(data["x"]) * size.x, float(data["y"]) * size.y)

func _hit(pos: Vector2) -> String:
	var best := ""
	var best_d := 99999.0
	for key in layout.keys():
		var radius := 36.0 if key in ["move", "look"] else 30.0
		radius *= float(layout[key].get("scale", 1.0))
		var d := pos.distance_to(_point(layout[key]))
		if d <= radius and d < best_d:
			best = key
			best_d = d
	return best

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed, Vector2.ZERO, true)
	elif event is InputEventScreenDrag:
		_touch(event.index, event.position, true, event.relative, false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_touch(0, event.position, event.pressed, Vector2.ZERO, true)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_touch(0, event.position, true, event.relative, false)

func _touch(index: int, pos: Vector2, pressed: bool, relative: Vector2, edge: bool) -> void:
	if edit_mode:
		_edit_touch(pos, pressed, edge)
		return
	if edge and pressed:
		var hit := _hit(pos)
		if hit == "move":
			_stick_id = index
			_stick_origin = _point(layout["move"])
			move_vector.emit(Vector2.ZERO)
			accept_event()
			return
		if hit != "" and hit != "look":
			action_pressed.emit(hit, true)
			accept_event()
			return
		_look_id = index
		_look_last = pos
		accept_event()
		return
	if not pressed and edge:
		if index == _stick_id:
			_stick_id = -1
			move_vector.emit(Vector2.ZERO)
		if LABELS.has(_hit(pos)):
			action_pressed.emit(_hit(pos), false)
		if index == _look_id:
			_look_id = -1
		return
	if index == _stick_id:
		var delta := pos - _stick_origin
		var max_r := 54.0 * float(layout["move"].get("scale", 1.0))
		if delta.length() > max_r:
			delta = delta.limit_length(max_r)
		move_vector.emit(delta / max_r)
		accept_event()
	elif index == _look_id:
		look_delta.emit(relative if relative != Vector2.ZERO else pos - _look_last)
		_look_last = pos
		accept_event()

func _edit_touch(pos: Vector2, pressed: bool, edge: bool) -> void:
	if edge and pressed:
		_drag_id = _hit(pos)
		accept_event()
		return
	if edge and not pressed:
		_drag_id = ""
		layout_changed.emit(layout.duplicate(true))
		return
	if _drag_id == "":
		return
	layout[_drag_id]["x"] = clampf(pos.x / maxf(size.x, 1.0), 0.05, 0.95)
	layout[_drag_id]["y"] = clampf(pos.y / maxf(size.y, 1.0), 0.08, 0.94)
	queue_redraw()
	accept_event()
