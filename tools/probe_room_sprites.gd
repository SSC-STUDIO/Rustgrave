extends Node
## 打印 gauntlet 指定房间里所有 Decor 贴图的 AABB，用于核对摆放重叠。

func _ready() -> void:
	var only := OS.get_environment("RG_ROOMS")
	var packed := load("res://scenes/levels/Gauntlet.tscn") as PackedScene
	var level := packed.instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().process_frame
	var stage := level as StageLevel
	for room_id in stage.layout.room_ids():
		if only != "" and not (room_id in only.split(",")):
			continue
		stage.load_room_immediate(room_id)
		await get_tree().process_frame
		await get_tree().process_frame
		print("=== ROOM ", room_id, " ===")
		var decor := level.find_child("Decor", true, false)
		if decor == null:
			print("  no Decor node")
			continue
		for child in decor.get_children():
			var s := child as Sprite2D
			if s == null or s.texture == null:
				continue
			var sz: Vector2 = s.texture.get_size() * s.global_scale.abs()
			var ofs := -sz * 0.5 if s.centered else Vector2.ZERO
			var origin: Vector2 = s.global_position + ofs
			var rect := Rect2(origin, sz)
			print("  %-34s pos=(%d,%d) size=%dx%d aabb=(%d,%d %dx%d) z=%d" % [
					s.texture.resource_path.get_file(),
					int(s.global_position.x), int(s.global_position.y),
					int(sz.x), int(sz.y),
					int(rect.position.x), int(rect.position.y),
					int(rect.size.x), int(rect.size.y),
					int(s.z_index)])
		for child in level.find_children("*", "StaticBody2D", true, false):
			var body := child as StaticBody2D
			var cs := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if cs == null or not (cs.shape is RectangleShape2D):
				continue
			var rsz := (cs.shape as RectangleShape2D).size
			var c := cs.global_position
			print("  [BODY] %-30s center=(%d,%d) size=%dx%d" % [body.name,
					int(c.x), int(c.y), int(rsz.x), int(rsz.y)])
	get_tree().quit()