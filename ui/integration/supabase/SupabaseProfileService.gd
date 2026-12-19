extends ProfileAdapter
class_name SupabaseProfileService
## Persists what the player may change: display name, selected operator and loadout.
## Stats, level and currency are read-only here; the game server writes them.
## Friends are not implemented (needs a friend_requests table and Realtime).

var auth: SupabaseAuthService

func bind(auth_service: SupabaseAuthService) -> void:
	auth = auth_service
	auth.session_started.connect(_on_session_started)

func _on_session_started(user_id: String) -> void:
	var saved: Dictionary = await SupabaseProfiles.fetch_loadout(auth.http, auth.access_token(), user_id)
	if saved.is_empty():
		return
	var operator_id: String = str(saved.get("operator_id", ""))
	if operator_id != "":
		UIState.selected_operator_id = operator_id
	if saved.get("loadout", {}) is Dictionary and not (saved["loadout"] as Dictionary).is_empty():
		UIManager.apply_loadout(saved["loadout"])

func _ready_to_write() -> bool:
	if auth == null or auth.access_token() == "":
		UIManager.notify("Sign in to save changes.", "error")
		return false
	return true

func _on_profile(profile: Dictionary) -> void:
	if not _ready_to_write():
		return
	var fields: Dictionary = {}
	if profile.has("name"):
		fields["display_name"] = str(profile["name"]).strip_edges().substr(0, 24)
	var ok: bool = await SupabaseProfiles.update_profile(auth.http, auth.access_token(), auth.user_id(), fields)
	if not ok:
		UIManager.notify("Profile could not be saved.", "error")
		return
	var fresh: Dictionary = await SupabaseProfiles.fetch(auth.http, auth.access_token(), auth.user_id())
	if not fresh.is_empty():
		UIManager.apply_profile(fresh)
	UIManager.notify("Profile saved.", "ok")

func _on_operator(operator_id: String) -> void:
	UIState.selected_operator_id = operator_id
	if _ready_to_write():
		await SupabaseProfiles.save_loadout(auth.http, auth.access_token(), auth.user_id(), operator_id, UIState.loadout)

func _on_loadout(loadout: Dictionary) -> void:
	UIManager.apply_loadout(loadout)
	if _ready_to_write():
		var ok: bool = await SupabaseProfiles.save_loadout(auth.http, auth.access_token(), auth.user_id(), UIState.selected_operator_id, loadout)
		UIManager.notify("Loadout saved." if ok else "Loadout could not be saved.", "ok" if ok else "error")

func _on_friend(_action: String, _friend_id: String) -> void:
	UIManager.notify("Friends are not available online yet.")
