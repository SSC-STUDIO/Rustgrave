extends TestCase
## 第一章十房的实际路径、能力门槛和旧档语义回归。

const EXPECTED_ROOMS: Array[String] = [
	"S1", "S1_PATH", "S2", "S2_FORK", "S2_BRIDGE", "S4",
	"S3", "S3_KEEPER", "S4_GATE", "S5",
]
const STAGE01_SCENE := "res://scenes/levels/Stage01_Graveyard.tscn"


func setup() -> void:
	SaveData.save_path = "user://rustgrave_stage01_rebuild_test.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	SaveData.mark_flag("opening_seen")
	Director.abort()


func teardown() -> void:
	Director.abort()
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)


func _load_room(room_id: String, spawn_tag: String = "west") -> StageLevel:
	StageRoomMemory.set_pending("stage01", room_id, spawn_tag)
	var level := (load(STAGE01_SCENE) as PackedScene).instantiate() as StageLevel
	level.instant_room_transitions = true
	add_child(level)
	await flush(2)
	Director.abort()
	return level


func _park(level: StageLevel) -> void:
	var player := level.get_node("Player") as Player
	player.set_physics_process(false)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if level.is_ancestor_of(enemy):
			enemy.set_physics_process(false)


func test_ten_rooms_are_authored_in_order_and_walkable_without_hook() -> void:
	var level := await _load_room("S1")
	eq(level.layout.room_ids(), EXPECTED_ROOMS, "ten rooms follow the content plan")
	eq(level.layout.theme(), "industrial", "the first chapter takes place inside the factory")
	ok(level.layout.indoors(), "factory rooms suppress outdoor weather")
	eq(level.layout.motes(), "sparks", "factory sparks replace cemetery ash")
	ok(NarrativeCatalog.node_spec("stage01").is_empty(), "story catalog stays empty while the physical rooms remain")
	for i in EXPECTED_ROOMS.size():
		var room_id := EXPECTED_ROOMS[i]
		level.load_room_immediate(room_id)
		await flush(1)
		_park(level)
		Director.abort()
		ok(level.get_node_or_null("Platforms/Ceiling") != null, "%s has a real factory ceiling" % room_id)
		var start := level.layout.spawn_for_room(room_id, "west")
		var issues := LevelSanity.check(level, Rect2(0, level.layout.camera_top(), level.layout.east_limit(), 496))
		eq(issues.size(), 0, "%s geometry: %s" % [room_id, "; ".join(PackedStringArray(issues))])
		if i + 1 < EXPECTED_ROOMS.size():
			var gate := level.get_node_or_null("Props/GateEast_" + EXPECTED_ROOMS[i + 1]) as RoomGate
			ok(gate != null, "%s points to the next authored room" % room_id)
			if gate != null:
				ok(LevelSanity.is_reachable(level, start, gate.walkable_goal_point(), false), "%s has a basic-ability path east" % room_id)
	level.free()
	await flush(1)


func test_branch_is_optional_three_strikes_and_returns_to_the_same_fork() -> void:
	var level := await _load_room("S2_FORK")
	_park(level)
	var wall := level.get_node("Props/WestSealWall") as DisobedienceTrigger
	var gate := level.get_node("Props/Branch01Gate") as RoomGate
	ok(not gate.is_gate_open(), "branch gate starts behind the sealed wall")
	for i in 2:
		wall.apply_seal_strike()
	ok(not gate.is_gate_open(), "two strikes do not open the branch")
	wall.apply_seal_strike()
	await flush(1)
	ok(gate.is_gate_open(), "third real seal strike opens the branch")
	ok(not NarrativeCatalog.is_node_unlocked("branch01", SaveData.flags), "empty catalog does not invent a story node")
	ok(LevelSanity.is_reachable(level, Vector2(240, 320), gate.position, false), "the secret platform needs only normal jumps")
	eq(gate.target_stage, "branch01")
	level.free()
	await flush(1)
	StageRoomMemory.set_pending("branch01", "B1", "west")
	var branch := (load(String(GameContext.LEVELS["branch01"])) as PackedScene).instantiate() as StageLevel
	add_child(branch)
	await flush(2)
	var back := branch.get_node("Props/ReturnStage01") as RoomGate
	eq(back.target_room, "S2_FORK", "branch returns to its authored entrance")
	branch.free()
	await flush(1)


