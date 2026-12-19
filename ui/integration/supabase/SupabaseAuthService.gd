extends AuthAdapter
class_name SupabaseAuthService
## Real email authentication against Supabase Auth (GoTrue).
##
## - Only the public anon key is used. Privileged keys are refused by SupabaseConfig.
## - A session is accepted ONLY when the user's email is confirmed.
## - Tokens stay inside this node. UIState receives identity, never credentials.
## - Email verification and password reset use 6-digit codes ({{ .Token }} in the
##   Supabase email templates), so no deep links are needed on mobile.
##
## Boot: add this node, call connect_ui(), then `await restore_session()`;
## go("main_menu") if true, else go("login").

signal session_started(user_id: String)
signal session_ended

const REFRESH_MARGIN_SECONDS := 60
const RETRY_SECONDS := 30.0

var http: SupabaseHttp
var configured: bool = false
var _access_token: String = ""
var _refresh_token: String = ""
var _user_id: String = ""
var _email: String = ""
var _expires_at: int = 0
var _refresh_timer: Timer

func _ready() -> void:
	http = SupabaseHttp.new()
	http.name = "SupabaseHttp"
	add_child(http)
	var cfg: Dictionary = SupabaseConfig.load_config()
	configured = not cfg.is_empty()
	if configured:
		http.configure(str(cfg["url"]), str(cfg["anon_key"]))
	else:
		push_warning("SupabaseAuthService: no valid config/supabase.cfg. Online sign-in is disabled.")
	_refresh_timer = Timer.new()
	_refresh_timer.one_shot = true
	_refresh_timer.timeout.connect(_on_refresh_due)
	add_child(_refresh_timer)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _refresh_token != "":
		if Time.get_unix_time_from_system() >= _expires_at - REFRESH_MARGIN_SECONDS:
			_on_refresh_due()

## For the multiplayer layer: the current JWT, or "" when signed out.
func access_token() -> String:
	return _access_token

func user_id() -> String:
	return _user_id

# ---------------------------------------------------------------- session

func restore_session() -> bool:
	if not configured:
		return false
	var saved: Dictionary = SessionStore.load_session()
	if saved.is_empty():
		return false
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": str(saved["refresh_token"])})
	if not r["ok"]:
		if int(r["status"]) in [400, 401, 403, 422]:
			SessionStore.clear()
		return false
	return await _accept_session(r["data"])

## Returns true when a confirmed session was started.
func _accept_session(data: Variant) -> bool:
	if not (data is Dictionary):
		UIManager.apply_auth_error({"message": "The sign-in service sent an unexpected reply."})
		return false
	var body: Dictionary = data
	var user: Dictionary = body.get("user", {})
	var token: String = str(body.get("access_token", ""))
	var uid: String = str(user.get("id", ""))
	if token == "" or uid == "":
		UIManager.apply_auth_error({"message": "The sign-in service did not return a session."})
		return false
	if str(user.get("email_confirmed_at", "")) == "":
		# Never let an unverified account in, even if the project allows sessions.
		UIState.pending_email = str(user.get("email", UIState.pending_email))
		UIManager.apply_auth_flow("verify_email", "Confirm your email to continue.")
		return false
	_access_token = token
	_refresh_token = str(body.get("refresh_token", ""))
	_user_id = uid
	_email = str(user.get("email", ""))
	var lifetime: int = int(body.get("expires_in", 3600))
	_expires_at = int(Time.get_unix_time_from_system()) + lifetime
	SessionStore.save(_refresh_token, _user_id)
	_schedule_refresh(lifetime)
	await SupabaseProfiles.touch_last_login(http, _access_token)
	var profile: Dictionary = await SupabaseProfiles.fetch(http, _access_token, _user_id)
	if profile.is_empty():
		_clear_tokens()
		UIManager.apply_auth_error({"message": "Signed in, but your player profile could not be loaded. Try again."})
		return false
	UIManager.apply_profile(profile)
	UIManager.apply_session({"user_id": _user_id, "email": _email, "name": str(profile["name"]), "provider": "email"})
	session_started.emit(_user_id)
	_load_avatar(str(profile.get("avatar_path", "")))
	return true

