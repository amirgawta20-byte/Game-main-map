extends RefCounted
class_name SupabaseProfiles
## PostgREST reads and writes for the signed-in player. Every call carries the
## player's JWT, so Row Level Security decides what is visible and writable.

const PROFILE_SELECT := "id,username,display_name,avatar_path,created_at,player_stats(*),player_wallets(*)"

static func _first(value: Variant) -> Dictionary:
	if value is Array and (value as Array).size() > 0 and (value as Array)[0] is Dictionary:
		return (value as Array)[0]
	if value is Dictionary:
		return value
	return {}

## Returns a UI profile dictionary, or {} if the row could not be read.
static func fetch(http: SupabaseHttp, token: String, user_id: String) -> Dictionary:
	var path: String = "/rest/v1/profiles?id=eq.%s&select=%s&limit=1" % [user_id, PROFILE_SELECT]
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_GET, path, null, token)
	if not r.get("ok", false):
		return {}
	var row: Dictionary = _first(r["data"])
	if row.is_empty():
		return {}
	var stats: Dictionary = _first(row.get("player_stats", {}))
	var wallet: Dictionary = _first(row.get("player_wallets", {}))
	var display: String = str(row.get("display_name", ""))
	var profile: Dictionary = {
		"user_id": user_id,
		"username": str(row.get("username", "")),
		"name": display if display != "" else str(row.get("username", "Soldier")),
		"avatar_path": str(row.get("avatar_path", "")),
		"created_at": str(row.get("created_at", "")),
		"level": int(stats.get("level", 1)),
		"xp": int(stats.get("xp", 0)),
		"xp_max": int(stats.get("xp_to_next", 1000)),
		"kills": int(stats.get("kills", 0)),
		"deaths": int(stats.get("deaths", 0)),
		"wins": int(stats.get("wins", 0)),
		"losses": int(stats.get("losses", 0)),
		"matches_played": int(stats.get("matches_played", 0)),
		"naira": int(wallet.get("soft_currency", 0)),
		"diamonds": int(wallet.get("premium_currency", 0)),
		"history": [],
	}
	profile["history"] = await fetch_history(http, token, user_id)
	return profile

static func fetch_history(http: SupabaseHttp, token: String, user_id: String) -> Array:
	var path: String = "/rest/v1/match_players?user_id=eq.%s&select=result,team_score,opponent_score,matches(map_id,mode)&order=created_at.desc&limit=10" % user_id
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_GET, path, null, token)
	var history: Array = []
	if not r.get("ok", false) or not (r["data"] is Array):
		return history
	for entry in r["data"]:
		var row: Dictionary = entry
		var match_row: Dictionary = _first(row.get("matches", {}))
		history.append({
			"map": str(match_row.get("map_id", "—")),
			"result": str(row.get("result", "")).capitalize(),
			"score": "%s-%s" % [str(row.get("team_score", 0)), str(row.get("opponent_score", 0))],
		})
	return history

## Allowed by column-level grants: display_name and avatar_path only.
static func update_profile(http: SupabaseHttp, token: String, user_id: String, fields: Dictionary) -> bool:
	var allowed: Dictionary = {}
	for key in ["display_name", "avatar_path"]:
		if fields.has(key):
			allowed[key] = fields[key]
	if allowed.is_empty():
		return true
	var path: String = "/rest/v1/profiles?id=eq.%s" % user_id
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_PATCH, path, allowed, token, PackedStringArray(["Prefer: return=minimal"]))
	return bool(r.get("ok", false))

static func touch_last_login(http: SupabaseHttp, token: String) -> void:
	await http.request_json(HTTPClient.METHOD_POST, "/rest/v1/rpc/touch_last_login", {}, token)

static func fetch_loadout(http: SupabaseHttp, token: String, user_id: String) -> Dictionary:
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_GET, "/rest/v1/player_loadouts?user_id=eq.%s&select=operator_id,loadout&limit=1" % user_id, null, token)
	if not r.get("ok", false):
		return {}
	return _first(r["data"])

static func save_loadout(http: SupabaseHttp, token: String, user_id: String, operator_id: String, loadout: Dictionary) -> bool:
	var body: Dictionary = {"user_id": user_id, "operator_id": operator_id, "loadout": loadout}
	var extra := PackedStringArray(["Prefer: resolution=merge-duplicates,return=minimal"])
	var r: Dictionary = await http.request_json(HTTPClient.METHOD_POST, "/rest/v1/player_loadouts?on_conflict=user_id", body, token, extra)
	return bool(r.get("ok", false))
