extends RefCounted
class_name UiFactory

const FONT_DISPLAY := preload("res://ui/assets/fonts/Rajdhani-Bold.ttf")
const FONT_COND := preload("res://ui/assets/fonts/BarlowCondensed-SemiBold.ttf")
const BUTTON_SCENE := preload("res://ui/components/MilitaryButton.tscn")

static func fill(node: Control) -> Control:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BOTH
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0
	return node

static func expand(node: Control, horizontal := true, vertical := true) -> Control:
	if horizontal:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vertical:
		node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node

static func background(path: String, dim := 0.45) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill(root)
	var tex_rect := TextureRect.new()
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.texture = load(path)
	fill(tex_rect)
	root.add_child(tex_rect)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.015, 0.02, 0.018, dim)
	fill(shade)
	root.add_child(shade)
	return root

static func vbox(sep := 10) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	return box

static func hbox(sep := 10) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", sep)
	return box

static func panel(inset := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"MilitaryInset" if inset else &"MilitaryPanel"
	return p

static func label(text: String, size := 18, color: Color = Color(0.95, 0.94, 0.89, 1), condensed := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", FONT_COND if condensed else FONT_DISPLAY)
	return l

static func muted(text: String, size := 14) -> Label:
	return label(text, size, Color(0.68, 0.7, 0.62, 1), true)

static func button(text: String, variant := "default") -> Button:
	var b := BUTTON_SCENE.instantiate() as Button
	b.text = text
	b.set("variant", variant)
	b.custom_minimum_size = Vector2(0, 48)
	return b

static func field(placeholder: String, secret := false, keyboard: LineEdit.VirtualKeyboardType = LineEdit.KEYBOARD_TYPE_DEFAULT) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.secret = secret
	e.custom_minimum_size = Vector2(0, 48)
	e.caret_blink = true
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD if secret else keyboard
	return e

static func slider(min_v: float, max_v: float, value: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(160, 28)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s

static func progress() -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = 0
	p.max_value = 100
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, 14)
	return p

static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return s

static func row_setting(title: String, control: Control) -> HBoxContainer:
	var row := hbox(12)
	var name := label(title, 16, Color(0.9, 0.89, 0.82), true)
	name.custom_minimum_size = Vector2(180, 0)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

static func flag() -> HBoxContainer:
	var row := hbox(0)
	row.custom_minimum_size = Vector2(54, 32)
	for col in [Color(0.07, 0.54, 0.24), Color(0.95, 0.95, 0.93), Color(0.07, 0.54, 0.24)]:
		var r := ColorRect.new()
		r.color = col
		r.custom_minimum_size = Vector2(18, 32)
		r.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(r)
	return row

static func header(title: String, back_to: String) -> HBoxContainer:
	var row := hbox(12)
	var back := button("BACK", "ghost")
	back.custom_minimum_size = Vector2(110, 44)
	back.pressed.connect(func() -> void: UIManager.go(back_to))
	row.add_child(back)
	var heading := label(title, 28)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(heading)
	return row

static func mock_banner(text: String) -> Label:
	var note := label(text, 13, Color(0.95, 0.78, 0.35), true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return note

static func safe_page(parent: Node, dim_path: String, dim := 0.5) -> VBoxContainer:
	var bg := background(dim_path, dim)
	parent.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	fill(margin)
	parent.add_child(margin)
	var body := vbox(12)
	expand(body)
	margin.add_child(body)
	return body
