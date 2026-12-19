extends PhoenixScreen

var _master: HSlider
var _music: HSlider
var _sfx: HSlider
var _voice: HSlider
var _chat: CheckButton

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_street.jpg", 0.74)
	body.add_child(UiFactory.header("AUDIO", "graphics"))
	var card := UiFactory.panel(false)
	body.add_child(card)
	var form := UiFactory.vbox(10)
	card.add_child(form)
	_master = _slider(form, "Master", float(UIState.audio.get("master", 80)))
	_music = _slider(form, "Music", float(UIState.audio.get("music", 60)))
	_sfx = _slider(form, "SFX", float(UIState.audio.get("sfx", 80)))
	_voice = _slider(form, "Voice chat", float(UIState.audio.get("voice", 80)))
	_chat = CheckButton.new()
	_chat.text = "Voice chat enabled"
	_chat.button_pressed = bool(UIState.audio.get("voice_chat", true))
	form.add_child(_chat)
	var apply := UiFactory.button("APPLY AUDIO", "primary")
	apply.pressed.connect(_apply)
	form.add_child(apply)
	form.add_child(UiFactory.muted("Levels are a request. The game audio server applies them to the buses.", 13))

func _slider(form: VBoxContainer, title: String, value: float) -> HSlider:
	var slider := UiFactory.slider(0, 100, value, 1)
	var readout := UiFactory.label(str(int(value)), 16)
	slider.value_changed.connect(func(v: float) -> void: readout.text = str(int(v)))
	var row := UiFactory.row_setting(title, slider)
	row.add_child(readout)
	form.add_child(row)
	return slider

func _apply() -> void:
	var settings := {
		"master": int(_master.value),
		"music": int(_music.value),
		"sfx": int(_sfx.value),
		"voice": int(_voice.value),
		"voice_chat": _chat.button_pressed,
	}
	UIState.audio = settings
	UIManager.request_audio_update.emit(settings)
	UIManager.notify("Audio update requested.")
