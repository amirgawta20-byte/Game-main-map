extends ProfileAdapter
## DEMO ONLY. Writes into the local UI snapshot and marks it mock.

func _on_profile(profile: Dictionary) -> void:
	profile["mock"] = true
	UIManager.apply_profile(profile)
	UIManager.notify("Demo profile updated locally. Nothing was saved to an account.", "ok")

func _on_operator(operator_id: String) -> void:
	UIState.selected_operator_id = operator_id
	UIManager.notify("Demo operator set to %s." % operator_id, "ok")
	UIManager._refresh()

func _on_loadout(loadout: Dictionary) -> void:
	loadout["mock"] = true
	UIManager.apply_loadout(loadout)
	UIManager.notify("Demo loadout kept in the UI snapshot.", "ok")

func _on_friend(action: String, friend_id: String) -> void:
	var friends: Array = UIState.friends.duplicate(true)
	if action == "add" and friend_id != "":
		friends.append({"id": friend_id, "name": friend_id, "level": 1, "status": "Pending", "role": "request", "mock": true})
	elif action == "remove":
		var kept: Array = []
		for friend in friends:
			if str(friend.get("id", "")) != friend_id:
				kept.append(friend)
		friends = kept
	elif action == "invite":
		UIManager.notify("Demo invite for %s was not sent over the network." % friend_id)
	UIManager.apply_friends(friends)
