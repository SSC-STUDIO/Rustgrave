extends StageRoomBuilder
## 节点陆 · 无舌钟楼（4 房：S1 钟座前厅战 -> S2 钟井叛逆分岔[下铸钟厅 vs 逆攀钟顶] -> S3 熔炉长廊三波 -> S4 重锤首领Boss）


func _init() -> void:
	configure_stage("stage05", "belltower")


func room_ids() -> Array[String]:
	return ["S1", "S2", "S2B", "S3", "S4"]


func default_room() -> String:
	return "S1"


func boss_room() -> String:
	return "S4"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"S1":
			return Vector2(780.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			if spawn_tag == "top":
				return Vector2(464.0, FLOOR_Y - 112.0)
			if spawn_tag == "east":
				return Vector2(812.0, FLOOR_Y)
			return Vector2(88.0, FLOOR_Y)
		"S2B":
			return Vector2(844.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S3":
			return Vector2(812.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S4":
			return Vector2(92.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			GameEvents.voice_triggered.emit("s5_r1_enter", false)
		"S2":
			GameEvents.voice_triggered.emit("s5_r2_fork_guide", false)
		"S2B":
			GameEvents.voice_triggered.emit("s5_r2b_enter", false)
		"S4":
			if not StageRoomMemory.is_cleared(stage_id_val, "S4"):
				GameEvents.voice_triggered.emit("s5_r4_boss_intro", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			_build_s1(host)
		"S2":
			_build_s2(host)
		"S2B":
			_build_s2b(host)
		"S3":
			_build_s3(host)
		"S4":
			_build_s4(host)


const BELL_HD := "res://assets/env/authored/bell_suspended_hd.png"
const BELL_STONE := Color(0.84, 0.84, 0.88)
const BELL_BRONZE := Color(0.92, 0.88, 0.82)
const BELL_CHAIN := Color(0.68, 0.72, 0.78)
const BELL_TORCH := Color(1.0, 0.78, 0.50)


func _build_s1(host: Node2D) -> void:
	room_box(host, 864, true, "stone", -48.0)
	var ge := touch_gate_east(host, "S2", "west")
	nest(host, "BellBaseNest", 160.0, FLOOR_Y)
	step(host, "BellStepW", Vector2(304.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "BellStepE", Vector2(560.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "BelfryCrossbeam", Vector2(424.0, FLOOR_Y - 58.0), 112.0, "stone")
	pendulum(host, "BelfryClapper", Vector2(480.0, -16.0), 216.0,
			{"skin": "clapper", "swing_deg": 38.0, "period": 4.6, "phase": 0.25})
	prop(host, "column", Vector2(108.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(240.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(480.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(680.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(536.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_BRONZE)
	hanging(host, "chain", Vector2(352.0, -16.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(608.0, -16.0), BELL_CHAIN)
	torch(host, 204.0, FLOOR_Y, BELL_TORCH)
	torch(host, 732.0, FLOOR_Y, BELL_TORCH)

	var arr := guide_arrow(host, "ArrowShaft", Vector2(780.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "钟井", false)
	var waves := [
		[
			{"kind": "gear_shield", "pos": Vector2(440.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(608.0, FLOOR_Y - 72.0)},
		],
		[
			{"kind": "skeleton", "pos": Vector2(352.0, FLOOR_Y - 28.0)},
			{"kind": "spitter", "pos": Vector2(608.0, FLOOR_Y - 28.0)},
			{"kind": "scrapper", "pos": Vector2(500.0, FLOOR_Y)},
		],
	]
	wave_arena(host, "BellBaseArena", "S1", 224.0, 800.0, waves,
			"", "s5_r1_clear", {}, [ge], [arr])


func _build_s2(host: Node2D) -> void:
	# 叛逆分岔房：发光箭头强力引导向右下方铸钟厅（S3）；顶板留出竖井开口，逆攀阶梯+钩锁即闯入【无舌钟顶】（branch04）！
	room_box(host, 896, true, "stone", -144.0, Vector2.ZERO, Vector2(384.0, 160.0))
	touch_gate_west(host, "S1", "east")
	touch_gate_east(host, "S2B", "west")

	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "gargoyle", Vector2(256.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(464.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "gargoyle", Vector2(672.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(780.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "door_arch", Vector2(464.0, FLOOR_Y - 112.0), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(368.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, BELL_HD, Vector2(288.0, -112.0), BELL_BRONZE)
	hanging(host, "chain", Vector2(612.0, -112.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(704.0, -112.0), BELL_CHAIN)
	torch(host, 200.0, FLOOR_Y, BELL_TORCH)
	torch(host, 728.0, FLOOR_Y, BELL_TORCH)
	guide_arrow(host, "ArrowDownFoundry", Vector2(760.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "去铸钟厅", true)

	# 逆向攀登阶梯（每阶 <= 28px，连往顶板竖井口）
	step(host, "Climb1", Vector2(240.0, FLOOR_Y - 28.0), 80.0, "stone")
	step(host, "Climb2", Vector2(352.0, FLOOR_Y - 56.0), 80.0, "stone")
	step(host, "Climb3", Vector2(464.0, FLOOR_Y - 84.0), 80.0, "stone")
	step(host, "Climb4", Vector2(384.0, FLOOR_Y - 112.0), 160.0, "stone")
	hook(host, "SummitHook", Vector2(464.0, -116.0))

	disobedience_line(host, "SummitDisobey", Vector2(464.0, FLOOR_Y - 112.0), Vector2(112.0, 56.0),
			"branch04", PackedStringArray(["s5_r2_disobey_up"]))
	arch_gate(host, "SummitGate", Vector2(464.0, FLOOR_Y - 112.0), "逆攀无舌钟顶",
			"B1", "west", "branch04", "branch04")


## S2B 断梯风廊：钟井侧壁的风道。两段会塌的断梯架在废料深槽上，
## 逆风把骑士往回推——读准阵风间隔再跳，是本关唯一的「节奏型」通过考验。
func _build_s2b(host: Node2D) -> void:
	room_box(host, 896, true, "stone", -96.0, Vector2(352.0, 544.0), Vector2.ZERO, false)
	touch_gate_west(host, "S2", "east")
	touch_gate_east(host, "S3", "west")
	# 中段安全巢：从钟井到铸钟长廊之间不再一口气跑完。
	nest(host, "BrokenStairNest", 160.0, FLOOR_Y)
	# 深槽兜底台（32px 深，掉下去能跳回地面，不会软锁）。
	platform(host, "BrokenStairPitBed", Vector2(352.0, FLOOR_Y + 32.0), Vector2(192.0, 48.0), "stone", false, false)
	# 两段崩落断梯：288 高，踩上 0.7s 后塌，3 秒后长回。
	collapsing(host, "BrokenStairA", Vector2(352.0, FLOOR_Y - 32.0), 96.0, "stone",
			{"shake_time": 0.7, "respawn_time": 3.0})
	collapsing(host, "BrokenStairB", Vector2(480.0, FLOOR_Y - 32.0), 64.0, "stone",
			{"shake_time": 0.7, "respawn_time": 3.0})
	# 逆风：阵风周期把骑士往西推，不能靠站定等断梯。
	force_zone(host, "BrokenStairGale", Rect2(272.0, FLOOR_Y - 136.0, 384.0, 128.0), "wind",
			Vector2(-46.0, 0.0), {"gust_period": 4.8, "gust_duty": 0.55})
	enemy(host, "GaleFlyingDemon", "flying_demon", Vector2(664.0, FLOOR_Y - 76.0))
	destructible(host, "GaleSupplyUrn", &"rust_urn", Vector2(704.0, FLOOR_Y))
	prop(host, "column", Vector2(112.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "gargoyle", Vector2(752.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(816.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(256.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	prop(host, "rubble_dry", Vector2(624.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, "chain", Vector2(228.0, -64.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(576.0, -64.0), BELL_CHAIN)
	torch(host, 208.0, FLOOR_Y, BELL_TORCH)
	torch(host, 640.0, FLOOR_Y, BELL_TORCH)
	guide_arrow(host, "ArrowBrokenStair", Vector2(820.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "断梯", true)


func _build_s3(host: Node2D) -> void:
	room_box(host, 896, true, "stone", -48.0)
	var gw := touch_gate_west(host, "S2B", "east")
	var ge := touch_gate_east(host, "S4", "west")
	nest(host, "FoundryPreBossNest", 160.0, FLOOR_Y)
	step(host, "LadlePlatform", Vector2(448.0, FLOOR_Y - 28.0), 112.0, "stone")
	step(host, "FoundryLoftW", Vector2(288.0, FLOOR_Y - 58.0), 112.0, "stone")
	step(host, "FoundryLoftE", Vector2(608.0, FLOOR_Y - 58.0), 112.0, "stone")
	pendulum(host, "FoundryCorridorClapper", Vector2(504.0, -16.0), 228.0,
			{"skin": "clapper", "swing_deg": 40.0, "period": 4.4, "phase": 0.0})
	destructible(host, "FoundrySupplyUrn", &"rust_urn", Vector2(664.0, FLOOR_Y - 58.0))
	prop(host, "column", Vector2(116.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(364.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(504.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "gargoyle", Vector2(624.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(744.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(268.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, "chain", Vector2(308.0, -16.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(660.0, -16.0), BELL_CHAIN)
	torch(host, 320.0, FLOOR_Y, BELL_TORCH)
	torch(host, 640.0, FLOOR_Y, BELL_TORCH)

	var arr := guide_arrow(host, "ArrowFounder", Vector2(812.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "重锤首领", false)
	var waves := [
		[
			{"kind": "scrapper", "pos": Vector2(380.0, FLOOR_Y)},
			{"kind": "fire_skull", "pos": Vector2(580.0, FLOOR_Y - 64.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(620.0, FLOOR_Y)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(420.0, FLOOR_Y)},
			{"kind": "fire_skull", "pos": Vector2(540.0, FLOOR_Y - 68.0)},
			{"kind": "scrapper", "pos": Vector2(680.0, FLOOR_Y)},
		],
	]
	wave_arena(host, "FoundryCorridorArena", "S3", 224.0, 832.0, waves,
			"s5_r3_wave_start", "", {}, [gw, ge], [arr])


func _build_s4(host: Node2D) -> void:
	room_box(host, 960, true, "stone", -48.0)
	var gw := touch_gate_west(host, "S3", "east")
	var out_gate := arch_gate(host, "ToStage06Gate", Vector2(864.0, FLOOR_Y), "熔渣城墙",
			"S1", "west", "stage06", "stage06", "stage05", "founder_dead", "铸钟炉闸锁死")
	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(248.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(348.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "altar", Vector2(480.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(612.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(712.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "door_arch", Vector2(864.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(392.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_BRONZE)
	hanging(host, "chain", Vector2(360.0, -16.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(600.0, -16.0), BELL_CHAIN)
	torch(host, 224.0, FLOOR_Y, BELL_TORCH)
	torch(host, 736.0, FLOOR_Y, BELL_TORCH)
	var arr := guide_arrow(host, "ArrowRamparts", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "熔渣城墙", false)
	stage_boss(host, "S4", "BellFounder", "bell_founder", Vector2(640.0, FLOOR_Y),
			64.0, 896.0, [gw, out_gate], [arr], "founder_dead", "s5_r4_boss_down")
