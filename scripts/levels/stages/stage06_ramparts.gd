extends StageRoomBuilder
## 节点柒 · 熔渣城墙（5 房：S1 浇铸池城垛 -> S2 渣河铁桥三波 -> S3 静默守卫收剑慈悲检验 -> S4 断崖叛逆分岔 -> S5 飞行首领Boss）


func _init() -> void:
	configure_stage(
		"stage06",
		"ramparts",
		"",
		{"time": 0.66, "weather": "wind", "hold": 240.0},
		{"allowed": [3, 1], "intensity": Vector2(0.55, 0.9), "hold": 180.0}
	)


func room_ids() -> Array[String]:
	return ["S1", "S2", "S2B", "S3", "S4", "S5"]


func default_room() -> String:
	return "S1"


func boss_room() -> String:
	return "S5"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"S1":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			return Vector2(844.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"S2B":
			return Vector2(848.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S3":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S4":
			if spawn_tag == "east":
				return Vector2(820.0, FLOOR_Y - 56.0)
			return Vector2(88.0, FLOOR_Y)
		"S5":
			return Vector2(92.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			GameEvents.voice_triggered.emit("s6_r1_enter", false)
		"S2B":
			GameEvents.voice_triggered.emit("s6_r2b_enter", false)
		"S3":
			GameEvents.voice_triggered.emit("s6_r3_command_kill", false)
		"S4":
			GameEvents.voice_triggered.emit("s6_r4_fork_guide", false)
		"S5":
			if not StageRoomMemory.is_cleared(stage_id_val, "S5"):
				GameEvents.voice_triggered.emit("s6_r5_boss_intro", false)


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
		"S5":
			_build_s5(host)


const WALL_SLATE := Color(0.84, 0.82, 0.86)
const ASH_GUARD := preload("res://scripts/world/ash_guard_memorial.gd")


func _build_s1(host: Node2D) -> void:
	room_box(host, 768, false)
	nest(host, "RampartEntryNest", 180.0, FLOOR_Y)
	step(host, "BattlementStep", Vector2(384.0, FLOOR_Y - 28.0), 112.0, "rampart")
	step(host, "WatchtowerPerch", Vector2(528.0, FLOOR_Y - 58.0), 96.0, "rampart")
	destructible(host, "WatchtowerCache", &"ember_cache", Vector2(576.0, FLOOR_Y - 58.0))
	reward(host, "RampartCarapace", Vector2(440.0, FLOOR_Y - 28.0) - Vector2(0.0, 7.0),
			"equipment", "iron_carapace", EquipmentCatalog.iron_carapace().display_name)
	prop(host, "balustrade_wall", Vector2(116.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(288.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "rock_pile", Vector2(364.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "fence", Vector2(496.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(580.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "balustrade_wall", Vector2(668.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	guide_arrow(host, "ArrowBridge", Vector2(684.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "渣河铁桥", true)
	touch_gate_east(host, "S2", "west")


func _build_s2(host: Node2D) -> void:
	room_box(host, 928, false)
	var gw := touch_gate_west(host, "S1", "east")
	var ge := touch_gate_east(host, "S2B", "west")
	step(host, "SlagTowerW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "rampart")
	step(host, "SlagTowerE", Vector2(608.0, FLOOR_Y - 28.0), 96.0, "rampart")
	step(host, "BridgeSpanTop", Vector2(384.0, FLOOR_Y - 58.0), 160.0, "rampart")
	hook(host, "BridgeGaleHook", Vector2(464.0, FLOOR_Y - 128.0))
	force_zone(host, "RampartEmberGale", Rect2(320.0, FLOOR_Y - 136.0, 288.0, 128.0), "ember",
			Vector2(-52.0, 0.0), {"gust_period": 5.2, "gust_duty": 0.50})
	destructible(host, "RampartBlastUrn", &"blast_urn", Vector2(464.0, FLOOR_Y - 58.0))
	prop(host, "balustrade_wall", Vector2(148.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(308.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "rock_pile", Vector2(352.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(464.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "rock_pile", Vector2(568.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(624.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "fence", Vector2(704.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(780.0, FLOOR_Y), 1.0, WALL_SLATE, -1)

	var arr := guide_arrow(host, "ArrowWall", Vector2(844.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "守墙哨", false)
	var waves := [
		[
			{"kind": "skeleton", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(580.0, FLOOR_Y)},
		],
		[
			{"kind": "spitter", "pos": Vector2(272.0, FLOOR_Y - 28.0)},
			{"kind": "scrapper", "pos": Vector2(480.0, FLOOR_Y)},
			{"kind": "fire_skull", "pos": Vector2(640.0, FLOOR_Y - 68.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(360.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(560.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(464.0, FLOOR_Y - 76.0)},
		],
	]
	wave_arena(host, "SlagBridgeArena", "S2", 64.0, 864.0, waves,
			"s6_r2_wave_start", "s6_r2_clear", {}, [gw, ge], [arr])


## S2B 高塔平台：两座相位错开的链吊台横渡断口，齿轮台再上一层，
## 是本关唯一的「空中换乘」玩法，也是静默岗哨前的最后一段喘息。
func _build_s2b(host: Node2D) -> void:
	# 城垛断口是真缺口：368..560 的地面被削掉，只能靠两座吊台换乘过去。
	room_box(host, 928, false, "", -32.0, Vector2(368.0, 560.0), Vector2.ZERO, false)
	touch_gate_west(host, "S2", "east")
	touch_gate_east(host, "S3", "west")
	nest(host, "TowerPlatformNest", 160.0, FLOOR_Y)
	# 断口：368..560，深 32 的兜底台，掉下去还能爬回。
	platform(host, "TowerGapBed", Vector2(368.0, FLOOR_Y + 32.0), Vector2(192.0, 48.0), "rampart", false, false)
	# 两座吊台相位错开半周期：等第一座靠边→跳上→在顶端换乘第二座。
	lift(host, "TowerHoistA", Vector2(352.0, FLOOR_Y - 32.0), Vector2(96.0, 0.0), 5.0, 64.0, 0.0, -16.0)
	lift(host, "TowerHoistB", Vector2(480.0, FLOOR_Y - 32.0), Vector2(96.0, 0.0), 5.0, 64.0, 0.5, -16.0)
	# 支路：从吊台终点跳上齿轮台，再上高台拆余温箱。
	gear(host, "TowerGear", Vector2(680.0, FLOOR_Y - 64.0), 16.0)
	step(host, "TowerCrown", Vector2(720.0, FLOOR_Y - 80.0), 96.0, "rampart")
	destructible(host, "TowerCache", &"ember_cache", Vector2(768.0, FLOOR_Y - 80.0))
	enemy(host, "TowerSkeleton", "skeleton", Vector2(672.0, FLOOR_Y))
	enemy(host, "TowerFireSkull", "fire_skull", Vector2(800.0, FLOOR_Y - 120.0))
	prop(host, "balustrade_wall", Vector2(120.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(240.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "rock_pile", Vector2(312.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "fence", Vector2(600.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(704.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	guide_arrow(host, "ArrowWatchPost", Vector2(868.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "静默岗哨", true)


func _build_s3(host: Node2D) -> void:
	# 可通过和平经过触发 MERCY_PASS，保留语音及分支信号。
	room_box(host, 768, false)
	touch_gate_west(host, "S2B", "east")
	touch_gate_east(host, "S4", "west")

	prop(host, "ruin_tower", Vector2(148.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "balustrade_wall", Vector2(256.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "rock_pile", Vector2(320.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "door_arch_wall", Vector2(384.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "fence", Vector2(512.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(616.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	# 伫立在城垛中央的静默守卫：持断剑的守墙骑士石像 + 余烬呼吸灯。
	# 旧占位用墓园守墓石像（statue_keeper），读成墓碑而不是「停机待命的旧同伴」。
	var ash_guard := ASH_GUARD.new()
	ash_guard.name = "AshGuardMemorial"
	ash_guard.position = Vector2(416.0, FLOOR_Y)
	decor_layer(host).add_child(ash_guard)

	disobedience_mercy(host, "AshGuardMercy", Vector2(480.0, FLOOR_Y), Vector2(96.0, 72.0),
			PackedStringArray(["s6_r3_mercy_pass", "s6_r3_mercy_yir"]))
	guide_arrow(host, "ArrowCliff", Vector2(680.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "烬风断崖", true)


func _build_s4(host: Node2D) -> void:
	# 叛逆分岔房：上层石阶与钩锁顺箭头去 S5（飞行首领），下方断崖缺口跳下即进入【绝壁古厩】（branch05）！
	room_box(host, 928, false, "rampart", -64.0, Vector2(416.0, 560.0))
	touch_gate_west(host, "S3", "east")
	nest(host, "CliffPreBossNest", 176.0, FLOOR_Y)

	step(host, "CliffStepA", Vector2(288.0, FLOOR_Y - 28.0), 96.0, "rampart")
	hook(host, "CliffHook", Vector2(488.0, FLOOR_Y - 120.0))
	step(host, "CliffSpan", Vector2(424.0, FLOOR_Y - 56.0), 128.0, "rampart")
	step(host, "CliffEast", Vector2(600.0, FLOOR_Y - 56.0), 328.0, "rampart")
	force_zone(host, "CliffChasmDraft", Rect2(420.0, FLOOR_Y - 144.0, 144.0, 112.0), "wind",
			Vector2(0.0, -140.0), {"gust_period": 4.5, "gust_duty": 0.60})

	prop(host, "balustrade_wall", Vector2(124.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(244.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "rock_pile", Vector2(340.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "fence", Vector2(636.0, FLOOR_Y - 56.0), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(692.0, FLOOR_Y - 56.0), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(772.0, FLOOR_Y - 56.0), 1.0, WALL_SLATE, -3)

	guide_arrow(host, "ArrowSpan", Vector2(336.0, FLOOR_Y - 84.0), GuideArrow.Dir.UP, "跃过断崖", true)
	guide_arrow(host, "ArrowHerald", Vector2(828.0, FLOOR_Y - 112.0), GuideArrow.Dir.RIGHT, "飞行首领", true)
	touch_gate_east(host, "S5", "west", "", "", "", FLOOR_Y - 56.0)

	prop(host, "warning_plate", Vector2(384.0, FLOOR_Y))
	disobedience_line(host, "CliffDropDisobey", Vector2(488.0, FLOOR_Y + 24.0), Vector2(116.0, 36.0),
			"branch05", PackedStringArray(["s6_r4_disobey_cliff"]))
	touch_gate_pit(host, 488.0, 128.0, "B1", "top", "branch05", "branch05")


func _build_s5(host: Node2D) -> void:
	room_box(host, 960, false)
	var gw := touch_gate_west(host, "S4", "east")
	var out_gate := arch_gate(host, "ToStage07Gate", Vector2(864.0, FLOOR_Y), "中央区域门前",
			"S1", "west", "stage07", "stage07", "stage06", "herald_dead", "烬风封锁着城门")
	prop(host, "balustrade_wall", Vector2(136.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(256.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(352.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "rock_pile", Vector2(416.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "ruin_tower", Vector2(480.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	prop(host, "fence", Vector2(548.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(616.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "balustrade_wall", Vector2(720.0, FLOOR_Y), 1.0, WALL_SLATE, -1)
	prop(host, "door_arch_wall", Vector2(864.0, FLOOR_Y), 1.0, WALL_SLATE, -3)
	var arr := guide_arrow(host, "ArrowForgeGate", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "中央区域门", false)
	stage_boss(host, "S5", "EmberwindHerald", "emberwind_herald", Vector2(640.0, FLOOR_Y),
			64.0, 896.0, [gw, out_gate], [arr], "herald_dead", "s6_r5_boss_down")
