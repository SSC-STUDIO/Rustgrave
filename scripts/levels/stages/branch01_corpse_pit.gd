extends StageRoomBuilder
## Branch01 · 废冢尸堆（五房扩展 · 地下弃骸坑）。
##
## 可从 `Stage01/S2_FORK` 的可破坏墙进入；房间与交互物保留供新剧本使用。
## 全程封闭地下坑道（`indoor_box=true` + 地下坑洞背景，无室外月亮/天空）。

const FILTER_SCENE := preload("res://scenes/interactables/FilterGear.tscn")
const COFFIN_ART := "res://assets/env/authored/coffin_rack.png"
const MARKER_ART := "res://assets/env/authored/grave_marker.png"
const BONE_ART := "res://assets/env/authored/bone_slag.png"
const RUBBLE_ART := "res://assets/env/authored/rubble.png"
const ARCH_ART := "res://assets/env/authored/iron_arch.png"
const RELIC_ART := "res://assets/env/authored/keeper_reliquary.png"
const PANEL_ART := "res://assets/env/authored/metal_panel.png"
const SKULL_COL_ART := "res://assets/env/authored/skull_column_hd.png"
const DOOR_ARCH_ART := "res://assets/env/authored/door_arch_hd.png"
const RUBBLE_STONE_ART := "res://assets/env/authored/rubble_stone_hd.png"
const CHAIN_ART := "res://assets/env/authored/chain_hd.png"
const PIPE_VALVE_ART := "res://assets/env/authored/pipe_valve_hd.png"
const SLAG_TINT := Color(0.76, 1.04, 0.72)
const PIT_ARCH_TINT := Color(0.72, 0.84, 0.86)
const PIT_CHAIN_TINT := Color(0.74, 0.82, 0.80, 0.90)


func _init() -> void:
	configure_stage("branch01", "graveyard")


func title() -> String:
	return ChapterText.title_of("branch01")


func theme() -> String:
	return "graveyard"


func skin() -> String:
	return "ground"


func indoors() -> bool:
	return true


func motes() -> String:
	return "ash"


func weather_recipe() -> Dictionary:
	return {}


func room_ids() -> Array[String]:
	return ["B1", "B2", "B3", "B4", "B5"]


func default_room() -> String:
	return "B1"


func entry_spawn() -> Vector2:
	return Vector2(96.0, FLOOR_Y)


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"B1":
			if spawn_tag == "east":
				return Vector2(704.0, FLOOR_Y)
			return Vector2(96.0, FLOOR_Y)
		"B2":
			return Vector2(800.0, FLOOR_Y) if spawn_tag == "east" else Vector2(64.0, FLOOR_Y)
		"B3":
			return Vector2(832.0, FLOOR_Y) if spawn_tag == "east" else Vector2(64.0, FLOOR_Y)
		"B4":
			return Vector2(736.0, FLOOR_Y) if spawn_tag == "east" else Vector2(64.0, FLOOR_Y)
		"B5":
			return Vector2(560.0, FLOOR_Y) if spawn_tag == "east" else Vector2(64.0, FLOOR_Y)
	return Vector2(64.0, FLOOR_Y)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			_build_b1_entry_chute(host)
		"B2":
			_build_b2_drain_culvert(host)
		"B3":
			_build_b3_corpse_arena(host)
		"B4":
			_build_b4_ossuary_gallery(host)
		"B5":
			_build_b5_truth_vault(host)


func _build_b1_entry_chute(host: Node2D) -> void:
	room_box(host, 768, true, "ground", -32.0)
	# 上方工坊倾倒渣口的高台与碎屑坡道（保留旧测试依赖的 ReturnStage01 节点名与位置）。
	step(host, "ChuteRimW", Vector2(184.0, FLOOR_Y - 48.0), 112.0, "floating")
	step(host, "ChuteRimE", Vector2(368.0, FLOOR_Y - 64.0), 128.0, "floating")
	arch_gate(host, "ReturnStage01", Vector2(56.0, FLOOR_Y), "返回前一区域",
			"S2_FORK", "branch", "stage01")
	prop(host, DOOR_ARCH_ART, Vector2(96.0, FLOOR_Y), 0.92, PIT_ARCH_TINT, -3)
	prop(host, RUBBLE_ART, Vector2(140.0, FLOOR_Y))
	prop(host, MARKER_ART, Vector2(332.0, FLOOR_Y))
	prop(host, BONE_ART, Vector2(432.0, FLOOR_Y))
	prop(host, COFFIN_ART, Vector2(616.0, FLOOR_Y), 1.0, Color(0.84, 0.88, 0.90), -1)
	prop(host, RUBBLE_STONE_ART, Vector2(704.0, FLOOR_Y), 1.0, PIT_ARCH_TINT, -1)
	hanging(host, CHAIN_ART, Vector2(244.0, 0.0), PIT_CHAIN_TINT)
	hanging(host, CHAIN_ART, Vector2(548.0, 0.0), PIT_CHAIN_TINT)
	torch(host, 208.0, FLOOR_Y, Color(0.56, 0.84, 0.78))
	enemy(host, "ChuteHound", "scrapper", Vector2(520.0, FLOOR_Y))
	disobedience_line(host, "EnterPitVoice", Vector2(152.0, FLOOR_Y), Vector2(88.0, 96.0),
			"branch01", PackedStringArray(["b1_r1_enter"]))
	touch_gate_east(host, "B2", "west")


