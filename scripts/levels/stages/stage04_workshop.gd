extends StageRoomBuilder
## 节点肆 · 切槽工坊（3 房：S1 切槽铁台+驻足拆穿 -> S2 冷却三波连战 -> S3 运渣雨廊出口）


func _init() -> void:
	configure_stage("stage04", "industrial")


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
			return Vector2(912.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			return Vector2(836.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S3":
			return Vector2(88.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			GameEvents.voice_triggered.emit("s4_r1_enter", false)
		"S1B":
			GameEvents.voice_triggered.emit("s4_r1b_enter", false)
		"S2B":
			GameEvents.voice_triggered.emit("s4_r2b_enter", false)
		"S3":
			GameEvents.voice_triggered.emit("s4_r3_exit", false)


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


const IRON_ARCH_HD := "res://assets/env/authored/iron_arch.png"
const PIPE_VALVE_HD := "res://assets/env/authored/pipe_valve_hd.png"
const RUBBLE_HD := "res://assets/env/authored/rubble_stone_hd.png"
const CHAIN_HD := "res://assets/env/authored/chain_hd.png"
const SHOP_STEEL := Color(0.84, 0.86, 0.90)
const SHOP_TORCH := Color(1.0, 0.72, 0.42)


func _build_s1(host: Node2D) -> void:
	room_box(host, 768, true, "iron", -48.0)
	nest(host, "WorkshopNest", 176.0, FLOOR_Y)
	step(host, "SlottingBench", Vector2(368.0, FLOOR_Y - 24.0), 112.0, "iron_float")
	conveyor(host, "SlottingGantryBelt", Vector2(516.0, FLOOR_Y - 56.0), 128.0, 34.0,
			"iron_float", {"flip_period": 4.2}, 16.0)
	cyclic(host, "WorkshopSteamA", Vector2(288.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.2, "telegraph_time": 0.75, "active_time": 0.55})
	reward(host, "BenchRelic", Vector2(424.0, FLOOR_Y - 24.0) - Vector2(0.0, 7.0),
			"equipment", "bone_amulet", EquipmentCatalog.bone_amulet().display_name)
	prop(host, IRON_ARCH_HD, Vector2(136.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, IRON_ARCH_HD, Vector2(656.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "broken_machine", Vector2(304.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "pipe_valve", Vector2(544.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "life_remains", Vector2(616.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(244.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(220.0, -16.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(484.0, -16.0), SHOP_STEEL)
	torch(host, 240.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 608.0, FLOOR_Y, SHOP_TORCH)

	disobedience_linger(host, "BenchLinger", "", PackedStringArray(["s4_r1_linger"]), 5.5)
	guide_arrow(host, "ArrowQuench", Vector2(680.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "吊台井", true)
	touch_gate_east(host, "S1B", "west")


## S1B 吊台井：传送带工位之后的第一座竖井。横向吊台载人跨过冷却废液，
## 蒸汽喷口守在登台口，逼玩家读一次周期机关的休止窗。
func _build_s1b(host: Node2D) -> void:
	room_box(host, 832, true, "iron", -80.0, Vector2(368.0, 560.0), Vector2.ZERO, false)
	touch_gate_west(host, "S1", "east")
	touch_gate_east(host, "S2", "west")
	nest(host, "HoistNest", 160.0, FLOOR_Y)
	# 吊台：起点 288（比地面高 32）横向移动 176px，正好把 368..560 的废液坑架过去。
	lift(host, "SlotHoist", Vector2(352.0, FLOOR_Y - 32.0), Vector2(176.0, 0.0), 5.2, 64.0, 0.0, -64.0)
	toxin_pit(host, "QuenchWastePit", 368.0, 560.0, 32.0, "iron")
	cyclic(host, "SlotSteamVent", Vector2(296.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55})
	destructible(host, "HoistEmberCache", &"ember_cache", Vector2(640.0, FLOOR_Y))
	prop(host, IRON_ARCH_HD, Vector2(112.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, IRON_ARCH_HD, Vector2(776.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "broken_machine", Vector2(224.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "pipe_valve", Vector2(616.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(728.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "fire_vent", Vector2(264.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(200.0, -48.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(432.0, -48.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(676.0, -48.0), SHOP_STEEL)
	torch(host, 208.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 648.0, FLOOR_Y, SHOP_TORCH)
	guide_arrow(host, "ArrowHoist", Vector2(760.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "吊台井", true)


## S2B 废料场：齿轮台 + 崩落台跨过酸洗槽；地面骸骨守着拆料残堆。
func _build_s2b(host: Node2D) -> void:
	room_box(host, 960, true, "iron", -96.0, Vector2(432.0, 592.0), Vector2.ZERO, false)
	var gw := touch_gate_west(host, "S2", "east")
	var ge := touch_gate_east(host, "S3", "west")
	# 废料场安全巢：S2 三波冷却连战之后、章节出口之前。
	nest(host, "ScrapYardNest", 160.0, FLOOR_Y)
	# 主路：垫台(288) → 崩落台(272) → 吊灯齿轮台(256) → 东岸。
	step(host, "ScrapApproach", Vector2(352.0, FLOOR_Y - 32.0), 96.0, "iron_float")
	collapsing(host, "ScrapCollapse", Vector2(448.0, FLOOR_Y - 48.0), 80.0, "iron_float",
			{"shake_time": 0.8, "respawn_time": 3.0})
	gear(host, "ScrapGear", Vector2(560.0, FLOOR_Y - 64.0), 16.0)
	toxin_pit(host, "PicklingTrough", 432.0, 592.0, 32.0, "iron")
	# 敌人：西岸骸骨、东岸清道夫，读得懂「先清场再踩崩落台」。
	enemy(host, "ScrapSkeleton", "skeleton", Vector2(320.0, FLOOR_Y))
	enemy(host, "ScrapScrapper", "scrapper", Vector2(712.0, FLOOR_Y))
	destructible(host, "ScrapBlastUrn", &"blast_urn", Vector2(784.0, FLOOR_Y))
	prop(host, IRON_ARCH_HD, Vector2(136.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "girder_r", Vector2(704.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "broken_machine", Vector2(664.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "pipe_valve", Vector2(840.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(272.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(232.0, -64.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(560.0, -64.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(824.0, -64.0), SHOP_STEEL)
	torch(host, 200.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 664.0, FLOOR_Y, SHOP_TORCH)
	# 出口引导：S2B 不做封门波次，保留「喘息→出口」的第四拍。
	guide_arrow(host, "ArrowRainGate", Vector2(904.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "雨廊出口", true)


func _build_s2(host: Node2D) -> void:
	room_box(host, 928, true, "iron", -48.0)
	var gw := touch_gate_west(host, "S1B", "east")
	var ge := touch_gate_east(host, "S2B", "west")
	step(host, "GantryWest", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "iron_float")
	step(host, "GantryEast", Vector2(608.0, FLOOR_Y - 28.0), 96.0, "iron_float")
	conveyor(host, "QuenchUpperBelt", Vector2(368.0, FLOOR_Y - 60.0), 192.0, 38.0,
			"iron_float", {"flip_period": 5.0}, 16.0)
	cyclic(host, "QuenchSteamW", Vector2(360.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55, "phase": 0.0})
	cyclic(host, "QuenchSteamE", Vector2(568.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55, "phase": 0.5})
	destructible(host, "QuenchBlastUrn", &"blast_urn", Vector2(464.0, FLOOR_Y))
	prop(host, IRON_ARCH_HD, Vector2(148.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, IRON_ARCH_HD, Vector2(780.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "broken_machine", Vector2(264.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "beam_bolts", Vector2(464.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "fire_vent", Vector2(352.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "fire_vent", Vector2(576.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "pipe_valve", Vector2(672.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(464.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(300.0, -16.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(628.0, -16.0), SHOP_STEEL)
	torch(host, 212.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 464.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 716.0, FLOOR_Y, SHOP_TORCH)

	var arr := guide_arrow(host, "ArrowOut", Vector2(840.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "出车间", false)
	var waves := [
		[
			{"kind": "scrapper", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(580.0, FLOOR_Y)},
		],
		[
			{"kind": "spitter", "pos": Vector2(272.0, FLOOR_Y - 28.0)},
			{"kind": "scrapper", "pos": Vector2(480.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(656.0, FLOOR_Y - 28.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(560.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(464.0, FLOOR_Y - 76.0)},
		],
	]
	wave_arena(host, "QuenchLineArena", "S2", 64.0, 864.0, waves,
			"s4_r2_wave_start", "s4_r2_clear", {2: "s4_r2_wave_2"}, [gw, ge], [arr])


func _build_s3(host: Node2D) -> void:
	room_box(host, 672, true, "iron", -48.0)
	touch_gate_west(host, "S2B", "east")
	prop(host, IRON_ARCH_HD, Vector2(164.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, IRON_ARCH_HD, Vector2(576.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "girder_r", Vector2(256.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, PIPE_VALVE_HD, Vector2(320.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "fence", Vector2(384.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(212.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(296.0, -16.0), SHOP_STEEL)
	hanging(host, CHAIN_HD, Vector2(480.0, -16.0), SHOP_STEEL)
	torch(host, 196.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 496.0, FLOOR_Y, SHOP_TORCH)
	destructible(host, "ExitCrate", &"crate", Vector2(448.0, FLOOR_Y))
	guide_arrow(host, "ArrowRain", Vector2(500.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "夜雨锻冢", true)
	arch_gate(host, "ToStage04bGate", Vector2(576.0, FLOOR_Y), "夜雨锻冢",
			"S1", "west", "stage04b", "stage04b", "stage04")
