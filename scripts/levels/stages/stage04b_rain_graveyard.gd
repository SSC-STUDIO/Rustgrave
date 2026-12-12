extends StageRoomBuilder
## 节点伍 · 夜雨锻冢（3 房：S1 锻工与匠人空葬墓阶 -> S2 冷雨三波群骸围攻 -> S3 断剑门闩进钟楼）


func _init() -> void:
	configure_stage(
		"stage04b",
		"graveyard",
		"",
		{"time": 0.80, "weather": "rain", "hold": 300.0},
		{"allowed": [4, 2], "intensity": Vector2(0.75, 1.0), "hold": 240.0}
	)


func room_ids() -> Array[String]:
	return ["S1", "S1B", "S2", "S2B", "S3"]


func default_room() -> String:
	return "S1"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"S1":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S1B":
			return Vector2(784.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2B":
			return Vector2(848.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			return Vector2(844.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S3":
			return Vector2(88.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			GameEvents.voice_triggered.emit("s4b_r1_enter", false)
		"S1B":
			GameEvents.voice_triggered.emit("s4b_r1b_enter", false)
		"S2B":
			GameEvents.voice_triggered.emit("s4b_r2b_enter", false)
		"S3":
			GameEvents.voice_triggered.emit("s4b_r3_exit", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			_build_s1(host)
		"S1B":
			_build_s1b(host)
		"S2B":
			_build_s2b(host)
		"S2":
			_build_s2(host)
		"S3":
			_build_s3(host)


const RAIN_STONE := Color(0.74, 0.80, 0.88)
const RAIN_TREE := Color(0.68, 0.75, 0.82)


func _build_s1(host: Node2D) -> void:
	room_box(host, 768, false)
	nest(host, "RainGraveNest", 180.0, FLOOR_Y)
	force_zone(host, "RainMireA", Rect2(336.0, FLOOR_Y - 24.0, 144.0, 24.0), "mud",
			Vector2.ZERO, {"drag": 0.42, "toxin_per_second": 10.0})
	step(host, "MireSlab", Vector2(376.0, FLOOR_Y - 28.0), 64.0, "ground")
	destructible(host, "GraveRainCache", &"ember_cache", Vector2(408.0, FLOOR_Y - 28.0))
	foliage(host, "tree_1_px", Vector2(104.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "balustrade", Vector2(252.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(332.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(396.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "rubble_dry", Vector2(448.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "statue", Vector2(496.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	foliage(host, "tree_2_px", Vector2(600.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "grave_cross", Vector2(664.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	guide_arrow(host, "ArrowRainEast", Vector2(684.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "土浪坟场", true)
	touch_gate_east(host, "S1B", "west")


## S1B 土浪坟场：骸骨从湿土里起身。踩塌的崩落台架在毒泥坑上，
## 提醒「雨后坟土不实」——是本关唯一的塌陷机关，也是中段战斗的舞台。
func _build_s1b(host: Node2D) -> void:
	room_box(host, 832, false, "", -32.0, Vector2(368.0, 528.0), Vector2.ZERO, false)
	touch_gate_west(host, "S1", "east")
	touch_gate_east(host, "S2", "west")
	# 湿土拖步：中心泥带减速，骸骨在泥里起身。
	force_zone(host, "GraveMireSludge", Rect2(272.0, FLOOR_Y - 20.0, 224.0, 20.0), "mud",
			Vector2.ZERO, {"drag": 0.40, "toxin_per_second": 6.0})
	toxin_pit(host, "RainGraveSludge", 368.0, 528.0, 32.0, "ground",
			Color(0.72, 1.0, 0.74))
	step(host, "GraveMireStep", Vector2(288.0, FLOOR_Y - 32.0), 80.0, "ground")
	collapsing(host, "GraveSodSlab", Vector2(368.0, FLOOR_Y - 32.0), 96.0, "ground",
			{"shake_time": 0.7, "respawn_time": 3.2})
	enemy(host, "RiseSkeletonA", "skeleton", Vector2(600.0, FLOOR_Y))
	enemy(host, "RiseSkeletonB", "skeleton", Vector2(744.0, FLOOR_Y))
	destructible(host, "MireBoneCache", &"scrap_heap", Vector2(660.0, FLOOR_Y))
	foliage(host, "tree_1_px", Vector2(120.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	foliage(host, "tree_2_px", Vector2(720.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "grave_cross", Vector2(216.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(568.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "statue", Vector2(608.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "balustrade", Vector2(640.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "rubble_dry", Vector2(336.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	guide_arrow(host, "ArrowMire", Vector2(752.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "墓群坡", true)


## S2B 断碑坡：雨夜落雷 + 积水毒洼。安全巢在坡脚，坡上雷电周期明牌，
## 奖励位（净毒护符）放在雷击树的另一侧，要求玩家读一次休止窗。
func _build_s2b(host: Node2D) -> void:
	room_box(host, 896, false, "", -32.0, Vector2(416.0, 544.0), Vector2.ZERO, false)
	var gw := touch_gate_west(host, "S2", "east")
	var ge := touch_gate_east(host, "S3", "west")
	nest(host, "BrokenSteleNest", 160.0, FLOOR_Y)
	toxin_pit(host, "StormPuddlePit", 416.0, 544.0, 32.0, "ground",
			Color(0.66, 0.98, 0.80))
	step(host, "SteleStepW", Vector2(304.0, FLOOR_Y - 32.0), 72.0, "ground")
	step(host, "SteleStepE", Vector2(432.0, FLOOR_Y - 32.0), 72.0, "ground")
	# 雷击树：周期冲击波，两次落点分列窄坡两侧，休止窗足够跑过。
	cyclic(host, "StormStrikeTree", Vector2(688.0, FLOOR_Y), "shock",
			{"rest_time": 2.6, "telegraph_time": 0.9, "active_time": 0.9, "phase": 0.1})
	# 中后期主章奖励位：净毒护符。
	reward(host, "StormWardRelic", Vector2(768.0, FLOOR_Y - 7.0),
			"equipment", "toxic_filter_talisman",
			EquipmentCatalog.toxic_filter_talisman().display_name)
	enemy(host, "StormScrapper", "scrapper", Vector2(608.0, FLOOR_Y))
	foliage(host, "tree_1_px", Vector2(112.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "grave_cross", Vector2(240.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "statue", Vector2(352.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "broken_machine", Vector2(576.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(648.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "rubble_dry", Vector2(744.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "stone_2", Vector2(816.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	guide_arrow(host, "ArrowBellGate", Vector2(864.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "钟楼门", true)


func _build_s2(host: Node2D) -> void:
	room_box(host, 928, false)
	var gw := touch_gate_west(host, "S1B", "east")
	var ge := touch_gate_east(host, "S2B", "west")
	step(host, "RainMoundW", Vector2(240.0, FLOOR_Y - 28.0), 96.0, "ground")
	step(host, "RainMoundE", Vector2(592.0, FLOOR_Y - 28.0), 96.0, "ground")
	step(host, "CryptRidgeCenter", Vector2(400.0, FLOOR_Y - 56.0), 128.0, "stone")
	force_zone(host, "RainBogCenter", Rect2(396.0, FLOOR_Y - 20.0, 136.0, 20.0), "mud",
			Vector2.ZERO, {"drag": 0.36, "toxin_per_second": 0.0})
	destructible(host, "GraveBlastUrn", &"blast_urn", Vector2(464.0, FLOOR_Y - 56.0))
	foliage(host, "tree_1_px", Vector2(140.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "balustrade", Vector2(280.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(372.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "stone_2", Vector2(448.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(512.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "rubble_dry", Vector2(564.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "statue", Vector2(660.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "balustrade", Vector2(744.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	foliage(host, "tree_2_px", Vector2(820.0, FLOOR_Y), 1.0, true, RAIN_TREE)

	var arr := guide_arrow(host, "ArrowTower", Vector2(844.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "钟楼门", false)
	var waves := [
		[
			{"kind": "skeleton", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "skeleton", "pos": Vector2(560.0, FLOOR_Y)},
			{"kind": "scrapper", "pos": Vector2(680.0, FLOOR_Y)},
		],
		[
			{"kind": "ghost", "pos": Vector2(320.0, FLOOR_Y - 60.0)},
			{"kind": "gear_shield", "pos": Vector2(500.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(640.0, FLOOR_Y - 28.0)},
		],
		[
			{"kind": "skeleton", "pos": Vector2(288.0, FLOOR_Y - 28.0)},
			{"kind": "gear_shield", "pos": Vector2(464.0, FLOOR_Y)},
			{"kind": "ghost", "pos": Vector2(620.0, FLOOR_Y - 64.0)},
			{"kind": "scrapper", "pos": Vector2(716.0, FLOOR_Y)},
		],
	]
	wave_arena(host, "RainSiegeArena", "S2", 64.0, 864.0, waves,
			"s4b_r2_wave_start", "s4b_r2_clear", {3: "s4b_r2_wave_3"}, [gw, ge], [arr])


func _build_s3(host: Node2D) -> void:
	room_box(host, 832, false)
	touch_gate_west(host, "S2B", "east")
	foliage(host, "tree_1_px", Vector2(148.0, FLOOR_Y), 1.0, true, RAIN_TREE)
	prop(host, "balustrade", Vector2(228.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "grave_cross", Vector2(276.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "door_arch", Vector2(360.0, FLOOR_Y), 1.0, RAIN_STONE, -3)
	prop(host, "rubble_dry", Vector2(448.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "broken_machine", Vector2(520.0, FLOOR_Y), 1.0, RAIN_STONE, -1)
	prop(host, "door_arch", Vector2(720.0, FLOOR_Y), 1.0, RAIN_STONE, -3)
	guide_arrow(host, "ArrowBellTower", Vector2(632.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "无舌钟楼", true)
	arch_gate(host, "ToStage05Gate", Vector2(720.0, FLOOR_Y), "无舌钟楼",
			"S1", "west", "stage05", "stage05", "stage04b")
