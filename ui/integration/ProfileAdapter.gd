extends Node
class_name ProfileAdapter

func connect_ui() -> void:
	_connect(UIManager.request_profile_update, _on_profile)
	_connect(UIManager.request_operator_selection, _on_operator)
	_connect(UIManager.request_loadout_save, _on_loadout)
	_connect(UIManager.request_friend_action, _on_friend)

func _connect(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

func _on_profile(_profile: Dictionary) -> void:
	push_warning("ProfileAdapter._on_profile is not implemented.")

func _on_operator(_operator_id: String) -> void:
	push_warning("ProfileAdapter._on_operator is not implemented.")

func _on_loadout(_loadout: Dictionary) -> void:
	push_warning("ProfileAdapter._on_loadout is not implemented.")

func _on_friend(_action: String, _friend_id: String) -> void:
	push_warning("ProfileAdapter._on_friend is not implemented.")
