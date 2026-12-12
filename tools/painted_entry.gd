extends SceneTree
## Runs from a clean checkout or via --main-pack ... --script /.../painted_entry.gd.
## Keep this reviewer outside current_scene so title changes are real transitions.
func _initialize() -> void:
	_run.call_deferred()

func frames(n:int) -> void:
	for i in n:
		await physics_frame

func key(code:Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.keycode = code
		event.physical_keycode = code
		Input.parse_input_event(event)
		await frames(3)

func _run() -> void:
	root.content_scale_size = Vector2i(1280,720)
	var args := OS.get_cmdline_user_args()
	if "--mode=perf" in args:
		var size := Vector2i(2560,1440) if "--low" in args or "--qhd" in args else Vector2i(1920,1080)
		root.get_node("Settings").set_value(&"vsync",false,false)
		root.get_node("Settings").set_value(&"resolution",size,false)
		root.mode = Window.MODE_WINDOWED
		root.size = size
		await frames(12)
		if "--low" in args:
			root.get_node("Settings").set_value(&"stage_quality",1,false)
	# Distribution packs omit the review scenes. Load the external input driver
	# against the exported game, with the same route used in the source project.
	if "--mode=perf" in args or "--mode=route" in args:
		var tester := load(get_script().resource_path.get_base_dir().path_join("painted_replay.gd")) as Script
		var runner = tester.new()
		root.add_child(runner)
		current_scene = runner
		return
	var filming := "--film" in args
	change_scene_to_file("res://scenes/ui/TitleScreen.tscn")
	await frames(552 if filming else 230)
	await key(KEY_ENTER)
	await frames(215)
	var sample := current_scene.get_node_or_null("WorldViewport/Gauntlet") if current_scene else null
	var ok:bool = sample!=null and sample.get("current_room_id")=="A1"
	print("TITLE_ENTER ",ok)
	if ok:
		await key(KEY_H)
		ok = not sample.get("_hud").visible
		print("TOGGLE ",ok)
		if filming:
			await frames(130)
		else:
			for pair in [[KEY_F2,"A9"],[KEY_F3,"A14"],[KEY_BACKSPACE,"A14"],[KEY_F1,"A1"]]:
				await key(pair[0])
				await frames(40)
				print("KEY ",pair," ",sample.get("current_room_id"))
				ok = ok and sample.get("current_room_id")==pair[1] and sample.get("_player").is_on_floor()
			await key(KEY_ESCAPE)
			await frames(220)
			ok = ok and current_scene.scene_file_path=="res://scenes/ui/TitleScreen.tscn"
			print("RETURN ",ok)
	root.get_node("Sfx").set_process(false)
	root.get_node("Music").set_process(false)
	current_scene.queue_free()
	for kind in ["AudioStreamPlayer","AudioStreamPlayer2D"]:
		for voice in root.find_children("*",kind,true,false):
			voice.stop()
			voice.stream = null
	await frames(35)
	if DisplayServer.get_name()=="headless":
		OS.delay_msec(220)
	print("TITLE_TEST ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
