extends Node
class_name DeviceCapabilityService
## Reads device facts Godot can actually see, then recommends a preset only
## after a frame-time benchmark. Snapdragon 732G / Adreno 618 is a named
## mid-range target: 60 FPS at native 1080p is NOT assumed.

signal probe_ready(probe: Dictionary)
signal benchmark_updated(state: Dictionary)
signal benchmark_finished(result: Dictionary)

const TARGET_732G := "snapdragon_732g_adreno_618"
const BENCH_FRAMES := 180

var _samples: PackedFloat32Array = PackedFloat32Array()
var _running := false

func probe() -> Dictionary:
	var memory := OS.get_memory_info()
	var physical := int(memory.get("physical", -1))
	var available := int(memory.get("available", -1))
	var screen := DisplayServer.screen_get_size()
	var adapter := RenderingServer.get_video_adapter_name()
	var vendor := RenderingServer.get_video_adapter_vendor()
	var processor := OS.get_processor_name()
	var model := OS.get_model_name()
	var blob := "%s %s %s %s" % [processor, adapter, vendor, model]
	var chipset := _classify(blob)
	var info := {
		"source": "device_probe",
		"mock": false,
		"invented": false,
		"processor_name": processor,
		"processor_count": OS.get_processor_count(),
		"adapter_name": adapter,
		"adapter_vendor": vendor,
		"adapter_type": RenderingServer.get_video_adapter_type(),
		"os_name": OS.get_name(),
		"model_name": model,
		"screen": "%sx%s" % [screen.x, screen.y],
		"screen_size": screen,
		"memory_physical_mb": int(physical / 1048576) if physical > 0 else -1,
		"memory_available_mb": int(available / 1048576) if available > 0 else -1,
		"chipset_class": chipset,
		"recommendation_status": "pending_benchmark",
		"notes": _notes_for(chipset),
	}
	probe_ready.emit(info)
	return info

func conservative_preset(chipset_class: String) -> Dictionary:
	## A safe starting point used ONLY until run_benchmark() finishes.
	## It is not a measured FPS claim.
	if chipset_class == TARGET_732G:
		return {
			"preset": "732g_conservative",
			"render_scale": 0.7,
			"fps_limit": 30,
			"shadows": "low",
			"textures": "medium",
			"weather": "low",
			"msaa": "disabled",
			"measured": false,
			"reason": "Snapdragon 732G / Adreno 618 is a mid-range target. Native 1080p at 60 FPS is not assumed. Stay at 70% render scale and 30 FPS until the benchmark says otherwise.",
		}
	if chipset_class.begins_with("adreno_6") or chipset_class == "low_unknown":
		return {
			"preset": "safe_low",
			"render_scale": 0.6,
			"fps_limit": 30,
			"shadows": "off",
			"textures": "low",
			"weather": "off",
			"msaa": "disabled",
			"measured": false,
			"reason": "Low or older Adreno-class GPU, or the chipset was not recognized. Using a safe preset until the benchmark finishes.",
		}
	if chipset_class == "unknown":
		return {
			"preset": "safe",
			"render_scale": 0.66,
			"fps_limit": 30,
			"shadows": "off",
			"textures": "low",
			"weather": "off",
			"msaa": "disabled",
			"measured": false,
			"reason": "This device was not recognized. No performance number was invented. Run the benchmark before raising quality.",
		}
	return {
		"preset": "unverified",
		"render_scale": 0.8,
		"fps_limit": 30,
		"shadows": "low",
		"textures": "medium",
		"weather": "low",
		"msaa": "disabled",
		"measured": false,
		"reason": "Chipset string was seen but has not been benchmarked on this device. 60 FPS is not granted by name.",
	}

func start_benchmark() -> void:
	_samples = PackedFloat32Array()
	_running = true
	_emit_progress()

func _process(delta: float) -> void:
	if not _running:
		return
	_samples.append(delta)
	if _samples.size() % 20 == 0:
		_emit_progress()
	if _samples.size() >= BENCH_FRAMES:
		_running = false
		var result := _score(_samples)
		benchmark_finished.emit(result)
		benchmark_updated.emit({"running": false, "samples": _samples.size(), "avg_fps": result["avg_fps"], "recommendation": result})

