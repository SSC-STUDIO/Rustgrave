extends TestCase
## 活跃战役全部房间的拓扑与 LevelSanity 几何体检测试：
##   将实际房间按索引分成三组，避免依赖旧战役的章节与房间数量，验证：
##   1. 有剧情目录时房间列表与目录一致，目录为空时以构建器为准；
##   2. 每间房切入零报错、出生点在合法走廊内、所有 RoomGate 目标房间/目标节点均真实存在；
##   3. 每间房通过 LevelSanity 几何体检（无悬空道具/敌人、无埋没台面、无越界实体）。


func setup() -> void:
	SaveData.save_path = "user://rustgrave_test_save.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	SaveData.mark_flag("opening_done")


func teardown() -> void:
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()


func test_main_spine_first_half_topology_and_sanity() -> void:
	await _audit_nodes(0)


func test_main_spine_second_half_topology_and_sanity() -> void:
	await _audit_nodes(1)


func test_rebellion_branches_and_true_core_sanity() -> void:
	await _audit_nodes(2)


func _audit_nodes(shard: int) -> void:
	var room_index := 0
	for node_id in GameContext.LEVEL_ORDER:
		ok(GameContext.LEVELS.has(node_id), "GameContext.LEVELS has %s" % node_id)
		if not GameContext.LEVELS.has(node_id):
			continue
		var scene_path := String(GameContext.LEVELS[node_id])
		ok(ResourceLoader.exists(scene_path), "scene exists: %s" % scene_path)
		var packed := load(scene_path) as PackedScene
		ok(packed != null, "scene loads: %s" % scene_path)
		if packed == null:
			continue

		var stage := packed.instantiate() as StageLevel
		ok(stage != null, "%s instantiates as StageLevel" % node_id)
		if stage == null:
			continue
		stage.instant_room_transitions = true
		add_child(stage)
		await flush(2)

		eq(stage.stage_id, node_id, "stage_id matches %s" % node_id)
		ok(stage.layout != null, "%s has a room builder" % node_id)
		if stage.layout == null:
			stage.queue_free()
			await flush(2)
			continue
		var actual_rooms := stage.layout.room_ids()
		ok(not actual_rooms.is_empty(), "%s builder has rooms" % node_id)
		ok(actual_rooms.has(stage.layout.default_room()), "%s default room exists" % node_id)
		var spec := NarrativeCatalog.node_spec(node_id)
		if not spec.is_empty():
			eq(actual_rooms, spec.get("rooms", []), "%s rooms match catalog" % node_id)

		for room_id in actual_rooms:
			var this_index := room_index
			room_index += 1
			if this_index % 3 != shard:
				continue
			stage.load_room_immediate(room_id, "west")
			await flush(1)
			eq(stage.current_room_id, room_id, "%s switched to room %s" % [node_id, room_id])

			var east := float(stage.layout.east_limit())
			var top_y := float(stage.layout.camera_top())
			var p := stage.get_node_or_null("Player") as Player
			ok(p != null, "%s/%s has Player" % [node_id, room_id])
			if p != null:
				ok(p.global_position.x >= 0.0 and p.global_position.x <= east,
						"%s/%s player x (%.1f) within 0..%.1f" % [node_id, room_id, p.global_position.x, east])

			for gate in _find_room_gates(stage):
				# A non-transition interaction may have no target at all (e.g. a
				# completion gate); real room transitions must resolve.
				if gate.target_stage == "" and gate.target_room == "":
					ok(gate.mode == RoomGate.Mode.INTERACT, "%s/%s targetless gate is an interaction" % [node_id, room_id])
					ok(gate.get_script() != preload("res://scripts/interactables/room_gate.gd"),
							"%s/%s targetless gate implements a custom interaction" % [node_id, room_id])
					continue
				if gate.target_stage != "" and gate.target_stage != node_id:
					ok(GameContext.LEVELS.has(gate.target_stage),
							"%s/%s gate %s target_stage '%s' exists" % [node_id, room_id, gate.name, gate.target_stage])
					if gate.target_room != "":
						var builder := GameContext.create_stage_layout(gate.target_stage) as StageRoomBuilder
						ok(builder != null, "%s target is a stage builder" % gate.target_stage)
						if builder == null:
							continue
						ok(builder.room_ids().has(gate.target_room),
								"%s/%s gate %s target_room '%s' exists in %s" % [
									node_id, room_id, gate.name, gate.target_room, gate.target_stage])
						builder.free()
				else:
					ok(actual_rooms.has(gate.target_room),
							"%s/%s gate %s intra-stage target_room '%s' exists" % [
								node_id, room_id, gate.name, gate.target_room])

			var limits := Rect2(0.0, top_y, east, 400.0 - top_y)
			var issues := LevelSanity.check(stage, limits)
			eq(issues.size(), 0, "%s/%s LevelSanity clean (issues: %s)" % [
				node_id, room_id, "; ".join(PackedStringArray(issues))])

		stage.queue_free()
		await flush(2)
	ok(room_index > 0 or GameContext.LEVEL_ORDER.is_empty(), "each registered stage contributes rooms")

func _find_room_gates(root: Node) -> Array[RoomGate]:
	var out: Array[RoomGate] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for ch in cur.get_children():
			if ch is RoomGate:
				out.append(ch as RoomGate)
			stack.append(ch)
	return out
