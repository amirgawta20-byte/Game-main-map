extends Node
class_name SupabaseHttp
## Minimal HTTPS client for Supabase Auth, PostgREST and Storage.
## Every call returns {ok: bool, status: int, data: Variant, bytes: PackedByteArray}.
## status 0 means the request never completed (offline, DNS, TLS, timeout).

const TIMEOUT_SECONDS := 15.0

var base_url: String = ""
var anon_key: String = ""

func configure(url: String, key: String) -> void:
	base_url = url
	anon_key = key

func _headers(bearer: String, content_type: String, extra: PackedStringArray) -> PackedStringArray:
	var headers := PackedStringArray()
	headers.append("apikey: " + anon_key)
	# The public key goes in `apikey` only. It is not a JWT (sb_publishable_...), so it is
	# never sent as a Bearer token. A signed-in player's access token goes in Authorization.
	if bearer != "":
		headers.append("Authorization: Bearer " + bearer)
	headers.append("Content-Type: " + content_type)
	headers.append_array(extra)
	return headers

func request_json(method: HTTPClient.Method, path: String, body: Variant = null, bearer: String = "", extra: PackedStringArray = PackedStringArray()) -> Dictionary:
	var payload: String = "" if body == null else JSON.stringify(body)
	return await _send(method, path, payload.to_utf8_buffer(), _headers(bearer, "application/json", extra))

func request_raw(method: HTTPClient.Method, path: String, data: PackedByteArray, content_type: String, bearer: String, extra: PackedStringArray = PackedStringArray()) -> Dictionary:
	return await _send(method, path, data, _headers(bearer, content_type, extra))

func _send(method: HTTPClient.Method, path: String, data: PackedByteArray, headers: PackedStringArray) -> Dictionary:
	if base_url == "":
		return {"ok": false, "status": 0, "data": {}, "bytes": PackedByteArray()}
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SECONDS
	add_child(http)
	var err: int = http.request_raw(base_url + path, headers, method, data)
	if err != OK:
		http.queue_free()
		return {"ok": false, "status": 0, "data": {}, "bytes": PackedByteArray()}
	var result: Array = await http.request_completed
	http.queue_free()
	var transport: int = int(result[0])
	var status: int = int(result[1]) if transport == HTTPRequest.RESULT_SUCCESS else 0
	var bytes: PackedByteArray = result[3]
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8()) if bytes.size() > 0 else {}
	var ok: bool = status >= 200 and status < 300
	return {"ok": ok, "status": status, "data": parsed if parsed != null else {}, "bytes": bytes}
