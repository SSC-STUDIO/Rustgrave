extends Node
## 测量 gauntlet 25 房各自的世界包围盒，用于规划地图屏的线性进度图。

func _ready() -> void:
	var packed := load("res://scenes/levels/Gauntlet.tscn") as PackedScene
	var level := packed.instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().process_frame
	var stage := level as StageLevel
	var rooms: Array[String] = stage.layout.room_ids()
	print("rooms=", rooms.size())
	var widths: Array = []
	var heights: Array = []
	var total := 0.0
	for r in rooms:
		stage.load_room_immediate(r)
		await get_tree().process_frame
		var plats: Array[Rect2] = []
		_collect(level, plats)
		if plats.is_empty():
			widths.append(0)
			heights.append(0)
			continue
		var box: Rect2 = plats[0]
		for p in plats:
			box = box.merge(p)
		widths.append(int(box.size.x))
		heights.append(int(box.size.y))
		total += box.size.x
	print("room_widths=", widths)
	print("room_heights=", heights)
	print("total_width=", int(total))
	get_tree().quit()

func _collect(node: Node, out: Array[Rect2]) -> void:
	for c in node.get_children():
		if c is SolidPlatform:
			var p := c as SolidPlatform
			out.append(Rect2(p.global_position, p.size))
			continue
		if c.get_child_count() > 0:
			_collect(c, out)