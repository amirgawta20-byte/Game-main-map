extends PhoenixScreen
class_name AuthenticationUI
## Shared login / verification actions. Emits requests only.
## A session appears only after the adapter calls UIManager.apply_session().

const MIN_PASSWORD := 8
const BUSY_TIMEOUT := 20.0
const FLOW_SCREENS := ["login", "otp", "verify_email", "reset_password"]

var _busy_token: int = 0

# ---------------------------------------------------------------- validation

func is_valid_email(raw: String) -> bool:
	var email: String = raw.strip_edges()
	var at: int = email.find("@")
	if at < 1 or at != email.rfind("@") or email.length() > 254 or email.contains(" "):
		return false
	var domain: String = email.substr(at + 1)
	return domain.contains(".") and not domain.begins_with(".") and not domain.ends_with(".")

func password_problem(password: String) -> String:
	if password.length() < MIN_PASSWORD:
		return "Use at least %d characters." % MIN_PASSWORD
	var has_letter: bool = false
	var has_digit: bool = false
	for i in password.length():
		var ch: String = password.substr(i, 1)
		if ch.to_lower() != ch.to_upper():
			has_letter = true
		elif ch >= "0" and ch <= "9":
			has_digit = true
	if not has_letter or not has_digit:
		return "Mix letters and numbers."
	return ""

func callsign_problem(name: String) -> String:
	var clean: String = name.strip_edges()
	if clean.length() < 3 or clean.length() > 20:
		return "Callsign needs 3 to 20 characters."
	for i in clean.length():
		var ch: String = clean.substr(i, 1)
		var ok: bool = (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_"
		if not ok:
			return "Callsign can use letters, numbers and _ only."
	return ""

func digits_only(raw: String) -> String:
	var clean: String = ""
	for i in raw.length():
		var ch: String = raw.substr(i, 1)
		if ch >= "0" and ch <= "9":
			clean += ch
	return clean

func _fail(code: String, message: String) -> void:
	UIManager.apply_auth_error({"code": code, "message": message})

# ---------------------------------------------------------------- busy guard

## Marks the flow busy and arms a timeout so a silent network failure cannot
## leave the form disabled forever.
func _set_busy(busy: bool) -> void:
	_busy_token += 1
	UIState.auth_busy = busy
	UIState.changed.emit("auth_busy")
	if busy:
		var token: int = _busy_token
		get_tree().create_timer(BUSY_TIMEOUT).timeout.connect(_busy_expired.bind(token))

func _busy_expired(token: int) -> void:
	if is_inside_tree() and UIState.auth_busy and token == _busy_token:
		_fail("timeout", "The sign-in service did not answer. Check your connection and try again.")

# ---------------------------------------------------------------- email

func submit_email_login(email_raw: String, password: String) -> void:
	if UIState.auth_busy:
		return
	var email: String = email_raw.strip_edges().to_lower()
	if not is_valid_email(email):
		_fail("invalid_email", "Enter a valid email address.")
		return
	if password.is_empty():
		_fail("invalid_password", "Enter your password.")
		return
	UIState.auth_error = ""
	UIState.pending_email = email
	_set_busy(true)
	UIManager.request_login.emit("email", {"email": email, "password": password})

func submit_email_register(callsign: String, email_raw: String, password: String, confirm: String) -> void:
	if UIState.auth_busy:
		return
	var problem: String = callsign_problem(callsign)
	var email: String = email_raw.strip_edges().to_lower()
	if problem == "" and not is_valid_email(email):
		problem = "Enter a valid email address."
	if problem == "":
		problem = password_problem(password)
	if problem == "" and password != confirm:
		problem = "The two passwords do not match."
	if problem != "":
		_fail("invalid_register", problem)
		return
	UIState.auth_error = ""
	UIState.pending_email = email
	_set_busy(true)
	UIManager.request_login.emit("email_register", {"username": callsign.strip_edges(), "email": email, "password": password})

func submit_email_verify(code: String) -> void:
	if UIState.auth_busy:
		return
	var clean: String = digits_only(code)
	if clean.length() != 6:
		_fail("invalid_code", "Enter the 6-digit code from your email.")
		return
	_set_busy(true)
	UIManager.request_email_verify.emit(UIState.pending_email, clean)

func submit_email_resend() -> void:
	if UIState.pending_email == "":
		_fail("invalid_email", "Enter your email on the sign-in screen first.")
		return
	UIManager.request_email_resend.emit(UIState.pending_email)
	UIManager.notify("Requesting a new code.")

func submit_reset_request(email_raw: String) -> void:
	if UIState.auth_busy:
		return
	var email: String = email_raw.strip_edges().to_lower()
	if not is_valid_email(email):
		_fail("invalid_email", "Enter the email address of your account.")
		return
	UIState.auth_error = ""
	UIState.pending_email = email
	_set_busy(true)
	UIManager.request_account_recovery.emit(email)

func submit_password_update(code: String, new_password: String, confirm: String) -> void:
	if UIState.auth_busy:
		return
	var clean: String = digits_only(code)
	var problem: String = ""
	if clean.length() != 6:
		problem = "Enter the 6-digit code from your email."
	if problem == "":
		problem = password_problem(new_password)
	if problem == "" and new_password != confirm:
		problem = "The two passwords do not match."
	if problem != "":
		_fail("invalid_reset", problem)
		return
	_set_busy(true)
	UIManager.request_password_update.emit(UIState.pending_email, clean, new_password)

# ---------------------------------------------------------------- phone and social (off by default)

func normalize_phone(raw: String) -> String:
	var digits: String = digits_only(raw)
	if digits.begins_with("234"):
		digits = digits.substr(3)
	if digits.begins_with("0"):
		digits = digits.substr(1)
	if digits.length() < 10 or digits.length() > 11:
		return ""
	return "+234" + digits

func submit_phone(raw: String) -> void:
	var phone: String = normalize_phone(raw)
	if phone == "":
		_fail("invalid_phone", "Enter a valid mobile number, including a Nigerian number.")
		return
	UIState.auth_error = ""
	UIState.pending_phone = phone
	_set_busy(true)
	UIManager.request_otp.emit(phone)

func submit_otp(code: String) -> void:
	var clean: String = digits_only(code)
	if clean.length() != 6:
		_fail("invalid_otp", "Enter the 6-digit code.")
		return
	_set_busy(true)
	UIManager.request_otp_verify.emit(UIState.pending_phone, clean)

func submit_provider(provider: String) -> void:
	UIState.auth_error = ""
	_set_busy(true)
	UIManager.request_login.emit(provider, {})
	UIManager.notify("Waiting for the %s sign-in service. This button does not log you in by itself." % provider.capitalize())

func submit_register(name: String, phone_raw: String) -> void:
	var phone: String = normalize_phone(phone_raw)
	if name.strip_edges().length() < 3 or phone == "":
		_fail("invalid_register", "Callsign needs 3 letters and a valid phone number.")
		return
	UIState.pending_phone = phone
	_set_busy(true)
	UIManager.request_login.emit("register", {"name": name.strip_edges(), "phone": phone})

func submit_recovery(identifier: String) -> void:
	if identifier.strip_edges().is_empty():
		_fail("invalid_recovery", "Enter the phone number or callsign to recover.")
		return
	UIManager.request_account_recovery.emit(identifier.strip_edges())
	UIManager.notify("Recovery request sent to the authentication service.")

## Leaves the auth flow once a real session exists. Safe to call from refresh():
## it does nothing unless an auth screen is the one currently showing.
func go_menu_if_session() -> void:
	if UIState.has_session() and UIManager.current_id in FLOW_SCREENS:
		UIManager.go("main_menu")
