extends Node
## Presentation mirror only. The multiplayer server stays authoritative.
## Gameplay code pushes snapshots through UIManager.apply_*(). Nothing here
## grants score, kills, inventory, or session validity.

signal changed(key: String)

var session: Dictionary = {}
var profile: Dictionary = {}
var photo: ImageTexture
var friends: Array = []
var operators: Array = []
var selected_operator_id: String = ""
var loadout: Dictionary = {}
var graphics: Dictionary = {}
var audio: Dictionary = {}
var touch_layout: Dictionary = {}
var device_probe: Dictionary = {}
var graphics_recommendation: Dictionary = {}
var benchmark: Dictionary = {}
var matchmaking: Dictionary = {}
var lobby: Dictionary = {}
var hud: Dictionary = {}
var respawn: Dictionary = {}
var results: Dictionary = {}
var connection: Dictionary = {}
var boot_status: String = ""
var boot_progress: float = 0.0
var pending_phone: String = ""
var auth_error: String = ""
var auth_busy: bool = false
var demo_tools: bool = false
var pending_email: String = ""
var auth_notice: String = ""
var auth_flow: String = ""
var auth_methods: Array = ["email"]
var selected_map: Dictionary = {}
var reduce_motion: bool = false
var haptics: bool = true

func _ready() -> void:
	graphics = {
		"preset": "",
		"render_scale": 0.75,
		"fps_limit": 30,
		"shadows": "low",
		"textures": "medium",
		"weather": "low",
		"msaa": "disabled",
	}
	audio = {
		"master": 80,
		"music": 60,
		"sfx": 80,
		"voice": 80,
		"voice_chat": true,
	}
	touch_layout = TouchLayout.default()
	connection = {"status": "idle", "attempt": 0, "message": ""}
	benchmark = {"running": false, "samples": 0, "avg_fps": -1.0, "recommendation": {}}

func put(key: String, value: Variant) -> void:
	set(key, value)
	changed.emit(key)

func kd_text() -> String:
	var kills := float(profile.get("kills", 0))
	var deaths := float(profile.get("deaths", 0))
	if deaths <= 0.0:
		return "%.2f" % kills
	return "%.2f" % (kills / deaths)

func is_mock_session() -> bool:
	return bool(session.get("mock", false))

func has_session() -> bool:
	return str(session.get("user_id", "")) != ""
