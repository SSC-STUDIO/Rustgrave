extends StageRoomBuilder
## A1–A25 remain the main route. Each optional passage returns to its own entrance.

const Narration := preload("res://scripts/levels/campaign_narration.gd")
const Side := preload("res://scripts/data/side_routes.gd")
const Passages := preload("res://scripts/levels/stages/side_passages.gd")
const ROOM_WIDTHS := [880, 768, 1024, 864, 896, 1152, 768, 880, 928, 880, 960,
	768, 912, 896, 832, 960, 768, 960, 864, 896, 960, 768, 928, 960, 960]
const FILTER_SCENE := preload("res://scenes/interactables/FilterGear.tscn")
const BONE_ART := "res://assets/env/authored/bone_slag.png"
const ARCH_ART := "res://assets/env/authored/iron_arch.png"
const PIPE_VALVE_ART := "res://assets/env/authored/pipe_valve_hd.png"
const RUBBLE_STONE_ART := "res://assets/env/authored/rubble_stone_hd.png"
const SKULL_COL_ART := "res://assets/env/authored/skull_column_hd.png"
const MARKER_ART := "res://assets/env/authored/grave_marker.png"
const COFFIN_ART := "res://assets/env/authored/coffin_rack.png"
const CHAIN_ART := "res://assets/env/authored/chain_hd.png"
const BELL_HD := "res://assets/env/authored/bell_suspended_hd.png"
const DOOR_ARCH_HD := "res://assets/env/authored/door_arch_hd.png"
const SLAG_TINT := Color(0.76, 1.04, 0.72)
const PIT_ARCH_TINT := Color(0.72, 0.84, 0.86)
const PIT_CHAIN_TINT := Color(0.74, 0.82, 0.80, 0.90)
const AQUA_TINT := Color(0.74, 0.88, 0.84)
const VINE_TINT := Color(0.82, 0.94, 0.86, 0.95)
const BELL_TINT := Color(0.76, 0.88, 0.84)
const NAVE_STONE := Color(0.84, 0.88, 0.94)
const NAVE_TORCH := Color(1.0, 0.84, 0.62)
const SHOP_STEEL := Color(0.84, 0.86, 0.90)
const SHOP_TORCH := Color(1.0, 0.72, 0.42)
const BELL_STONE := Color(0.84, 0.84, 0.88)
const BELL_BRONZE := Color(0.92, 0.88, 0.82)
const BELL_CHAIN := Color(0.68, 0.72, 0.78)
const BELL_TORCH := Color(1.0, 0.78, 0.50)
const FORGE_STONE := Color(0.96, 0.84, 0.76)
const FORGE_TORCH := Color(1.0, 0.66, 0.32)
const CORE_STONE := Color(0.96, 0.84, 0.78)
const CORE_TORCH := Color(1.0, 0.64, 0.30)

var _active_room := "A1"

## 地图屏用的房间元数据（按房号，不依赖已清空的剧情目录）。
const RouteEmber := preload("res://scripts/levels/stages/route_ember.gd")
const Route := preload("res://scripts/data/campaign_route.gd")
const BOSS_ROOMS := Route.BOSS_ROOMS
const NEST_ROOMS := Route.NEST_ROOMS
const ARENA_ROOMS := Route.ARENA_ROOMS
const SECTIONS := Route.SECTIONS

## 房号 → 元数据：段落名、是否 Boss 房 / 有余烬巢 / 有竞技场。
static func room_info(room_id: String) -> Dictionary:
	var side := Side.number(room_id)
	if side:
		return {"number": side, "section": Route.section(Route.anchor(room_id)),
				"boss": false, "nest": false, "arena": side in Side.ARENAS,
				"challenge": Side.label(side), "width": float(Side.width(side))}
	var n := clampi(Route.number(room_id), 1, 25)
	var section := Route.section(n)
	return {
		"number": n,
		"section": section,
		"boss": n in BOSS_ROOMS,
		"nest": n in NEST_ROOMS,
		"arena": n in ARENA_ROOMS,
		"challenge": RouteEmber.description(room_id),
		"width": float(ROOM_WIDTHS[n - 1]),
	}

static func room_sections() -> Array:
	return SECTIONS.duplicate(true)

func _init() -> void:
	configure_stage("gauntlet", "industrial", "sparks")

func title() -> String:
	return "锈 墓 · 试 炼"

func room_ids() -> Array[String]:
	var ids: Array[String] = []
	for n in range(1, 26):
		ids.append("A%d" % n)
	if not TrialRun.active():
		for n in range(1, Side.ROOMS.size() + 1):
			ids.append("B%d" % n)
	return ids

func on_room_entered(_host: Node2D, id: String) -> void:
	Narration.enter(id)


func default_room() -> String:
	return "A1"

func boss_room() -> String:
	return "A25"

func theme() -> String:
	var n := Route.anchor(_active_room)
	if n <= 6: return "industrial"
	if n <= 11: return "undercroft"
	if n <= 16: return "cathedral"
	if n <= 21: return "belltower"
	return "forge_core"

func motes() -> String:
	match theme():
		"undercroft": return ""
		"cathedral", "belltower": return ""
		_: return "sparks"

func spawn_for_room(id: String, tag: String) -> Vector2:
	var side := Side.number(id)
	if side:
		return Vector2(Side.width(side) - 88 if tag == "east" else 88, FLOOR_Y)
	var n := clampi(Route.number(id), 1, ROOM_WIDTHS.size())
	if tag == "passage" and n in Side.HOSTS:
		return Vector2(Side.DOORS[Side.HOSTS.find(n)], FLOOR_Y)
	if tag == "east":
		return Vector2(float(ROOM_WIDTHS[n - 1]) - 88.0, FLOOR_Y - 56.0 if n == 9 else FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)

