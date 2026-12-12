extends Node
## Capture the actual HUD and the world raster separately, with no access to player saves.
## godot --path . scenes/tools/CampaignReview.tscn -- --out=/tmp/review --rooms=1,9,14
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := "user://campaign-review"
	var rooms := []
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	window.position = Vector2i(-12000, -12000)
	window.size = Vector2i(1280, 720)
	for arg in args:
		if arg.begins_with("--win="):
			var parts := arg.trim_prefix("--win=").split("x")
			if parts.size() == 2:
				window.size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--rooms="):
			for id in arg.trim_prefix("--rooms=").split(",", false):
				rooms.append(id if id.begins_with("B") else "A%d" % int(id.trim_prefix("A")))
	if rooms.is_empty():
		for n in range(1, 26):
			rooms.append("A%d" % n)
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		get_tree().quit(2)
		return
	SaveData.save_path = out.path_join("review-%d.cfg" % OS.get_process_id())
	Settings.save_path = out.path_join("options-%d.cfg" % OS.get_process_id())
	if "--performance" in args:
		Settings.set_value(&"stage_quality", Stage3DBackdrop.Quality.PERFORMANCE, false)
	SaveData.flags = PackedStringArray(["opening_seen", "wake", "boss_intro"])
	if "--restored" in args:
		for n in [6, 11, 16, 21, 24, 25]:
			SaveData.mark_flag("a%d_boss_dead" % n)
	GameContext.pending_world_path = GameContext.WORLD_PATH
	var shell := preload("res://scenes/ui/GamePresentation.tscn").instantiate() as GamePresentation
	add_child(shell)
	await get_tree().process_frame
	var stage := GameContext.world_root() as StageLevel
	var hero := stage.get_node("Player") as Player
	var cam := get_tree().get_first_node_in_group("game_camera") as GameCamera
	hero.health.invincible = true
	hero.set_physics_process(false)
	cam.set_physics_process(false)
	print("Review ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_current_rendering_method())
	for room: String in rooms:
		if not stage.layout.room_ids().has(room):
			get_tree().quit(2)
			return
		var start := Time.get_ticks_msec()
		stage.load_room_immediate(room)
		Director.abort()
		Director.narrative().clear_voice()
		Director.set_letterbox(false, true)
		var width := float(stage.layout.room_info(room).width)
		cam.global_position.x = width * 0.5 if "--center" in args else (width - 320.0 if "--east" in args else 320.0)
		cam.force_update_scroll()
		await RenderingServer.frame_post_draw
		var first := Time.get_ticks_msec() - start
		for i in 12:
			await RenderingServer.frame_post_draw
		var stem := out.path_join("%s%02d" % [room.left(1), room.to_int()])
		var ui := get_window().get_texture().get_image()
		var bare := shell.world_viewport.get_texture().get_image()
		if ui.save_png(stem + "-hud.png") != OK or bare.save_png(stem + "-world.png") != OK:
			get_tree().quit(3)
			return
		print(room, " ", ui.get_size(), " world ", bare.get_size(), " first draw ms ", first)
		if "--graded" in args:
			# The world texture precedes screen-space grading. Capture the final
			# composite as well, hiding only the UI layers that were visible.
			var hidden: Array[CanvasLayer] = []
			for layer in shell.get_node("UiHost").get_children():
				if layer is CanvasLayer and layer.visible:
					hidden.append(layer)
					layer.hide()
			await RenderingServer.frame_post_draw
			var frame := get_window().get_texture().get_image()
			for layer in hidden:
				layer.show()
			if frame.save_png(stem + "-graded.png") != OK:
				get_tree().quit(3)
				return
		if "--map" in args:
			var panel := MapScreen.new()
			panel.layer = 21
			shell.get_node("UiHost").add_child(panel)
			panel.open()
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_window().get_texture().get_image().save_png(stem + "-map.png")
			panel.queue_free()
			await get_tree().process_frame
	shell.queue_free()
	for i in 3:
		await get_tree().process_frame
	await GameContext.drain_audio(get_tree())
	get_tree().quit()