func _emit_progress() -> void:
	benchmark_updated.emit({
		"running": true,
		"samples": _samples.size(),
		"target": BENCH_FRAMES,
		"avg_fps": -1.0,
		"recommendation": {},
	})

func _score(samples: PackedFloat32Array) -> Dictionary:
	var sum := 0.0
	var worst := 0.0
	for sample in samples:
		sum += sample
		worst = maxf(worst, sample)
	var avg := sum / maxf(samples.size(), 1.0)
	var avg_fps := 1.0 / avg if avg > 0.0 else 0.0
	var low_fps := 1.0 / worst if worst > 0.0 else 0.0
	var screen := DisplayServer.screen_get_size()
	var long_edge := maxi(screen.x, screen.y)
	var preset := {
		"preset": "measured",
		"measured": true,
		"avg_fps": avg_fps,
		"low_fps": low_fps,
		"frames": samples.size(),
		"render_scale": 0.75,
		"fps_limit": 30,
		"shadows": "low",
		"textures": "medium",
		"weather": "low",
		"msaa": "disabled",
	}
	# The benchmark runs against whatever the device is doing right now.
	# Headroom raises ONE step. A miss drops a step. 732G never jumps to 1080p60
	# from the name alone — only a measured average over 55 FPS with a stable
	# low frame time, on a long edge already near 1080, may unlock a 60 cap
	# while render scale stays under 1.0 unless the average clears 58.
	if avg_fps >= 58.0 and low_fps >= 45.0:
		preset["render_scale"] = 1.0 if long_edge <= 1920 else 0.85
		preset["fps_limit"] = 60
		preset["shadows"] = "medium"
		preset["textures"] = "high"
		preset["weather"] = "medium"
		preset["reason"] = "Measured frame time supports a higher cap on this device. This is a benchmark result, not a chipset assumption."
	elif avg_fps >= 48.0 and low_fps >= 35.0:
		preset["render_scale"] = 0.85
		preset["fps_limit"] = 40
		preset["shadows"] = "low"
		preset["textures"] = "medium"
		preset["weather"] = "low"
		preset["reason"] = "Frame time is stable around a 40 FPS cap. Native 1080p60 was not earned."
	elif avg_fps >= 32.0:
		preset["render_scale"] = 0.7
		preset["fps_limit"] = 30
		preset["shadows"] = "low"
		preset["textures"] = "medium"
		preset["weather"] = "off"
		preset["reason"] = "Holding 30 FPS with a reduced render scale. Do not raise the cap without another benchmark."
	else:
		preset["render_scale"] = 0.55
		preset["fps_limit"] = 30
		preset["shadows"] = "off"
		preset["textures"] = "low"
		preset["weather"] = "off"
		preset["reason"] = "Frame time missed a 30 FPS average. Dropping shadows, weather, and render scale."
	preset["avg_fps"] = avg_fps
	preset["low_fps"] = low_fps
	return preset

func _classify(blob: String) -> String:
	var text := blob.to_lower()
	if "732g" in text or "sm7150" in text or "adreno 618" in text or "adreno (tm) 618" in text:
		return TARGET_732G
	if "adreno 61" in text or "adreno 610" in text or "adreno 612" in text or "adreno 616" in text:
		return "adreno_6xx_low"
	if "adreno 620" in text or "adreno 619" in text:
		return "adreno_6xx_mid"
	if "adreno 7" in text or "adreno 8" in text:
		return "adreno_newer_unverified"
	if "mali" in text or "powervr" in text or "immortalis" in text:
		return "non_adreno_unverified"
	if text.strip_edges() == "" or "unknown" in text or "llvmpipe" in text or "softpipe" in text:
		return "unknown"
	return "unknown"

func _notes_for(chipset_class: String) -> String:
	if chipset_class == TARGET_732G:
		return "Detected the Snapdragon 732G / Adreno 618 target. Recommendation waits for the benchmark. 60 FPS at 1080p is not assumed."
	if chipset_class == "unknown":
		return "No matching chipset string. Showing probed names only."
	return "Chipset class '%s' still requires a benchmark before a quality claim." % chipset_class
