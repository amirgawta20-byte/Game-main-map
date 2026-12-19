extends RefCounted
class_name TouchLayout
## Normalized landscape anchors (0–1) for the mobile HUD.
## The game persists whatever dictionary request_touch_layout_save emits.

static func default() -> Dictionary:
	return {
		"move": {"x": 0.16, "y": 0.72, "scale": 1.0},
		"look": {"x": 0.68, "y": 0.58, "scale": 1.0},
		"fire": {"x": 0.88, "y": 0.62, "scale": 1.0},
		"ads": {"x": 0.76, "y": 0.72, "scale": 1.0},
		"jump": {"x": 0.90, "y": 0.40, "scale": 1.0},
		"crouch": {"x": 0.78, "y": 0.86, "scale": 1.0},
		"reload": {"x": 0.90, "y": 0.84, "scale": 1.0},
		"grenade": {"x": 0.66, "y": 0.84, "scale": 1.0},
		"interact": {"x": 0.56, "y": 0.74, "scale": 1.0},
	}

static func sanitize(layout: Dictionary) -> Dictionary:
	var base := default()
	for key in base.keys():
		if not layout.has(key) or typeof(layout[key]) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = layout[key]
		base[key] = {
			"x": clampf(float(src.get("x", base[key]["x"])), 0.04, 0.96),
			"y": clampf(float(src.get("y", base[key]["y"])), 0.08, 0.94),
			"scale": clampf(float(src.get("scale", 1.0)), 0.7, 1.45),
		}
	return base
