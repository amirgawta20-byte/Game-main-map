extends SceneTree
## Headless check. Compiles every script and loads every UI scene and the theme.
## Does not name the UIManager autoload, so this file can parse before autoloads register.

var failed := 0

func _initialize() -> void:
	var theme := load("res://ui/themes/MilitaryTheme.tres")
	if theme == null or not (theme is Theme):
		push_error("THEME FAILED")
		failed += 1
	else:
		print("OK theme ", theme.get_class())
	_walk("res://")
	var manager := get_root().get_node_or_null("UIManager")
	if manager == null:
		push_error("UIMANAGER MISSING")
		failed += 1
	else:
		var screens: Dictionary = manager.get("SCREENS")
		for id in screens.keys():
			var path := str(screens[id])
			var packed := load(path) as PackedScene
			if packed == null:
				push_error("SCENE FAILED " + path)
				failed += 1
				continue
			var inst := packed.instantiate()
			if inst.get_script() == null:
				push_error("SCENE SCRIPT MISSING " + path)
				failed += 1
			else:
				print("OK ", id)
			inst.free()
		await _smoke_mount(screens)
	print("FAILURES ", failed)
	quit(1 if failed else 0)

## Builds every screen inside the live tree so _build(), on_enter(), refresh() and
## on_exit() actually run. Script errors are printed by the engine as SCRIPT ERROR;
## tools/run_validate.sh fails the run when it sees one.
func _smoke_mount(screens: Dictionary) -> void:
	var host := Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(host)
	var state := get_root().get_node_or_null("UIState")
	if state != null:
		state.set("demo_tools", true)
	for id in screens.keys():
		var packed := load(str(screens[id])) as PackedScene
		if packed == null:
			continue
		var screen := packed.instantiate() as Control
		host.add_child(screen)
		await process_frame
		if screen.has_method("on_enter"):
			screen.call("on_enter", {"debug": true})
		if screen.has_method("refresh"):
			screen.call("refresh")
		await process_frame
		if screen.has_method("on_exit"):
			screen.call("on_exit")
		screen.queue_free()
		await process_frame
		print("MOUNTED ", id)
	host.queue_free()

func _walk(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("DIR FAILED " + path)
		failed += 1
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not name.begins_with("."):
			var full := path.path_join(name)
			if dir.current_is_dir():
				_walk(full)
			elif name.ends_with(".gd") and name != "validate.gd":
				var scr: GDScript = load(full)
				if scr == null:
					push_error("SCRIPT LOAD " + full)
					failed += 1
				else:
					var err := scr.reload(true)
					if err != OK:
						push_error("SCRIPT COMPILE %s %s" % [full, err])
						failed += 1
					else:
						print("OK script ", full)
		name = dir.get_next()
	dir.list_dir_end()
