extends Node
## UI front door. Emits request_* signals and renders apply_* snapshots.
## Do not write authoritative match, inventory, or account state from this node.

signal request_login(method: String, payload: Dictionary)
signal request_logout
signal request_otp(phone_e164: String)
signal request_otp_verify(phone_e164: String, code: String)
signal request_account_recovery(identifier: String)
signal request_profile_photo(bytes: PackedByteArray, mime: String)
signal request_matchmaking(mode: String, options: Dictionary)
signal cancel_matchmaking
signal request_join_match(match_id: String, password: String)
signal request_create_match(options: Dictionary)
signal request_start_match
signal request_leave_match
signal request_operator_selection(operator_id: String)
signal request_loadout_save(loadout: Dictionary)
signal request_profile_update(profile: Dictionary)
signal request_graphics_update(settings: Dictionary)
signal request_audio_update(settings: Dictionary)
signal request_touch_layout_save(layout: Dictionary)
signal request_respawn
signal request_return_to_lobby
signal request_friend_action(action: String, friend_id: String)
signal request_benchmark
signal request_email_verify(email: String, code: String)
signal request_email_resend(email: String)
signal request_password_update(email: String, code: String, new_password: String)
signal screen_changed(screen_id: String)

const SCREENS := {
	"splash": "res://ui/scenes/SplashScreen.tscn",
	"loading": "res://ui/scenes/LoadingScreen.tscn",
	"login": "res://ui/scenes/LoginScreen.tscn",
	"otp": "res://ui/scenes/OTPScreen.tscn",
	"verify_email": "res://ui/scenes/VerifyEmailScreen.tscn",
	"reset_password": "res://ui/scenes/ResetPasswordScreen.tscn",
	"main_menu": "res://ui/scenes/MainMenu.tscn",
	"matchmaking": "res://ui/scenes/MatchmakingScreen.tscn",
	"lobby": "res://ui/scenes/MultiplayerLobby.tscn",
	"operators": "res://ui/scenes/OperatorSelection.tscn",
	"loadout": "res://ui/scenes/LoadoutScreen.tscn",
	"profile": "res://ui/scenes/PlayerProfile.tscn",
	"photo": "res://ui/scenes/ProfilePhotoScreen.tscn",
	"friends": "res://ui/scenes/FriendsScreen.tscn",
	"graphics": "res://ui/scenes/GraphicsSettings.tscn",
	"device": "res://ui/scenes/DeviceOptimization.tscn",
	"audio": "res://ui/scenes/AudioSettings.tscn",
	"touch": "res://ui/scenes/TouchControlsScreen.tscn",
	"match_loading": "res://ui/scenes/MatchLoading.tscn",
	"hud": "res://ui/scenes/GameplayHUD.tscn",
	"pause": "res://ui/scenes/PauseMenu.tscn",
	"respawn": "res://ui/scenes/RespawnScreen.tscn",
	"results": "res://ui/scenes/MatchResults.tscn",
	"connection": "res://ui/scenes/ConnectionError.tscn",
	"reconnect": "res://ui/scenes/ReconnectScreen.tscn",
}

const OVERLAYS := ["pause", "respawn", "connection", "reconnect"]

## Screens reachable without a signed-in session. Everything else redirects to login.
const PUBLIC_SCREENS := ["splash", "loading", "login", "otp", "verify_email", "reset_password"]

## Android back / Escape target for pure navigation screens.
const BACK_MAP := {
	"otp": "login",
	"verify_email": "login",
	"reset_password": "login",
	"profile": "main_menu",
	"photo": "profile",
	"friends": "main_menu",
	"operators": "main_menu",
	"loadout": "main_menu",
	"graphics": "main_menu",
	"audio": "graphics",
	"touch": "graphics",
	"device": "graphics",
	"matchmaking": "main_menu",
	"lobby": "main_menu",
}

const EXIT_WINDOW_MS := 2000
const MAX_TOASTS := 3

var screen_host: Control
var overlay_host: Control
var toast_host: Control
var current_id := ""
var overlay_id := ""
var _pending_id := ""
var _pending_payload: Dictionary = {}
var _last_back_ms: int = -100000
## Rigged soldier supplied by the game. MenuController mounts it in the 3D stage.
var menu_rig: Node3D = null

func _ready() -> void:
	var orientation := DisplayServer.screen_get_orientation()
	if orientation != DisplayServer.SCREEN_LANDSCAPE and orientation != DisplayServer.SCREEN_REVERSE_LANDSCAPE and orientation != DisplayServer.SCREEN_SENSOR_LANDSCAPE:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and back():
		get_viewport().set_input_as_handled()

func has_session() -> bool:
	return UIState.has_session()

