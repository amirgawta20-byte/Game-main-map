extends PhoenixScreen

var _bar: ProgressBar
var _status: Label
var _percent: Label
var _tip: Label

const TIPS := [
	"Use cover and stay alert. The enemy can hear your footsteps.",
	"Grenades flush squads off the rooftops.",
	"Call your lane before you push the compound.",
	"Reload before you cross an open street.",
]

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_splash.jpg", 0.35)
	UiFactory.expand(Control.new())
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	var title := UiFactory.label("WARZONE NIGERIA", 42)
	body.add_child(title)
	_status = UiFactory.muted("Loading battlefield…", 16)
	body.add_child(_status)
	_bar = UiFactory.progress()
	body.add_child(_bar)
	_percent = UiFactory.label("0%", 16, Color(0.89, 0.7, 0.24))
	body.add_child(_percent)
	_tip = UiFactory.muted(TIPS[0], 14)
	body.add_child(_tip)
	var spin_row := UiFactory.hbox(8)
	spin_row.add_child(preload("res://ui/components/LoadingIndicator.tscn").instantiate())
	spin_row.add_child(UiFactory.muted("Preparing interface", 14))
	body.add_child(spin_row)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _bar == null:
		return
	var pct := int(round(UIState.boot_progress * 100.0))
	_bar.value = pct
	_percent.text = "%d%%" % pct
	if UIState.boot_status != "":
		_status.text = UIState.boot_status
	_tip.text = "Tip: " + TIPS[mini(TIPS.size() - 1, int(UIState.boot_progress * TIPS.size()))]
