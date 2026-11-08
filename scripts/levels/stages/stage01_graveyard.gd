extends StageRoomBuilder
## 第一章室内工厂：沿用逐房玩法清单；S1..S5保留旧档语义，旧S6炉座映射到战后S5。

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


func _links(host: Node2D, west: String, east: String) -> void:
	if west != "":
		touch_gate_west(host, west, "east")
	if east != "":
		touch_gate_east(host, east, "west")


func _machine(host: Node2D, key: String, feet: Vector2, tint: Color = Color.WHITE) -> void:
	prop(host, key, feet, 1.0, tint, -3)


func _lore(host: Node2D, name_key: String, feet: Vector2) -> void:
	var text := ChapterText.stele_of("level01", name_key)
	var board := stele(host, name_key, feet, String(text.get("title", "")), String(text.get("text", "")))
	var fill := board.get_node_or_null("Fill") as Sprite2D
	if fill != null:
		var tex := DensityTextures.load_texture("res://assets/env/authored/control_stand.png")
		fill.texture = tex
		fill.region_enabled = false
		fill.scale = Vector2.ONE
		fill.position = Vector2(-float(tex.get_width()) * 0.5, -float(tex.get_height()))
		fill.modulate = Color.WHITE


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
	toxin_pit(host, "RotPitWest", 288.0, 416.0, 32.0, "iron")
	toxin_pit(host, "RotPitEast", 576.0, 704.0, 32.0, "iron")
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
	toxin_pit(host, "BridgeRot", 288.0, 736.0, 32.0, "iron")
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
	waymark(host, Vector2(320.0, FLOOR_Y), "续火")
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
	waymark(host, Vector2(144.0, FLOOR_Y), "守炉")
	guide_arrow(host, "ArrowGate", Vector2(656.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "熔铁闸门", true)


func _build_gate(host: Node2D) -> void:
	room_box(host, 880, true)
	_links(host, "S3_KEEPER", "S5")
	nest(host, "GateNest", 192.0, FLOOR_Y)
	rusty_gate(host, "KilnGate", Vector2(688.0, FLOOR_Y - 64.0))
	# 锈门两侧高墙阻止直接跳越，门洞仍有64px站立净空。
	platform(host, "GateLintel", Vector2(672.0, 96.0), Vector2(48.0, 160.0), "iron", false, false)
	_machine(host, "res://assets/env/authored/iron_arch.png", Vector2(696.0, FLOOR_Y), Color(0.45, 0.50, 0.50))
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
	var heart_fill := heart.get_node_or_null("Fill") as Sprite2D
	if heart_fill != null:
		var tex := DensityTextures.load_texture("res://assets/env/authored/control_stand.png")
		heart_fill.texture = tex
		heart_fill.scale = Vector2.ONE
		heart_fill.position = Vector2(8.0 - float(tex.get_width()) * 0.5, 32.0 - float(tex.get_height()))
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
