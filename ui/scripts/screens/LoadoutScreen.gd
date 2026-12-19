extends PhoenixScreen

var _row: HBoxContainer
var _summary: Label
var _slot := "primary"

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_street.jpg", 0.62)
	body.add_child(UiFactory.header("LOADOUT", "main_menu"))
	var tabs := UiFactory.hbox(8)
	body.add_child(tabs)
	for slot_name in ["primary", "secondary", "grenade", "equipment"]:
		var slot := str(slot_name)
		var b := UiFactory.button(slot.to_upper(), "ghost")
		b.pressed.connect(_choose_slot.bind(slot))
		tabs.add_child(b)
	_summary = UiFactory.muted("No loadout snapshot yet.", 14)
	body.add_child(_summary)
	var scroll := UiFactory.scroll()
	body.add_child(scroll)
	_row = UiFactory.hbox(10)
	scroll.add_child(_row)
	var save := UiFactory.button("SAVE LOADOUT", "primary")
	save.pressed.connect(func() -> void:
		var payload := UIState.loadout.duplicate(true)
		payload["slot_focus"] = _slot
		UIManager.request_loadout_save.emit(payload)
		UIManager.notify("Loadout save requested.")
	)
	body.add_child(save)

func _choose_slot(slot: String) -> void:
	_slot = slot
	refresh()

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _row == null:
		return
	for child in _row.get_children():
		child.queue_free()
	var loadout := UIState.loadout
	_summary.text = "Primary %s   ·   Secondary %s   ·   %s" % [loadout.get("primary", "—"), loadout.get("secondary", "—"), "DEMO LOADOUT" if bool(loadout.get("mock", false)) else "From the game"]
	var weapons: Array = loadout.get("weapons", [])
	var shown := 0
	var scene := preload("res://ui/components/WeaponCard.tscn")
	for weapon in weapons:
		if str(weapon.get("slot", "")) != _slot:
			continue
		shown += 1
		var card := scene.instantiate()
		_row.add_child(card)
		var active := str(weapon.get("name", "")) == str(loadout.get(_slot, ""))
		card.setup(weapon, active)
		card.selected.connect(func(id: String) -> void:
			loadout[_slot] = id
			UIState.loadout = loadout
			refresh()
		)
	if shown == 0:
		_row.add_child(UiFactory.muted("No %s weapons in the current snapshot." % _slot, 16))
