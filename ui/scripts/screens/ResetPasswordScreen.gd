extends AuthenticationUI
## Password reset in two steps: request a code by email, then set a new password.
## Step follows UIState.auth_flow, which the adapter sets with apply_auth_flow().

var _step: String = ""
var _form: VBoxContainer
var _email: LineEdit
var _code: LineEdit
var _password: LineEdit
var _confirm: LineEdit
var _error: Label
var _primary: Button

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
	side.add_child(UiFactory.label("ACCOUNT\nRECOVERY", 48))
	var card := UiFactory.panel(false)
	card.custom_minimum_size = Vector2(440, 0)
	row.add_child(card)
	var scroll := FormScroll.new()
	card.add_child(scroll)
	_form = UiFactory.vbox(10)
	scroll.set_content(_form)

func on_enter(payload: Dictionary) -> void:
	if bool(payload.get("fresh", false)):
		UIState.auth_flow = ""
		UIState.auth_error = ""
	watch_state()
	_sync_step()

func on_exit() -> void:
	stop_watch()

func _sync_step() -> void:
	var step: String = "code" if UIState.auth_flow == "recovery_sent" else "email"
	if step == _step or _form == null:
		return
	_step = step
	for child in _form.get_children():
		child.queue_free()
	_form.add_child(UiFactory.muted("PASSWORD RESET", 13))
	if _step == "email":
		_build_email_step()
	else:
		_build_code_step()
	var back := UiFactory.button("BACK TO SIGN IN", "ghost")
	back.pressed.connect(func() -> void: UIManager.go("login"))
	_form.add_child(back)
	_error = UiFactory.label("", 14, Color(1, 0.55, 0.45))
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_form.add_child(_error)

func _build_email_step() -> void:
	_form.add_child(UiFactory.label("Reset your password", 32))
	_form.add_child(UiFactory.muted("Enter your account email. We will send a 6-digit code.", 14))
	_email = UiFactory.field("Email", false, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS)
	_email.text = UIState.pending_email
	_email.text_submitted.connect(func(_t: String) -> void: submit_reset_request(_email.text))
	_form.add_child(_email)
	_primary = UiFactory.button("SEND RESET CODE", "primary")
	_primary.pressed.connect(func() -> void: submit_reset_request(_email.text))
	_form.add_child(_primary)

func _build_code_step() -> void:
	_form.add_child(UiFactory.label("Choose a new password", 32))
	_form.add_child(UiFactory.muted("Code sent to %s" % UIState.pending_email, 14))
	_code = UiFactory.field("6-digit code", false, LineEdit.KEYBOARD_TYPE_NUMBER)
	_code.max_length = 6
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_form.add_child(_code)
	_password = UiFactory.field("New password", true)
	_form.add_child(_password)
	_confirm = UiFactory.field("Confirm new password", true)
	_confirm.text_submitted.connect(func(_t: String) -> void: submit_password_update(_code.text, _password.text, _confirm.text))
	_form.add_child(_confirm)
	_form.add_child(UiFactory.muted("8+ characters with letters and numbers.", 13))
	_primary = UiFactory.button("UPDATE PASSWORD", "primary")
	_primary.pressed.connect(func() -> void: submit_password_update(_code.text, _password.text, _confirm.text))
	_form.add_child(_primary)

func refresh() -> void:
	_sync_step()
	if _error != null:
		_error.text = UIState.auth_error
	if _primary != null:
		_primary.disabled = UIState.auth_busy
	go_menu_if_session()
