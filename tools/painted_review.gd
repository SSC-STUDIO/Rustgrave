extends Node
## GPU probe only. Camera positions for the art audit never drive a gameplay replay.
const Entry := preload("res://scenes/ui/GamePresentation.tscn")
const Graph := preload("res://scripts/data/campaign_graph.gd")
var room
var out := "user://samples"
var full := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().content_scale_size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		full = full or arg=="--all"
	DirAccess.make_dir_recursive_absolute(out)
	var shell := Entry.instantiate()
	shell.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(shell)
	room = GameContext.world_root()
	call_deferred("_run")

func _run() -> void:
	for id in Graph.SAMPLE_ROOMS:
		room.load_room_immediate(id)
		for frame in 45:
			await get_tree().physics_frame
		get_tree().paused = true
		# Use rest positions for breeze and distant waterfall. Shader TIME keeps
		# running even while the simulation is stopped.
		for index in [0,3]:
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
