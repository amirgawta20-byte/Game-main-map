extends PhoenixScreen

var _facts: VBoxContainer
var _recommend: Label
var _bench: Label
var _service: DeviceCapabilityService

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_street.jpg", 0.74)
	body.add_child(UiFactory.header("ANDROID DEVICE OPTIMIZATION", "graphics"))
	body.add_child(UiFactory.muted("Snapdragon 732G / Adreno 618 is a mid-range target. This screen will not claim 60 FPS at 1080p unless a benchmark on this device measured it.", 14))
	var row := UiFactory.hbox(12)
	UiFactory.expand(row)
	body.add_child(row)
	var left := UiFactory.panel(false)
	UiFactory.expand(left)
	row.add_child(left)
	var left_box := UiFactory.vbox(6)
	left.add_child(left_box)
	left_box.add_child(UiFactory.label("Probed hardware", 22))
	_facts = UiFactory.vbox(4)
	left_box.add_child(_facts)
	var right := UiFactory.panel(false)
	right.custom_minimum_size = Vector2(420, 0)
	row.add_child(right)
	var right_box := UiFactory.vbox(8)
	right.add_child(right_box)
	right_box.add_child(UiFactory.label("Recommendation", 22))
	_recommend = UiFactory.muted("Run the benchmark. A chipset name alone is not a frame-time result.", 14)
	_recommend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_box.add_child(_recommend)
	_bench = UiFactory.muted("Benchmark idle.", 14)
	right_box.add_child(_bench)
	var run := UiFactory.button("RUN BENCHMARK", "primary")
	run.pressed.connect(_run)
	right_box.add_child(run)
	var apply := UiFactory.button("APPLY RECOMMENDED SETTINGS", "default")
	apply.pressed.connect(_apply_rec)
	right_box.add_child(apply)
	if UIState.demo_tools:
		var sim := UiFactory.button("DEMO ONLY — PREVIEW 732G COPY", "ghost")
		sim.pressed.connect(_simulate)
		right_box.add_child(sim)

func _service_node() -> DeviceCapabilityService:
	if _service != null and is_instance_valid(_service):
		return _service
	_service = get_tree().root.find_child("DeviceCapabilityService", true, false) as DeviceCapabilityService
	return _service

func on_enter(_payload: Dictionary) -> void:
	watch_state()
	var svc := _service_node()
	if svc == null:
		_recommend.text = "Device capability service is not registered. No hardware numbers were invented."
		return
	if not svc.benchmark_updated.is_connected(_on_bench):
		svc.benchmark_updated.connect(_on_bench)
		svc.benchmark_finished.connect(_on_bench_done)
	var info := svc.probe()
	UIManager.apply_device_probe(info)
	if UIState.graphics_recommendation.is_empty():
		UIManager.apply_graphics_recommendation(svc.conservative_preset(str(info.get("chipset_class", "unknown"))))

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if _facts == null:
		return
	for child in _facts.get_children():
		child.queue_free()
	var probe := UIState.device_probe
	if probe.is_empty():
		_facts.add_child(UiFactory.muted("No probe yet.", 14))
		return
	if bool(probe.get("mock", false)):
		_facts.add_child(UiFactory.mock_banner("DEMO SIMULATION — not a detection result"))
	var keys := ["processor_name", "processor_count", "adapter_name", "adapter_vendor", "model_name", "os_name", "screen", "memory_physical_mb", "memory_available_mb", "chipset_class", "recommendation_status"]
	for key in keys:
		if not probe.has(key):
			continue
		_facts.add_child(UiFactory.muted("%s:  %s" % [key, str(probe[key])], 15))
	if probe.has("notes"):
		_facts.add_child(UiFactory.muted(str(probe["notes"]), 13))
	var rec: Dictionary = UIState.graphics_recommendation
	if not rec.is_empty():
		_recommend.text = "Preset %s · scale %s · fps %s · shadows %s · textures %s · weather %s. %s" % [rec.get("preset", ""), rec.get("render_scale", ""), rec.get("fps_limit", ""), rec.get("shadows", ""), rec.get("textures", ""), rec.get("weather", ""), rec.get("reason", "")]

func _run() -> void:
	var svc := _service_node()
	if svc == null:
		UIManager.notify("No device service registered.", "error")
		return
	UIManager.request_benchmark.emit()
	svc.start_benchmark()
	_bench.text = "Measuring frame time…"

func _on_bench(state: Dictionary) -> void:
	if bool(state.get("running", false)):
		_bench.text = "Sampling %s / %s" % [state.get("samples", 0), state.get("target", 0)]
	UIManager.apply_benchmark(state)

func _on_bench_done(result: Dictionary) -> void:
	UIManager.apply_graphics_recommendation(result)
	UIManager.apply_benchmark({"running": false, "samples": result.get("frames", 0), "avg_fps": result.get("avg_fps", -1), "recommendation": result})
	_bench.text = "Measured average %.1f FPS, low %.1f FPS." % [float(result.get("avg_fps", 0)), float(result.get("low_fps", 0))]

func _apply_rec() -> void:
	if UIState.graphics_recommendation.is_empty():
		UIManager.notify("There is no recommendation to apply.", "error")
		return
	var settings := UIState.graphics_recommendation.duplicate(true)
	UIState.graphics = settings
	UIManager.request_graphics_update.emit(settings)
	UIManager.notify("Recommended graphics sent to the game.")

func _simulate() -> void:
	var svc := _service_node()
	UIManager.apply_device_probe({
		"mock": true,
		"source": "demo_simulation",
		"invented": false,
		"processor_name": "(simulated) Snapdragon 732G",
		"adapter_name": "(simulated) Adreno 618",
		"adapter_vendor": "(simulated)",
		"model_name": "(simulated) 732G target",
		"os_name": "Android",
		"screen": "not measured",
		"memory_physical_mb": -1,
		"memory_available_mb": -1,
		"chipset_class": DeviceCapabilityService.TARGET_732G,
		"recommendation_status": "simulated_pending_benchmark",
		"notes": "Designer preview of the 732G copy. RAM was not invented. 60 FPS at 1080p is not assumed.",
	})
	if svc:
		UIManager.apply_graphics_recommendation(svc.conservative_preset(DeviceCapabilityService.TARGET_732G))
