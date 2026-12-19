extends PhoenixScreen

var _wait := 1.6

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_splash.jpg", 0.28)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	var block := UiFactory.vbox(6)
	block.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(block)
	var kicker := UiFactory.muted("NIGERIAN ARMY  ·  MULTIPLAYER", 16)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(kicker)
	var title := UiFactory.label("WARZONE NIGERIA", 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(title)
	var line := UiFactory.muted("LOYALTY   ·   COURAGE   ·   DISCIPLINE", 18)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	block.add_child(line)

func _process(delta: float) -> void:
	if _wait < 0.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		set_process(false)
		UIManager.go("loading")
