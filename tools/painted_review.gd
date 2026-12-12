extends Node
## GPU probe only. Camera positions for the art audit never drive a gameplay replay.
const Entry := preload("res://scenes/ui/GamePresentation.tscn")
const Graph := preload("res://scripts/data/campaign_graph.gd")
var room
var out := "user://samples"
var full := false
var motion := false
var target := Vector2i(1280,720)
var subset := PackedStringArray()
var shell: GamePresentation

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("GPU capture requires a rendering display")
		get_tree().quit(2)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().content_scale_size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		full = full or arg=="--all"
		motion = motion or arg=="--motion"
		if arg.begins_with("--rooms="):
			subset = arg.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	if motion or "--qhd" in OS.get_cmdline_user_args():
		target = Vector2i(2560,1440)
	Settings.set_value(&"resolution",target,false)
	shell = Entry.instantiate()
	shell.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(shell)
	room = GameContext.world_root()
	call_deferred("_run")

func _run() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = target
	for i in 20:
		await get_tree().process_frame
	print("CAPTURE ",get_window().size," world=",shell.world_viewport.size)
	if get_window().size!=target or shell.world_viewport.size!=target:
		get_tree().quit(3)
		return
	if subset.is_empty():
		subset = PackedStringArray(Graph.SAMPLE_ROOMS)
	for id in subset:
		room.load_room_immediate(id)
		for frame in 45:
			await get_tree().physics_frame
		var stage = room.set_piece
		var pixels:Vector2 = stage.plate.texture.get_size()
		if room.current_room_id!=id or pixels.x<3072 or pixels.y<2048 or not is_equal_approx(stage.plate.scale.x,stage.plate.scale.y):
			push_error("Wrong room, low resolution or nonuniform projection "+id)
			get_tree().quit(4)
			return
		print("PLATE ",id," ",pixels," scale=",stage.plate.scale)
		if motion:
			await isolate(id)
			continue
		get_tree().paused = true
		# The breeze uses TIME. All depth animation uses the pausable simulation clock,
		# including local illumination and spray.
		for index in [3]:
			for sprite in room.set_piece.layers[index].get_children():
				sprite.material = null
		await shot(id+"-hud")
		room._hud.hide()
		for pos in [0.,192.,384.]:
			room.camera.position.x = 320+pos
			room.camera.force_update_scroll()
			room.set_piece.follow(pos,room._player,0,false)
			var stem := "%s-%03d" % [id,int(pos)]
			await shot(stem)
			if full:
				await layers(stem,pos)
		room._hud.show()
		get_tree().paused = false
	room.sound._stop()
	await GameContext.drain_audio(get_tree())
	get_tree().quit()

func layers(stem:String, pos:float) -> void:
	var stage:Node2D = room.set_piece
	var groups:Array = stage.layers
	await shot(stem+"-control")
	for j in 10:
		groups[j].hide()
		await shot(stem+"-without-%02d"%j)
		groups[j].show()
	stage.dynamic_light = false
	stage.follow(pos,room._player,0,false)
	await shot(stem+"-lights-off")
	var extras := [room._player,room.device,stage.shadow,stage.dust]
	for part in extras+groups:
		part.hide()
	for j in 10:
		groups[j].show()
		await shot(stem+"-only-%02d"%j)
		groups[j].hide()
	for part in extras+groups:
		part.show()
	stage.dynamic_light = true
	stage.follow(pos,room._player,0,false)

func shot(stem:String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.save_png(out.path_join(stem+".png")) != OK:
		get_tree().quit(2)
	print("saved ",stem)


func isolate(id:String) -> void:
	var stage = room.set_piece
	room._hud.hide()
	room.set_physics_process(false)
	room._player.hide()
	room.device.hide()
	stage.shadow.hide()
	stage.dust.hide()
	for i in range(1,stage.layers.size()):
		stage.layers[i].hide()
	room.camera.position.x = 512
	room.camera.force_update_scroll()
	for i in 126:
		stage.follow(192,room._player,1./60.,false)
		await get_tree().physics_frame
		if i in [3,63,123]:
			await shot("%s-sky-%03d" % [id,i])
	room.set_physics_process(true)
	room._hud.show()
