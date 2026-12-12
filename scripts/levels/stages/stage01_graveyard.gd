extends StageRoomBuilder
## 厂房场景：墓碑、铁栏和炉火。S1..S5 保留旧档语义，旧 S6 炉座映射到战后 S5。

const ROOM_ORDER: Array[String] = [
	"S1", "S1_PATH", "S2", "S2_FORK", "S2_BRIDGE", "S4",
	"S3", "S3_KEEPER", "S4_GATE", "S5",
]
const ROOM_WIDTHS := {
	"S1": 880, "S1_PATH": 768, "S2": 960, "S2_FORK": 880, "S2_BRIDGE": 1024,
	"S4": 768, "S3": 1024, "S3_KEEPER": 768, "S4_GATE": 880, "S5": 1152,
}
const OpeningDoorScript := preload("res://scripts/levels/stage01_opening_door.gd")
const StartForegroundScript := preload("res://scripts/levels/stage01_foreground.gd")
const FILTER_SCENE := preload("res://scenes/interactables/FilterGear.tscn")
const MARK := "res://assets/env/authored/grave_marker.png"
const RAIL := "res://assets/env/authored/fence.png"
const PIPE := "res://assets/env/authored/pipe_valve_hd.png"
const COFFIN := "res://assets/env/authored/coffin_rack.png"
const RELIC := "res://assets/env/authored/keeper_reliquary.png"
const BONE := "res://assets/env/authored/bone_slag.png"
const RUBBLE_HD := "res://assets/env/authored/rubble_stone_hd.png"
const IRON_ARCH := "res://assets/env/authored/iron_arch.png"
const PRESS_HD := "res://assets/env/authored/press_machine.png"
const SMELTER_HD := "res://assets/env/authored/smelter.png"
const CYAN := Color(0.78, 0.90, 0.94)
const IRON_TINT := Color(0.72, 0.82, 0.86)
const ARCH_TINT := Color(0.68, 0.76, 0.82)
const CHAIN_TINT := Color(0.88, 0.82, 0.72, 0.92)
const POOL_TINT := Color(0.40, 1.05, 0.96)
## Rear-plane dressing only. Feet sit on floors that already exist; nothing here
## adds collision, moves a gate, or changes a spawn.
const DRESS := {
	"S1": {"props": [[RUBBLE_HD, 316.0, IRON_TINT], [PIPE, 592.0, IRON_TINT], [MARK, 736.0, CYAN]], "chains": [360.0, 620.0], "hearth": 800.0},
	"S1_PATH": {"props": [[MARK, 152.0, CYAN], [RAIL, 300.0, IRON_TINT], [PIPE, 476.0, IRON_TINT], [RUBBLE_HD, 648.0, IRON_TINT]], "chains": [200.0, 520.0], "hearth": 96.0},
	"S2": {"props": [[MARK, 140.0, CYAN], [IRON_ARCH, 244.0, ARCH_TINT], [PIPE, 456.0, IRON_TINT], [RUBBLE_HD, 744.0, IRON_TINT], [RAIL, 920.0, IRON_TINT]], "chains": [200.0, 680.0], "hearth": 80.0},
	"S2_FORK": {"props": [[MARK, 144.0, CYAN], [COFFIN, 336.0, IRON_TINT], [BONE, 560.0, CYAN], [PIPE, 696.0, IRON_TINT], [RELIC, 816.0, CYAN]], "chains": [300.0, 640.0], "hearth": 96.0},
	"S2_BRIDGE": {"props": [[MARK, 112.0, CYAN], [IRON_ARCH, 172.0, ARCH_TINT], [IRON_ARCH, 812.0, ARCH_TINT], [MARK, 880.0, CYAN]], "chains": [200.0, 512.0, 900.0], "hearth": 96.0},
	"S4": {"props": [[COFFIN, 160.0, IRON_TINT], [IRON_ARCH, 368.0, ARCH_TINT], [PIPE, 648.0, IRON_TINT]], "chains": [240.0, 480.0], "hearth": 80.0},
	"S3": {"props": [[MARK, 168.0, CYAN], [IRON_ARCH, 332.0, ARCH_TINT], [RUBBLE_HD, 528.0, IRON_TINT], [PIPE, 736.0, IRON_TINT], [MARK, 968.0, CYAN]], "chains": [420.0, 900.0], "hearth": 112.0},
	"S3_KEEPER": {"props": [[IRON_ARCH, 180.0, ARCH_TINT], [RELIC, 300.0, CYAN], [PRESS_HD, 464.0, IRON_TINT], [PIPE, 608.0, IRON_TINT], [MARK, 700.0, CYAN]], "chains": [280.0, 480.0], "hearth": 80.0},
	"S4_GATE": {"props": [[IRON_ARCH, 188.0, ARCH_TINT], [MARK, 320.0, CYAN], [RAIL, 480.0, IRON_TINT], [SMELTER_HD, 640.0, IRON_TINT], [RUBBLE_HD, 768.0, IRON_TINT]], "chains": [240.0, 560.0], "hearth": 400.0},
	"S5": {"props": [[COFFIN, 232.0, IRON_TINT], [IRON_ARCH, 360.0, ARCH_TINT], [IRON_ARCH, 780.0, ARCH_TINT], [MARK, 968.0, CYAN]], "chains": [360.0, 620.0, 860.0], "hearth": 100.0},
}


