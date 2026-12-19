extends PhoenixScreen

var _player: AnimationPlayer

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.015, 0.72)
	UiFactory.fill(dim)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	margin.name = "Safe"
	var row := UiFactory.hbox(20)
	row.name = "Row"
	UiFactory.expand(row)
	margin.add_child(row)
	var card := UiFactory.panel(false)
	card.name = "Card"
	card.custom_minimum_size = Vector2(360, 0)
	row.add_child(card)
	var box := UiFactory.vbox(10)
	card.add_child(box)
	box.add_child(UiFactory.muted("MATCH PAUSED", 13))
	box.add_child(UiFactory.label("PAUSED", 40))
	var resume := UiFactory.button("RESUME", "primary")
	resume.pressed.connect(func() -> void: UIManager.close_overlay())
	box.add_child(resume)
	var settings := UiFactory.button("SETTINGS", "default")
	settings.pressed.connect(func() -> void:
		UIManager.close_overlay()
		UIManager.go("graphics")
	)
	box.add_child(settings)
	var loadout := UiFactory.button("CHANGE LOADOUT", "default")
	loadout.pressed.connect(func() -> void:
		UIManager.close_overlay()
		UIManager.go("loadout")
	)
	box.add_child(loadout)
	var quit := UiFactory.button("QUIT TO MAIN MENU", "danger")
	quit.pressed.connect(func() -> void:
		UIManager.close_overlay()
		UIManager.request_leave_match.emit()
		UIManager.go("main_menu")
	)
	box.add_child(quit)
	_player = AnimationPlayer.new()
	add_child(_player)
	var anim := Animation.new()
	anim.length = 0.28
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath("Safe/Row/Card:scale"))
	anim.track_insert_key(idx, 0.0, Vector2(0.94, 0.94))
	anim.track_insert_key(idx, 0.28, Vector2.ONE)
	var lib := AnimationLibrary.new()
	lib.add_animation("open", anim)
	_player.add_animation_library("ui", lib)
	_player.play("ui/open")
