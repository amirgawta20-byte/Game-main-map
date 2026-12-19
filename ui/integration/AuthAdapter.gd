extends Node
class_name AuthAdapter
## Game-side authentication boundary. Override the handlers.
## Do not put Supabase keys, Google client IDs, or OTP secrets in the UI package.

func connect_ui() -> void:
	_connect(UIManager.request_login, _on_login)
	_connect(UIManager.request_logout, _on_logout)
	_connect(UIManager.request_otp, _on_otp)
	_connect(UIManager.request_otp_verify, _on_otp_verify)
	_connect(UIManager.request_account_recovery, _on_recovery)
	_connect(UIManager.request_profile_photo, _on_photo)
	_connect(UIManager.request_email_verify, _on_email_verify)
	_connect(UIManager.request_email_resend, _on_email_resend)
	_connect(UIManager.request_password_update, _on_password_update)

func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

func _on_login(_method: String, _payload: Dictionary) -> void:
	push_warning("AuthAdapter._on_login is not implemented. Wire Supabase, Google, or Facebook here.")

func _on_logout() -> void:
	push_warning("AuthAdapter._on_logout is not implemented.")

func _on_otp(_phone_e164: String) -> void:
	push_warning("AuthAdapter._on_otp is not implemented.")

func _on_otp_verify(_phone_e164: String, _code: String) -> void:
	push_warning("AuthAdapter._on_otp_verify is not implemented.")

func _on_recovery(_identifier: String) -> void:
	push_warning("AuthAdapter._on_recovery is not implemented.")

func _on_photo(_bytes: PackedByteArray, _mime: String) -> void:
	push_warning("AuthAdapter._on_photo is not implemented.")

## method is "email" (payload: email, password), "email_register" (username, email,
## password), "google", "facebook", "register" (phone), or "phone".
func _on_email_verify(_email: String, _code: String) -> void:
	push_warning("AuthAdapter._on_email_verify is not implemented.")

func _on_email_resend(_email: String) -> void:
	push_warning("AuthAdapter._on_email_resend is not implemented.")

func _on_password_update(_email: String, _code: String, _new_password: String) -> void:
	push_warning("AuthAdapter._on_password_update is not implemented.")
