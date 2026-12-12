extends Node
## GPU probe only. Camera positions for the art audit never drive a gameplay replay.
const Entry := preload("res://scenes/ui/GamePresentation.tscn")
const Graph := preload("res://scripts/data/campaign_graph.gd")
var room
var out := "user://samples"
var full := false
func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280,720)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		full = full or arg=="--all"
	DirAccess.make_dir_recursive_absolute(out)
	add_child(Entry.instantiate())
	room = GameContext.world_root()
	call_deferred("_run")

func _run() -> void:
	for id in Graph.SAMPLE_ROOMS:
		room.load_room_immediate(id)
		for frame in 42:
			await get_tree().physics_frame
		room.set_physics_process(false)
		room._player.set_physics_process(false)
		await shot(id+"-hud")
		room._hud.hide()
		for pos in [0.,192.,384.]:
			room.camera.position.x = 320+pos
			room.camera.force_update_scroll()
			room.set_piece.follow(pos,room._player,0,false)
			var stem := "%s-%03d" % [id,int(pos)]
			await shot(stem)
			if full:
				for j in room.set_piece.layers.size():
					var layer:Node2D = room.set_piece.layers[j]
					layer.hide()
					await shot(stem+"-without-%02d"%j)
					layer.show()
		room._hud.show()
		room._player.set_physics_process(true)
		room.set_physics_process(true)
	room.sound._stop()
	for i in 18:
		await get_tree().process_frame
	get_tree().quit()

func shot(stem:String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.save_png(out.path_join(stem+".png")) != OK:
		get_tree().quit(2)
	print("saved ",stem)