func _build_b2_drain_culvert(host: Node2D) -> void:
	room_box(host, 864, true, "ground", -32.0, Vector2(256.0, 512.0), Vector2.ZERO, false)
	toxin_pit(host, "SlagDrain", 256.0, 512.0, 32.0, "ground", SLAG_TINT)
	step(host, "SlagIslandA", Vector2(296.0, FLOOR_Y - 32.0), 64.0, "floating")
	step(host, "SlagIslandB", Vector2(408.0, FLOOR_Y - 48.0), 64.0, "floating")
	hook(host, "CulvertHook", Vector2(384.0, FLOOR_Y - 120.0))
	stele(host, "SlagLedgerStele", Vector2(132.0, FLOOR_Y), "遗迹碑铭", "")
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
	touch_gate_west(host, "B1", "east")
	touch_gate_east(host, "B3", "west")


func _build_b3_corpse_arena(host: Node2D) -> void:
	room_box(host, 896, true, "ground", -32.0)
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
	var west := touch_gate_west(host, "B2", "east")
	var east := touch_gate_east(host, "B4", "west")
	var next_arrow := guide_arrow(host, "EastArrow", Vector2(828.0, FLOOR_Y - 44.0), GuideArrow.Dir.RIGHT, "深处骸廊", false)
	wave_arena(
		host,
		"CorpsePitArena",
		"B3",
		96.0,
		800.0,
		[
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
		],
		"b1_r1_wave",
		"b1_r1_clear",
		{},
		[west, east],
		[next_arrow]
	)


func _build_b4_ossuary_gallery(host: Node2D) -> void:
	room_box(host, 800, true, "ground", -32.0)
	step(host, "VaultShelf", Vector2(368.0, FLOOR_Y - 52.0), 128.0, "floating")
	nest(host, "PitNest", 164.0, FLOOR_Y)
	stele(host, "HuskLedgerStele", Vector2(304.0, FLOOR_Y), "遗迹碑铭", "")
	prop(host, ARCH_ART, Vector2(228.0, FLOOR_Y), 1.0, Color(0.76, 0.86, 0.90), -1)
	prop(host, SKULL_COL_ART, Vector2(596.0, FLOOR_Y), 0.90, PIT_ARCH_TINT, -3)
	prop(host, COFFIN_ART, Vector2(420.0, FLOOR_Y - 52.0), 1.0, Color(0.86, 0.90, 0.92), -1)
	prop(host, COFFIN_ART, Vector2(520.0, FLOOR_Y), 1.0, Color(0.84, 0.88, 0.90), -1)
	prop(host, RELIC_ART, Vector2(640.0, FLOOR_Y), 1.0, Color(0.82, 0.88, 0.92), -1)
	prop(host, MARKER_ART, Vector2(376.0, FLOOR_Y))
	prop(host, BONE_ART, Vector2(476.0, FLOOR_Y))
	prop(host, BONE_ART, Vector2(604.0, FLOOR_Y))
	hanging(host, CHAIN_ART, Vector2(268.0, 0.0), PIT_CHAIN_TINT)
	hanging(host, CHAIN_ART, Vector2(544.0, 0.0), PIT_CHAIN_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.60, 0.86, 0.80))
	enemy(host, "OssuaryHound", "scrapper", Vector2(560.0, FLOOR_Y))
	enemy(host, "OssuarySkeleton", "skeleton", Vector2(688.0, FLOOR_Y))
	touch_gate_west(host, "B3", "east")
	touch_gate_east(host, "B5", "west")


func _build_b5_truth_vault(host: Node2D) -> void:
	room_box(host, 672, true, "ground", -32.0)
	platform(host, "TruthDais", Vector2(256.0, FLOOR_Y - 24.0), Vector2(160.0, 24.0), "ground")
	prop(host, SKULL_COL_ART, Vector2(148.0, FLOOR_Y), 0.90, PIT_ARCH_TINT, -3)
	prop(host, SKULL_COL_ART, Vector2(520.0, FLOOR_Y), 0.90, PIT_ARCH_TINT, -3)
	prop(host, PANEL_ART, Vector2(216.0, FLOOR_Y), 1.0, Color(0.72, 0.86, 0.92), -1)
	prop(host, RELIC_ART, Vector2(168.0, FLOOR_Y), 1.0, Color(0.82, 0.90, 0.94), -1)
	prop(host, ARCH_ART, Vector2(336.0, FLOOR_Y - 24.0), 1.0, Color(0.78, 0.92, 0.98), -1)
	prop(host, BONE_ART, Vector2(196.0, FLOOR_Y))
	prop(host, BONE_ART, Vector2(464.0, FLOOR_Y))
	prop(host, MARKER_ART, Vector2(504.0, FLOOR_Y))
	hanging(host, CHAIN_ART, Vector2(248.0, 0.0), PIT_CHAIN_TINT)
	hanging(host, CHAIN_ART, Vector2(424.0, 0.0), PIT_CHAIN_TINT)
	torch(host, 200.0, FLOOR_Y, Color(0.62, 0.88, 0.90))
	torch(host, 476.0, FLOOR_Y, Color(0.62, 0.88, 0.90))
	disobedience_line(host, "B5TerminalVoice", Vector2(200.0, FLOOR_Y), Vector2(120.0, 120.0),
			"branch01", PackedStringArray(["b1_r2_terminal"]))
	truth_terminal(host, "TruthFragment1", Vector2(336.0, FLOOR_Y - 24.0), "truth_1", "branch01")
	touch_gate_west(host, "B4", "east")
	arch_gate(host, "ExitToStage01", Vector2(576.0, FLOOR_Y), "返回检修岔口",
			"S2_FORK", "branch", "stage01", "", "branch01")
