extends StageRoomBuilder
## 水渠场景（6 房：S1 竖井入水 -> S2 苔水双波 -> S3 钟形首领Boss+系核 -> S4 钩锁上桥/排渣深井分岔 -> S5 盾桥围城 -> S6 绞盘首领Boss）


func _init() -> void:
	configure_stage("stage02", "undercroft")


func room_ids() -> Array[String]:
	return ["S1", "S1B", "S2", "S3", "S4", "S5", "S6"]


func default_room() -> String:
	return "S1"


func boss_room() -> String:
	return "S6"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"S1":
			return Vector2(672.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S1B":
			return Vector2(704.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			return Vector2(784.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S3":
			return Vector2(876.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S4":
			if spawn_tag == "east":
				return Vector2(820.0, FLOOR_Y - 56.0)
			return Vector2(88.0, FLOOR_Y)
		"S5":
			return Vector2(796.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S6":
			return Vector2(92.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			GameEvents.voice_triggered.emit("s2_r1_enter", false)
		"S1B":
			GameEvents.voice_triggered.emit("s2_r1b_enter", false)
		"S3":
			if not StageRoomMemory.is_cleared(stage_id_val, "S3"):
				GameEvents.voice_triggered.emit("s2_r3_boss_intro", false)
		"S4":
			GameEvents.voice_triggered.emit("s2_r4_fork_guide", false)
		"S6":
			if not StageRoomMemory.is_cleared(stage_id_val, "S6"):
				GameEvents.voice_triggered.emit("s2_r6_boss_intro", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			_build_s1(host)
		"S1B":
			_build_s1b(host)
		"S2":
			_build_s2(host)
		"S3":
			_build_s3(host)
		"S4":
			_build_s4(host)
		"S5":
			_build_s5(host)
		"S6":
			_build_s6(host)


const BELL_HD := "res://assets/env/authored/bell_suspended_hd.png"
const DOOR_ARCH_HD := "res://assets/env/authored/door_arch_hd.png"
const RUBBLE_HD := "res://assets/env/authored/rubble_stone_hd.png"
const AQUA_TINT := Color(0.74, 0.88, 0.84)
const VINE_TINT := Color(0.82, 0.94, 0.86, 0.95)
const BELL_TINT := Color(0.76, 0.88, 0.84)


func _build_s1(host: Node2D) -> void:
	room_box(host, 768, true, "moss", -32.0, Vector2(360.0, 488.0), Vector2.ZERO, false)
	nest(host, "ConduitEntryNest", 192.0, FLOOR_Y)
	toxin_pit(host, "DripPit", 360.0, 488.0, 32.0, "moss")
	step(host, "DripStep", Vector2(392.0, FLOOR_Y - 28.0), 64.0, "moss_float")
	force_zone(host, "ConduitCurrent", Rect2(352.0, FLOOR_Y - 92.0, 144.0, 64.0), "water",
			Vector2(42.0, 0.0), {"gust_period": 5.2, "gust_duty": 0.55})
	step(host, "ConduitShelfE", Vector2(560.0, FLOOR_Y - 32.0), 80.0, "moss_float")
	destructible(host, "EntryBramble", &"bramble_knot", Vector2(600.0, FLOOR_Y - 32.0))
	prop(host, "arch", Vector2(280.0, FLOOR_Y))
	prop(host, "pipe_valve", Vector2(576.0, FLOOR_Y))
	prop(host, RUBBLE_HD, Vector2(676.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "vine", Vector2(152.0, 0.0), VINE_TINT)
	hanging(host, "vine", Vector2(332.0, 0.0), VINE_TINT)
	hanging(host, "chain", Vector2(520.0, 0.0), AQUA_TINT)
	torch(host, 220.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 640.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	guide_arrow(host, "ArrowEast", Vector2(676.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "压板闸", true)
	touch_gate_east(host, "S1B", "west")


## S1B 压板闸：水渠中段的水闸控制室。踩下石板 → 铁闸升起 → 东侧放行；
## 高台锈门后藏一个可破坏余温箱（热锻可从 stage01 窑核取得，主线不额外卡能力）。
func _build_s1b(host: Node2D) -> void:
	room_box(host, 832, true, "moss", -64.0)
	touch_gate_west(host, "S1", "east")
	touch_gate_east(host, "S2", "west")
	# 中段存档巢：S1 到 S2 的第一段水渠不再一口气跑完。
	nest(host, "SluiceGateNest", 160.0, FLOOR_Y)
	# 压力板 + 铁闸门：R2 首次实装压板解谜（0 → 1）。
	plate_door(host, "SluiceGate", Vector2(320.0, FLOOR_Y), Vector2(392.0, FLOOR_Y - 64.0))
	guide_arrow(host, "ArrowPlateGate", Vector2(560.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "踩板开闸", true)
	# 东侧高台锈门：两级 16px 薄台（不砌实心高台，避免读成墙）。
	step(host, "GateStepA", Vector2(544.0, FLOOR_Y - 32.0), 96.0, "moss_float")
	step(host, "GateStepB", Vector2(608.0, FLOOR_Y - 64.0), 112.0, "moss_float")
	rusty_gate(host, "SluiceRustGate", Vector2(624.0, FLOOR_Y - 128.0))
	destructible(host, "GateEmberCache", &"ember_cache", Vector2(680.0, FLOOR_Y - 64.0))
	# 水渠管件与苔藓布景（与 S1/S2 同族，不串主题）。
	prop(host, "arch", Vector2(112.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(464.0, FLOOR_Y))
	prop(host, RUBBLE_HD, Vector2(736.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	prop(host, "warning_plate", Vector2(384.0, FLOOR_Y))
	hanging(host, "vine", Vector2(208.0, -32.0), VINE_TINT)
	hanging(host, "chain", Vector2(488.0, -32.0), AQUA_TINT)
	hanging(host, "vine", Vector2(720.0, -32.0), VINE_TINT)
	torch(host, 240.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 664.0, FLOOR_Y - 64.0, Color(0.96, 0.72, 0.42))
	# 压力板与铁闸是 LevelSanity 的休息点：别把机关/敌人压在它们附近。


func _build_s2(host: Node2D) -> void:
	room_box(host, 880, true, "moss", -48.0)
	var gw := touch_gate_west(host, "S1B", "east")
	var ge := touch_gate_east(host, "S3", "west")
	step(host, "MossPlatW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "moss_float")
	step(host, "MossPlatE", Vector2(560.0, FLOOR_Y - 28.0), 96.0, "moss_float")
	step(host, "MossCatwalkCenter", Vector2(368.0, FLOOR_Y - 60.0), 144.0, "moss_float")
	hook(host, "MossVaultHook", Vector2(440.0, FLOOR_Y - 124.0))
	destructible(host, "MossBlastUrn", &"blast_urn", Vector2(440.0, FLOOR_Y - 60.0))
	prop(host, "arch", Vector2(160.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "arch", Vector2(724.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "rubble", Vector2(440.0, FLOOR_Y))
	prop(host, "pipe_valve", Vector2(356.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "vine", Vector2(272.0, -16.0), VINE_TINT)
	hanging(host, "vine", Vector2(608.0, -16.0), VINE_TINT)
	hanging(host, "chain", Vector2(440.0, -16.0), AQUA_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 440.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 680.0, FLOOR_Y, Color(0.62, 0.88, 0.9))

	var arr := guide_arrow(host, "ArrowBell", Vector2(792.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "钟室", false)
	var waves := [
		[
			{"kind": "scrapper", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(560.0, FLOOR_Y - 72.0)},
		],
		[
			{"kind": "spitter", "pos": Vector2(268.0, FLOOR_Y - 28.0)},
			{"kind": "scrapper", "pos": Vector2(520.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(640.0, FLOOR_Y - 76.0)},
		],
	]
	wave_arena(host, "MossWaveArena", "S2", 64.0, 816.0, waves,
			"s2_r2_wave_start", "s2_r2_clear", {}, [gw, ge], [arr])


func _build_s3(host: Node2D) -> void:
	room_box(host, 960, true, "moss", -48.0)
	var gw := touch_gate_west(host, "S2", "east")
	var ge := touch_gate_east(host, "S4", "west")
	prop(host, "arch", Vector2(260.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "arch", Vector2(704.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, RUBBLE_HD, Vector2(480.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_TINT)
	hanging(host, "chain", Vector2(340.0, -16.0), AQUA_TINT)
	hanging(host, "chain", Vector2(620.0, -16.0), AQUA_TINT)
	hanging(host, "vine", Vector2(180.0, -16.0), VINE_TINT)
	hanging(host, "vine", Vector2(780.0, -16.0), VINE_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 760.0, FLOOR_Y, Color(0.62, 0.88, 0.9))

	# 战后拾取钩锁系核（tether_core）
	pickup(host, "TetherCorePickup", Vector2(792.0, FLOOR_Y - 32.0), &"tether_core")
	var arr := guide_arrow(host, "ArrowSluice", Vector2(876.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "排渣桥", false)
	var foe := stage_boss(host, "S3", "HollowBell", "hollow_bell", Vector2(640.0, FLOOR_Y),
			64.0, 896.0, [gw, ge], [arr], "hollow_bell_dead", "s2_r3_boss_down")
	var arena := boss_arena(host, "HollowBell") as BossArena
	if foe != null and arena != null:
		arena.register_hazard(&"bell_fall_west", arena.make_hazard(BossArena.HazardKind.ROCKFALL,
				Vector2(280.0, FLOOR_Y), {"size": Vector2(48, 32), "offset": Vector2(0, -16), "telegraph": 0.45}))
		arena.register_hazard(&"bell_fall_east", arena.make_hazard(BossArena.HazardKind.ROCKFALL,
				Vector2(680.0, FLOOR_Y), {"size": Vector2(48, 32), "offset": Vector2(0, -16), "telegraph": 0.45}))


func _build_s4(host: Node2D) -> void:
	# 关键叛逆分岔房：上方钩锁与发光箭头指向右上高桥（S5），下方排渣深井无视箭头跳入即进 branch02！
	room_box(host, 928, true, "moss", -48.0, Vector2(416.0, 560.0))
	touch_gate_west(host, "S3", "east")

	# 上层正统钩锁路径（同时铺可跳跃的台阶保证无钩锁也可通过 LevelSanity 连通性校验）
	step(host, "StepClimbA", Vector2(280.0, FLOOR_Y - 28.0), 96.0, "moss_float")
	hook(host, "SluiceHook", Vector2(488.0, FLOOR_Y - 120.0))
	step(host, "BridgeMid", Vector2(424.0, FLOOR_Y - 56.0), 128.0, "moss_float")
	step(host, "BridgeEast", Vector2(600.0, FLOOR_Y - 56.0), 328.0, "moss_float")
	force_zone(host, "SluiceBridgeSurge", Rect2(624.0, FLOOR_Y - 120.0, 152.0, 64.0), "water",
			Vector2(-38.0, 0.0), {"gust_period": 5.0, "gust_duty": 0.55})
	destructible(host, "SluiceCache", &"ember_cache", Vector2(744.0, FLOOR_Y - 56.0))

	prop(host, "arch", Vector2(180.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(724.0, FLOOR_Y - 56.0), 1.0, AQUA_TINT, -1)
	prop(host, RUBBLE_HD, Vector2(660.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "chain", Vector2(416.0, -16.0), AQUA_TINT)
	hanging(host, "chain", Vector2(560.0, -16.0), AQUA_TINT)
	hanging(host, "vine", Vector2(228.0, -16.0), VINE_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 780.0, FLOOR_Y - 56.0, Color(0.96, 0.72, 0.42))

	guide_arrow(host, "ArrowUpHook", Vector2(336.0, FLOOR_Y - 84.0), GuideArrow.Dir.UP, "钩锁上桥", true)
	guide_arrow(host, "ArrowBridgeEast", Vector2(828.0, FLOOR_Y - 112.0), GuideArrow.Dir.RIGHT, "水闸", true)
	touch_gate_east(host, "S5", "west", "", "", "", FLOOR_Y - 56.0)

	# 下方排渣深井叛逆口 -> branch02
	prop(host, "warning_plate", Vector2(388.0, FLOOR_Y))
	disobedience_line(host, "PitDisobey", Vector2(488.0, FLOOR_Y + 24.0), Vector2(116.0, 36.0),
			"branch02", PackedStringArray(["s2_r4_disobey_pit"]))
	touch_gate_pit(host, 488.0, 128.0, "B1", "top", "branch02", "branch02")


func _build_s5(host: Node2D) -> void:
	room_box(host, 880, true, "moss", -48.0)
	var gw := touch_gate_west(host, "S4", "east")
	var ge := touch_gate_east(host, "S6", "west")
	nest(host, "SluicePreBossNest", 160.0, FLOOR_Y)
	step(host, "ShieldDeck", Vector2(416.0, FLOOR_Y - 28.0), 112.0, "moss_float")
	step(host, "SluiceOverlookE", Vector2(560.0, FLOOR_Y - 60.0), 112.0, "moss_float")
	hook(host, "SluiceArenaHook", Vector2(488.0, FLOOR_Y - 124.0))
	cyclic(host, "SluiceSteamVent", Vector2(316.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55, "phase": 0.2})
	destructible(host, "SluiceUrn", &"rust_urn", Vector2(632.0, FLOOR_Y - 60.0))
	prop(host, "arch", Vector2(224.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(312.0, FLOOR_Y))
	prop(host, "balustrade", Vector2(688.0, FLOOR_Y))
	prop(host, RUBBLE_HD, Vector2(560.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "vine", Vector2(360.0, -16.0), VINE_TINT)
	hanging(host, "chain", Vector2(584.0, -16.0), AQUA_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 640.0, FLOOR_Y, Color(0.62, 0.88, 0.9))

	# 中后期主章奖励位：围城清道夫掉落的旧刃（R2 装备奖励从 3 件扩到 10 件）。
	reward(host, "WardenBladeRelic", Vector2(688.0, FLOOR_Y - 7.0),
			"equipment", "scavenger_blade", EquipmentCatalog.scavenger_blade().display_name)
	var arr := guide_arrow(host, "ArrowWarden", Vector2(796.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "绞盘厅", false)
	var waves := [
		[
			{"kind": "gear_shield", "pos": Vector2(460.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(648.0, FLOOR_Y)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(380.0, FLOOR_Y)},
			{"kind": "scrapper", "pos": Vector2(560.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(680.0, FLOOR_Y - 72.0)},
		],
	]
	wave_arena(host, "SluiceBridgeArena", "S5", 224.0, 816.0, waves,
			"s2_r5_wave_start", "s2_r5_clear", {}, [gw, ge], [arr])


func _build_s6(host: Node2D) -> void:
	room_box(host, 960, true, "moss", -48.0)
	var gw := touch_gate_west(host, "S5", "east")
	var out_gate := arch_gate(host, "ToStage03Gate", Vector2(864.0, FLOOR_Y), "前往下一区域",
			"S1", "west", "stage03", "stage03", "stage02", "capstan_dead", "绞盘闸门锁死")
	prop(host, "arch", Vector2(280.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, DOOR_ARCH_HD, Vector2(864.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(720.0, FLOOR_Y))
	prop(host, RUBBLE_HD, Vector2(440.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_TINT)
	hanging(host, "chain", Vector2(204.0, -16.0), AQUA_TINT)
	hanging(host, "chain", Vector2(752.0, -16.0), AQUA_TINT)
	torch(host, 220.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 740.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	var arr := guide_arrow(host, "ArrowExit", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "升回地面", false)
	stage_boss(host, "S6", "CapstanWarden", "capstan_warden", Vector2(660.0, FLOOR_Y),
			64.0, 896.0, [gw, out_gate], [arr], "capstan_dead", "s2_r6_boss_down")
