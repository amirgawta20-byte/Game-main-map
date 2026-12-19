extends Node
class_name MatchFlowAdapter
## The UI asks. The existing multiplayer stack decides.
## Do not spawn peers, change the character controller, or build a map here.

func connect_ui() -> void:
	_connect(UIManager.request_matchmaking, _on_matchmaking)
	_connect(UIManager.cancel_matchmaking, _on_cancel)
	_connect(UIManager.request_join_match, _on_join)
	_connect(UIManager.request_create_match, _on_create)
	_connect(UIManager.request_start_match, _on_start)
	_connect(UIManager.request_leave_match, _on_leave)
	_connect(UIManager.request_respawn, _on_respawn)
	_connect(UIManager.request_return_to_lobby, _on_return)

func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

func _on_matchmaking(_mode: String, _options: Dictionary) -> void:
	push_warning("MatchFlowAdapter._on_matchmaking is not implemented.")

func _on_cancel() -> void:
	push_warning("MatchFlowAdapter._on_cancel is not implemented.")

func _on_join(_match_id: String, _password: String) -> void:
	push_warning("MatchFlowAdapter._on_join is not implemented.")

func _on_create(_options: Dictionary) -> void:
	push_warning("MatchFlowAdapter._on_create is not implemented.")

func _on_start() -> void:
	push_warning("MatchFlowAdapter._on_start is not implemented.")

func _on_leave() -> void:
	push_warning("MatchFlowAdapter._on_leave is not implemented.")

func _on_respawn() -> void:
	push_warning("MatchFlowAdapter._on_respawn is not implemented.")

func _on_return() -> void:
	push_warning("MatchFlowAdapter._on_return is not implemented.")
