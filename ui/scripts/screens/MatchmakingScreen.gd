extends PhoenixScreen

var _status: Label
var _detail: Label
var _bar: ProgressBar
var _mode := "TDM"
var _join_id: LineEdit

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.62)
	body.add_child(UiFactory.header("MATCHMAKING", "main_menu"))
	var row := UiFactory.hbox(16)
	UiFactory.expand(row)
	body.add_child(row)
	var left := UiFactory.panel(false)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var form := UiFactory.vbox(10)
	left.add_child(form)
	form.add_child(UiFactory.label("Find a battle", 32))
	form.add_child(UiFactory.muted("Requests go to the existing multiplayer stack. This screen does not host a server.", 14))
	for mode_name in ["TDM", "DOMINATION", "SEARCH & DESTROY", "FREE FOR ALL"]:
		var mode := str(mode_name)
		var b := UiFactory.button(mode, "primary" if mode == "TDM" else "ghost")
		b.pressed.connect(_choose_mode.bind(mode))
		form.add_child(b)
	var search := UiFactory.button("SEARCH", "primary")
	search.pressed.connect(func() -> void: UIManager.request_matchmaking.emit(_mode, {}))
	form.add_child(search)
	var cancel := UiFactory.button("CANCEL SEARCH", "danger")
	cancel.pressed.connect(func() -> void: UIManager.cancel_matchmaking.emit())
	form.add_child(cancel)
	form.add_child(preload("res://ui/components/LoadingIndicator.tscn").instantiate())
	_status = UiFactory.label("Idle", 22)
	_detail = UiFactory.muted("Choose a mode.", 14)
	_bar = UiFactory.progress()
	form.add_child(_status)
	form.add_child(_detail)
	form.add_child(_bar)
	var right := UiFactory.panel(false)
	right.custom_minimum_size = Vector2(360, 0)
	row.add_child(right)
	var join := UiFactory.vbox(8)
	right.add_child(join)
	join.add_child(UiFactory.label("Join by ID", 24))
	_join_id = UiFactory.field("Match ID")
	join.add_child(_join_id)
	var go := UiFactory.button("JOIN MATCH", "primary")
	go.pressed.connect(func() -> void: UIManager.request_join_match.emit(_join_id.text.strip_edges(), ""))
	join.add_child(go)
	var host := UiFactory.button("CREATE MATCH", "default")
	host.pressed.connect(func() -> void: UIManager.request_create_match.emit({"mode": _mode, "map": str(UIState.selected_map.get("id", ""))}))
	join.add_child(host)

func _choose_mode(mode: String) -> void:
	_mode = mode

func on_enter(payload: Dictionary) -> void:
	watch_state()
	if bool(payload.get("join", false)) and _join_id:
		_join_id.grab_focus()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _status == null:
		return
	var state := UIState.matchmaking
	_status.text = str(state.get("status", "Idle")).capitalize()
	_detail.text = str(state.get("detail", "Waiting for the matchmaking service."))
	_bar.value = float(state.get("progress", 0.0)) * 100.0
	if bool(state.get("mock", false)):
		_detail.text += "  ·  DEMO MOCK"