## Android back button and Escape. Returns true when the press was consumed.
func back() -> bool:
	if overlay_id != "":
		if overlay_id == "pause":
			close_overlay()
		return true
	if BACK_MAP.has(current_id):
		go(str(BACK_MAP[current_id]))
		return true
	match current_id:
		"hud":
			open_overlay("pause")
		"main_menu", "login":
			var now: int = Time.get_ticks_msec()
			if now - _last_back_ms < EXIT_WINDOW_MS:
				get_tree().quit()
			else:
				_last_back_ms = now
				notify("Press back again to exit.")
		_:
			pass
	return true

func set_menu_rig(rig: Node3D) -> void:
	menu_rig = rig
	UIState.changed.emit("menu_rig")

func apply_selected_map(map: Dictionary) -> void:
	UIState.put("selected_map", map)
	_refresh()

func register_hosts(screens: Control, overlays: Control, toasts: Control) -> void:
	screen_host = screens
	overlay_host = overlays
	toast_host = toasts
	if _pending_id != "":
		var id := _pending_id
		var payload := _pending_payload.duplicate(true)
		_pending_id = ""
		_pending_payload = {}
		go(id, payload)

func go(screen_id: String, payload: Dictionary = {}) -> void:
	if screen_id in OVERLAYS:
		open_overlay(screen_id, payload)
		return
	if not _may_open(screen_id, payload):
		push_warning("UIManager: '%s' needs a signed-in session; showing login." % screen_id)
		screen_id = "login"
		payload = {}
	if screen_host == null:
		_pending_id = screen_id
		_pending_payload = payload.duplicate(true)
		return
	close_overlay()
	if screen_id == current_id and payload.is_empty():
		_refresh()
		return
	_mount(screen_host, screen_id, payload, false)

func _may_open(screen_id: String, payload: Dictionary) -> bool:
	return screen_id in PUBLIC_SCREENS or has_session() or UIState.demo_tools or bool(payload.get("debug", false))

func open_overlay(screen_id: String, payload: Dictionary = {}) -> void:
	if overlay_host == null:
		_pending_id = screen_id
		_pending_payload = payload.duplicate(true)
		return
	_mount(overlay_host, screen_id, payload, true)

func close_overlay() -> void:
	if overlay_host == null:
		return
	_free_children(overlay_host)
	overlay_id = ""

func debug_force_screen(screen_id: String) -> void:
	## Demo-only direct open. Does not imply the match server agreed.
	if screen_id in OVERLAYS:
		open_overlay(screen_id, {"debug": true})
	else:
		if screen_host == null:
			return
		_mount(screen_host, screen_id, {"debug": true}, false)

func notify(text: String, kind := "info") -> void:
	if toast_host == null:
		return
	var toast := PanelContainer.new()
	toast.theme_type_variation = &"MilitaryInset"
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(280, 0)
	var col := Color(0.95, 0.94, 0.89)
	if kind == "error":
		col = Color(1, 0.55, 0.48)
	elif kind == "ok":
		col = Color(0.55, 0.95, 0.62)
	label.add_theme_color_override("font_color", col)
	toast.add_child(label)
	toast.set_meta(&"phoenix_toast", true)
	_trim_toasts()
	toast_host.add_child(toast)
	Motion.pop_in(toast)
	var tw: Tween = toast.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(toast, "modulate:a", 0.0, 0.25)
	tw.tween_callback(toast.queue_free)

func _trim_toasts() -> void:
	var live: Array = []
	for child in toast_host.get_children():
		if child.has_meta(&"phoenix_toast") and not child.is_queued_for_deletion():
			live.append(child)
	while live.size() >= MAX_TOASTS:
		var oldest: Node = live.pop_front()
		oldest.queue_free()

func set_boot(progress: float, status: String) -> void:
	UIState.boot_progress = clampf(progress, 0.0, 1.0)
	UIState.boot_status = status
	UIState.changed.emit("boot")
	_refresh()

func apply_session(session: Dictionary) -> void:
	UIState.put("session", session)
	UIState.auth_busy = false
	UIState.auth_error = ""
	if session.is_empty():
		_clear_player_state()
		_return_to_login()
	_refresh()

func _clear_player_state() -> void:
	UIState.put("profile", {})
	UIState.put("friends", [])
	UIState.put("loadout", {})
	UIState.put("lobby", {})
	UIState.put("matchmaking", {})
	UIState.put("hud", {})
	UIState.put("results", {})
	UIState.photo = null
	UIState.changed.emit("photo")

func _return_to_login() -> void:
	close_overlay()
	if not current_id in ["login", "otp", "verify_email", "reset_password", "splash", "loading"]:
		go("login")

## Email flows. The adapter reports where the account is, the UI follows.
## flow: "verify_email" (code sent), "recovery_sent", "password_updated".
func apply_auth_flow(flow: String, message: String = "") -> void:
	UIState.auth_busy = false
	UIState.auth_error = ""
	UIState.auth_notice = message
	UIState.auth_flow = flow
	UIState.changed.emit("auth_flow")
	match flow:
		"verify_email":
			go("verify_email")
		"recovery_sent":
			if current_id != "reset_password":
				go("reset_password")
		"password_updated":
			UIState.auth_flow = ""
			go("login")
		_:
			pass
	if message != "":
		notify(message, "ok")
	_refresh()

