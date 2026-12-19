extends Node
class_name SettingsAdapter

func connect_ui() -> void:
	_connect(UIManager.request_graphics_update, _on_graphics)
	_connect(UIManager.request_audio_update, _on_audio)
	_connect(UIManager.request_touch_layout_save, _on_touch)
	_connect(UIManager.request_benchmark, _on_benchmark)

func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

func _on_graphics(_settings: Dictionary) -> void:
	push_warning("SettingsAdapter._on_graphics is not implemented. Apply Viewport scaling and project render settings in the game, not in the UI.")

func _on_audio(_settings: Dictionary) -> void:
	push_warning("SettingsAdapter._on_audio is not implemented.")

func _on_touch(_layout: Dictionary) -> void:
	push_warning("SettingsAdapter._on_touch is not implemented.")

func _on_benchmark() -> void:
	push_warning("SettingsAdapter._on_benchmark is not implemented. Run DeviceCapabilityService.start_benchmark().")