func test_bridge_core_is_owned_once_and_heat_gate_requires_socketing() -> void:
	var level := await _load_room("S2_BRIDGE")
	_park(level)
	var player := level.get_node("Player") as Player
	var core := level.get_node("Pickups/KilnCorePickup") as CorePickup
	core.interact(player)
	await flush(1)
	eq(player.inventory.pouch.size(), 1)
	eq((player.inventory.pouch[0] as RustCore).id, &"kiln_core")
	level.load_room_immediate("S4_GATE")
	await flush(1)
	_park(level)
	var gate := level.get_node("Props/KilnGate") as RustyGate
	gate.interact(player)
	ok(not gate._melted, "carrying an unseated core cannot melt the gate")
	ok(player.inventory.insert_into_socket(0))
	gate.interact(player)
	await flush(1)
	ok(not is_instance_valid(gate), "socketed heat forge melts the real collision gate")
	ok(SaveData.is_consumed("stage01_S4_GATE:Props/KilnGate"))
	level.load_room_immediate("S2_BRIDGE")
	await flush(2)
	ok(level.get_node_or_null("Pickups/KilnCorePickup") == null, "returning to the bridge does not duplicate its core")
	level.free()
	await flush(1)


func test_old_s6_arrival_uses_post_boss_shrine_and_does_not_respawn_executioner() -> void:
	SaveData.mark_flag("boss_dead")
	SaveData.consumed.append("stage01_S2:Pickups/KilnCorePickup")
	SaveData.consumed.append("stage01_S2:Props/KilnGate")
	SaveData.data["world"] = {"stage01_S6:Props/ForgeHeart": {"compat": true}}
	var level := await _load_room("S6")
	_park(level)
	eq(level.current_room_id, "S5", "retired shrine room maps to the existing boss courtyard")
	eq(level.current_spawn_tag, "shrine")
	ok((level.get_node("Player") as Player).position.x > 1000.0, "old S6 arrives beyond the arena, next to the shrine")
	ok(level.get_node_or_null("Enemies/Executioner") == null, "boss_dead survives topology changes")
	var heart := level.get_node("Props/ForgeHeart") as ForgeHeart
	ok(heart.unlocked, "old completed saves can use the existing rekindle/snuff choice")
	ok(SaveData.is_consumed("stage01_S2_BRIDGE:Pickups/KilnCorePickup"))
	ok(SaveData.is_consumed("stage01_S4_GATE:Props/KilnGate"))
	ok((SaveData.data["world"] as Dictionary).has("stage01_S5:Props/ForgeHeart"), "legacy shrine namespace migrates")
	level.free()
	await flush(1)


func test_uncleared_old_room_cannot_skip_boss_and_tower_clear_does_not_clear_courtyard() -> void:
	StageRoomMemory.mark_cleared("stage01", "S3")
	var level := await _load_room("S6")
	_park(level)
	eq(level.current_room_id, "S5")
	eq(level.current_spawn_tag, "west", "a malformed S6 without boss_dead must face the boss")
	var boss := level.get_node_or_null("Enemies/Executioner") as ExecutionerBoss
	ok(boss != null, "a remembered tower clear cannot be mistaken for a Boss clear")
	var heart := level.get_node("Props/ForgeHeart") as ForgeHeart
	ok(not heart.unlocked, "shrine cannot be used while the boss lives")
	var hounds := 0
	for enemy in level.get_node("Enemies").get_children():
		if enemy is ScrapperEnemy:
			hounds += 1
	eq(hounds, 2, "the courtyard contains exactly its two authored guard hounds")
	if boss != null:
		boss.health.take_damage(999, level.get_node("Player"))
		await flush(3)
		ok(SaveData.has_flag("boss_dead"), "real boss death preserves the existing ending flag")
		ok(StageRoomMemory.is_cleared("stage01", "S5"))
		ok(heart.unlocked, "real boss death opens the existing ForgeHeart choice")
	level.free()
	await flush(1)


func test_saved_legacy_shrine_discards_obsolete_room_coordinates() -> void:
	SaveData.mark_flag("boss_dead")
	var level := await _load_room("S5", "shrine")
	_park(level)
	var player := level.get_node("Player") as Player
	SaveData.set_stage_room("stage01", "S6", "west")
	player.position = Vector2(120.0, 320.0)
	SaveData.save_game(STAGE01_SCENE, player)
	level.free()
	await flush(1)
	StageRoomMemory.clear_all()
	var restored := (load(STAGE01_SCENE) as PackedScene).instantiate() as StageLevel
	add_child(restored)
	await flush(2)
	Director.abort()
	eq(restored.current_room_id, "S5", "on-disk saved_room S6 resolves without a pending arrival")
	eq(restored.current_spawn_tag, "shrine")
	ok((restored.get_node("Player") as Player).position.x > 1000.0, "the retired room's x=120 cannot overwrite the new shrine spawn")
	ok(restored.get_node_or_null("Enemies/Executioner") == null)
	ok((restored.get_node("Props/ForgeHeart") as ForgeHeart).unlocked)
	restored.free()
	await flush(1)
