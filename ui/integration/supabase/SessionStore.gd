extends RefCounted
class_name SessionStore
## Persists the refresh token so the player stays signed in.
## The file is encrypted with a device-derived key. That deters casual copying of
## the file; it is NOT hardware-backed storage. For stronger protection use an
## Android Keystore plugin. The access token is never written to disk.

const PATH := "user://phoenix_session.dat"
const SALT := "phoenix-session-v1"

static func _key() -> String:
	var device: String = OS.get_unique_id()
	return (device + SALT).sha256_text()

static func save(refresh_token: String, user_id: String) -> void:
	var file := FileAccess.open_encrypted_with_pass(PATH, FileAccess.WRITE, _key())
	if file == null:
		push_warning("SessionStore: could not write the session file.")
		return
	file.store_string(JSON.stringify({"refresh_token": refresh_token, "user_id": user_id}))
	file.close()

static func load_session() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var file := FileAccess.open_encrypted_with_pass(PATH, FileAccess.READ, _key())
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and str((parsed as Dictionary).get("refresh_token", "")) != "":
		return parsed
	return {}

static func clear() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
