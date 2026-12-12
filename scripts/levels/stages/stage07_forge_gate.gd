extends StageRoomBuilder
## 三个房间：S1 走廊 -> S2 战马首领 -> S3 选择门；剧情待定。


func _init() -> void:
	configure_stage("stage07", "forge_core")


func room_ids() -> Array[String]:
	return ["S1", "S1B", "S2", "S2B", "S3"]


func default_room() -> String:
	return "S1"


func boss_room() -> String:
	return "S2"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"S1":
			return Vector2(680.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S1B":
			return Vector2(700.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2B":
			return Vector2(784.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"S2":
			return Vector2(880.0, FLOOR_Y) if spawn_tag == "east" else Vector2(96.0, FLOOR_Y)
		"S3":
			return Vector2(96.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			if NarrativeCatalog.all_fragments_collected(SaveData.flags):
				GameEvents.voice_triggered.emit("s7_r1_enter_truth_ready", false)
			else:
				GameEvents.voice_triggered.emit("s7_r1_enter", false)
		"S1B":
			GameEvents.voice_triggered.emit("s7_r1b_enter", false)
		"S2B":
			GameEvents.voice_triggered.emit("s7_r2b_enter", false)
		"S2":
			if not StageRoomMemory.is_cleared(stage_id_val, "S2"):
				GameEvents.voice_triggered.emit("s7_r2_boss_intro", false)
		"S3":
			GameEvents.voice_triggered.emit("s7_r3_door", false)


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


const DOOR_ARCH_HD := "res://assets/env/authored/door_arch_hd.png"
const FORGE_STONE := Color(0.96, 0.84, 0.76)
const FORGE_TORCH := Color(1.0, 0.66, 0.32)


func _build_s1(host: Node2D) -> void:
	room_box(host, 768, true, "basalt", -48.0)
	nest(host, "ForgeHallNest", 192.0, FLOOR_Y)
	step(host, "BasaltWalkE", Vector2(528.0, FLOOR_Y - 28.0), 96.0, "basalt_float")
	cyclic(host, "ForgeFlameVent", Vector2(344.0, FLOOR_Y), "flame",
			{"reach": 48.0, "rest_time": 2.4, "telegraph_time": 0.75, "active_time": 0.55})
	destructible(host, "ForgeSupplyCache", &"ember_cache", Vector2(576.0, FLOOR_Y - 28.0))
	prop(host, "column", Vector2(116.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(272.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "column", Vector2(336.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(528.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(600.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "column", Vector2(668.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	hanging(host, "chain", Vector2(228.0, -16.0), FORGE_STONE)
	hanging(host, "chain", Vector2(464.0, -16.0), FORGE_STONE)
	torch(host, 256.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 608.0, FLOOR_Y, FORGE_TORCH)
	if NarrativeCatalog.all_fragments_collected(SaveData.flags) and not TrialRun.active():
		arch_gate(host, "TrueCoreRift", Vector2(432.0, FLOOR_Y), "终章区域", "T1", "west", "stage08_true", "stage08_true")
	guide_arrow(host, "ArrowNightmare", Vector2(684.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "灰烬长阶", true)
	touch_gate_east(host, "S1B", "west")


## S1B 灰烬长阶：黑门关之后的第一段长阶。吊灯齿轮台层层向上，
## 阶顶藏着旧偶弃械场的余温箱；阶下有幽魂巡游，是 Boss 前唯一的安全巢所在。
func _build_s1b(host: Node2D) -> void:
	room_box(host, 768, true, "basalt", -96.0)
	touch_gate_west(host, "S1", "east")
	touch_gate_east(host, "S2", "west")
	nest(host, "AshStairNest", 160.0, FLOOR_Y)
	# 三段阶梯 + 吊灯齿轮台（正式主线走地面，齿轮台是可选的向上探索）。
	step(host, "AshStairA", Vector2(240.0, FLOOR_Y - 32.0), 80.0, "basalt_float")
	gear(host, "AshStairGear", Vector2(352.0, FLOOR_Y - 48.0), 16.0)
	step(host, "AshStairB", Vector2(416.0, FLOOR_Y - 64.0), 96.0, "basalt_float")
	step(host, "AshStairCrown", Vector2(512.0, FLOOR_Y - 96.0), 128.0, "basalt_float")
	hook(host, "AshStairHook", Vector2(480.0, FLOOR_Y - 160.0))
	destructible(host, "AshStairCache", &"ember_cache", Vector2(584.0, FLOOR_Y - 96.0))
	# 幽魂在阶下游荡，逼玩家在攀爬与地面清场间做取舍。
	enemy(host, "AshStairGhost", "ghost", Vector2(624.0, FLOOR_Y - 64.0))
	prop(host, "column", Vector2(112.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(688.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(432.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(304.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "rubble_dry", Vector2(680.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	hanging(host, "chain", Vector2(200.0, -64.0), FORGE_STONE)
	hanging(host, "chain", Vector2(560.0, -64.0), FORGE_STONE)
	torch(host, 196.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 640.0, FLOOR_Y, FORGE_TORCH)
	guide_arrow(host, "ArrowAshNightmare", Vector2(704.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "战马首领前厅", true)


## S2B 中央区域前廊：击败战马首领后的最后一段。压板落下铁闸，吊台渡槽后就是中央区域门。
func _build_s2b(host: Node2D) -> void:
	room_box(host, 832, true, "basalt", -64.0, Vector2(400.0, 560.0), Vector2.ZERO, false)
	touch_gate_west(host, "S2", "east")
	touch_gate_east(host, "S3", "west")
	# 压板 + 铁闸：尾章再次确认「机关先于战斗」的读图习惯。
	plate_door(host, "ForgePorchGate", Vector2(216.0, FLOOR_Y), Vector2(288.0, FLOOR_Y - 64.0))
	# 熔渣深槽上的横向吊台。
	platform(host, "ForgePorchPitBed", Vector2(400.0, FLOOR_Y + 32.0), Vector2(160.0, 48.0), "basalt", false, false)
	lift(host, "ForgePorchLift", Vector2(384.0, FLOOR_Y - 32.0), Vector2(144.0, 0.0), 5.4, 64.0, 0.0, -16.0)
	cyclic(host, "ForgePorchEmber", Vector2(688.0, FLOOR_Y), "flame",
			{"reach": 48.0, "rest_time": 2.4, "telegraph_time": 0.8, "active_time": 0.55, "phase": 0.4})
	prop(host, "column", Vector2(128.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(640.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(776.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(344.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "altar", Vector2(608.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	hanging(host, "chain", Vector2(256.0, -32.0), FORGE_STONE)
	hanging(host, "chain", Vector2(560.0, -32.0), FORGE_STONE)
	torch(host, 232.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 744.0, FLOOR_Y, FORGE_TORCH)
	guide_arrow(host, "ArrowForgeDoor", Vector2(780.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "中央区域门", true)


func _build_s2(host: Node2D) -> void:
	room_box(host, 960, true, "basalt", -48.0)
	var gw := touch_gate_west(host, "S1B", "east")
	var ge := touch_gate_east(host, "S2B", "west")
	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(256.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(312.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "skull_column", Vector2(368.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(480.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(592.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(648.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "column", Vector2(704.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(820.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	hanging(host, "chain", Vector2(308.0, -16.0), FORGE_STONE)
	hanging(host, "chain", Vector2(652.0, -16.0), FORGE_STONE)
	torch(host, 200.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 760.0, FLOOR_Y, FORGE_TORCH)
	var arr := guide_arrow(host, "ArrowDoor", Vector2(876.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "中央区域门", false)
	stage_boss(host, "S2", "Nightmare", "nightmare_boss", Vector2(680.0, FLOOR_Y),
			64.0, 896.0, [gw, ge], [arr], "nightmare_dead", "s7_r2_boss_down")


func _build_s3(host: Node2D) -> void:
	room_box(host, 704, true, "basalt", -48.0)
	touch_gate_west(host, "S2B", "east")
	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(236.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "altar", Vector2(320.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(376.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "skull_arch", Vector2(432.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, DOOR_ARCH_HD, Vector2(544.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(628.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	hanging(host, "chain", Vector2(276.0, -16.0), FORGE_STONE)
	hanging(host, "chain", Vector2(484.0, -16.0), FORGE_STONE)
	torch(host, 224.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 484.0, FLOOR_Y, FORGE_TORCH)
	guide_arrow(host, "ArrowSubmit", Vector2(448.0, FLOOR_Y - 64.0), GuideArrow.Dir.RIGHT, "投入中央区域", true)
	ending_door(host, 544.0, "中央区域之门", "", true, "", FLOOR_Y, "战马首领仍守在门前")