func _init() -> void:
	configure_stage("stage01", "industrial", "sparks")


func room_ids() -> Array[String]:
	return ROOM_ORDER.duplicate()


func default_room() -> String:
	return "S1"


func boss_room() -> String:
	return "S5"


func resolve_arrival(p_room_id: String, spawn_tag: String) -> Dictionary:
	if p_room_id == "S6":
		# 旧炉座房只在Boss战后可达。缺失击杀旗标的异常存档仍从竞技场西侧进入。
		return {"room_id": "S5", "spawn_tag": "shrine" if SaveData.has_flag("boss_dead") else "west", "migrated": true}
	return super.resolve_arrival(p_room_id, spawn_tag)


func migrate_save_state() -> void:
	if TrialRun.active():
		return
	# 物件的逻辑身份不变：已拾取窑核/已融锈门不会因换房重复生成。
	var paths := {
		"stage01_S2:Pickups/KilnCorePickup": "stage01_S2_BRIDGE:Pickups/KilnCorePickup",
		"stage01_S2:Props/KilnGate": "stage01_S4_GATE:Props/KilnGate",
	}
	for i in SaveData.consumed.size():
		var old := String(SaveData.consumed[i])
		SaveData.consumed[i] = String(paths.get(old, old.replace("stage01_S6:", "stage01_S5:")))
	var world: Dictionary = SaveData.data.get("world", {})
	for old in world.keys():
		var migrated := String(paths.get(String(old), String(old).replace("stage01_S6:", "stage01_S5:")))
		if migrated != String(old):
			if not world.has(migrated):
				world[migrated] = world[old]
			world.erase(old)


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	if p_room_id == "S5" and spawn_tag == "shrine":
		return Vector2(1032.0, FLOOR_Y)
	if p_room_id == "S2_FORK" and spawn_tag == "branch":
		return Vector2(240.0, FLOOR_Y)
	var width := float(ROOM_WIDTHS.get(p_room_id, 880))
	return Vector2(width - 88.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1":
			if SaveData.has_flag("opening_seen"):
				GameEvents.voice_triggered.emit("s1_r1_wake", false)
		"S2":
			GameEvents.voice_triggered.emit("s1_r2_parry_hint", false)
		"S2_FORK":
			GameEvents.voice_triggered.emit("s1_r4_fork", false)
		"S5":
			if SaveData.has_flag("boss_dead"):
				GameEvents.voice_triggered.emit("s1_r6_heart", false)
			elif not StageRoomMemory.is_cleared(stage_id_val, "S5"):
				GameEvents.voice_triggered.emit("s1_r5_boss_intro", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"S1": _build_s1(host)
		"S1_PATH": _build_path(host)
		"S2": _build_s2(host)
		"S2_FORK": _build_fork(host)
		"S2_BRIDGE": _build_bridge(host)
		"S4": _build_s4(host)
		"S3": _build_s3(host)
		"S3_KEEPER": _build_keeper(host)
		"S4_GATE": _build_gate(host)
		"S5": _build_s5(host)
	_dress_cemetery(host, p_room_id)


func _dress_cemetery(host: Node2D, room_id: String) -> void:
	var spec: Dictionary = DRESS.get(room_id, {})
	for row in spec.get("props", []):
		_machine(host, String(row[0]), Vector2(float(row[1]), FLOOR_Y), row[2])
	for x in spec.get("chains", []):
		hanging(host, "chain", Vector2(float(x), 0.0), CHAIN_TINT)
	var hearth := float(spec.get("hearth", -1.0))
	if hearth >= 0.0:
		torch(host, hearth)


func _links(host: Node2D, west: String, east: String) -> void:
	if west != "":
		touch_gate_west(host, west, "east")
	if east != "":
		touch_gate_east(host, east, "west")


func _machine(host: Node2D, key: String, feet: Vector2, tint: Color = Color.WHITE) -> void:
	prop(host, key, feet, 1.0, tint, -1)


func _lore(host: Node2D, name_key: String, feet: Vector2) -> void:
	var text := ChapterText.stele_of("level01", name_key)
	# 碑石保留 LoreStele 自带的墓园石像剪影（本关「墓厂合一」的旧墓标），
	# 不再覆盖成控制台贴图——那会把碑文读成另一台机器，也丢了墓与厂叠印的视觉叙事。
	stele(host, name_key, feet, String(text.get("title", "")), String(text.get("text", "")))


func _build_s1(host: Node2D) -> void:
	room_box(host, 880, true)
	nest(host, "WakeNest", 240.0, FLOOR_Y)
	disobedience_linger(host, "WakeLinger", "", PackedStringArray(["s1_r1_linger"]), 7.0)
	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(400.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/ore_cart.png", Vector2(520.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/control_stand.png", Vector2(648.0, FLOOR_Y))
	var door := OpeningDoorScript.new()
	door.name = "OpeningDoor"
	door.z_index = -6
	host.add_child(door)
	var fg := StartForegroundScript.new()
	fg.name = "StartForeground"
	fg.z_index = 40
	host.add_child(fg)
	waymark(host, Vector2(320.0, FLOOR_Y), "前行")
	guide_arrow(host, "ArrowEast", Vector2(768.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "收料通廊", true)
	_links(host, "", "S1_PATH")


func _build_path(host: Node2D) -> void:
	room_box(host, 768, true)
	_links(host, "S1", "S2")
	step(host, "PathLoadingBay", Vector2(352.0, FLOOR_Y - 24.0), 128.0, "iron")
	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(408.0, FLOOR_Y - 24.0))
	_machine(host, "res://assets/env/authored/rubble.png", Vector2(632.0, FLOOR_Y))
	enemy(host, "WakeHound", "scrapper", Vector2(560.0, FLOOR_Y),
			{"patrol_range": 32.0, "aggro_range": 160.0, "lose_range": 260.0})
	waymark(host, Vector2(224.0, FLOOR_Y), "重斩")
	guide_arrow(host, "ArrowPool", Vector2(656.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "排液槽", true)


func _build_s2(host: Node2D) -> void:
	# 两个独立毒池，中央完整落脚区，最低台阶28px，横跨间隔均不超过72px。
	room_box(host, 960, true, "iron", -32.0, Vector2(288.0, 704.0), Vector2.ZERO, false)
	floor_strip(host, "PoolIsland", 416.0, 576.0, "iron")
	toxin_pit(host, "RotPitWest", 288.0, 416.0, 32.0, "iron", POOL_TINT)
	toxin_pit(host, "RotPitEast", 576.0, 704.0, 32.0, "iron", POOL_TINT)
	step(host, "PitBridgeWest", Vector2(320.0, FLOOR_Y - 28.0), 64.0, "iron_float")
	step(host, "PitBridgeEast", Vector2(608.0, FLOOR_Y - 28.0), 64.0, "iron_float")
	_links(host, "S1_PATH", "S2_FORK")
	enemy(host, "ParrySpitter", "spitter", Vector2(512.0, FLOOR_Y))
	var filter := FILTER_SCENE.instantiate() as FilterGear
	filter.name = "PoolFilter"
	filter.position = Vector2(800.0, FLOOR_Y - 12.0)
	group(host, "Props").add_child(filter)
	waymark(host, Vector2(192.0, FLOOR_Y), "弹反")
	_machine(host, "res://assets/env/authored/bone_slag.png", Vector2(752.0, FLOOR_Y))
	guide_arrow(host, "ArrowEast", Vector2(848.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "检修岔口", true)


func _build_fork(host: Node2D) -> void:
	room_box(host, 880, true)
	_links(host, "S2", "S2_BRIDGE")
	# 裂墙只封住高台上的支路；主通路在下方有48px净空，不必为赶路强制劈墙。
	step(host, "ForkClimb", Vector2(512.0, FLOOR_Y - 32.0), 96.0, "iron")
	step(host, "ForkSecretLedge", Vector2(352.0, FLOOR_Y - 64.0), 128.0, "iron")
	var secret_gate := arch_gate(host, "Branch01Gate", Vector2(384.0, FLOOR_Y - 64.0), "封存检修口",
			"B1", "west", "branch01", "branch01", "", "", "裂纹隔墙封死")
	disobedience_seal(host, "WestSealWall", Vector2(440.0, FLOOR_Y - 64.0), Vector2(20.0, 68.0),
			"branch01", PackedStringArray(["s1_r1_seal_hit_1", "s1_r1_seal_hit_2", "s1_r1_seal_break"]), secret_gate, 3)
	_lore(host, "SteleCoolant", Vector2(224.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/iron_arch.png", Vector2(688.0, FLOOR_Y))
	waymark(host, Vector2(240.0, FLOOR_Y), "检修")
	guide_arrow(host, "ArrowBridge", Vector2(768.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "吊装断桥", true)


func _build_bridge(host: Node2D) -> void:
	room_box(host, 1024, true, "iron", -32.0, Vector2(288.0, 736.0), Vector2.ZERO, false)
	toxin_pit(host, "BridgeRot", 288.0, 736.0, 32.0, "iron", POOL_TINT)
	# 三段浮台接续：24px上升、32px间隔，最后下落回完整东岸。
	step(host, "BridgeWest", Vector2(320.0, FLOOR_Y - 24.0), 128.0, "iron_float")
	step(host, "BridgeMiddle", Vector2(480.0, FLOOR_Y - 48.0), 128.0, "iron_float")
	step(host, "BridgeEast", Vector2(640.0, FLOOR_Y - 24.0), 96.0, "iron_float")
	_links(host, "S2_FORK", "S4")
	pickup(host, "KilnCorePickup", Vector2(528.0, FLOOR_Y - 72.0), &"kiln_core")
	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(224.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/rubble.png", Vector2(824.0, FLOOR_Y))
	waymark(host, Vector2(784.0, FLOOR_Y), "嵌核")
	guide_arrow(host, "ArrowNest", Vector2(912.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "余烬巢", true)


func _build_s4(host: Node2D) -> void:
	room_box(host, 768, true)
	_links(host, "S2_BRIDGE", "S3")
	nest(host, "BossPrepNest", 240.0, FLOOR_Y)
	step(host, "RelicStep", Vector2(384.0, FLOOR_Y - 24.0), 96.0, "iron")
	reward(host, "GraveCharm", Vector2(432.0, FLOOR_Y - 31.0), "equipment", "bone_charm", EquipmentCatalog.bone_charm().display_name)
	_machine(host, "res://assets/env/authored/ore_cart.png", Vector2(560.0, FLOOR_Y))
	var shortcut := arch_gate(host, "ReturnGate", Vector2(624.0, FLOOR_Y), "回程检修道", "S1", "east")
	shortcut.gate_label = "回程检修道"
	waymark(host, Vector2(320.0, FLOOR_Y), "前进")
	guide_arrow(host, "ArrowTower", Vector2(672.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "喷渣哨塔", true)


func _build_s3(host: Node2D) -> void:
	room_box(host, 1024, true)
	var gw := touch_gate_west(host, "S4", "east")
	var ge := touch_gate_east(host, "S3_KEEPER", "west")
	# 两座高低哨台不是均匀撒怪；先读弹道，再处理地面犬。
	step(host, "CryptWestLedge", Vector2(256.0, FLOOR_Y - 24.0), 112.0, "iron")
	step(host, "CryptEastStep", Vector2(512.0, FLOOR_Y - 24.0), 80.0, "iron")
	step(host, "CryptEastLedge", Vector2(624.0, FLOOR_Y - 48.0), 128.0, "iron")
	_machine(host, "res://assets/env/authored/iron_arch.png", Vector2(448.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/rubble.png", Vector2(832.0, FLOOR_Y))
	var arr := guide_arrow(host, "ArrowEast", Vector2(912.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "旧班组控制室", false)
	var waves := [[
		{"kind": "spitter", "pos": Vector2(312.0, FLOOR_Y - 24.0)},
		{"kind": "spitter", "pos": Vector2(688.0, FLOOR_Y - 48.0)},
		{"kind": "scrapper", "pos": Vector2(448.0, FLOOR_Y)},
	]]
	wave_arena(host, "CryptWaveArena", "S3", 96.0, 944.0, waves,
			"s1_r3_wave_start", "s1_r3_clear", {}, [gw, ge], [arr])


func _build_keeper(host: Node2D) -> void:
	room_box(host, 768, true)
	_links(host, "S3", "S4_GATE")
	_lore(host, "SteleForge", Vector2(384.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/control_stand.png", Vector2(544.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(224.0, FLOOR_Y))
	waymark(host, Vector2(144.0, FLOOR_Y), "通路")
	guide_arrow(host, "ArrowGate", Vector2(656.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "熔铁闸门", true)


func _build_gate(host: Node2D) -> void:
	room_box(host, 880, true)
	_links(host, "S3_KEEPER", "S5")
	nest(host, "GateNest", 192.0, FLOOR_Y)
	rusty_gate(host, "KilnGate", Vector2(688.0, FLOOR_Y - 64.0))
	# 锈门两侧高墙阻止直接跳越，门洞仍有64px站立净空。
	platform(host, "GateLintel", Vector2(672.0, 96.0), Vector2(48.0, 160.0), "iron", false, false)
	_machine(host, "res://assets/env/authored/iron_arch.png", Vector2(696.0, FLOOR_Y), Color(0.62, 0.76, 0.80))
	waymark(host, Vector2(544.0, FLOOR_Y), "热锻")
	guide_arrow(host, "ArrowBoss", Vector2(768.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "处刑车间", true)


func _build_s5(host: Node2D) -> void:
	room_box(host, 1152, true)
	var gw := touch_gate_west(host, "S4_GATE", "east")
	# 最后一个巢在竞技场实体边界之外，死后不用重打已经清过的哨塔。
	nest(host, "CourtyardNest", 160.0, FLOOR_Y)
	step(host, "CourtyardWestStep", Vector2(288.0, FLOOR_Y - 24.0), 96.0, "iron")
	step(host, "CourtyardEastStep", Vector2(832.0, FLOOR_Y - 24.0), 96.0, "iron")
	_machine(host, "res://assets/env/authored/fence.png", Vector2(480.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/bone_slag.png", Vector2(624.0, FLOOR_Y))
	var arr := guide_arrow(host, "ArrowHeart", Vector2(1000.0, FLOOR_Y - 64.0), GuideArrow.Dir.RIGHT, "炉座", false)
	var heart := forge_heart(host, 1040.0, FLOOR_Y)
	# 炉座保留 ForgeHeart 自带的祭坛/中央区域剪影（bg_altar_cut），不再压成控制台贴图：
	# 「炉座」和「控制台」是两种不同的叙事物件，剪影必须一眼可辨。
	if SaveData.has_flag("boss_dead") and not TrialRun.active():
		StageRoomMemory.mark_cleared(stage_id_val, "S5")
	var foe := stage_boss(host, "S5", "Executioner", "executioner", Vector2(704.0, FLOOR_Y),
			224.0, 960.0, [gw, heart], [arr], "boss_dead", "s1_r5_boss_down")
	if foe == null:
		heart.unlock()
		return
	heart.lock()
	for i in 2:
		enemy(host, "CourtyardHound%d" % (i + 1), "scrapper", Vector2(432.0 + 384.0 * i, FLOOR_Y),
				{"patrol_range": 24.0, "aggro_range": 140.0, "lose_range": 240.0})
	foe.slain.connect(func() -> void:
		heart.unlock()
		GameEvents.voice_triggered.emit("s1_r6_heart", false)
	)
	var hp := foe.get_node_or_null("Health") as Health
	if hp != null:
		hp.changed.connect(func(cur: int, mx: int) -> void:
			if cur > 0 and cur <= mx / 2:
				GameEvents.voice_triggered.emit("s1_r5_boss_phase", false)
		)
