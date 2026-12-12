extends StageRoomBuilder
## 支线裂·贰 · 灰铁弃槽（3 房：B1 未涂装灰铁底槽 -> B2 三波清道夫围剿 -> B3 收集物·贰）


func _init() -> void:
	configure_stage("branch02", "industrial")


func room_ids() -> Array[String]:
	return ["B1", "B2", "B3"]


func default_room() -> String:
	return "B1"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"B1":
			if spawn_tag == "top":
				return Vector2(220.0, FLOOR_Y - 64.0)
			if spawn_tag == "east":
				return Vector2(668.0, FLOOR_Y)
			return Vector2(96.0, FLOOR_Y)
		"B2":
			return Vector2(812.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"B3":
			return Vector2(88.0, FLOOR_Y)
	return Vector2(96.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			GameEvents.voice_triggered.emit("b2_r1_enter", false)
		"B3":
			GameEvents.voice_triggered.emit("b2_r3_terminal", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			_build_b1(host)
		"B2":
			_build_b2(host)
		"B3":
			_build_b3(host)


const IRON_ARCH_HD := "res://assets/env/authored/iron_arch.png"
const PRESS_HD := "res://assets/env/authored/press_machine.png"
const SMELTER_HD := "res://assets/env/authored/smelter.png"
const ORE_CART_HD := "res://assets/env/authored/ore_cart.png"
const COFFIN_HD := "res://assets/env/authored/coffin_rack.png"
const PIPE_VALVE_HD := "res://assets/env/authored/pipe_valve_hd.png"
const RUBBLE_HD := "res://assets/env/authored/rubble_stone_hd.png"
const CHAIN_HD := "res://assets/env/authored/chain_hd.png"
const PIT_STEEL := Color(0.76, 0.84, 0.88)


func _build_b1(host: Node2D) -> void:
	room_box(host, 768, true, "iron", -48.0)
	arch_gate(host, "BackToConduit", Vector2(72.0, FLOOR_Y), "爬回排渣桥",
			"S4", "west", "stage02")
	# 支线第一间给一个巢：B2 三波围剿前能存档，死了不用从主章重走。
	nest(host, "DiscardEntryNest", 176.0, FLOOR_Y)
	guide_arrow(host, "ArrowDiscardDeep", Vector2(224.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "深入弃槽", true)
	conveyor(host, "DiscardBelt", Vector2(288.0, FLOOR_Y - 32.0), 160.0, -34.0,
			"iron_float", {"flip_period": 0.0}, 16.0)
	step(host, "DiscardHighShelf", Vector2(496.0, FLOOR_Y - 60.0), 112.0, "iron_float")
	destructible(host, "DiscardEmberCache", &"ember_cache", Vector2(552.0, FLOOR_Y - 60.0))
	prop(host, IRON_ARCH_HD, Vector2(180.0, FLOOR_Y), 1.0, PIT_STEEL, -3)
	prop(host, PIPE_VALVE_HD, Vector2(260.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, PRESS_HD, Vector2(440.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(352.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, "warning_plate", Vector2(580.0, FLOOR_Y))
	prop(host, ORE_CART_HD, Vector2(672.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(220.0, -16.0), PIT_STEEL)
	hanging(host, CHAIN_HD, Vector2(544.0, -16.0), PIT_STEEL)
	torch(host, 184.0, FLOOR_Y, Color(0.68, 0.86, 0.92))
	torch(host, 628.0, FLOOR_Y, Color(0.96, 0.68, 0.36))
	destructible(host, "ScrapCrateA", &"crate", Vector2(520.0, FLOOR_Y))
	touch_gate_east(host, "B2", "west")


func _build_b2(host: Node2D) -> void:
	room_box(host, 896, true, "iron", -48.0)
	var gw := touch_gate_west(host, "B1", "east")
	var ge := touch_gate_east(host, "B3", "west")
	step(host, "TroughLedgeW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "iron_float")
	step(host, "TroughLedgeE", Vector2(576.0, FLOOR_Y - 28.0), 96.0, "iron_float")
	lift(host, "DiscardHoist", Vector2(416.0, FLOOR_Y - 64.0), Vector2(0.0, -48.0), 5.2, 64.0, 0.0, -16.0)
	cyclic(host, "DiscardSteam", Vector2(448.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55})
	prop(host, IRON_ARCH_HD, Vector2(156.0, FLOOR_Y), 1.0, PIT_STEEL, -3)
	prop(host, IRON_ARCH_HD, Vector2(740.0, FLOOR_Y), 1.0, PIT_STEEL, -3)
	prop(host, PIPE_VALVE_HD, Vector2(448.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, SMELTER_HD, Vector2(320.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, SMELTER_HD, Vector2(580.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(448.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(272.0, -16.0), PIT_STEEL)
	hanging(host, CHAIN_HD, Vector2(624.0, -16.0), PIT_STEEL)
	torch(host, 448.0, FLOOR_Y, Color(0.96, 0.66, 0.34))

	var waves := [
		[
			{"kind": "scrapper", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "scrapper", "pos": Vector2(580.0, FLOOR_Y)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(320.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(624.0, FLOOR_Y - 28.0)},
		],
		[
			{"kind": "scrapper", "pos": Vector2(260.0, FLOOR_Y - 28.0)},
			{"kind": "gear_shield", "pos": Vector2(480.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(640.0, FLOOR_Y - 72.0)},
		],
	]
	wave_arena(host, "ScavengerLockdown", "B2", 64.0, 832.0, waves,
			"b2_r2_ambush", "b2_r2_clear", {2: "b2_r2_wave_2"}, [gw, ge], [])


func _build_b3(host: Node2D) -> void:
	room_box(host, 672, true, "iron", -32.0)
	touch_gate_west(host, "B2", "east")
	prop(host, IRON_ARCH_HD, Vector2(464.0, FLOOR_Y), 1.0, PIT_STEEL, -3)
	prop(host, COFFIN_HD, Vector2(180.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, PRESS_HD, Vector2(344.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	prop(host, RUBBLE_HD, Vector2(260.0, FLOOR_Y), 1.0, PIT_STEEL, -1)
	hanging(host, CHAIN_HD, Vector2(304.0, 0.0), PIT_STEEL)
	hanging(host, CHAIN_HD, Vector2(520.0, 0.0), PIT_STEEL)
	torch(host, 200.0, FLOOR_Y, Color(0.68, 0.86, 0.92))
	torch(host, 536.0, FLOOR_Y, Color(0.96, 0.68, 0.36))
	truth_terminal(host, "TruthFragment2", Vector2(464.0, FLOOR_Y), "truth_2", "branch02")
	# 支线深处的旧兵遗物：铁刃（R2 支线奖励位，不再是空手出支线）。
	reward(host, "DiscardBladeRelic", Vector2(232.0, FLOOR_Y - 7.0),
			"equipment", "iron_blade", EquipmentCatalog.iron_blade().display_name)
	guide_arrow(host, "ArrowBackConduit", Vector2(496.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "爬回水渠", true)
	# 回程修正：B3 不再直接跳到 stage02/S5 绕开 S4 高桥，而是回到 S4 东侧桥面。
	arch_gate(host, "ExitToConduit", Vector2(576.0, FLOOR_Y), "返回前一区域",
			"S4", "east", "stage02", "", "branch02")
