extends StageRoomBuilder
## 支线裂·伍 · 绝壁古厩（2 房：B1 崖底清道夫拦截战 -> B2 战马首领旧鞍+收集物·伍）


func _init() -> void:
	configure_stage("branch05", "ramparts")


func indoors() -> bool:
	return true


func room_ids() -> Array[String]:
	return ["B1", "B2"]


func default_room() -> String:
	return "B1"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	if p_room_id == "B1":
		if spawn_tag == "top":
			return Vector2(200.0, FLOOR_Y - 64.0)
		if spawn_tag == "east":
			return Vector2(780.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			GameEvents.voice_triggered.emit("b5_r1_enter", false)
		"B2":
			GameEvents.voice_triggered.emit("b5_r2_terminal", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			_build_b1(host)
		"B2":
			_build_b2(host)


const ORE_CART_HD := "res://assets/env/authored/ore_cart.png"
const STABLE_STONE := Color(0.84, 0.80, 0.78)
const STABLE_TORCH := Color(1.0, 0.72, 0.42)


func _build_b1(host: Node2D) -> void:
	room_box(host, 864, true, "rampart", -48.0)
	var back_gate := arch_gate(host, "BackToCliff", Vector2(64.0, FLOOR_Y), "攀回断崖",
			"S4", "west", "stage06")
	var ge := touch_gate_east(host, "B2", "west")

	nest(host, "StableEntryNest", 160.0, FLOOR_Y)
	guide_arrow(host, "ArrowStableDeep", Vector2(204.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "清道夫厩", true)
	step(host, "UnderpassW", Vector2(256.0, FLOOR_Y - 28.0), 96.0, "rampart")
	step(host, "UnderpassE", Vector2(544.0, FLOOR_Y - 28.0), 96.0, "rampart")
	step(host, "HayloftDeck", Vector2(384.0, FLOOR_Y - 58.0), 128.0, "rampart")
	hook(host, "StableLoftHook", Vector2(448.0, FLOOR_Y - 124.0))
	destructible(host, "StableBlastUrn", &"blast_urn", Vector2(448.0, FLOOR_Y - 58.0))
	prop(host, "door_arch_wall", Vector2(64.0, FLOOR_Y), 1.0, STABLE_STONE, -3)
	prop(host, "balustrade_wall", Vector2(196.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, ORE_CART_HD, Vector2(328.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "rock_pile", Vector2(416.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "fence", Vector2(588.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "balustrade_wall", Vector2(692.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	hanging(host, "chain", Vector2(252.0, -16.0), STABLE_STONE)
	hanging(host, "chain", Vector2(672.0, -16.0), STABLE_STONE)
	torch(host, 184.0, FLOOR_Y, STABLE_TORCH)
	torch(host, 724.0, FLOOR_Y, STABLE_TORCH)

	var waves := [
		[
			{"kind": "scrapper", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(580.0, FLOOR_Y)},
		],
		[
			{"kind": "spitter", "pos": Vector2(300.0, FLOOR_Y - 28.0)},
			{"kind": "gear_shield", "pos": Vector2(500.0, FLOOR_Y)},
			{"kind": "fire_skull", "pos": Vector2(620.0, FLOOR_Y - 68.0)},
		],
	]
	# 左栅栏从 112 挪到 224：入口巢（x=160）落在封门之外，竞技中不会被敌人摸到，
	# 也避免「死亡后从巢复活却已经被围在栅栏里」。
	wave_arena(host, "CliffScavengerArena", "B1", 224.0, 800.0, waves,
			"", "b5_r1_clear", {}, [back_gate, ge], [])


func _build_b2(host: Node2D) -> void:
	room_box(host, 672, true, "rampart", -48.0)
	touch_gate_west(host, "B1", "east")
	prop(host, ORE_CART_HD, Vector2(164.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "rock_pile", Vector2(228.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "door_arch_wall", Vector2(280.0, FLOOR_Y), 1.0, STABLE_STONE, -3)
	prop(host, "life_remains", Vector2(368.0, FLOOR_Y), 1.0, STABLE_STONE, -1)
	prop(host, "door_arch_wall", Vector2(576.0, FLOOR_Y), 1.0, STABLE_STONE, -3)
	hanging(host, "chain", Vector2(312.0, -16.0), STABLE_STONE)
	hanging(host, "chain", Vector2(448.0, -16.0), STABLE_STONE)
	torch(host, 204.0, FLOOR_Y, STABLE_TORCH)
	torch(host, 516.0, FLOOR_Y, STABLE_TORCH)
	truth_terminal(host, "TruthFragment5", Vector2(448.0, FLOOR_Y), "truth_5", "branch05")
	reward(host, "StableRagsRelic", Vector2(492.0, FLOOR_Y - 7.0),
			"equipment", "scavenger_rags", EquipmentCatalog.scavenger_rags().display_name)
	guide_arrow(host, "ArrowBackCliff", Vector2(536.0, FLOOR_Y - 64.0),
			GuideArrow.Dir.RIGHT, "攀回断崖", true)
	arch_gate(host, "ExitToRamparts", Vector2(576.0, FLOOR_Y), "返回城墙断崖",
			"S4", "west", "stage06", "", "branch05")
