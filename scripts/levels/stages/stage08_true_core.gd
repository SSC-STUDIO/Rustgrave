extends StageRoomBuilder
## 终章区域：保留房间、战斗、交互与过场触发框架，剧情待定。


func _init() -> void:
	configure_stage("stage08_true", "forge_core")


func room_ids() -> Array[String]:
	return ["T1", "T2", "T2B", "T3", "T4"]


func default_room() -> String:
	return "T1"


func boss_room() -> String:
	return "T4"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"T1":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"T2":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"T2B":
			return Vector2(816.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"T3":
			return Vector2(844.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"T4":
			return Vector2(96.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"T1":
			GameEvents.voice_triggered.emit("s8_r1_enter", false)
			GameEvents.voice_triggered.emit("s8_r1_true_reply", false)
		"T2":
			GameEvents.voice_triggered.emit("s8_r2_nightmare_bow", false)
		"T2B":
			GameEvents.voice_triggered.emit("s8_r2b_enter", false)
		"T4":
			if not StageRoomMemory.is_cleared(stage_id_val, "T4"):
				GameEvents.voice_triggered.emit("s8_r4_boss_intro", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"T1":
			_build_t1(host)
		"T2":
			_build_t2(host)
		"T2B":
			_build_t2b(host)
		"T3":
			_build_t3(host)
		"T4":
			_build_t4(host)


const DOOR_ARCH_HD := "res://assets/env/authored/door_arch_hd.png"
const CORE_STONE := Color(0.96, 0.84, 0.78)
const CORE_TORCH := Color(1.0, 0.64, 0.30)
const MERCY_TORCH := Color(0.84, 0.90, 1.0)
const BOWING_NIGHTMARE := preload("res://scripts/world/bowing_nightmare.gd")


func _build_t1(host: Node2D) -> void:
	room_box(host, 768, true, "basalt", -48.0)
	step(host, "CoreBypassW", Vector2(248.0, FLOOR_Y - 30.0), 64.0, "basalt_float")
	step(host, "CoreBypassTop", Vector2(368.0, FLOOR_Y - 60.0), 128.0, "basalt_float")
	cyclic(host, "CoreSlagVentA", Vector2(332.0, FLOOR_Y), "slag",
			{"reach": 46.0, "rest_time": 2.2, "telegraph_time": 0.75, "active_time": 0.55, "phase": 0.0})
	cyclic(host, "CoreSlagVentB", Vector2(520.0, FLOOR_Y), "slag",
			{"reach": 46.0, "rest_time": 2.2, "telegraph_time": 0.75, "active_time": 0.55, "phase": 0.5})
	destructible(host, "CoreEntryCache", &"ember_cache", Vector2(432.0, FLOOR_Y - 60.0))
	prop(host, "column", Vector2(136.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "pipe_valve", Vector2(208.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "broken_machine", Vector2(280.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "rubble_dry", Vector2(336.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "warning_plate", Vector2(384.0, FLOOR_Y))
	prop(host, "skull_column", Vector2(448.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(512.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(664.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	hanging(host, "chain", Vector2(264.0, -16.0), CORE_STONE)
	hanging(host, "chain", Vector2(568.0, -16.0), CORE_STONE)
	torch(host, 224.0, FLOOR_Y, CORE_TORCH)
	torch(host, 608.0, FLOOR_Y, CORE_TORCH)
	touch_gate_east(host, "T2", "west")


func _build_t2(host: Node2D) -> void:
	# 非敌对战马演出物位于存档点附近。
	room_box(host, 768, true, "basalt", -48.0)
	touch_gate_west(host, "T1", "east")
	nest(host, "TrueCoreNest", 224.0, FLOOR_Y)
	prop(host, "column", Vector2(128.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(308.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(364.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "altar", Vector2(432.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(560.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(668.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	hanging(host, "chain", Vector2(368.0, -16.0), CORE_STONE)
	hanging(host, "chain", Vector2(520.0, -16.0), CORE_STONE)
	# 伏拜的战马首领：original_nightmare/rest 的 6 帧慢速循环（非敌对、不判定）。
	# 使用循环动画代替静态首帧。
	var bowing := BOWING_NIGHTMARE.new()
	bowing.name = "BowingNightmare"
	bowing.position = Vector2(456.0, FLOOR_Y)
	decor_layer(host).add_child(bowing)
	torch(host, 320.0, FLOOR_Y, MERCY_TORCH)
	torch(host, 576.0, FLOOR_Y, CORE_TORCH)
	touch_gate_east(host, "T2B", "west")


## T2B 魂流桥：铸模腔外最后一段魂流。链吊台横渡，齿轮台摸高，
## 是进入禁卫回廊前唯一的补血点与喘息空间。
func _build_t2b(host: Node2D) -> void:
	room_box(host, 896, true, "basalt", -96.0, Vector2(384.0, 608.0), Vector2.ZERO, false)
	touch_gate_west(host, "T2", "east")
	touch_gate_east(host, "T3", "west")
	nest(host, "SoulFlowNest", 160.0, FLOOR_Y)
	# 魂流桥：吊台横渡 224px 的魂流裂口，掉下去有 32px 兜底台可爬回。
	platform(host, "SoulFlowBed", Vector2(384.0, FLOOR_Y + 32.0), Vector2(224.0, 48.0), "basalt", false, false)
	lift(host, "SoulFlowFerry", Vector2(368.0, FLOOR_Y - 32.0), Vector2(208.0, 0.0), 6.0, 64.0, 0.0, -16.0)
	# 支路齿轮台：从吊台终点再上一层，拆魂流边的余温箱。
	gear(host, "SoulFlowGear", Vector2(680.0, FLOOR_Y - 64.0), 16.0)
	step(host, "SoulFlowShelf", Vector2(720.0, FLOOR_Y - 80.0), 96.0, "basalt_float")
	destructible(host, "SoulFlowCache", &"ember_cache", Vector2(768.0, FLOOR_Y - 80.0))
	enemy(host, "SoulFlowGhost", "ghost", Vector2(736.0, FLOOR_Y - 64.0))
	prop(host, "column", Vector2(112.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "skull_column", Vector2(352.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(656.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(288.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "rubble_dry", Vector2(632.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	hanging(host, "chain", Vector2(232.0, -64.0), CORE_STONE)
	hanging(host, "chain", Vector2(560.0, -64.0), CORE_STONE)
	torch(host, 208.0, FLOOR_Y, CORE_TORCH)
	torch(host, 640.0, FLOOR_Y, CORE_TORCH)
	guide_arrow(host, "ArrowPraetorian", Vector2(820.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "禁卫回廊", true)


func _build_t3(host: Node2D) -> void:
	room_box(host, 928, true, "basalt", -48.0)
	var gw := touch_gate_west(host, "T2B", "east")
	var ge := touch_gate_east(host, "T4", "west")
	step(host, "CoreStepW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "basalt_float")
	step(host, "CoreStepE", Vector2(608.0, FLOOR_Y - 28.0), 96.0, "basalt_float")
	step(host, "CoreHighDeck", Vector2(384.0, FLOOR_Y - 58.0), 160.0, "basalt_float")
	hook(host, "CoreArenaHook", Vector2(464.0, FLOOR_Y - 124.0))
	pendulum(host, "CoreForgeMace", Vector2(464.0, -16.0), 208.0,
			{"skin": "mace", "swing_deg": 38.0, "period": 4.4, "phase": 0.25})
	destructible(host, "CoreBlastUrn", &"blast_urn", Vector2(464.0, FLOOR_Y - 58.0))
	prop(host, "column", Vector2(140.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "pipe_valve", Vector2(284.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "fire_vent", Vector2(352.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "rubble_dry", Vector2(404.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "skull_column", Vector2(464.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(524.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "fire_vent", Vector2(576.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "pipe_valve", Vector2(644.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "column", Vector2(788.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	hanging(host, "chain", Vector2(308.0, -16.0), CORE_STONE)
	hanging(host, "chain", Vector2(620.0, -16.0), CORE_STONE)
	torch(host, 204.0, FLOOR_Y, CORE_TORCH)
	torch(host, 724.0, FLOOR_Y, CORE_TORCH)

	var waves := [
		[
			{"kind": "gear_shield", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(580.0, FLOOR_Y)},
		],
		[
			{"kind": "spitter", "pos": Vector2(272.0, FLOOR_Y - 28.0)},
			{"kind": "fire_skull", "pos": Vector2(464.0, FLOOR_Y - 68.0)},
			{"kind": "spitter", "pos": Vector2(656.0, FLOOR_Y - 28.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "scrapper", "pos": Vector2(480.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(600.0, FLOOR_Y - 76.0)},
		],
	]
	wave_arena(host, "PraetorianGauntlet", "T3", 64.0, 864.0, waves,
			"s8_r3_wave_start", "s8_r3_clear", {}, [gw, ge], [])


func _build_t4(host: Node2D) -> void:
	room_box(host, 960, true, "basalt", -64.0)
	var gw := touch_gate_west(host, "T3", "east")
	step(host, "BossFlankW", Vector2(144.0, FLOOR_Y - 32.0), 80.0, "basalt_float")
	step(host, "BossFlankE", Vector2(736.0, FLOOR_Y - 32.0), 80.0, "basalt_float")
	prop(host, "column", Vector2(132.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(240.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(304.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "skull_column", Vector2(360.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(480.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "skull_column", Vector2(600.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(660.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "column", Vector2(720.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, DOOR_ARCH_HD, Vector2(840.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	hanging(host, "chain", Vector2(300.0, -32.0), CORE_STONE)
	hanging(host, "chain", Vector2(480.0, -32.0), CORE_STONE)
	hanging(host, "chain", Vector2(660.0, -32.0), CORE_STONE)
	torch(host, 192.0, FLOOR_Y, CORE_TORCH)
	torch(host, 768.0, FLOOR_Y, CORE_TORCH)

	var dawn_door := ending_door(host, 840.0, "终章出口", "furnace_mother_dead",
			false, "true_break", FLOOR_Y, "机械首领仍在运转")
	stage_boss(host, "T4", "FurnaceMother", "furnace_mother", Vector2(560.0, FLOOR_Y),
			64.0, 896.0, [gw, dawn_door], [], "furnace_mother_dead", "")
