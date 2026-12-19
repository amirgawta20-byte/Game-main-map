extends SettingsAdapter
## DEMO ONLY. Acknowledges settings. It does not change the game renderer.

func _on_graphics(settings: Dictionary) -> void:
	UIState.graphics = settings
	UIManager.notify("Demo accepted graphics. The game must apply render scale and FPS itself.", "ok")

func _on_audio(settings: Dictionary) -> void:
	UIState.audio = settings
	UIManager.notify("Demo accepted audio levels. No bus was changed.", "ok")

func _on_touch(layout: Dictionary) -> void:
	UIState.touch_layout = TouchLayout.sanitize(layout)
	UIManager.notify("Demo stored the touch layout in this session.", "ok")

func _on_benchmark() -> void:
	pass