func _schedule_refresh(lifetime: int) -> void:
	_refresh_timer.stop()
	_refresh_timer.start(maxf(10.0, float(lifetime - REFRESH_MARGIN_SECONDS)))

func _on_refresh_due() -> void:
	if _refresh_token == "":
		return
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": _refresh_token})
	if r["ok"] and r["data"] is Dictionary:
		var body: Dictionary = r["data"]
		_access_token = str(body.get("access_token", _access_token))
		_refresh_token = str(body.get("refresh_token", _refresh_token))
		var lifetime: int = int(body.get("expires_in", 3600))
		_expires_at = int(Time.get_unix_time_from_system()) + lifetime
		SessionStore.save(_refresh_token, _user_id)
		_schedule_refresh(lifetime)
	elif int(r["status"]) == 0 or int(r["status"]) >= 500:
		_refresh_timer.start(RETRY_SECONDS)
	else:
		_end_session("Your session expired. Please sign in again.")

func _clear_tokens() -> void:
	_access_token = ""
	_refresh_token = ""
	_user_id = ""
	_expires_at = 0
	_refresh_timer.stop()
	SessionStore.clear()

func _end_session(message: String) -> void:
	_clear_tokens()
	UIManager.apply_session({})
	session_ended.emit()
	if message != "":
		UIManager.notify(message, "error")

# ---------------------------------------------------------------- UI handlers

func _on_login(method: String, payload: Dictionary) -> void:
	if not _require_config():
		return
	match method:
		"email":
			await _sign_in(str(payload.get("email", "")), str(payload.get("password", "")))
		"email_register":
			await _sign_up(str(payload.get("username", "")), str(payload.get("email", "")), str(payload.get("password", "")))
		_:
			UIManager.apply_auth_error({"message": "%s sign-in is not enabled in this build." % method.capitalize()})

func _sign_in(email: String, password: String) -> void:
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {"email": email, "password": password})
	if not r["ok"]:
		await _fail(r, email)
		return
	await _accept_session(r["data"])

func _sign_up(username: String, email: String, password: String) -> void:
	var body: Dictionary = {"email": email, "password": password, "data": {"username": username}}
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/signup", body)
	if not r["ok"]:
		await _fail(r, email)
		return
	var data: Dictionary = r["data"] if r["data"] is Dictionary else {}
	if str(data.get("access_token", "")) != "":
		await _accept_session(data)
		return
	# The same message whether or not the address was already registered.
	UIManager.apply_auth_flow("verify_email", "If this address can be registered, a 6-digit code is on its way.")

func _on_email_verify(email: String, code: String) -> void:
	if not _require_config():
		return
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/verify", {"type": "signup", "email": email, "token": code})
	if not r["ok"]:
		await _fail(r, email)
		return
	await _accept_session(r["data"])

func _on_email_resend(email: String) -> void:
	if not _require_config():
		return
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/resend", {"type": "signup", "email": email})
	if not r["ok"]:
		UIManager.apply_auth_error({"message": _error_text(r)})
		return
	UIManager.notify("A new code is on its way.", "ok")

func _on_recovery(identifier: String) -> void:
	if not _require_config():
		return
	if not identifier.contains("@"):
		UIManager.apply_auth_error({"message": "Use the email address of your account."})
		return
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/recover", {"email": identifier})
	if not r["ok"] and int(r["status"]) != 400:
		UIManager.apply_auth_error({"message": _error_text(r)})
		return
	# Same reply whether or not an account exists.
	UIManager.apply_auth_flow("recovery_sent", "If that email has an account, a 6-digit code is on its way.")

