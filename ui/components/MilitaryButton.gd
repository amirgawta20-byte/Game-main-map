extends Button
## Themed button with hover, focus and press feedback.
## One tween owns `scale`, so hover and press can no longer fight each other.

@export var variant: String = "default":
	set(value):
		variant = value
		_apply_variant()

const HOVER_SCALE := Vector2(1.025, 1.025)
const PRESS_SCALE := Vector2(0.98, 0.98)

var _tween: Tween

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	_apply_variant()
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(_on_hover.bind(true))
	focus_exited.connect(_on_hover.bind(false))
	button_down.connect(_on_press.bind(true))
	button_up.connect(_on_press.bind(false))
	resized.connect(_center_pivot)
	_center_pivot()

func _apply_variant() -> void:
	match variant:
		"primary":
			theme_type_variation = &"MilitaryPrimary"
		"danger":
			theme_type_variation = &"MilitaryDanger"
		"ghost":
			theme_type_variation = &"MilitaryGhost"
		_:
			theme_type_variation = &"MilitaryButton"
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", 18)

func _center_pivot() -> void:
	pivot_offset = size * 0.5

func _animate(target: Vector2, duration: float) -> void:
	if Motion.reduced():
		scale = target
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", target, duration)

func _on_hover(inside: bool) -> void:
	if disabled:
		_animate(Vector2.ONE, Motion.FAST)
		return
	_animate(HOVER_SCALE if inside else Vector2.ONE, Motion.FAST)

func _on_press(down: bool) -> void:
	if disabled:
		return
	if down:
		_animate(PRESS_SCALE, 0.08)
		if UIState.haptics and OS.has_feature("mobile"):
			Input.vibrate_handheld(12)
	else:
		_animate(HOVER_SCALE if is_hovered() or has_focus() else Vector2.ONE, 0.08)
