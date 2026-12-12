extends StageRoomBuilder
## 支线裂·肆 · 无舌钟顶（3 房：B1 风道铁链廊 -> B2 护钟铁卫封锁战 -> B3 无舌真钟+收集物·肆）


func _init() -> void:
	configure_stage("branch04", "belltower")


func room_ids() -> Array[String]:
	return ["B1", "B2", "B3"]


func default_room() -> String:
	return "B1"


func spawn_for_room(p_room_id: String, spawn_tag: String) -> Vector2:
	match p_room_id:
		"B1":
			return Vector2(672.0, FLOOR_Y) if spawn_tag == "east" else Vector2(88.0, FLOOR_Y)
		"B2":
			return Vector2(784.0, FLOOR_Y) if spawn_tag == "east" else Vector2(84.0, FLOOR_Y)
		"B3":
			return Vector2(88.0, FLOOR_Y)
	return Vector2(88.0, FLOOR_Y)


func on_room_entered(_host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			GameEvents.voice_triggered.emit("b4_r1_enter", false)
		"B3":
			GameEvents.voice_triggered.emit("b4_r3_terminal", false)


func build_room(host: Node2D, p_room_id: String) -> void:
	match p_room_id:
		"B1":
			_build_b1(host)
		"B2":
			_build_b2(host)
		"B3":
			_build_b3(host)


const BELL_HD := "res://assets/env/authored/bell_suspended_hd.png"
const SUMMIT_STONE := Color(0.82, 0.86, 0.92)
const SUMMIT_BELL := Color(0.90, 0.90, 0.88)
const SUMMIT_CHAIN := Color(0.70, 0.76, 0.84)
const SUMMIT_TORCH := Color(0.84, 0.90, 1.0)


func _build_b1(host: Node2D) -> void:
	room_box(host, 768, true, "stone", -48.0)
	arch_gate(host, "BackToShaft", Vector2(64.0, FLOOR_Y), "降回钟井",
			"S2", "top", "stage05")
	nest(host, "SummitEntryNest", 176.0, FLOOR_Y)
	guide_arrow(host, "ArrowSummitDeep", Vector2(220.0, FLOOR_Y - 56.0),
			GuideArrow.Dir.RIGHT, "无舌钟顶", true)
	step(host, "ChainBridge", Vector2(320.0, FLOOR_Y - 28.0), 128.0, "stone")
	force_zone(host, "BellShaftGust", Rect2(272.0, FLOOR_Y - 124.0, 224.0, 124.0), "wind",
			Vector2(-46.0, 0.0), {"gust_period": 4.6, "gust_duty": 0.55})
	pendulum(host, "SummitClapperA", Vector2(384.0, -16.0), 224.0,
			{"skin": "clapper", "swing_deg": 36.0, "period": 4.4, "phase": 0.25})
	prop(host, "door_arch", Vector2(64.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "column", Vector2(180.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "gargoyle", Vector2(456.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "window", Vector2(576.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "column", Vector2(684.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "rubble_dry", Vector2(244.0, FLOOR_Y), 1.0, SUMMIT_STONE, -1)
	hanging(host, "chain", Vector2(280.0, -16.0), SUMMIT_CHAIN)
	hanging(host, "chain", Vector2(488.0, -16.0), SUMMIT_CHAIN)
	torch(host, 212.0, FLOOR_Y, SUMMIT_TORCH)
	torch(host, 624.0, FLOOR_Y, SUMMIT_TORCH)
	touch_gate_east(host, "B2", "west")


func _build_b2(host: Node2D) -> void:
	room_box(host, 864, true, "stone", -48.0)
	var gw := touch_gate_west(host, "B1", "east")
	var ge := touch_gate_east(host, "B3", "west")
	step(host, "BelfryLedgeW", Vector2(224.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "BelfryLedgeE", Vector2(544.0, FLOOR_Y - 28.0), 96.0, "stone")
	step(host, "ResonanceGallery", Vector2(368.0, FLOOR_Y - 60.0), 128.0, "stone")
	hook(host, "ResonanceHook", Vector2(432.0, FLOOR_Y - 124.0))
	pendulum(host, "ResonanceClapper", Vector2(432.0, -16.0), 196.0,
			{"skin": "clapper", "swing_deg": 34.0, "period": 4.8, "phase": 0.5})
	prop(host, "column", Vector2(144.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "window", Vector2(296.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "gargoyle", Vector2(432.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "window", Vector2(568.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "column", Vector2(720.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "rubble_dry", Vector2(368.0, FLOOR_Y), 1.0, SUMMIT_STONE, -1)
	hanging(host, BELL_HD, Vector2(432.0, -16.0), SUMMIT_BELL)
	hanging(host, "chain", Vector2(244.0, -16.0), SUMMIT_CHAIN)
	hanging(host, "chain", Vector2(620.0, -16.0), SUMMIT_CHAIN)
	torch(host, 208.0, FLOOR_Y, SUMMIT_TORCH)
	torch(host, 656.0, FLOOR_Y, SUMMIT_TORCH)

	var waves := [
		[
			{"kind": "gear_shield", "pos": Vector2(340.0, FLOOR_Y)},
			{"kind": "flying_demon", "pos": Vector2(560.0, FLOOR_Y - 72.0)},
		],
		[
			{"kind": "gear_shield", "pos": Vector2(300.0, FLOOR_Y)},
			{"kind": "gear_shield", "pos": Vector2(560.0, FLOOR_Y)},
			{"kind": "fire_skull", "pos": Vector2(432.0, FLOOR_Y - 68.0)},
		],
	]
	wave_arena(host, "SummitGuardArena", "B2", 64.0, 800.0, waves,
			"b4_r2_wave_start", "b4_r2_clear", {}, [gw, ge], [])


func _build_b3(host: Node2D) -> void:
	room_box(host, 672, true, "stone", -48.0)
	touch_gate_west(host, "B2", "east")
	prop(host, "column", Vector2(148.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "window", Vector2(244.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "altar", Vector2(352.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "door_arch", Vector2(576.0, FLOOR_Y), 1.0, SUMMIT_STONE, -3)
	prop(host, "rubble_dry", Vector2(296.0, FLOOR_Y), 1.0, SUMMIT_STONE, -1)
	hanging(host, BELL_HD, Vector2(396.0, -16.0), SUMMIT_BELL)
	hanging(host, "chain", Vector2(312.0, -16.0), SUMMIT_CHAIN)
	hanging(host, "chain", Vector2(484.0, -16.0), SUMMIT_CHAIN)
	torch(host, 184.0, FLOOR_Y, SUMMIT_TORCH)
	torch(host, 520.0, FLOOR_Y, SUMMIT_TORCH)
	truth_terminal(host, "TruthFragment4", Vector2(448.0, FLOOR_Y), "truth_4", "branch04")
	reward(host, "SummitWardRelic", Vector2(248.0, FLOOR_Y - 7.0),
			"equipment", "toxic_ward", EquipmentCatalog.toxic_ward().display_name)
	arch_gate(host, "ExitToFoundry", Vector2(576.0, FLOOR_Y), "返回铸钟长廊",
			"S3", "west", "stage05", "", "branch04")
