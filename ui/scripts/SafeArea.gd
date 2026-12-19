extends MarginContainer
## Landscape safe-area padding. Minimum inset keeps 16:9 content off rounded corners;
## display cutouts add to that inset. This is not a portrait layout.

const MIN_MARGIN := 18

func _ready() -> void:
	_apply()
	var vp := get_viewport()
	if not vp.size_changed.is_connected(_apply):
		vp.size_changed.connect(_apply)

func _apply() -> void:
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	var vp := get_viewport().get_visible_rect().size
	var left := MIN_MARGIN
	var top := MIN_MARGIN
	var right := MIN_MARGIN
	var bottom := MIN_MARGIN
	if screen.x > 0 and screen.y > 0 and safe.size.x > 0:
		var sx := vp.x / float(screen.x)
		var sy := vp.y / float(screen.y)
		left = maxi(MIN_MARGIN, int(safe.position.x * sx))
		top = maxi(MIN_MARGIN, int(safe.position.y * sy))
		var safe_right := screen.x - (safe.position.x + safe.size.x)
		var safe_bottom := screen.y - (safe.position.y + safe.size.y)
		right = maxi(MIN_MARGIN, int(safe_right * sx))
		bottom = maxi(MIN_MARGIN, int(safe_bottom * sy))
	add_theme_constant_override("margin_left", left)
	add_theme_constant_override("margin_top", top)
	add_theme_constant_override("margin_right", right)
	add_theme_constant_override("margin_bottom", bottom)
