extends PanelContainer

@onready var name_label: Label = %Name
@onready var meta_label: Label = %Meta
@onready var status_label: Label = %Status

func _ready() -> void:
	theme_type_variation = &"MilitaryInset"

func setup(data: Dictionary) -> void:
	if not is_node_ready():
		await ready
	name_label.text = str(data.get("name", "Player"))
	var level := str(data.get("level", ""))
	var role := str(data.get("role", data.get("ping", "")))
	meta_label.text = "Lv %s  %s" % [level, role]
	var ready_state := str(data.get("status", ""))
	status_label.text = ready_state
	var col := Color(0.68, 0.7, 0.62)
	if ready_state.to_lower() == "ready":
		col = Color(0.45, 0.9, 0.55)
	elif ready_state.to_lower() == "offline":
		col = Color(0.55, 0.4, 0.4)
	status_label.add_theme_color_override("font_color", col)