func _room_gates(host: Node2D, n: int) -> Array:
	var gates: Array = []
	if n > 1:
		gates.append(touch_gate_west(host, "A%d" % (n - 1), "east"))
	if n < 25:
		var height := FLOOR_Y - 56.0 if n == 9 else FLOOR_Y
		gates.append(touch_gate_east(host, "A%d" % (n + 1), "west", "", "", "", height))
	return gates

func build_room(host: Node2D, id: String) -> void:
	_active_room = id
	var side := Side.number(id)
	if side:
		Passages.build(self, host, side)
		return
	match id:
		"A1": _build_a1(host)
		"A2": _build_a2(host)
		"A3": _build_a3(host)
		"A4": _build_a4(host)
		"A5": _build_a5(host)
		"A6": _build_a6(host)
		"A7": _build_a7(host)
		"A8": _build_a8(host)
		"A9": _build_a9(host)
		"A10": _build_a10(host)
		"A11": _build_a11(host)
		"A12": _build_a12(host)
		"A13": _build_a13(host)
		"A14": _build_a14(host)
		"A15": _build_a15(host)
		"A16": _build_a16(host)
		"A17": _build_a17(host)
		"A18": _build_a18(host)
		"A19": _build_a19(host)
		"A20": _build_a20(host)
		"A21": _build_a21(host)
		"A22": _build_a22(host)
		"A23": _build_a23(host)
		"A24": _build_a24(host)
		"A25": _build_a25(host)
	var zone := Side.HOSTS.find(Route.number(id))
	if zone >= 0 and not TrialRun.active():
		Passages.entrance(self, host, zone)
	if not SaveData.campaign_read_only() and RouteEmber.ROUTES.has(id):
		_build_challenge(host, id)


func _build_challenge(host: Node2D, id: String) -> void:
	var target := Vector2.ZERO
	match id:
		"A4":
			target = Vector2(384, 186)
		"A9":
			step(host, "SluiceLoft", Vector2(88, 264), 160, "moss_float")
			rusty_gate(host, "SluiceSideDoor", Vector2(166, 200))
			target = Vector2(120, 246)
		"A14":
			collapsing(host, "WindowRunUp", Vector2(436, 232), 52, "stone_float",
					{"shake_time": 0.85, "respawn_time": 2.0})
			target = Vector2(523, 190)
		"A18":
			step(host, "ScrapLoft", Vector2(720, 238), 80, "iron_float")
			target = Vector2(754, 220)
		"A22":
			hook(host, "ForgeHoist", Vector2(350, 178))
			step(host, "ForgeLoft", Vector2(392, 144), 80, "basalt_float")
			target = Vector2(410, 126)
	if SaveData.campaign_rooms("route_rewards").has(id):
		RouteEmber.place_seal(group(host, "Props"), target)
		return
	var reward := RouteEmber.new()
	reward.name = "RouteEmber"
	reward.room_id = id
	reward.position = target
	group(host, "Props").add_child(reward)


func _machine(host: Node2D, key: String, feet: Vector2, tint: Color = Color.WHITE) -> void:
	prop(host, key, feet, 1.0, tint, -1)

## The first-stage rooms have an additional source dressing pass.
func _dress_factory(host: Node2D, n: int) -> void:
	var iron := Color(0.72, 0.82, 0.86)
	var cyan := Color(0.78, 0.90, 0.94)
	var arch := Color(0.68, 0.76, 0.82)
	var rows: Array = []
	var chains: Array = []
	var hearth := 0.0
	match n:
		1:
			rows = [[RUBBLE_STONE_ART, 316.0, iron], [PIPE_VALVE_ART, 592.0, iron], [MARKER_ART, 736.0, cyan]]
			chains = [360.0, 620.0]
			hearth = 800.0
		2:
			rows = [[MARKER_ART, 152.0, cyan], ["res://assets/env/authored/fence.png", 300.0, iron], [PIPE_VALVE_ART, 476.0, iron], [RUBBLE_STONE_ART, 648.0, iron]]
			chains = [200.0, 520.0]
			hearth = 96.0
		3:
			rows = [[MARKER_ART, 168.0, cyan], [ARCH_ART, 332.0, arch], [RUBBLE_STONE_ART, 528.0, iron], [PIPE_VALVE_ART, 736.0, iron], [MARKER_ART, 968.0, cyan]]
			chains = [420.0, 900.0]
			hearth = 112.0
		6:
			rows = [[COFFIN_ART, 232.0, iron], [ARCH_ART, 320.0, arch], [ARCH_ART, 820.0, arch], [MARKER_ART, 968.0, cyan]]
			chains = [360.0, 620.0, 860.0]
			hearth = 100.0
	for row in rows:
		_machine(host, String(row[0]), Vector2(float(row[1]), FLOOR_Y), row[2])
	for x in chains:
		hanging(host, "res://assets/env/authored/chain.png", Vector2(float(x), 0.0), Color(0.88, 0.82, 0.72, 0.92))
	torch(host, hearth)

class CompletionGate extends RoomGate:
	var boss_defeated := false

	func is_gate_open() -> bool:
		if TrialRun.active():
			return not locked and boss_defeated
		return super.is_gate_open()

	func interact(actor: Node) -> void:
		if not is_gate_open():
			super.interact(actor)
			return
		if TrialRun.active():
			TrialRun.reach_goal()
			return
		if not is_inside_tree() or get_tree().has_group("campaign_finish"):
			return
		var result := Narration.settle(actor)
		if result == "":
			GameEvents.announcement.emit("Save failed · try the gate again" if LocaleCatalog.is_english() else "未能保存 · 请再次使用终门")
			return
		var report := preload("res://scripts/ui/ember_recap.gd").new()
		GameContext.ui_host(self).add_child(report)
		report.finish_campaign(result != "repeat")


