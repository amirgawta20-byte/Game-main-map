extends RefCounted
class_name SupabaseConfig
## Loads the project URL and the PUBLIC key. Refuses privileged keys, so a
## service_role key can never ship inside the APK by accident.

const PATHS := ["user://supabase.cfg", "res://config/supabase.cfg"]

static func load_config() -> Dictionary:
	for path in PATHS:
		var cfg := ConfigFile.new()
		if cfg.load(str(path)) != OK:
			continue
		var url: String = str(cfg.get_value("supabase", "url", "")).strip_edges().rstrip("/")
		var key: String = str(cfg.get_value("supabase", "anon_key", "")).strip_edges()
		if not url.begins_with("https://") or key == "":
			continue
		if key.begins_with("sb_secret_") or jwt_role(key) == "service_role":
			push_error("SupabaseConfig: %s holds a privileged key. Refusing to load it. Use the anon/publishable key." % path)
			return {}
		return {"url": url, "anon_key": key}
	return {}

## Role claim of a JWT-style key ("anon" or "service_role"). Empty if the key is not a JWT.
static func jwt_role(token: String) -> String:
	var parts: PackedStringArray = token.split(".")
	if parts.size() != 3:
		return ""
	var b64: String = parts[1].replace("-", "+").replace("_", "/")
	while b64.length() % 4 != 0:
		b64 += "="
	var raw: PackedByteArray = Marshalls.base64_to_raw(b64)
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if parsed is Dictionary:
		return str((parsed as Dictionary).get("role", ""))
	return ""
