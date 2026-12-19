extends PhoenixScreen

var _title: Label
var _map: Label
var _bar: ProgressBar
var _tip: Label
var _status: Label

const TIPS := [
	"Use cover and stay alert. The enemy can hear your footsteps.",
	"Clear the roof before you drop into the courtyard.",
	"Smoke the street if the lane is watched.",
]

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.35)
	var top := UiFactory.hbox(12)
	body.add_child(top)
	var spin := preload("res://ui/components/LoadingIndicator.tscn").instantiate()
	top.add_child(spin)
	_status = UiFactory.muted("Loading map…", 16)
	top.add_child(_status)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	_title = UiFactory.muted("TEAM DEATHMATCH", 16)
	_map = UiFactory.label("COMPOUND", 48)
	body.add_child(_title)
	body.add_child(_map)
	_bar = UiFactory.progress()
	body.add_child(_bar)
	_tip = UiFactory.muted("", 14)
	body.add_child(_tip)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _bar == null:
		return
	var state := UIState.matchmaking
	_title.text = str(state.get("mode", "MATCH")).to_upper()
	_map.text = str(state.get("map", "LOADING")).to_upper()
	_bar.value = float(state.get("progress", 0.0)) * 100.0
	_status.text = str(state.get("detail", "Loading map…"))
	var idx := mini(TIPS.size() - 1, int(float(state.get("progress", 0.0)) * TIPS.size()))
	_tip.text = "Tip: " + TIPS[idx]
	if bool(state.get("mock", false)):
		_tip.text += "   ·   DEMO LOAD"
