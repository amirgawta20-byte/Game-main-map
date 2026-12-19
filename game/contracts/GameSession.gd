extends Node
class_name GameSession
## Owns the lifecycle of one match scene: threaded map load with progress to the
## loading screen, hand-off to the HUD, pause, teardown and results.
##
## It never decides who is in a match or who wins; the server does (see
## docs/MULTIPLAYER.md). Not registered as an autoload: create it in the game's
## boot scene, set world_root, and call begin_match().

signal state_changed(new_state: int)
signal map_loaded(map: MapContract)

enum State { MENU, LOADING, IN_MATCH, PAUSED, RESULTS }

var state: int = State.MENU
var world_root: Node
var current_map: MapContract
var _path: String = ""
var _mode: String = ""
var _display: String = ""

func begin_match(map_scene_path: String, mode: String, display_name: String = "") -> void:
	if state == State.LOADING or state == State.IN_MATCH or state == State.PAUSED:
		push_warning("GameSession.begin_match ignored: a match is already running or loading.")
		return
	if world_root == null:
		push_error("GameSession.world_root is not set.")
		return
	_path = map_scene_path
	_mode = mode
	_display = display_name
	if ResourceLoader.load_threaded_request(_path) != OK:
		_fail("The map could not be found.")
		return
	_set_state(State.LOADING)
	_report(0.0, "Loading map…")
	set_process(true)

func _process(_delta: float) -> void:
	if state != State.LOADING:
		set_process(false)
		return
	var progress: Array = []
	var status: int = ResourceLoader.load_threaded_get_status(_path, progress)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_report(float(progress[0]) * 0.9, "Loading map…")
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		set_process(false)
		_finish_load()
	else:
		set_process(false)
		_fail("The map failed to load.")

func _finish_load() -> void:
	var packed := ResourceLoader.load_threaded_get(_path) as PackedScene
	var node: Node = packed.instantiate() if packed != null else null
	if not (node is MapContract):
		if node != null:
			node.free()
		_fail("The map scene does not implement MapContract.")
		return
	current_map = node as MapContract
	world_root.add_child(current_map)
	_report(0.95, "Preparing map…")
	await current_map.prepare()
	UIManager.apply_selected_map(current_map.get_info())
	map_loaded.emit(current_map)
	_report(1.0, "Ready")
	UIManager.apply_match_loading({"status": "ready"})
	_set_state(State.IN_MATCH)

## In an online match pause only opens the menu; the simulation keeps running on
## the server. Pass freeze_local_tree = true for offline or training modes.
func set_paused(paused: bool, freeze_local_tree: bool = false) -> void:
	if state != State.IN_MATCH and state != State.PAUSED:
		return
	get_tree().paused = paused and freeze_local_tree
	if paused:
		UIManager.open_overlay("pause")
		_set_state(State.PAUSED)
	else:
		UIManager.close_overlay()
		_set_state(State.IN_MATCH)

func end_match(results: Dictionary) -> void:
	get_tree().paused = false
	release_map()
	_set_state(State.RESULTS)
	UIManager.apply_match_results(results)

func release_map() -> void:
	if current_map != null and is_instance_valid(current_map):
		current_map.release()
		current_map.queue_free()
	current_map = null

func return_to_menu() -> void:
	release_map()
	_set_state(State.MENU)
	UIManager.go("main_menu")

func _report(progress: float, detail: String) -> void:
	UIManager.apply_match_loading({"status": "loading", "progress": progress, "detail": detail, "mode": _mode, "map": _display if _display != "" else _path.get_file().get_basename()})

func _fail(reason: String) -> void:
	_set_state(State.MENU)
	UIManager.notify(reason, "error")
	UIManager.go("main_menu")

func _set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(new_state)
