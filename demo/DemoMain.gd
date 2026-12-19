extends Control
## Standalone demonstration. This is the only place mock services are wired.
## Copy res://ui into the game and implement the adapters there. Do not copy res://demo.

var _boot := false

const AUTH := preload("res://demo/mock/MockAuthService.gd")
const MATCH := preload("res://demo/mock/MockMatchService.gd")
const PROFILE := preload("res://demo/mock/MockProfileService.gd")
const SETTINGS := preload("res://demo/mock/MockSettingsService.gd")

func _ready() -> void:
	UIState.demo_tools = true
	UIState.auth_methods = ["email", "phone", "google", "facebook"]
	UIManager.apply_selected_map({"id": "lagos_compound", "name": "Lagos Compound", "mock": true})
	UIManager.register_hosts(%ScreenHost, %OverlayHost, %ToastHost)
	_add(AUTH.new(), "MockAuthService")
	_add(MATCH.new(), "MockMatchService")
	_add(PROFILE.new(), "MockProfileService")
	_add(SETTINGS.new(), "MockSettingsService")
	var device := DeviceCapabilityService.new()
	_add(device, "DeviceCapabilityService")
	UIManager.screen_changed.connect(_on_screen)
	_build_screen_index()
	UIManager.go("splash")

func _add(node: Node, node_name: String) -> void:
	node.name = node_name
	add_child(node)
	if node.has_method("connect_ui"):
		node.connect_ui()

func _on_screen(screen_id: String) -> void:
	if screen_id == "loading" and not _boot:
		_boot = true
		_run_boot()

func _run_boot() -> void:
	var steps := [
		[0.15, "Mounting interface…"],
		[0.4, "Reading saved layout…"],
		[0.68, "Waiting for authentication service…"],
		[0.9, "Demo boot only — the game loader replaces this."],
		[1.0, "Ready"],
	]
	for step in steps:
		await get_tree().create_timer(0.35).timeout
		UIManager.set_boot(float(step[0]), str(step[1]))
	await get_tree().create_timer(0.3).timeout
	if UIManager.current_id == "loading":
		UIManager.go("login")

func _build_screen_index() -> void:
	var toggle := Button.new()
	toggle.text = "SCREENS"
	toggle.theme_type_variation = &"MilitaryGhost"
	toggle.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	toggle.offset_left = -120
	toggle.offset_top = -44
	toggle.offset_right = -8
	toggle.offset_bottom = -8
	%ToastHost.add_child(toggle)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"MilitaryPanel"
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -280
	panel.offset_top = -420
	panel.offset_right = -8
	panel.offset_bottom = -52
	%ToastHost.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 340)
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	for id in UIManager.SCREENS.keys():
		var b := Button.new()
		b.text = id
		b.theme_type_variation = &"MilitaryGhost"
		var screen_id := str(id)
		b.pressed.connect(func() -> void: UIManager.debug_force_screen(screen_id))
		list.add_child(b)
	toggle.pressed.connect(func() -> void: panel.visible = not panel.visible)