func _on_password_update(email: String, code: String, new_password: String) -> void:
	if not _require_config():
		return
	var verify: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/verify", {"type": "recovery", "email": email, "token": code})
	if not verify["ok"] or not (verify["data"] is Dictionary):
		UIManager.apply_auth_error({"message": _error_text(verify)})
		return
	var temp_token: String = str((verify["data"] as Dictionary).get("access_token", ""))
	var update: Dictionary = await http.request_json(HTTPClient.METHOD_PUT, "/auth/v1/user", {"password": new_password}, temp_token)
	# End the short-lived recovery session either way; the player signs in fresh.
	await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=local", {}, temp_token)
	if not update["ok"]:
		UIManager.apply_auth_error({"message": _error_text(update)})
		return
	UIManager.apply_auth_flow("password_updated", "Password updated. Sign in with your new password.")

func _on_logout() -> void:
	var token: String = _access_token
	_end_session("")
	if configured and token != "":
		await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=local", {}, token)

func _on_photo(bytes: PackedByteArray, mime: String) -> void:
	if _access_token == "":
		UIManager.apply_auth_error({"message": "Sign in before changing your photo."})
		return
	if bytes.size() > 524288 or not mime in ["image/png", "image/jpeg"]:
		UIManager.apply_auth_error({"message": "Use a PNG or JPEG under 512 KB."})
		return
	var ext: String = "png" if mime == "image/png" else "jpg"
	var object_path: String = "%s/avatar.%s" % [_user_id, ext]
	var extra := PackedStringArray(["x-upsert: true"])
	var r: Dictionary = await http.request_raw(HTTPClient.METHOD_POST, "/storage/v1/object/avatars/%s" % object_path, bytes, mime, _access_token, extra)
	if not r["ok"]:
		UIManager.apply_auth_error({"message": "The photo could not be uploaded."})
		return
	await SupabaseProfiles.update_profile(http, _access_token, _user_id, {"avatar_path": object_path})
	await _load_avatar(object_path)
	UIManager.notify("Photo updated.", "ok")
	UIManager.go("profile")

func _load_avatar(object_path: String) -> void:
	if object_path == "" or _access_token == "":
		return
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_GET, "/storage/v1/object/authenticated/avatars/%s" % object_path, null, _access_token)
	var bytes: PackedByteArray = r["bytes"]
	if not r["ok"] or bytes.is_empty():
		return
	var image := Image.new()
	var err: int = image.load_png_from_buffer(bytes) if object_path.ends_with(".png") else image.load_jpg_from_buffer(bytes)
	if err == OK:
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		UIManager.apply_photo(image)

# ---------------------------------------------------------------- errors

func _require_config() -> bool:
	if configured:
		return true
	UIManager.apply_auth_error({"message": "Online sign-in is not configured in this build."})
	return false

func _fail(r: Dictionary, email: String) -> void:
	var code: String = _error_code(r)
	if code == "email_not_confirmed":
		UIState.pending_email = email
		await http.request_json(HTTPClient.METHOD_POST, "/auth/v1/resend", {"type": "signup", "email": email})
		UIManager.apply_auth_flow("verify_email", "Confirm your email to continue. We sent a new code.")
		return
	UIManager.apply_auth_error({"code": code, "message": _error_text(r)})

func _error_code(r: Dictionary) -> String:
	var data: Variant = r.get("data", {})
	if data is Dictionary:
		var d: Dictionary = data
		return str(d.get("error_code", d.get("error", "")))
	return ""

func _error_text(r: Dictionary) -> String:
	var status: int = int(r.get("status", 0))
	if status == 0:
		return "Cannot reach the server. Check your connection."
	match _error_code(r):
		"invalid_credentials", "invalid_grant":
			return "Email or password is incorrect."
		"user_already_exists", "email_exists":
			return "That account could not be created. Try signing in or resetting your password."
		"weak_password":
			return "That password is too weak. Use 8+ characters with letters and numbers."
		"over_request_rate_limit", "over_email_send_rate_limit":
			return "Too many attempts. Wait a few minutes and try again."
		"otp_expired", "otp_disabled":
			return "That code is invalid or has expired. Request a new one."
		"validation_failed":
			return "Check the details you entered."
	if status == 429:
		return "Too many attempts. Wait a few minutes and try again."
	if status >= 500:
		return "The service is having trouble. Try again shortly."
	return "Something went wrong (code %d)." % status
