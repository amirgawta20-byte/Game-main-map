extends AuthenticationUI
## Email sign-in and registration. Phone, Google and Facebook appear only when the
## game lists them in UIState.auth_methods (default: email only).

var _email: LineEdit
var _password: LineEdit
var _confirm: LineEdit
var _callsign: LineEdit
var _phone: LineEdit
var _error: Label
var _primary: Button
var _show: Button
var _registering: bool = false
var _form: VBoxContainer
var _card: PanelContainer
var _last_error: String = ""

func _build() -> void:
	add_child(UiFactory.background("res://ui/assets/backgrounds/bg_splash.jpg", 0.4))
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var root := UiFactory.hbox(24)
	UiFactory.expand(root)
	margin.add_child(root)
	var hero := UiFactory.vbox(8)
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(hero)
	hero.add_child(UiFactory.muted("REAL SOLDIERS. REAL MISSIONS. ONE NATION.", 14))
	hero.add_child(UiFactory.label("WARZONE\nNIGERIA", 54))
	_card = UiFactory.panel(false)
	_card.custom_minimum_size = Vector2(440, 0)
	root.add_child(_card)
	var scroll := FormScroll.new()
	_card.add_child(scroll)
	_form = UiFactory.vbox(10)
	scroll.set_content(_form)
	_rebuild_form()

func _rebuild_form() -> void:
	for child in _form.get_children():
		child.queue_free()
	_form.add_child(UiFactory.muted("ACCOUNT", 13))
	_form.add_child(UiFactory.label("Create your callsign" if _registering else "Welcome back", 32))
	if _registering:
		_callsign = UiFactory.field("Callsign (letters, numbers, _)")
		_callsign.max_length = 20
		_form.add_child(_callsign)
	_email = UiFactory.field("Email", false, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS)
	_email.text = UIState.pending_email
	_form.add_child(_email)
	var pass_row := UiFactory.hbox(8)
	_password = UiFactory.field("Password", true)
	_password.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_row.add_child(_password)
	_show = UiFactory.button("SHOW", "ghost")
	_show.custom_minimum_size = Vector2(92, 48)
	_show.pressed.connect(_toggle_password)
	pass_row.add_child(_show)
	_form.add_child(pass_row)
	if _registering:
		_confirm = UiFactory.field("Confirm password", true)
		_confirm.text_submitted.connect(func(_t: String) -> void: _submit())
		_form.add_child(_confirm)
		_form.add_child(UiFactory.muted("8+ characters with letters and numbers.", 13))
	else:
		_password.text_submitted.connect(func(_t: String) -> void: _submit())
	_primary = UiFactory.button("CREATE ACCOUNT" if _registering else "SIGN IN", "primary")
	_primary.pressed.connect(_submit)
	_form.add_child(_primary)
	if not _registering:
		var forgot := UiFactory.button("FORGOT PASSWORD", "ghost")
		forgot.pressed.connect(func() -> void: UIManager.go("reset_password", {"fresh": true}))
		_form.add_child(forgot)
	_add_alternate_methods()
	var toggle := UiFactory.button("NEED AN ACCOUNT?  REGISTER" if not _registering else "HAVE AN ACCOUNT?  SIGN IN", "ghost")
	toggle.pressed.connect(_toggle_mode)
	_form.add_child(toggle)
	_error = UiFactory.label("", 14, Color(1, 0.55, 0.45))
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_form.add_child(_error)
	var fresh: Array = []
	for child in _form.get_children():
		if not child.is_queued_for_deletion():
			fresh.append(child)
	Motion.stagger_in(fresh)
	refresh()

func _add_alternate_methods() -> void:
	var methods: Array = UIState.auth_methods
	if _registering or (not "phone" in methods and not "google" in methods and not "facebook" in methods):
		return
	_form.add_child(UiFactory.muted("OR CONTINUE WITH", 12))
	if "phone" in methods:
		_phone = UiFactory.field("Phone  ·  080… or +234…", false, LineEdit.KEYBOARD_TYPE_PHONE)
		_form.add_child(_phone)
		var by_phone := UiFactory.button("CONTINUE WITH PHONE", "default")
		by_phone.pressed.connect(func() -> void: submit_phone(_phone.text))
		_form.add_child(by_phone)
	if "google" in methods:
		var google := UiFactory.button("CONTINUE WITH GOOGLE", "default")
		google.pressed.connect(func() -> void: submit_provider("google"))
		_form.add_child(google)
	if "facebook" in methods:
		var facebook := UiFactory.button("CONTINUE WITH FACEBOOK", "default")
		facebook.pressed.connect(func() -> void: submit_provider("facebook"))
		_form.add_child(facebook)

func _toggle_password() -> void:
	_password.secret = not _password.secret
	if _confirm != null:
		_confirm.secret = _password.secret
	_show.text = "SHOW" if _password.secret else "HIDE"

func _toggle_mode() -> void:
	_registering = not _registering
	UIState.auth_error = ""
	_rebuild_form()

func _submit() -> void:
	if _registering:
		submit_email_register(_callsign.text, _email.text, _password.text, _confirm.text)
	else:
		submit_email_login(_email.text, _password.text)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _error != null:
		_error.text = UIState.auth_error
		if UIState.auth_error != "" and UIState.auth_error != _last_error:
			Motion.flash_error(_card)
		_last_error = UIState.auth_error
	if _primary != null:
		_primary.disabled = UIState.auth_busy
		if UIState.auth_busy:
			_primary.text = "WORKING…"
		else:
			_primary.text = "CREATE ACCOUNT" if _registering else "SIGN IN"
	go_menu_if_session()
