extends SceneTree
## Headless unit tests for the logic added in this overhaul. Run:
##   godot --headless --path . --script res://demo/unit_tests.gd
## Exit code 1 if any test fails. Needs the autoloads, so use --script (not -s on a bare scene).

var failed: int = 0
var passed: int = 0

func _initialize() -> void:
	_test_validators()
	_test_navigation_tables()
	_test_session_gate()
	_test_config_guard()
	_test_motion_flags()
	print("PASSED %d  FAILED %d" % [passed, failed])
	quit(1 if failed > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + label)

func _test_validators() -> void:
	var auth := AuthenticationUI.new()
	_check(auth.is_valid_email("player@example.com"), "valid email accepted")
	_check(not auth.is_valid_email("player@"), "email without domain rejected")
	_check(not auth.is_valid_email("a@b"), "email without dot rejected")
	_check(not auth.is_valid_email("a b@example.com"), "email with space rejected")
	_check(not auth.is_valid_email("a@@example.com"), "double @ rejected")
	_check(auth.password_problem("short1") != "", "short password rejected")
	_check(auth.password_problem("alllettersss") != "", "letters-only password rejected")
	_check(auth.password_problem("12345678") != "", "digits-only password rejected")
	_check(auth.password_problem("abcd1234") == "", "good password accepted")
	_check(auth.callsign_problem("ab") != "", "2-char callsign rejected")
	_check(auth.callsign_problem("Shadow_01") == "", "valid callsign accepted")
	_check(auth.callsign_problem("bad name") != "", "callsign with space rejected")
	_check(auth.callsign_problem("emoji😀ok") != "", "callsign with emoji rejected")
	_check(auth.normalize_phone("08031234567") == "+2348031234567", "local phone normalised")
	_check(auth.normalize_phone("+234 803 123 4567") == "+2348031234567", "international phone normalised")
	_check(auth.normalize_phone("123") == "", "short phone rejected")
	_check(auth.digits_only("12 34-56") == "123456", "digits_only strips separators")
	auth.free()

func _test_navigation_tables() -> void:
	var screens: Dictionary = UIManager.SCREENS
	for target in UIManager.BACK_MAP.values():
		_check(screens.has(str(target)), "BACK_MAP target exists: " + str(target))
	for key in UIManager.BACK_MAP.keys():
		_check(screens.has(str(key)), "BACK_MAP source exists: " + str(key))
	for id in UIManager.PUBLIC_SCREENS:
		_check(screens.has(str(id)), "PUBLIC screen exists: " + str(id))
	for key in screens.keys():
		_check(ResourceLoader.exists(str(screens[key])), "scene file exists: " + str(key))

func _test_session_gate() -> void:
	UIState.demo_tools = false
	UIState.session = {}
	UIManager.screen_host = null
	UIManager.overlay_host = null
	UIManager.go("main_menu")
	_check(UIManager._pending_id == "login", "main_menu without session redirects to login")
	UIManager._pending_id = ""
	UIManager.go("splash")
	_check(UIManager._pending_id == "splash", "public screen allowed without session")
	UIManager._pending_id = ""
	UIState.session = {"user_id": "test-user"}
	UIManager.go("main_menu")
	_check(UIManager._pending_id == "main_menu", "main_menu allowed with session")
	UIManager._pending_id = ""
	UIState.session = {}
	_check(not UIManager.has_session(), "has_session false when empty")

func _test_config_guard() -> void:
	var header: String = Marshalls.raw_to_base64('{"alg":"HS256"}'.to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix("=")
	var service: String = Marshalls.raw_to_base64('{"role":"service_role"}'.to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix("=")
	var anon: String = Marshalls.raw_to_base64('{"role":"anon"}'.to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix("=")
	_check(SupabaseConfig.jwt_role("%s.%s.sig" % [header, service]) == "service_role", "service_role JWT detected")
	_check(SupabaseConfig.jwt_role("%s.%s.sig" % [header, anon]) == "anon", "anon JWT detected")
	_check(SupabaseConfig.jwt_role("sb_publishable_abc") == "", "non-JWT key has no role")

func _test_motion_flags() -> void:
	UIState.reduce_motion = true
	_check(Motion.reduced(), "reduce_motion flag read by Motion")
	UIState.reduce_motion = false
	_check(not Motion.reduced(), "reduce_motion off by default")
