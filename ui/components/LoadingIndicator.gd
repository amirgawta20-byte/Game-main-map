extends Control
## Reusable spinning ring. Driven by _process, which only runs while the ring is
## visible in the tree so hidden spinners cost nothing on mobile.

@export var ring_color: Color = Color(0.89, 0.7, 0.24, 1)
var _angle: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(36, 36)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_sync_processing)
	_sync_processing()

func _sync_processing() -> void:
	set_process(is_visible_in_tree())

func _process(delta: float) -> void:
	var speed: float = 1.2 if Motion.reduced() else 4.2
	_angle = fmod(_angle + delta * speed, TAU)
	queue_redraw()

func _draw() -> void:
	var radius: float = minf(size.x, size.y) * 0.38
	var center: Vector2 = size * 0.5
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 3.0, true)
	draw_arc(center, radius, _angle, _angle + 1.7, 24, ring_color, 3.5, true)
