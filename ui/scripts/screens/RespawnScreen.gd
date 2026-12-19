extends PhoenixScreen

var _killer: Label
var _timer: Label
var _left := 5.0
var _running := false

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.02, 0.03, 0.72)
	UiFactory.fill(dim)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_script(load("res://ui/scripts/SafeArea.gd"))
	UiFactory.fill(margin)
	add_child(margin)
	var box := UiFactory.vbox(8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(box)
	var title := UiFactory.label("YOU DIED", 64, Color(0.95, 0.18, 0.16))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_killer = UiFactory.muted("Killed by —", 18)
	_killer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_killer)
	_timer = UiFactory.label("Respawn in 5", 28)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_timer)
	var row := UiFactory.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var now := UiFactory.button("RESPAWN", "primary")
	now.pressed.connect(func() -> void: UIManager.request_respawn.emit())
	row.add_child(now)
	var loadout := UiFactory.button("CHANGE LOADOUT", "default")
	loadout.pressed.connect(func() -> void:
		UIManager.close_overlay()
		UIManager.go("loadout")
	)
	row.add_child(loadout)
	var player := AnimationPlayer.new()
	add_child(player)
	var anim := Animation.new()
	anim.length = 0.35
	var idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, NodePath(".:scale"))
	anim.track_insert_key(idx, 0.0, Vector2(1.08, 1.08))
	anim.track_insert_key(idx, 0.35, Vector2.ONE)
	var lib := AnimationLibrary.new()
	lib.add_animation("hit", anim)
	player.add_animation_library("ui", lib)
	player.play("ui/hit")

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	_left = float(UIState.respawn.get("seconds", 5))
	_running = true

func _process(delta: float) -> void:
	if not _running:
		return
	_left = maxf(0.0, _left - delta)
	if _timer:
		_timer.text = "Respawn in %d" % int(ceil(_left))
	if _left <= 0.0:
		_running = false
		UIManager.request_respawn.emit()

func refresh() -> void:
	if _killer:
		_killer.text = "Killed by %s" % str(UIState.respawn.get("killer", "unknown"))
		if bool(UIState.respawn.get("mock", false)):
			_killer.text += "   ·   DEMO"