func _completion_gate(host: Node2D) -> CompletionGate:
	var gate := CompletionGate.new()
	gate.name = "GauntletCompletionGate"
	gate.mode = RoomGate.Mode.INTERACT
	gate.position = Vector2(840.0, FLOOR_Y)
	gate.gate_label = "通关"
	gate.requires_flag = "a25_boss_dead"
	group(host, "Props").add_child(gate)
	return gate


func _gauntlet_boss(host: Node2D, n: int, boss_name: String, kind: String,
		pos: Vector2, left: float, right: float, gates: Array, arrows: Array) -> Node2D:
	var id := "A%d" % n
	var flag := "a%d_boss_dead" % n
	if SaveData.has_flag(flag) and not TrialRun.active():
		StageRoomMemory.mark_cleared(stage_id_val, id)
	var foe := stage_boss(host, id, boss_name, kind, pos, left, right, gates, arrows, flag, "")
	if foe != null and foe.has_signal("slain"):
		var arena := boss_arena(host, boss_name) as BossArena
		if arena != null and Narration.Text.WHISPER.has(n):
			arena.arena_started.connect(Narration.whisper.bind(n), CONNECT_ONE_SHOT)
		foe.connect("slain", Narration.judgment.bind(n), CONNECT_ONE_SHOT)
		# stage_boss records its flag first; persist it even before the next room swap.
		foe.connect("slain", func() -> void: SaveData.persist_progress(), CONNECT_ONE_SHOT)
	return foe

func _campaign_core(host: Node2D, label: String, pos: Vector2, core_id: StringName) -> void:
	if SaveData.campaign_read_only() or SaveData.save_owns_core(core_id):
		return
	pickup(host, label, pos, core_id)


