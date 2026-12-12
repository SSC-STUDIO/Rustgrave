extends Node
## Sample real render callbacks with the fixed entry camera or explicit positions.
## CPU monitors are reported separately. This fixture measures an offscreen render target.

const OUT := "user://frame_cost"
const TITLE_VARIANTS := ["cold", "journey", "give", "keep", "snuff", "true_break"]
## 消融开关：noraster = 世界子视口停止重绘（逻辑照跑）；noui = 整个 UiHost 停处理并隐藏。
const ABLATIONS := ["noraster", "noui"]

var _output: String
var _camera: GameCamera
var _player: Player
var _raster: SubViewport
var _fixture_root: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		_fail("a windowed render target is required", 2)
		return
	var options := _parse_options(OS.get_cmdline_user_args())
	if options.is_empty():
		_fail("invalid arguments; use --level, --room, --x, --win, --sample, --out, --variant, --active, --performance or --keyart")
		return
	var level: String = options["level"]
	var variant: String = options["variant"]
	var wanted: Vector2i = options["window"]
	var title_mode := level == "title"
	var scene := GameContext.scene_for(level)
	if not title_mode and scene == "":
		_fail("unknown probe level: " + level)
		return
	get_tree().create_timer(180.0, true, false, true).timeout.connect(func() -> void:
		_fail("watchdog timeout", 3)
	)
	var output_dir := ProjectSettings.globalize_path(options["out"])
	if DirAccess.make_dir_recursive_absolute(output_dir) != OK:
		_fail("could not create output directory: " + output_dir)
		return
	_output = output_dir

	var fixture := _output.path_join(".frame-cost-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	SaveData.save_path = fixture + ".cfg"
	Settings.save_path = fixture + "-settings.cfg"
	Settings.load_settings()
	if options["performance"]:
		Settings.set_value(&"stage_quality", Stage3DBackdrop.Quality.PERFORMANCE, false)
	SaveData.delete_save()
	SaveData.flags = PackedStringArray(["opening_seen", "wake", "boss_intro"])
	var window := get_tree().root
	window.mode = Window.MODE_WINDOWED
	window.position = Vector2i(-12000, -12000)
	window.size = wanted
	Director.abort()

	var title_state := {}
	if title_mode:
		title_state = _boot_title(variant, options["keyart"])
	else:
		if not await _boot_level(scene, options["room"], options["active"]):
			return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if not await _settle_window(wanted):
		return
	if options["ablate"] != "":
		_apply_ablation(options["ablate"])
		await get_tree().process_frame

	var mode: String
	if title_mode:
		mode = "keyart" if options["keyart"] else "live"
	else:
		mode = "active_ai" if options["active"] else "frozen_ai"
	var label := level + ("_" + variant if title_mode else "")
	if options["room"] != "":
		label += "_" + options["room"]
	if options["ablate"] != "":
		label += "_ablate_" + options["ablate"]
	if options["performance"]:
		label += "_performance"
	var stem := _output.path_join("frame_cost_%s_%s_%dx%d" % [label, mode, wanted.x, wanted.y])
	var positions: Array = options["positions"]
	if positions.is_empty():
		positions = [null]
	var spots := []
	for index in positions.size():
		if positions[index] != null:
			_camera.global_position.x = float(positions[index])
			_camera.force_update_scroll()
		await get_tree().create_timer(2.0, true, false, true).timeout
		var spot := await _sample(options["seconds"])
		if spot.is_empty():
			_fail("no render callbacks sampled")
			return
		var image := window.get_texture().get_image()
		var image_path := stem + ("_spot%d" % (index + 1) if positions.size() > 1 else "") + ".png"
		if image == null or image.is_empty() or image.save_png(image_path) != OK:
			_fail("could not write render capture: " + image_path)
			return
		spot["image"] = image_path.get_file()
		spot["camera_position"] = [_camera.global_position.x, _camera.global_position.y] if _camera else []
		spot["player_feet"] = [_player.global_position.x, _player.global_position.y] if _player else []
		spots.append(spot)

	var histogram: Dictionary = {}
	_count_nodes(get_tree().root, histogram)
	var report := {
		"level": level, "room": options["room"], "variant": variant if title_mode else "gameplay",
		"mode": mode, "window": [window.size.x, window.size.y],
		"raster": [_raster.size.x, _raster.size.y] if is_instance_valid(_raster) else [],
		"stage_quality": Stage3DBackdrop.Quality.keys()[Stage3DBackdrop.quality()] if not title_mode else "",
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"display_server": DisplayServer.get_name(), "vsync_mode": DisplayServer.window_get_vsync_mode(),
		"title_state": title_state, "class_histogram": histogram, "spots": spots,
		"conditions": "Offscreen render callbacks, stationary camera, separate CPU monitors.",
	}
	var file := FileAccess.open(stem + ".json", FileAccess.WRITE)
	if file == null:
		_fail("could not open report: " + stem + ".json")
		return
	if not file.store_string(JSON.stringify(report, "\t") + "\n"):
		_fail("could not write report: " + stem + ".json")
		return
	file.close()
	_discard_fixture()
	TitleWorld.forced_state = {}
	Director.abort()
	_fixture_root.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	await GameContext.drain_audio(get_tree())
	print("FRAMECOST ", JSON.stringify({"label": label, "mode": mode,
		"p95_ms": spots.map(func(spot: Dictionary) -> float: return spot["callback_interval_ms_p95"]),
		"report": stem + ".json"}))
	get_tree().quit(0)


func _parse_options(arguments: PackedStringArray) -> Dictionary:
	var options := {
		"level": GameContext.LEVEL_ORDER[0], "room": "", "variant": "cold", "out": OUT,
		"window": Vector2i(1920, 1080), "active": false, "keyart": false, "performance": false, "seconds": 4.0,
		"positions": [], "ablate": "",
	}
	for argument in arguments:
		var parts := argument.split("=", true, 1)
		var key := parts[0]
		var value := parts[1] if parts.size() == 2 else ""
		match key:
			"--active", "--keyart", "--performance":
				if parts.size() != 1:
					return {}
				options[key.trim_prefix("--")] = true
			"--level", "--room", "--out", "--variant":
				if value == "":
					return {}
				options[key.trim_prefix("--")] = value
			"--win":
				var size := value.split("x")
				if size.size() != 2 or not size[0].is_valid_int() or not size[1].is_valid_int():
					return {}
				options["window"] = Vector2i(int(size[0]), int(size[1]))
				if options["window"].x <= 0 or options["window"].y <= 0:
					return {}
			"--sample", "--x":
				if not value.is_valid_float() or not is_finite(float(value)):
					return {}
				if key == "--sample":
					if float(value) <= 0.0:
						return {}
					options["seconds"] = float(value)
				else:
					options["positions"].append(float(value))
			"--ablate":
				if value not in ABLATIONS:
					return {}
				options["ablate"] = value
			_:
				return {}
	if options["performance"] and options["level"] == "title":
		return {}
	if options["variant"] not in TITLE_VARIANTS:
		return {}
	if options["level"] == "title" and (options["room"] != "" or not options["positions"].is_empty()):
		return {}
	if options["level"] != "title" and (options["variant"] != "cold" or options["keyart"]):
		return {}
	return options


func _boot_title(variant: String, keyart: bool) -> Dictionary:
	TitleWorld.forced_state = {}
	var peek := {}
	if variant != "cold":
		peek = {"has_save": true, "scene": GameContext.WORLD_PATH,
			"ending": "" if variant == "journey" else variant, "origin": "ember_vanguard", "rank": 4}
	var state := TitleWorld.build_state(peek)
	TitleWorld.forced_state = state
	var title := preload("res://scenes/ui/TitleScreen.tscn").instantiate() as TitleScreen
	_fixture_root = title
	title.live_scene_enabled = not keyart
	add_child(title)
	title.skip_intro()
	_raster = title.get("_world_viewport") as SubViewport
	return state


func _boot_level(scene: String, room: String, active: bool) -> bool:
	GameContext.pending_world_path = scene
	var shell := preload("res://scenes/ui/GamePresentation.tscn").instantiate() as GamePresentation
	_fixture_root = shell
	add_child(shell)
	_raster = shell.world_viewport
	await get_tree().process_frame
	if room != "":
		var stage := GameContext.world_root() as StageLevel
		if stage == null or stage.layout == null or room not in stage.layout.room_ids():
			_fail("unknown probe room: " + room)
			return false
		stage.load_room_immediate(room)
		await get_tree().process_frame
	Director.abort()
	Director.set_letterbox(false, true)
	Director.hide_hint()
	_camera = get_tree().get_first_node_in_group("game_camera") as GameCamera
	_player = get_tree().get_first_node_in_group("player") as Player
	if _camera == null or _player == null:
		_fail("missing camera or player in " + scene)
		return false
	_player.set_physics_process(false)
	_player.health.invincible = true
	_camera.set_physics_process(false)
	if not active:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return true


func _sample(seconds: float) -> Dictionary:
	var intervals: Array[float] = []
	var cpu: Array[float] = []
	var physics: Array[float] = []
	var draws: Array[float] = []
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_usec()
	var previous := start
	var drawn_start := Engine.get_frames_drawn()
	while previous - start < int(seconds * 1_000_000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(float(now - previous) / 1000.0)
		previous = now
		cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if intervals.is_empty():
		return {}
	var sorted := intervals.duplicate()
	sorted.sort()
	return {
		"sample_seconds": float(previous - start) / 1_000_000.0,
		"sampled_callbacks": intervals.size(), "rendered_frames_delta": Engine.get_frames_drawn() - drawn_start,
		"callback_interval_ms_mean": _mean(intervals),
		"callback_interval_ms_p50": _percentile(sorted, 0.5),
		"callback_interval_ms_p95": _percentile(sorted, 0.95),
		"callback_interval_ms_max": sorted[-1],
		"process_monitor_ms_mean": _mean(cpu), "physics_monitor_ms_mean": _mean(physics),
		"draw_calls_mean": _mean(draws), "callback_intervals_ms": intervals,
		"texture_memory_mib": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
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


func _apply_ablation(kind: String) -> void:
	match kind:
		"noraster":
			if _raster == null:
				_fail("noraster ablation needs the world viewport")
				return
			_raster.render_target_update_mode = SubViewport.UPDATE_DISABLED
		"noui":
			var ui := _fixture_root.get_node_or_null("UiHost") as Node
			if ui == null:
				_fail("noui ablation needs UiHost")
				return
			_silence_tree(ui)


func _silence_tree(node: Node) -> void:
	# 递归压掉整棵 UI 子树的处理与可见性；连 PauseMenu 的 PROCESS_MODE_ALWAYS 覆盖也一并压掉。
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	for child in node.get_children():
		_silence_tree(child)


func _count_nodes(node: Node, histogram: Dictionary) -> void:
	var key := node.get_class()
	if not histogram.has(key):
		histogram[key] = {"count": 0, "process": 0, "physics": 0}
	histogram[key]["count"] += 1
	if node.can_process():
		histogram[key]["process"] += int(node.is_processing())
		histogram[key]["physics"] += int(node.is_physics_processing())
	for child in node.get_children():
		_count_nodes(child, histogram)


func _mean(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total / float(values.size())


func _percentile(sorted: Array[float], quantile: float) -> float:
	return sorted[ceili(float(sorted.size()) * quantile) - 1]


func _discard_fixture() -> void:
	if _output == "":
		return
	SaveData.delete_save()
	for path in [Settings.save_path, Settings.save_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_output = ""


func _fail(message: String, exit_code: int = 1) -> void:
	printerr("FrameCostProbe: ", message)
	_discard_fixture()
	get_tree().quit(exit_code)
