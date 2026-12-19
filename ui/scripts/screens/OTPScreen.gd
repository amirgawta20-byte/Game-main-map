extends AuthenticationUI

var _code: LineEdit
var _error: Label
var _phone_label: Label

func _build() -> void:
	add_child(UiFactory.background("res://ui/assets/backgrounds/bg_compound.jpg", 0.55))
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var row := UiFactory.hbox(20)
	UiFactory.expand(row)
	margin.add_child(row)
	var side := UiFactory.vbox(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(side)
	side.add_child(UiFactory.label("VERIFY\nYOUR NUMBER", 48))
	var card := UiFactory.panel(false)
	card.custom_minimum_size = Vector2(420, 0)
	row.add_child(card)
	var form := UiFactory.vbox(10)
	card.add_child(form)
	form.add_child(UiFactory.muted("PHONE OTP", 13))
	form.add_child(UiFactory.label("Enter the code", 32))
	_phone_label = UiFactory.muted("Waiting for a number", 16)
	form.add_child(_phone_label)
	_code = UiFactory.field("6-digit code", false, LineEdit.KEYBOARD_TYPE_NUMBER)
	_code.max_length = 6
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	form.add_child(_code)
	var verify := UiFactory.button("VERIFY AND CONTINUE", "primary")
	verify.pressed.connect(func() -> void: submit_otp(_code.text))
	form.add_child(verify)
	var resend := UiFactory.button("RESEND CODE", "ghost")
	resend.pressed.connect(func() -> void: UIManager.request_otp.emit(UIState.pending_phone))
	form.add_child(resend)
	var back := UiFactory.button("BACK", "ghost")
	back.pressed.connect(func() -> void: UIManager.go("login"))
	form.add_child(back)
	_error = UiFactory.label("", 14, Color(1, 0.55, 0.45))
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_error)
	form.add_child(UiFactory.muted("The code is checked by the authentication service, not by this screen.", 13))

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	refresh()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _phone_label:
		_phone_label.text = "Code requested for %s" % (UIState.pending_phone if UIState.pending_phone != "" else "your number")
	if _error:
		_error.text = UIState.auth_error
	go_menu_if_session()
