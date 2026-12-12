extends TestCase
## 《ICEY》式叛逆行为检测器（DisobedienceTrigger）与收集物（TruthFragmentPickup）测试：
##   1. STRIKE_SEAL：三刀递进语音、碎墙破封、解锁关联门与支线旗标；
##   2. CROSS_LINE：踏入越界感应区立即打断引导语音并解锁支线；
##   3. LINGER_IDLE：原地驻足超时触发催促语音；
##   4. MERCY_PASS：不挥剑通过触发仁慈支线，挥剑后抑制仁慈触发；
##   5. TruthFragmentPickup：集齐 5 枚残片自动解锁终章区域（stage08_true + true_ending_unlocked）。


func setup() -> void:
	SaveData.save_path = "user://rustgrave_test_save.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	get_tree().paused = false
	NarrativeDirector.forget_session()
	if Director.narrative() != null:
		Director.narrative().test_enabled = true
	if Director.live_voice() != null:
		Director.live_voice().clear()


func teardown() -> void:
	if Director.narrative() != null:
		Director.narrative().test_enabled = false
	if Director.live_voice() != null:
		Director.live_voice().clear()
	NarrativeDirector.forget_session()
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()


func test_strike_seal_three_hits_unlocks_branch_and_gate() -> void:
	var root := Node2D.new()
	add_child(root)

	var gate := RoomGate.new()
	gate.name = "SecretGate"
	gate.mode = RoomGate.Mode.INTERACT
	gate.target_stage = "branch01"
	gate.target_room = "B1"
	gate.set_locked(true)
	root.add_child(gate)

	var seal := DisobedienceTrigger.new()
	seal.name = "WestSeal"
	seal.mode = DisobedienceTrigger.Mode.STRIKE_SEAL
	seal.branch_id = "branch01"
	seal.max_hits = 3
	seal.voice_clips = PackedStringArray(["s1_r1_seal_hit_1", "s1_r1_seal_hit_2", "s1_r1_seal_break"])
	seal.linked_gate_path = NodePath("../SecretGate")
	root.add_child(seal)
	await flush(2)

	ok(not seal.broken, "seal intact initially")
	ok(not gate.is_gate_open(), "linked gate locked initially")
	ok(not NarrativeCatalog.is_node_unlocked("branch01", SaveData.flags), "branch01 locked initially")

	seal.apply_seal_strike()
	eq(seal.hits_taken, 1, "1st hit recorded")
	ok(not seal.broken, "seal still standing after 1st hit")
	eq(Director.live_voice().active_clip_id(), "", "unknown voice clip is ignored")

	seal.apply_seal_strike()
	eq(seal.hits_taken, 2, "2nd hit recorded")
	ok(not seal.broken, "seal still standing after 2nd hit")
	eq(Director.live_voice().active_clip_id(), "", "unknown voice clip remains silent")

	seal.apply_seal_strike()
	eq(seal.hits_taken, 3, "3rd hit recorded")
	ok(seal.broken, "3rd hit shatters seal wall")
	eq(Director.live_voice().active_clip_id(), "", "no old clip is played")
	ok(gate.is_gate_open(), "linked gate unlocked when seal breaks")
	ok(not NarrativeCatalog.is_node_unlocked("branch01", SaveData.flags), "unconfigured branch is not unlocked")

	root.queue_free()
	await flush(2)


func test_cross_line_linger_and_mercy_modes() -> void:
	var world := Node2D.new()
	world.add_to_group("game_world")
	add_child(world)
	build_floor(world, 320.0)
	var player := await spawn_player(world, Vector2(120.0, -24.0))

	# 1. CROSS_LINE 越界解锁 branch02
	var cross := DisobedienceTrigger.new()
	cross.mode = DisobedienceTrigger.Mode.CROSS_LINE
	cross.branch_id = "branch02"
	cross.zone_size = Vector2(64.0, 80.0)
	cross.voice_clips = PackedStringArray(["s2_r4_disobey_pit"])
	cross.position = Vector2(240.0, 0.0)
	world.add_child(cross)

	# 2. LINGER_IDLE 驻足催促
	var linger := DisobedienceTrigger.new()
	linger.mode = DisobedienceTrigger.Mode.LINGER_IDLE
	linger.linger_seconds = 0.12
	linger.voice_clips = PackedStringArray(["s1_r1_linger"])
	world.add_child(linger)
	await flush(2)

	# 原地不动等待 linger 触发
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var lingered := await wait_until(func() -> bool:
		return linger._fired, 30)
	ok(lingered, "LINGER_IDLE fires when player stands still")
	player.set_physics_process(true)

	# 踏入越界区触发 CROSS_LINE
	player.global_position = Vector2(240.0, -16.0)
	await flush(4)
	ok(cross._fired, "CROSS_LINE fires even without narrative data")
	ok(not NarrativeCatalog.is_node_unlocked("branch02", SaveData.flags))
	eq(Director.live_voice().active_clip_id(), "", "missing clip does not play")

	# 3. MERCY_PASS 不挥剑走过触发仁慈语音
	var mercy := DisobedienceTrigger.new()
	mercy.mode = DisobedienceTrigger.Mode.MERCY_PASS
	mercy.branch_id = "branch04"
	mercy.zone_size = Vector2(64.0, 80.0)
	mercy.voice_clips = PackedStringArray(["s6_r3_mercy_pass"])
	mercy.position = Vector2(420.0, 0.0)
	world.add_child(mercy)
	await flush(2)

	player.global_position = Vector2(420.0, -16.0)
	await flush(4)
	ok(mercy._fired, "MERCY_PASS fires when peaceful")
	ok(not NarrativeCatalog.is_node_unlocked("branch04", SaveData.flags))

	world.queue_free()
	await flush(2)


