extends RefCounted
class_name Motion
## Purposeful UI motion. Every helper is skipped when UIState.reduce_motion is set.
## Helpers use alpha, scale and tint only. They never touch position, because
## containers own layout and a position tween would be overwritten on re-sort.

const FAST := 0.12
const BASE := 0.18
const SLOW := 0.28

static func reduced() -> bool:
	return UIState.reduce_motion

static func _keep_centered(node: Control) -> void:
	node.pivot_offset = node.size * 0.5
	if not node.resized.is_connected(_recenter.bind(node)):
		node.resized.connect(_recenter.bind(node))

static func _recenter(node: Control) -> void:
	if is_instance_valid(node):
		node.pivot_offset = node.size * 0.5

## Screen or overlay entrance: fade plus a 1.5% settle. Does not delay input.
static func screen_in(node: Control) -> void:
	if reduced():
		node.modulate.a = 1.0
		return
	_keep_centered(node)
	node.modulate.a = 0.0
	node.scale = Vector2(0.985, 0.985)
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, BASE)
	tw.tween_property(node, "scale", Vector2.ONE, SLOW)

## Screen exit. The node stops accepting clicks immediately, then fades and frees.
static func screen_out(node: Control) -> void:
	node.set_meta(&"exiting", true)
	var focus: Control = node.get_viewport().gui_get_focus_owner() if node.is_inside_tree() else null
	if focus != null and node.is_ancestor_of(focus):
		focus.release_focus()
	node.propagate_call("set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	if reduced():
		node.queue_free()
		return
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, FAST)
	tw.tween_callback(node.queue_free)

## Small pop for toasts and dialogs.
static func pop_in(node: Control) -> void:
	if reduced():
		return
	_keep_centered(node)
	node.modulate.a = 0.0
	node.scale = Vector2(0.96, 0.96)
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, FAST)
	tw.tween_property(node, "scale", Vector2.ONE, BASE)

## Staggered fade for menu columns. 40 ms between items keeps the whole list under 300 ms.
static func stagger_in(nodes: Array, step: float = 0.04) -> void:
	if reduced():
		return
	var index: int = 0
	for entry in nodes:
		var item := entry as Control
		if item == null or not is_instance_valid(item):
			continue
		item.modulate.a = 0.0
		var tw: Tween = item.create_tween()
		tw.tween_interval(step * float(index))
		tw.tween_property(item, "modulate:a", 1.0, BASE)
		index += 1

## Error feedback that is safe inside containers: a brief red tint, no movement.
static func flash_error(node: Control) -> void:
	if reduced() or node == null or not is_instance_valid(node):
		return
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "modulate", Color(1.0, 0.62, 0.58), FAST)
	tw.tween_property(node, "modulate", Color.WHITE, SLOW)
