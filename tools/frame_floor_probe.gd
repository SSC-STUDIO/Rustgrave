extends Node
## 帧率地板对照探针：在近乎空的场景里量 frame_post_draw 回调间隔。
##
## 用途：判定 WSL2 虚拟显示环境本身给帧率设的上限。若空场景的 p50 已接近
## 游戏场景的 p50，说明瓶颈在呈现管线而非游戏代码；优化收益要看 max/p95。
## 用法（需要窗口化显示）：
##   godot --path . res://scenes/tools/FrameFloorProbe.tscn -- [--win=1280x720] [--sample=4] [--out=DIR]
##
## 输出 JSON 与 FrameCostProbe 同目录同构，便于直接对比。

const OUT := "user://frame_cost/floor"

var _output: String


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		_fail("a windowed render target is required")
		return
	var wanted := _parse_options(OS.get_cmdline_user_args())
	if wanted.is_empty():
		_fail("invalid arguments; use --win, --sample or --out")
		return
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.position = Vector2i(-12000, -12000)
	window.size = wanted["window"]
	Director.abort()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not await _settle_window(wanted["window"]):
		return
	# 一个全屏黑块，保证存在至少一个 canvas 绘制项。
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	var spot := await _sample(float(wanted["seconds"]))
	if spot.is_empty():
		_fail("no render callbacks sampled")
		return
	var stem := _output.path_join("frame_cost_floor_%dx%d" % [wanted["window"].x, wanted["window"].y])
	var report := {
		"level": "floor", "mode": "empty_scene",
		"window": [window.size.x, window.size.y],
		"renderer": RenderingServer.get_current_rendering_method(),
		"display_server": DisplayServer.get_name(),
		"vsync_mode": DisplayServer.window_get_vsync_mode(),
		"spot": spot,
		"conditions": "Empty scene with one black ColorRect; environmental frame floor.",
	}
	var file := FileAccess.open(stem + ".json", FileAccess.WRITE)
	if file == null:
		_fail("could not open report: " + stem + ".json")
		return
	if not file.store_string(JSON.stringify(report, "\t") + "\n"):
		_fail("could not write report: " + stem + ".json")
		return
	file.close()
	print("FRAMEFLOOR ", JSON.stringify({"p50_ms": spot["callback_interval_ms_p50"],
		"p95_ms": spot["callback_interval_ms_p95"], "max_ms": spot["callback_interval_ms_max"],
		"report": stem + ".json"}))
	get_tree().quit(0)


func _parse_options(arguments: PackedStringArray) -> Dictionary:
	var options := {
		"window": Vector2i(1280, 720), "seconds": 4.0, "out": OUT,
	}
	for argument in arguments:
		var parts := argument.split("=", true, 1)
		var key := parts[0]
		var value := parts[1] if parts.size() == 2 else ""
		match key:
			"--win":
				var size := value.split("x")
				if size.size() != 2 or not size[0].is_valid_int() or not size[1].is_valid_int():
					return {}
				options["window"] = Vector2i(int(size[0]), int(size[1]))
				if options["window"].x <= 0 or options["window"].y <= 0:
					return {}
			"--sample":
				if not value.is_valid_float() or float(value) <= 0.0:
					return {}
				options["seconds"] = float(value)
			"--out":
				if value == "":
					return {}
				options["out"] = value
			_:
				return {}
	return options


func _sample(seconds: float) -> Dictionary:
	var intervals: Array[float] = []
	var cpu: Array[float] = []
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var previous := start
	while previous - start < int(seconds * 1_000_000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(float(now - previous) / 1000.0)
		previous = now
		cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if intervals.is_empty():
		return {}
	var sorted := intervals.duplicate()
	sorted.sort()
	return {
		"sample_seconds": float(previous - start) / 1_000_000.0,
		"sampled_callbacks": intervals.size(),
		"callback_interval_ms_mean": _mean(intervals),
		"callback_interval_ms_p50": _percentile(sorted, 0.5),
		"callback_interval_ms_p95": _percentile(sorted, 0.95),
		"callback_interval_ms_max": sorted[-1],
		"process_monitor_ms_mean": _mean(cpu),
		"callback_intervals_ms": intervals,
	}


func _settle_window(wanted: Vector2i) -> bool:
	var window := get_tree().root
	var stable := 0
	for frame in 120:
		if window.mode != Window.MODE_WINDOWED or window.size != wanted:
			window.mode = Window.MODE_WINDOWED
			window.size = wanted
			stable = 0
		await RenderingServer.frame_post_draw
		if window.size == wanted:
			var image := window.get_texture().get_image()
			stable = stable + 1 if image != null and image.get_size() == wanted else 0
		if stable >= 3:
			return true
	_fail("render size did not settle at %s" % wanted)
	return false


func _mean(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / float(values.size())


func _percentile(sorted: Array[float], quantile: float) -> float:
	return sorted[ceili(float(sorted.size()) * quantile) - 1]


func _fail(message: String) -> void:
	printerr("FrameFloorProbe: ", message)
	get_tree().quit(1)