extends MatchFlowAdapter
## DEMO ONLY. Pretends to search, fill a lobby, and load a match.
## It does not open a socket or spawn a character.

var _phase := ""
var _elapsed := 0.0

func _process(delta: float) -> void:
	if _phase == "":
		return
	_elapsed += delta
	if _phase == "search":
		var progress := clampf(_elapsed / 2.6, 0.0, 1.0)
		UIManager.apply_matchmaking({
			"mock": true,
			"status": "searching",
			"detail": "Demo search. No matchmaking server is connected.",
			"progress": progress,
			"mode": "TDM",
		})
		if progress >= 1.0:
			_phase = ""
			UIManager.apply_matchmaking({"mock": true, "status": "found", "detail": "Demo lobby ready.", "progress": 1.0})
			UIManager.apply_lobby(MockData.lobby())
	elif _phase == "load":
		var progress := clampf(_elapsed / 2.2, 0.0, 1.0)
		if progress < 1.0:
			UIManager.apply_match_loading({
				"mock": true,
				"status": "loading",
				"mode": "Team Deathmatch",
				"map": "Lagos Compound",
				"detail": "Demo load. The real map is not in this package.",
				"progress": progress,
			})
		else:
			_phase = ""
			UIManager.apply_match_loading({"mock": true, "status": "ready", "progress": 1.0, "map": "Lagos Compound", "mode": "Team Deathmatch"})
			UIManager.apply_hud(MockData.hud())

func _on_matchmaking(_mode: String, _options: Dictionary) -> void:
	_phase = "search"
	_elapsed = 0.0

func _on_cancel() -> void:
	_phase = ""
	UIManager.apply_matchmaking({"mock": true, "status": "cancelled", "detail": "Search cancelled.", "progress": 0.0})
	UIManager.notify("Demo search cancelled.")

func _on_join(match_id: String, _password: String) -> void:
	if match_id.strip_edges() == "":
		UIManager.notify("Enter a match id. Demo accepts any non-empty id.", "error")
		return
	_on_matchmaking("TDM", {"id": match_id})

func _on_create(options: Dictionary) -> void:
	UIManager.notify("Demo create-match accepted for %s." % options.get("map", "a map"))
	_on_matchmaking(str(options.get("mode", "TDM")), options)

func _on_start() -> void:
	_phase = "load"
	_elapsed = 0.0

func _on_leave() -> void:
	_phase = ""
	UIManager.apply_lobby({})
	UIManager.apply_hud({})
	if UIManager.current_id == "hud" or UIManager.current_id == "results" or UIManager.current_id == "lobby":
		UIManager.go("main_menu")

func _on_respawn() -> void:
	UIManager.apply_respawn({"active": false})
	UIManager.notify("Demo respawn request. The character controller was not moved.")

func _on_return() -> void:
	UIManager.apply_hud({})
	UIManager.apply_lobby(MockData.lobby())
