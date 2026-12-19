extends AuthenticationUI
## Email confirmation by 6-digit code. The code is checked by the auth service.

const RESEND_COOLDOWN_MS := 30000

var _code: LineEdit
var _error: Label
var _email_label: Label
var _notice: Label
var _verify: Button
var _resend: Button
var _resend_ready_at: int = 0

func _build() -> void:
	add_child(UiFactory.background("res://ui/assets/backgrounds/bg_compound.jpg", 0.55))
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var row := UiFactory.hbox(24)
	UiFactory.expand(row)
	margin.add_child(row)
	var side := UiFactory.vbox(8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(side)
	side.add_child(UiFactory.label("CONFIRM\nYOUR EMAIL", 48))
	var card := UiFactory.panel(false)
	card.custom_minimum_size = Vector2(440, 0)
	row.add_child(card)
	var scroll := FormScroll.new()
	card.add_child(scroll)
	var form := UiFactory.vbox(10)
	scroll.set_content(form)
	form.add_child(UiFactory.muted("EMAIL VERIFICATION", 13))
	form.add_child(UiFactory.label("Enter the code", 32))
	_email_label = UiFactory.muted("", 16)
	_email_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_email_label)
	_code = UiFactory.field("6-digit code", false, LineEdit.KEYBOARD_TYPE_NUMBER)
	_code.max_length = 6
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.text_submitted.connect(func(_t: String) -> void: submit_email_verify(_code.text))
	form.add_child(_code)
	_verify = UiFactory.button("VERIFY AND CONTINUE", "primary")
	_verify.pressed.connect(func() -> void: submit_email_verify(_code.text))
	form.add_child(_verify)
	_resend = UiFactory.button("RESEND CODE", "ghost")
	_resend.pressed.connect(_on_resend)
	form.add_child(_resend)
	var back := UiFactory.button("BACK TO SIGN IN", "ghost")
	back.pressed.connect(func() -> void: UIManager.go("login"))
	form.add_child(back)
	_notice = UiFactory.muted("", 13)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_notice)
	_error = UiFactory.label("", 14, Color(1, 0.55, 0.45))
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_error)
	set_process(false)

func _on_resend() -> void:
	if Time.get_ticks_msec() < _resend_ready_at:
		return
	_resend_ready_at = Time.get_ticks_msec() + RESEND_COOLDOWN_MS
	set_process(true)
	submit_email_resend()

func _process(_delta: float) -> void:
	var left: int = int(ceil(float(_resend_ready_at - Time.get_ticks_msec()) / 1000.0))
	if left <= 0:
		_resend.disabled = false
		_resend.text = "RESEND CODE"
		set_process(false)
	else:
		_resend.disabled = true
		_resend.text = "RESEND IN %d" % left

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	_resend_ready_at = Time.get_ticks_msec() + RESEND_COOLDOWN_MS
	set_process(true)

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _email_label != null:
		_email_label.text = "We sent a code to %s" % (UIState.pending_email if UIState.pending_email != "" else "your email")
		_notice.text = UIState.auth_notice
		_error.text = UIState.auth_error
		_verify.disabled = UIState.auth_busy
		_verify.text = "WORKING…" if UIState.auth_busy else "VERIFY AND CONTINUE"
	go_menu_if_session()
