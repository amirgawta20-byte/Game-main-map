extends Node
class_name NetworkSessionBase
## Interface between the UI and the real-time networking layer.
## This file implements NO networking. Subclass it with ENet/WebSocket/WebRTC
## logic against an authoritative dedicated server (docs/MULTIPLAYER.md).
## It only wires UI requests to overridable methods and reports connection state
## back to the UI honestly: the UI shows ONLINE only when a subclass says so.

signal connected
signal disconnected(reason: String)
signal reconnecting(attempt: int)
signal match_found(info: Dictionary)
signal match_ready

var token_provider: Callable   ## returns the current Supabase JWT, e.g. auth.access_token

func bind_ui() -> void:
	_connect(UIManager.request_matchmaking, _on_request_matchmaking)
	_connect(UIManager.cancel_matchmaking, cancel_queue)
	_connect(UIManager.request_create_match, _on_request_create)
	_connect(UIManager.request_join_match, _on_request_join)
	_connect(UIManager.request_leave_match, leave_match)
	_connect(UIManager.request_start_match, start_match)

func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

# ---- override in the real implementation -------------------------------------

func connect_to_server(_address: String, _port: int) -> void:
	push_warning("NetworkSessionBase.connect_to_server is not implemented.")

func disconnect_from_server() -> void:
	push_warning("NetworkSessionBase.disconnect_from_server is not implemented.")

func queue_for_match(_mode: String, _options: Dictionary) -> void:
	push_warning("NetworkSessionBase.queue_for_match is not implemented.")
	report_connection("lost", -1, "Multiplayer is not available in this build.")

func cancel_queue() -> void:
	push_warning("NetworkSessionBase.cancel_queue is not implemented.")

func create_match(_options: Dictionary) -> void:
	push_warning("NetworkSessionBase.create_match is not implemented.")

func join_match(_match_id: String, _password: String) -> void:
	push_warning("NetworkSessionBase.join_match is not implemented.")

func leave_match() -> void:
	push_warning("NetworkSessionBase.leave_match is not implemented.")

func start_match() -> void:
	push_warning("NetworkSessionBase.start_match is not implemented.")

# ---- helpers -----------------------------------------------------------------

## status: "ok", "lost", "reconnect", "idle". ping in ms, or -1 if unknown.
func report_connection(status: String, ping_ms: int, message: String = "") -> void:
	UIManager.apply_connection({"status": status, "ping": ping_ms, "message": message})

func _on_request_matchmaking(mode: String, options: Dictionary) -> void:
	queue_for_match(mode, options)

func _on_request_create(options: Dictionary) -> void:
	create_match(options)

func _on_request_join(match_id: String, password: String) -> void:
	join_match(match_id, password)
