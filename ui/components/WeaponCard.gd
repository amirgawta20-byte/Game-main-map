extends PanelContainer

signal selected(weapon_id: String)

var weapon_id := ""

@onready var name_label: Label = %Name
@onready var slot_label: Label = %Slot
@onready var bars: VBoxContainer = %Bars

func setup(data: Dictionary, active: bool) -> void:
	if not is_node_ready():
		await ready
	weapon_id = str(data.get("id", ""))
	name_label.text = str(data.get("name", "Weapon"))
	slot_label.text = str(data.get("slot", "")).to_upper()
	theme_type_variation = &"MilitaryPanel" if active else &"MilitaryInset"
	for child in bars.get_children():
		child.queue_free()
	for stat in ["damage", "accuracy", "range", "fire_rate", "mobility"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var caption := Label.new()
		caption.text = stat.capitalize().replace("_", " ")
		caption.custom_minimum_size = Vector2(90, 0)
		caption.add_theme_font_size_override("font_size", 13)
		caption.add_theme_color_override("font_color", Color(0.7, 0.72, 0.64))
		row.add_child(caption)
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = float(data.get(stat, 0))
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(80, 10)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		bars.add_child(row)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(weapon_id)