func _build_a1(host: Node2D) -> void:
	room_box(host, 880, true)
	_room_gates(host, 1)
	nest(host, "WakeNest", 240.0, FLOOR_Y)

	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(400.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/ore_cart.png", Vector2(520.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/control_stand.png", Vector2(648.0, FLOOR_Y))

	guide_arrow(host, "ArrowEast", Vector2(768.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)


	_dress_factory(host, 1)

func _build_a2(host: Node2D) -> void:
	room_box(host, 768, true)
	_room_gates(host, 2)

	_campaign_core(host, "KilnCorePickup", Vector2(250, FLOOR_Y - 18), &"kiln_core")
	step(host, "PathLoadingBay", Vector2(352.0, FLOOR_Y - 24.0), 128.0, "iron")
	_machine(host, "res://assets/env/authored/warning_plate.png", Vector2(408.0, FLOOR_Y - 24.0))
	_machine(host, "res://assets/env/authored/rubble.png", Vector2(632.0, FLOOR_Y))
	enemy(host, "WakeHound", "scrapper", Vector2(560.0, FLOOR_Y),
			{"patrol_range": 32.0, "aggro_range": 160.0, "lose_range": 260.0})

	guide_arrow(host, "ArrowPool", Vector2(656.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)


	_dress_factory(host, 2)

func _build_a3(host: Node2D) -> void:
	room_box(host, 1024, true)
	var gates := _room_gates(host, 3)
	_campaign_core(host, "TetherCorePickup", Vector2(866, FLOOR_Y - 18), &"tether_core")
	step(host, "CryptWestLedge", Vector2(256.0, FLOOR_Y - 24.0), 112.0, "iron")
	step(host, "CryptEastStep", Vector2(512.0, FLOOR_Y - 24.0), 80.0, "iron")
	step(host, "CryptEastLedge", Vector2(624.0, FLOOR_Y - 48.0), 128.0, "iron")
	_machine(host, "res://assets/env/authored/iron_arch.png", Vector2(448.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/rubble.png", Vector2(832.0, FLOOR_Y))
	var arr := guide_arrow(host, "ArrowEast", Vector2(912.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	var waves := [[
		{"kind": "spitter", "pos": Vector2(312.0, FLOOR_Y - 24.0)},
		{"kind": "spitter", "pos": Vector2(688.0, FLOOR_Y - 48.0)},
		{"kind": "scrapper", "pos": Vector2(448.0, FLOOR_Y)},
	]]
	wave_arena(host, "CryptWaveArena", "A3", 96.0, 944.0, waves, "", "", {}, gates, [arr])


	_dress_factory(host, 3)

func _build_a4(host: Node2D) -> void:
	room_box(host, 864, true, "ground", -32.0, Vector2(256.0, 512.0), Vector2.ZERO, false)
	_room_gates(host, 4)
	toxin_pit(host, "SlagDrain", 256.0, 512.0, 32.0, "ground", SLAG_TINT)
	step(host, "SlagIslandA", Vector2(296.0, FLOOR_Y - 32.0), 64.0, "floating")
	step(host, "SlagIslandB", Vector2(408.0, FLOOR_Y - 48.0), 64.0, "floating")
	hook(host, "CulvertHook", Vector2(384.0, FLOOR_Y - 120.0))

	var filter := FILTER_SCENE.instantiate() as FilterGear
	filter.name = "CulvertFilter"
	filter.position = Vector2(560.0 - 6.0, FLOOR_Y - 12.0)
	group(host, "Props").add_child(filter)
	prop(host, ARCH_ART, Vector2(192.0, FLOOR_Y), 1.0, Color(0.76, 0.86, 0.88), -1)
	prop(host, PIPE_VALVE_ART, Vector2(576.0, FLOOR_Y), 1.0, PIT_ARCH_TINT, -1)
	prop(host, BONE_ART, Vector2(616.0, FLOOR_Y))
	prop(host, RUBBLE_STONE_ART, Vector2(736.0, FLOOR_Y), 1.0, PIT_ARCH_TINT, -1)
	hanging(host, CHAIN_ART, Vector2(348.0, 0.0), PIT_CHAIN_TINT)
	hanging(host, CHAIN_ART, Vector2(656.0, 0.0), PIT_CHAIN_TINT)
	torch(host, 184.0, FLOOR_Y, Color(0.56, 0.84, 0.78))
	torch(host, 704.0, FLOOR_Y, Color(0.56, 0.84, 0.78))
	enemy(host, "MudSkeleton", "skeleton", Vector2(212.0, FLOOR_Y))
	enemy(host, "CulvertSpitter", "spitter", Vector2(684.0, FLOOR_Y))


func _build_a5(host: Node2D) -> void:
	room_box(host, 896, true, "ground", -32.0)
	var gates := _room_gates(host, 5)
	nest(host, "PreBossNest", 96.0, FLOOR_Y)
	step(host, "StepW", Vector2(120.0, FLOOR_Y - 24.0), 56.0, "floating")
	step(host, "LedgeW", Vector2(192.0, FLOOR_Y - 48.0), 112.0, "floating")
	step(host, "LedgeE", Vector2(592.0, FLOOR_Y - 48.0), 112.0, "floating")
	step(host, "StepE", Vector2(720.0, FLOOR_Y - 24.0), 56.0, "floating")
	destructible(host, "OssuaryBlastUrn", &"blast_urn", Vector2(248.0, FLOOR_Y - 48.0))
	prop(host, SKULL_COL_ART, Vector2(148.0, FLOOR_Y), 0.92, PIT_ARCH_TINT, -3)
	prop(host, SKULL_COL_ART, Vector2(748.0, FLOOR_Y), 0.92, PIT_ARCH_TINT, -3)
	prop(host, MARKER_ART, Vector2(248.0, FLOOR_Y - 48.0))
	prop(host, COFFIN_ART, Vector2(448.0, FLOOR_Y), 1.0, Color(0.82, 0.86, 0.88), -1)
	prop(host, BONE_ART, Vector2(360.0, FLOOR_Y))
	prop(host, BONE_ART, Vector2(544.0, FLOOR_Y))
	prop(host, MARKER_ART, Vector2(648.0, FLOOR_Y - 48.0))
	hanging(host, CHAIN_ART, Vector2(340.0, 0.0), PIT_CHAIN_TINT)
	hanging(host, CHAIN_ART, Vector2(560.0, 0.0), PIT_CHAIN_TINT)
	torch(host, 448.0, FLOOR_Y, Color(0.62, 0.86, 0.76))


	var next_arrow := guide_arrow(host, "EastArrow", Vector2(828.0, FLOOR_Y - 44.0), GuideArrow.Dir.RIGHT, "", false)
	wave_arena(host, "CorpsePitArena", "A5", 96.0, 800.0, [
			[
				{"kind": "skeleton", "pos": Vector2(340.0, FLOOR_Y)},
				{"kind": "skeleton", "pos": Vector2(540.0, FLOOR_Y)},
				{"kind": "scrapper", "pos": Vector2(452.0, FLOOR_Y)},
			],
			[
				{"kind": "skeleton", "pos": Vector2(268.0, FLOOR_Y)},
				{"kind": "spitter", "pos": Vector2(616.0, FLOOR_Y)},
				{"kind": "scrapper", "pos": Vector2(448.0, FLOOR_Y)},
			],
		], "", "", {}, gates, [next_arrow])


func _build_a6(host: Node2D) -> void:
	room_box(host, 1152, true)
	var gates := _room_gates(host, 6)
	nest(host, "CourtyardNest", 160.0, FLOOR_Y)
	step(host, "CourtyardWestStep", Vector2(288.0, FLOOR_Y - 24.0), 96.0, "iron")
	step(host, "CourtyardEastStep", Vector2(832.0, FLOOR_Y - 24.0), 96.0, "iron")
	_machine(host, "res://assets/env/authored/fence.png", Vector2(480.0, FLOOR_Y))
	_machine(host, "res://assets/env/authored/bone_slag.png", Vector2(624.0, FLOOR_Y))
	var arr := guide_arrow(host, "ArrowEast", Vector2(1000.0, FLOOR_Y - 64.0), GuideArrow.Dir.RIGHT, "", false)
	var foe := _gauntlet_boss(host, 6, "Executioner", "executioner", Vector2(704.0, FLOOR_Y), 224.0, 960.0, gates, [arr])
	if foe != null:
		for i in 2:
			enemy(host, "CourtyardHound%d" % (i + 1), "scrapper", Vector2(432.0 + 384.0 * i, FLOOR_Y), {"patrol_range": 24.0, "aggro_range": 140.0, "lose_range": 240.0})
	_dress_factory(host, 6)

func _build_a7(host: Node2D) -> void:
	room_box(host, 768, true, "moss", -32.0, Vector2(360.0, 488.0), Vector2.ZERO, false)
	_room_gates(host, 7)
	nest(host, "ConduitEntryNest", 192.0, FLOOR_Y)
	toxin_pit(host, "DripPit", 360.0, 488.0, 32.0, "moss")
	step(host, "DripStep", Vector2(392.0, FLOOR_Y - 28.0), 64.0, "moss_float")
	force_zone(host, "ConduitCurrent", Rect2(352.0, FLOOR_Y - 92.0, 144.0, 64.0), "water",
			Vector2(42.0, 0.0), {"gust_period": 5.2, "gust_duty": 0.55})
	step(host, "ConduitShelfE", Vector2(560.0, FLOOR_Y - 32.0), 80.0, "moss_float")
	destructible(host, "EntryBramble", &"bramble_knot", Vector2(600.0, FLOOR_Y - 32.0))
	prop(host, "arch", Vector2(280.0, FLOOR_Y))
	prop(host, "pipe_valve", Vector2(520.0, FLOOR_Y))
	prop(host, RUBBLE_STONE_ART, Vector2(676.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "vine", Vector2(152.0, 0.0), VINE_TINT)
	hanging(host, "vine", Vector2(332.0, 0.0), VINE_TINT)
	hanging(host, "chain", Vector2(520.0, 0.0), AQUA_TINT)
	torch(host, 220.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 640.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	guide_arrow(host, "ArrowEast", Vector2(676.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)

func _build_a8(host: Node2D) -> void:
	room_box(host, 880, true, "moss", -48.0)
	var gates := _room_gates(host, 8)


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

	var arr := guide_arrow(host, "ArrowBell", Vector2(792.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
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
	wave_arena(host, "MossWaveArena", "A8", 64.0, 816.0, waves, "", "", {}, gates, [arr])


func _build_a9(host: Node2D) -> void:
	room_box(host, 928, true, "moss", -48.0, Vector2(416.0, 560.0))
	_room_gates(host, 9)
	step(host, "StepClimbA", Vector2(280.0, FLOOR_Y - 28.0), 96.0, "moss_float")
	hook(host, "SluiceHook", Vector2(488.0, FLOOR_Y - 120.0))
	step(host, "BridgeMid", Vector2(424.0, FLOOR_Y - 56.0), 128.0, "moss_float")
	step(host, "BridgeEast", Vector2(600.0, FLOOR_Y - 56.0), 328.0, "moss_float")
	force_zone(host, "SluiceBridgeSurge", Rect2(624.0, FLOOR_Y - 120.0, 152.0, 64.0), "water",
			Vector2(-38.0, 0.0), {"gust_period": 5.0, "gust_duty": 0.55})
	destructible(host, "SluiceCache", &"ember_cache", Vector2(744.0, FLOOR_Y - 56.0))

	prop(host, "arch", Vector2(180.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(724.0, FLOOR_Y - 56.0), 1.0, AQUA_TINT, -1)
	prop(host, RUBBLE_STONE_ART, Vector2(660.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "chain", Vector2(416.0, -16.0), AQUA_TINT)
	hanging(host, "chain", Vector2(560.0, -16.0), AQUA_TINT)
	hanging(host, "vine", Vector2(228.0, -16.0), VINE_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 780.0, FLOOR_Y - 56.0, Color(0.96, 0.72, 0.42))

	guide_arrow(host, "ArrowUpHook", Vector2(336.0, FLOOR_Y - 84.0), GuideArrow.Dir.UP, "", true)
	guide_arrow(host, "ArrowBridgeEast", Vector2(828.0, FLOOR_Y - 112.0), GuideArrow.Dir.RIGHT, "", true)
	prop(host, "warning_plate", Vector2(388.0, FLOOR_Y))


	touch_gate_pit(host, 488.0, 128.0, "A10", "west")

func _build_a10(host: Node2D) -> void:
	room_box(host, 880, true, "moss", -48.0)
	var gates := _room_gates(host, 10)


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
	prop(host, RUBBLE_STONE_ART, Vector2(560.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, "vine", Vector2(360.0, -16.0), VINE_TINT)
	hanging(host, "chain", Vector2(584.0, -16.0), AQUA_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 640.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	reward(host, "WardenBladeRelic", Vector2(688.0, FLOOR_Y - 7.0),
			"equipment", "scavenger_blade", EquipmentCatalog.scavenger_blade().display_name)
	var arr := guide_arrow(host, "ArrowWarden", Vector2(796.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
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
	wave_arena(host, "SluiceBridgeArena", "A10", 224.0, 816.0, waves, "", "", {}, gates, [arr])


func _build_a11(host: Node2D) -> void:
	room_box(host, 960, true, "moss", -48.0)
	var gates := _room_gates(host, 11)


	prop(host, "arch", Vector2(220.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, DOOR_ARCH_HD, Vector2(864.0, FLOOR_Y), 1.0, AQUA_TINT, -3)
	prop(host, "pipe_valve", Vector2(720.0, FLOOR_Y))
	prop(host, RUBBLE_STONE_ART, Vector2(440.0, FLOOR_Y), 1.0, AQUA_TINT, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_TINT)
	hanging(host, "chain", Vector2(204.0, -16.0), AQUA_TINT)
	hanging(host, "chain", Vector2(752.0, -16.0), AQUA_TINT)
	torch(host, 220.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	torch(host, 740.0, FLOOR_Y, Color(0.62, 0.88, 0.9))
	var arr := guide_arrow(host, "ArrowExit", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	_gauntlet_boss(host, 11, "CapstanWarden", "capstan_warden", Vector2(660.0, FLOOR_Y), 64.0, 896.0, gates, [arr])

func _build_a12(host: Node2D) -> void:
	room_box(host, 768, true, "stone", -48.0)
	_room_gates(host, 12)
	nest(host, "CathedralEntryNest", 184.0, FLOOR_Y)
	step(host, "NaveCandleStep", Vector2(296.0, FLOOR_Y - 28.0), 72.0, "stone")
	candle_bridge(host, "NaveCandleSpan", Vector2(400.0, FLOOR_Y - 56.0), 112.0,
			Vector2(332.0, FLOOR_Y - 28.0))
	step(host, "NaveSecretLoft", Vector2(544.0, FLOOR_Y - 56.0), 96.0, "stone")
	destructible(host, "NaveEmberCache", &"ember_cache", Vector2(596.0, FLOOR_Y - 56.0))
	prop(host, "column", Vector2(104.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "column", Vector2(320.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(512.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "gargoyle", Vector2(636.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "rubble_dry", Vector2(424.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	hanging(host, CHAIN_ART, Vector2(248.0, -16.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(580.0, -16.0), NAVE_STONE)
	torch(host, 240.0, FLOOR_Y, NAVE_TORCH)
	torch(host, 608.0, FLOOR_Y, NAVE_TORCH)
	guide_arrow(host, "ArrowPlaza", Vector2(680.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)


func _build_a13(host: Node2D) -> void:
	room_box(host, 912, true, "stone", -48.0)
	var gates := _room_gates(host, 13)


	step(host, "NavePewW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "NavePewE", Vector2(592.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "ChoirGallery", Vector2(368.0, FLOOR_Y - 60.0), 176.0, "stone")
	pendulum(host, "NaveCenserPendulum", Vector2(456.0, -16.0), 216.0,
			{"skin": "clapper", "swing_deg": 38.0, "period": 4.8, "phase": 0.25})
	destructible(host, "PlazaBlastUrn", &"blast_urn", Vector2(456.0, FLOOR_Y - 60.0))
	prop(host, "column", Vector2(140.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(304.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "gargoyle", Vector2(456.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(608.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "column", Vector2(772.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "rubble_dry", Vector2(388.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	prop(host, "rubble_dry", Vector2(532.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	hanging(host, CHAIN_ART, Vector2(228.0, -16.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(684.0, -16.0), NAVE_STONE)
	torch(host, 336.0, FLOOR_Y, NAVE_TORCH)
	torch(host, 576.0, FLOOR_Y, NAVE_TORCH)

	var arr := guide_arrow(host, "ArrowNave", Vector2(828.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	var waves := [
		[
			{"kind": "skeleton", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "ghost", "pos": Vector2(580.0, FLOOR_Y - 56.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(380.0, FLOOR_Y)},
			{"kind": "spitter", "pos": Vector2(640.0, FLOOR_Y - 28.0)},
		],
		[
			{"kind": "skeleton", "pos": Vector2(272.0, FLOOR_Y - 28.0)},
			{"kind": "ghost", "pos": Vector2(460.0, FLOOR_Y - 64.0)},
			{"kind": "scrapper", "pos": Vector2(620.0, FLOOR_Y)},
		],
	]
	wave_arena(host, "CathedralPlazaArena", "A13", 64.0, 848.0, waves, "", "", {}, gates, [arr])


func _build_a14(host: Node2D) -> void:
	room_box(host, 896, true, "stone", -96.0, Vector2(480.0, 576.0), Vector2.ZERO, false)
	_room_gates(host, 14)
	step(host, "NaveVaultStep", Vector2(208.0, FLOOR_Y - 32.0), 80.0, "stone")
	candle_bridge(host, "NaveCandleSpan", Vector2(320.0, FLOOR_Y - 64.0), 112.0,
			Vector2(272.0, FLOOR_Y - 32.0))
	toxin_pit(host, "HolyWaterPit", 480.0, 576.0, 32.0, "stone")
	collapsing(host, "HolyWaterCollapse", Vector2(480.0, FLOOR_Y - 32.0), 96.0, "stone_float",
			{"shake_time": 0.7, "respawn_time": 3.0})
	gear(host, "ChandelierGear", Vector2(622.0, 234.0), 16.0)
	step(host, "HighWindowShelf", Vector2(496.0, 208.0), 96.0, "stone")
	destructible(host, "HighWindowCache", &"ember_cache", Vector2(560.0, 208.0))
	enemy(host, "VaultSpitter", "spitter", Vector2(752.0, FLOOR_Y))
	enemy(host, "VaultGhost", "ghost", Vector2(688.0, FLOOR_Y - 64.0))
	prop(host, "column", Vector2(128.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "column", Vector2(288.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(704.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "gargoyle", Vector2(800.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "rubble_dry", Vector2(400.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	prop(host, "rubble_dry", Vector2(640.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	hanging(host, CHAIN_ART, Vector2(240.0, -64.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(448.0, -64.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(656.0, -64.0), NAVE_STONE)
	torch(host, 344.0, FLOOR_Y, NAVE_TORCH)
	torch(host, 736.0, FLOOR_Y, NAVE_TORCH)
	guide_arrow(host, "ArrowCryptPath", Vector2(820.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)


func _build_a15(host: Node2D) -> void:
	room_box(host, 832, true, "stone", -48.0)
	var gates := _room_gates(host, 15)


	nest(host, "CryptPreBossNest", 160.0, FLOOR_Y)
	step(host, "CryptAltarStep", Vector2(432.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "CryptBalconyW", Vector2(256.0, FLOOR_Y - 56.0), 96.0, "stone")
	candle_bridge(host, "CryptCandleBridge", Vector2(392.0, FLOOR_Y - 84.0), 144.0,
			Vector2(304.0, FLOOR_Y - 56.0))
	step(host, "CryptBalconyE", Vector2(576.0, FLOOR_Y - 56.0), 112.0, "stone")
	destructible(host, "CryptHealingUrn", &"rust_urn", Vector2(640.0, FLOOR_Y - 56.0))
	prop(host, "column", Vector2(112.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "skull_column", Vector2(360.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "skull_column", Vector2(600.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "gargoyle", Vector2(716.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "rubble_dry", Vector2(276.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	hanging(host, CHAIN_ART, Vector2(300.0, -16.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(552.0, -16.0), NAVE_STONE)
	torch(host, 240.0, FLOOR_Y, NAVE_TORCH)
	torch(host, 668.0, FLOOR_Y, NAVE_TORCH)
	reward(host, "CryptScholarRelic", Vector2(240.0, FLOOR_Y - 7.0),
			"equipment", "scholar_cowl", EquipmentCatalog.for_id(&"scholar_cowl").display_name)
	var arr := guide_arrow(host, "ArrowChoir", Vector2(748.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	var waves := [
		[
			{"kind": "ghost", "pos": Vector2(420.0, FLOOR_Y - 56.0)},
			{"kind": "spitter", "pos": Vector2(620.0, FLOOR_Y)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(380.0, FLOOR_Y)},
			{"kind": "ghost", "pos": Vector2(560.0, FLOOR_Y - 64.0)},
			{"kind": "skeleton", "pos": Vector2(660.0, FLOOR_Y)},
		],
	]
	wave_arena(host, "CryptAmbushArena", "A15", 224.0, 768.0, waves, "", "", {}, gates, [arr])


func _build_a16(host: Node2D) -> void:
	room_box(host, 960, true, "stone", -48.0)
	var gates := _room_gates(host, 16)


	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(236.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "column", Vector2(220.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "altar", Vector2(196.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "column", Vector2(740.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "window", Vector2(724.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "door_arch", Vector2(864.0, FLOOR_Y), 1.0, NAVE_STONE, -3)
	prop(host, "rubble_dry", Vector2(416.0, FLOOR_Y), 1.0, NAVE_STONE, -1)
	hanging(host, CHAIN_ART, Vector2(316.0, -16.0), NAVE_STONE)
	hanging(host, CHAIN_ART, Vector2(644.0, -16.0), NAVE_STONE)
	torch(host, 200.0, FLOOR_Y, NAVE_TORCH)
	torch(host, 760.0, FLOOR_Y, NAVE_TORCH)
	_campaign_core(host, "EmberCorePickup", Vector2(784.0, FLOOR_Y - 32.0), &"ember_core")
	var arr := guide_arrow(host, "ArrowWorkshop", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	_gauntlet_boss(host, 16, "SilentChoir", "silent_choir", Vector2(640.0, FLOOR_Y), 64.0, 896.0, gates, [arr])

func _build_a17(host: Node2D) -> void:
	room_box(host, 768, true, "iron", -48.0)
	_room_gates(host, 17)
	nest(host, "WorkshopNest", 176.0, FLOOR_Y)
	step(host, "SlottingBench", Vector2(368.0, FLOOR_Y - 24.0), 112.0, "iron_float")
	conveyor(host, "SlottingGantryBelt", Vector2(516.0, FLOOR_Y - 56.0), 128.0, 34.0,
			"iron_float", {"flip_period": 4.2}, 16.0)
	cyclic(host, "WorkshopSteamA", Vector2(288.0, FLOOR_Y), "steam",
			{"reach": 44.0, "rest_time": 2.2, "telegraph_time": 0.75, "active_time": 0.55})
	reward(host, "BenchRelic", Vector2(424.0, FLOOR_Y - 24.0) - Vector2(0.0, 7.0),
			"equipment", "bone_amulet", EquipmentCatalog.bone_amulet().display_name)
	prop(host, ARCH_ART, Vector2(136.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, ARCH_ART, Vector2(656.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "res://assets/env/authored/press_machine.png", Vector2(304.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "res://assets/env/authored/drain_pump.png", Vector2(544.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "res://assets/env/authored/ore_cart.png", Vector2(616.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_STONE_ART, Vector2(244.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_ART, Vector2(220.0, -16.0), SHOP_STEEL)
	hanging(host, CHAIN_ART, Vector2(484.0, -16.0), SHOP_STEEL)
	torch(host, 240.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 608.0, FLOOR_Y, SHOP_TORCH)


	guide_arrow(host, "ArrowQuench", Vector2(680.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)

func _build_a18(host: Node2D) -> void:
	room_box(host, 960, true, "iron", -96.0, Vector2(432.0, 592.0), Vector2.ZERO, false)
	_room_gates(host, 18)
	nest(host, "ScrapYardNest", 160.0, FLOOR_Y)
	step(host, "ScrapApproach", Vector2(352.0, FLOOR_Y - 32.0), 96.0, "iron_float")
	# The eastern steps make the preserved gear crossing reversible without a hook.
	step(host, "ScrapReturnLow", Vector2(624.0, FLOOR_Y - 28.0), 80.0, "iron_float")
	step(host, "ScrapReturnHigh", Vector2(592.0, FLOOR_Y - 60.0), 32.0, "iron_float")
	collapsing(host, "ScrapCollapse", Vector2(448.0, FLOOR_Y - 48.0), 80.0, "iron_float",
			{"shake_time": 0.8, "respawn_time": 3.0})
	gear(host, "ScrapGear", Vector2(560.0, FLOOR_Y - 64.0), 16.0)
	toxin_pit(host, "PicklingTrough", 432.0, 592.0, 32.0, "iron")
	enemy(host, "ScrapSkeleton", "skeleton", Vector2(320.0, FLOOR_Y))
	enemy(host, "ScrapScrapper", "scrapper", Vector2(712.0, FLOOR_Y))
	destructible(host, "ScrapBlastUrn", &"blast_urn", Vector2(784.0, FLOOR_Y))
	prop(host, ARCH_ART, Vector2(136.0, FLOOR_Y), 1.0, SHOP_STEEL, -3)
	prop(host, "res://assets/env/authored/beam.png", Vector2(704.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "res://assets/env/authored/press_machine.png", Vector2(664.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, "res://assets/env/authored/drain_pump.png", Vector2(840.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	prop(host, RUBBLE_STONE_ART, Vector2(272.0, FLOOR_Y), 1.0, SHOP_STEEL, -1)
	hanging(host, CHAIN_ART, Vector2(232.0, -64.0), SHOP_STEEL)
	hanging(host, CHAIN_ART, Vector2(560.0, -64.0), SHOP_STEEL)
	hanging(host, CHAIN_ART, Vector2(824.0, -64.0), SHOP_STEEL)
	torch(host, 200.0, FLOOR_Y, SHOP_TORCH)
	torch(host, 664.0, FLOOR_Y, SHOP_TORCH)
	guide_arrow(host, "ArrowRainGate", Vector2(904.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "", true)


func _build_a19(host: Node2D) -> void:
	room_box(host, 864, true, "stone", -48.0)
	var gates := _room_gates(host, 19)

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

	var arr := guide_arrow(host, "ArrowShaft", Vector2(780.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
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
	wave_arena(host, "BellBaseArena", "A19", 224.0, 800.0, waves, "", "", {}, gates, [arr])


func _build_a20(host: Node2D) -> void:
	room_box(host, 896, true, "stone", -48.0)
	var gates := _room_gates(host, 20)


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

	var arr := guide_arrow(host, "ArrowFounder", Vector2(812.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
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
	wave_arena(host, "FoundryCorridorArena", "A20", 224.0, 832.0, waves, "", "", {}, gates, [arr])


func _build_a21(host: Node2D) -> void:
	room_box(host, 960, true, "stone", -48.0)
	var gates := _room_gates(host, 21)


	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(236.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(220.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "altar", Vector2(196.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "column", Vector2(740.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "window", Vector2(724.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "door_arch", Vector2(864.0, FLOOR_Y), 1.0, BELL_STONE, -3)
	prop(host, "rubble_dry", Vector2(392.0, FLOOR_Y), 1.0, BELL_STONE, -1)
	hanging(host, BELL_HD, Vector2(480.0, -16.0), BELL_BRONZE)
	hanging(host, "chain", Vector2(360.0, -16.0), BELL_CHAIN)
	hanging(host, "chain", Vector2(600.0, -16.0), BELL_CHAIN)
	torch(host, 224.0, FLOOR_Y, BELL_TORCH)
	torch(host, 736.0, FLOOR_Y, BELL_TORCH)
	var arr := guide_arrow(host, "ArrowRamparts", Vector2(800.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	_gauntlet_boss(host, 21, "BellFounder", "bell_founder", Vector2(640.0, FLOOR_Y), 64.0, 896.0, gates, [arr])

func _build_a22(host: Node2D) -> void:
	room_box(host, 768, true, "basalt", -48.0)
	_room_gates(host, 22)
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
	guide_arrow(host, "ArrowNightmare", Vector2(684.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", true)

func _build_a23(host: Node2D) -> void:
	room_box(host, 928, true, "basalt", -48.0)
	var gates := _room_gates(host, 23)
	nest(host, "PreBossNest", 160.0, FLOOR_Y)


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
	wave_arena(host, "PraetorianGauntlet", "A23", 64.0, 864.0, waves, "", "", {}, gates, [])


func _build_a24(host: Node2D) -> void:
	room_box(host, 960, true, "basalt", -48.0)
	var gates := _room_gates(host, 24)
	nest(host, "PreBossNest", 112.0, FLOOR_Y)


	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(240.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(312.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "skull_column", Vector2(220.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "skull_column", Vector2(740.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "rubble_dry", Vector2(648.0, FLOOR_Y), 1.0, FORGE_STONE, -1)
	prop(host, "column", Vector2(720.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	prop(host, "column", Vector2(820.0, FLOOR_Y), 1.0, FORGE_STONE, -3)
	hanging(host, "chain", Vector2(308.0, -16.0), FORGE_STONE)
	hanging(host, "chain", Vector2(652.0, -16.0), FORGE_STONE)
	torch(host, 200.0, FLOOR_Y, FORGE_TORCH)
	torch(host, 760.0, FLOOR_Y, FORGE_TORCH)
	var arr := guide_arrow(host, "ArrowDoor", Vector2(876.0, FLOOR_Y - 56.0), GuideArrow.Dir.RIGHT, "", false)
	_gauntlet_boss(host, 24, "Nightmare", "nightmare_boss", Vector2(680.0, FLOOR_Y), 64.0, 896.0, gates, [arr])


func _build_a25(host: Node2D) -> void:
	room_box(host, 960, true, "basalt", -64.0)
	var gates := _room_gates(host, 25)

	step(host, "BossFlankW", Vector2(144.0, FLOOR_Y - 32.0), 80.0, "basalt_float")
	step(host, "BossFlankE", Vector2(736.0, FLOOR_Y - 32.0), 80.0, "basalt_float")
	prop(host, "column", Vector2(132.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(240.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(304.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "skull_column", Vector2(220.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "column", Vector2(180.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "skull_column", Vector2(740.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, "rubble_dry", Vector2(660.0, FLOOR_Y), 1.0, CORE_STONE, -1)
	prop(host, "column", Vector2(720.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	prop(host, DOOR_ARCH_HD, Vector2(840.0, FLOOR_Y), 1.0, CORE_STONE, -3)
	hanging(host, "chain", Vector2(300.0, -32.0), CORE_STONE)
	hanging(host, "chain", Vector2(480.0, -32.0), CORE_STONE)
	hanging(host, "chain", Vector2(660.0, -32.0), CORE_STONE)
	torch(host, 192.0, FLOOR_Y, CORE_TORCH)
	torch(host, 768.0, FLOOR_Y, CORE_TORCH)


	var completion := _completion_gate(host)
	var boss := _gauntlet_boss(host, 25, "FurnaceMother", "furnace_mother",
			Vector2(560.0, FLOOR_Y), 64.0, 896.0, gates + [completion], [])
	if boss != null:
		var on_slain := func() -> void:
			completion.boss_defeated = true
			completion.queue_redraw()
		boss.connect("slain", on_slain, CONNECT_ONE_SHOT)