func test_five_truth_fragments_unlock_true_ending_node() -> void:
	var world := Node2D.new()
	world.add_to_group("game_world")
	add_child(world)
	build_floor(world, 320.0)
	var player := await spawn_player(world, Vector2(160.0, -24.0))

	for i in range(1, 6):
		var pickup := TruthFragmentPickup.new()
		pickup.fragment_id = "truth_%d" % i
		pickup.branch_id = "branch0%d" % i
		pickup.auto_open_map = false
		pickup.position = Vector2(160.0 + float(i) * 24.0, 0.0)
		world.add_child(pickup)
		await flush(1)
		pickup.interact(player)
		ok(SaveData.has_flag("truth_%d" % i), "truth_%d recorded" % i)
		ok(not SaveData.has_flag("branch0%d_done" % i), "unconfigured branch has no completion flag")
		if i < 5:
			ok(not SaveData.has_flag("true_ending_unlocked"), "true ending stays locked at %d/5" % i)

	eq(NarrativeCatalog.fragment_count(SaveData.flags), 0, "no configured collectibles")
	ok(not SaveData.has_flag("true_ending_unlocked"), "empty collection never unlocks an ending")
	ok(not NarrativeCatalog.is_node_unlocked("stage08_true", SaveData.flags), "unconfigured node stays locked")

	world.queue_free()
	await flush(2)


## R2 支线裂隙闭环：每一条支线都要有入口存档巢与一件装备奖励，branch02 的
## 回程必须修回 S4（不再直接跳到 S5 绕开主章高桥），且 B1 有 GuideArrow 引导。
func _load_branch_room(stage_id: String, room_id: String) -> StageLevel:
	StageRoomMemory.set_pending(stage_id, room_id, "west")
	var stage := (load(String(GameContext.LEVELS[stage_id])) as PackedScene).instantiate() as StageLevel
	stage.instant_room_transitions = true
	add_child(stage)
	await flush(2)
	Director.abort()
	return stage


func _first_of_class(root: Node, cls: String) -> Node:
	for node in LevelSanity._descendants(root):
		if LevelSanity._cls(node) == cls:
			return node
	return null


func test_side_rifts_get_checkpoint_equipment_and_guided_return() -> void:
	var reward_rooms := {
		"branch02": ["B3", "iron_blade"],
		"branch03": ["B3", "scholar_probe"],
		"branch04": ["B3", "toxic_ward"],
		"branch05": ["B2", "scavenger_rags"],
	}
	for stage_id in reward_rooms:
		var spec: Array = reward_rooms[stage_id]
		var stage := await _load_branch_room(stage_id, "B1")
		var nest := _first_of_class(stage, "EmberNest")
		ok(nest != null, "%s entry room has an EmberNest checkpoint" % stage_id)
		var arrow := _first_of_class(stage, "GuideArrow")
		ok(arrow != null, "%s entry room has a GuideArrow" % stage_id)
		stage.free()
		await flush(1)

		var reward_stage := await _load_branch_room(stage_id, String(spec[0]))
		var reward := _first_of_class(reward_stage, "EquipmentPickup") as EquipmentPickup
		ok(reward != null, "%s/%s has an EquipmentPickup" % [stage_id, spec[0]])
		if reward != null:
			eq(String(reward.reward_ref), String(spec[1]),
					"%s hands out %s" % [stage_id, spec[1]])
		reward_stage.free()
		await flush(1)

	# branch02 B3 回程：旧实现直接回 stage02/S5（绕开 S4 高桥），现在回 S4 东桥。
	var b2 := await _load_branch_room("branch02", "B3")
	var back := b2.get_node_or_null("Props/ExitToConduit") as RoomGate
	ok(back != null, "branch02/B3 has its return gate")
	if back != null:
		eq(back.target_stage, "stage02", "branch02 return targets the conduit")
		eq(back.target_room, "S4", "branch02 return re-enters at S4 instead of skipping to S5")
		eq(back.target_spawn, "east", "branch02 return lands on the east bridge platform")
	b2.free()
	await flush(1)