func apply_auth_error(error: Dictionary) -> void:
	UIState.auth_busy = false
	UIState.auth_error = str(error.get("message", "Authentication failed."))
	UIState.changed.emit("auth_error")
	notify(UIState.auth_error, "error")
	_refresh()

func apply_profile(profile: Dictionary) -> void:
	UIState.put("profile", profile)
	_refresh()

func apply_photo(image: Image) -> void:
	if image == null or image.is_empty():
		UIState.photo = null
	else:
		var tex := ImageTexture.create_from_image(image)
		UIState.photo = tex
	UIState.changed.emit("photo")
	_refresh()

func apply_friends(list: Array) -> void:
	UIState.put("friends", list)
	_refresh()

func apply_operators(list: Array) -> void:
	UIState.put("operators", list)
	if UIState.selected_operator_id == "" and list.size() > 0:
		UIState.selected_operator_id = str(list[0].get("id", ""))
	_refresh()

func apply_loadout(loadout: Dictionary) -> void:
	UIState.put("loadout", loadout)
	_refresh()

func apply_matchmaking(state: Dictionary) -> void:
	UIState.put("matchmaking", state)
	_refresh()
	var status := str(state.get("status", ""))
	if status == "found":
		go("lobby")

func apply_lobby(state: Dictionary) -> void:
	UIState.put("lobby", state)
	if bool(state.get("open", false)) and current_id != "lobby":
		go("lobby")
	else:
		_refresh()

func apply_match_loading(state: Dictionary) -> void:
	UIState.put("matchmaking", state)
	if current_id != "match_loading" and str(state.get("status", "")) != "ready":
		go("match_loading")
	elif str(state.get("status", "")) == "ready":
		go("hud")
	else:
		_refresh()

func apply_hud(state: Dictionary) -> void:
	UIState.put("hud", state)
	if bool(state.get("in_match", false)) and current_id != "hud":
		go("hud")
	else:
		_refresh()

func apply_respawn(state: Dictionary) -> void:
	UIState.put("respawn", state)
	if bool(state.get("active", false)):
		open_overlay("respawn")
	else:
		if overlay_id == "respawn":
			close_overlay()
	_refresh()

func apply_match_results(state: Dictionary) -> void:
	UIState.put("results", state)
	close_overlay()
	go("results")

func apply_connection(state: Dictionary) -> void:
	UIState.put("connection", state)
	var status := str(state.get("status", "idle"))
	if status == "reconnect":
		open_overlay("reconnect")
	elif status == "lost":
		open_overlay("connection")
	elif status == "ok" or status == "idle":
		if overlay_id == "connection" or overlay_id == "reconnect":
			close_overlay()
	_refresh()

func apply_graphics_recommendation(recommendation: Dictionary) -> void:
	UIState.put("graphics_recommendation", recommendation)
	_refresh()

func apply_device_probe(probe: Dictionary) -> void:
	UIState.put("device_probe", probe)
	_refresh()

func apply_benchmark(state: Dictionary) -> void:
	UIState.put("benchmark", state)
	_refresh()

func _mount(host: Control, screen_id: String, payload: Dictionary, is_overlay: bool) -> void:
	if not SCREENS.has(screen_id):
		push_error("UIManager: unknown screen '%s'" % screen_id)
		return
	var packed := load(SCREENS[screen_id]) as PackedScene
	if packed == null:
		push_error("UIManager: failed to load %s" % SCREENS[screen_id])
		return
	var previous: Control = _live_child(host)
	if previous != null and previous.has_method("on_exit"):
		previous.on_exit()
	var next := packed.instantiate() as Control
	host.add_child(next)
	if next.has_method("on_enter"):
		next.on_enter(payload)
	Motion.screen_in(next)
	if previous != null:
		Motion.screen_out(previous)
	if is_overlay:
		overlay_id = screen_id
	else:
		current_id = screen_id
		screen_changed.emit(screen_id)

## Newest child that is not already fading out. Prevents on_exit running twice and
## stops an exiting screen from being treated as the one to replace.
func _live_child(host: Node) -> Control:
	var index: int = host.get_child_count() - 1
	while index >= 0:
		var child := host.get_child(index) as Control
		if child != null and not child.is_queued_for_deletion() and not child.has_meta(&"exiting"):
			return child
		index -= 1
	return null

func _refresh() -> void:
	for host in [screen_host, overlay_host]:
		if host == null:
			continue
		for child in host.get_children():
			if not is_instance_valid(child) or child.has_meta(&"exiting") or child.is_queued_for_deletion():
				continue
			if child.has_method("refresh"):
				child.refresh()

func _free_children(host: Node) -> void:
	for child in host.get_children():
		if child.has_method("on_exit"):
			child.on_exit()
		child.queue_free()
