extends AuthAdapter
## DEMO ONLY. Simulates email, OTP, Google, and Facebook without contacting a provider.
## Demo email code is always 123456.

const DEMO_CODE := "123456"

func _on_login(method: String, payload: Dictionary) -> void:
	if method == "email_register":
		_later(func() -> void:
			UIManager.apply_auth_flow("verify_email", "DEMO MOCK: no email was sent. Use code %s." % DEMO_CODE)
		)
		return
	_later(func() -> void:
		var profile := MockData.profile()
		if method == "register":
			profile["name"] = str(payload.get("name", profile["name"]))
		elif method == "email":
			profile["name"] = str(payload.get("email", "")).get_slice("@", 0)
		UIManager.apply_session({"mock": true, "user_id": "demo-shadow", "provider": method, "name": profile["name"], "banner": "DEMO MOCK — not a live Supabase session"})
		UIManager.apply_profile(profile)
		UIManager.apply_operators(MockData.operators())
		UIManager.apply_loadout(MockData.loadout())
		UIManager.apply_friends(MockData.friends())
		UIManager.notify("Demo session started. Provider login was not contacted.", "ok")
	)

func _on_otp(phone_e164: String) -> void:
	UIManager.notify("DEMO MOCK — no SMS was sent to %s." % phone_e164)
	UIManager.go("otp")

func _on_otp_verify(_phone_e164: String, code: String) -> void:
	if code.length() != 6:
		UIManager.apply_auth_error({"message": "Enter the 6-digit code."})
		return
	_on_login("phone", {})

func _on_logout() -> void:
	UIManager.apply_session({})
	UIManager.apply_profile({})
	UIManager.go("login")
	UIManager.notify("Demo session cleared.")

func _on_recovery(identifier: String) -> void:
	if identifier.contains("@"):
		_later(func() -> void:
			UIManager.apply_auth_flow("recovery_sent", "DEMO MOCK: no email was sent. Use code %s." % DEMO_CODE)
		)
		return
	UIManager.notify("DEMO MOCK — recovery for %s was not sent to a provider." % identifier)

func _on_email_verify(_email: String, code: String) -> void:
	_later(func() -> void:
		if code != DEMO_CODE:
			UIManager.apply_auth_error({"message": "That code is not valid. Demo code is %s." % DEMO_CODE})
			return
		_on_login("email", {"email": UIState.pending_email})
	)

func _on_email_resend(_email: String) -> void:
	UIManager.notify("DEMO MOCK: no email was sent. Code is still %s." % DEMO_CODE)

func _on_password_update(_email: String, code: String, _new_password: String) -> void:
	_later(func() -> void:
		if code != DEMO_CODE:
			UIManager.apply_auth_error({"message": "That code is not valid. Demo code is %s." % DEMO_CODE})
			return
		UIManager.apply_auth_flow("password_updated", "DEMO MOCK: password change simulated. Sign in again.")
	)

func _on_photo(bytes: PackedByteArray, mime: String) -> void:
	var image := Image.new()
	var err := ERR_FILE_CORRUPT
	if mime.contains("png"):
		err = image.load_png_from_buffer(bytes)
	else:
		err = image.load_jpg_from_buffer(bytes)
	if err != OK:
		UIManager.apply_auth_error({"message": "The authentication service could not read that image."})
		return
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	UIManager.apply_photo(image)
	UIManager.notify("DEMO MOCK — photo stored only in this UI session.", "ok")
	UIManager.go("profile")

func _later(action: Callable) -> void:
	get_tree().create_timer(0.45).timeout.connect(action)
