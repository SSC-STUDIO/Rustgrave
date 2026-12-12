extends TestCase
## Rule #9 regression lock: verify every stage/room chooses the biome-authentic ground
## foundation (arched viaduct ONLY on aqueduct/chasm/slag-bridge rooms, never universally),
## registered rooms build the active renderer and keep all visible prop textures.

const STAGE_PERSPECTIVE := preload("res://scripts/levels/stage_perspective.gd")


func setup() -> void:
	SaveData.save_path = "user://rustgrave_ground_style_test.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	SaveData.mark_flag("opening_done")


func teardown() -> void:
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()


func test_rule9_ground_style_contract_across_all_14_stages() -> void:
	var expected := {
		"stage01": {"S1": "factory_subfloor", "S2_BRIDGE": "arched_viaduct", "S5": "factory_subfloor"},
		"branch01": {"B1": "earth_mound", "B5": "earth_mound"},
		"stage02": {"S1": "arched_viaduct", "S1B": "arched_viaduct", "S6": "arched_viaduct"},
		"branch02": {"B1": "factory_subfloor", "B3": "factory_subfloor"},
		"stage03": {"S1": "cathedral_foundation", "S3B": "cathedral_foundation", "S5": "cathedral_foundation"},
		"branch03": {"B1": "cathedral_foundation", "B3": "cathedral_foundation"},
		"stage04": {"S1": "factory_subfloor", "S1B": "factory_subfloor", "S2B": "factory_subfloor", "S3": "factory_subfloor"},
		"stage04b": {"S1": "earth_mound", "S1B": "earth_mound", "S2B": "earth_mound", "S3": "earth_mound"},
		"stage05": {"S1": "cathedral_foundation", "S2B": "cathedral_foundation", "S4": "cathedral_foundation"},
		"branch04": {"B1": "cathedral_foundation", "B3": "cathedral_foundation"},
		"stage06": {"S1": "battlement_wall", "S2": "arched_viaduct", "S2B": "battlement_wall",
				"S3": "battlement_wall", "S4": "arched_viaduct", "S5": "battlement_wall"},
		"branch05": {"B1": "battlement_wall", "B2": "battlement_wall"},
		"stage07": {"S1": "arched_viaduct", "S1B": "arched_viaduct", "S2B": "arched_viaduct", "S3": "arched_viaduct"},
		"stage08_true": {"T1": "arched_viaduct", "T2B": "arched_viaduct", "T4": "arched_viaduct"},
	}
	for stage_id in expected:
		var rooms: Dictionary = expected[stage_id]
		for room_id in rooms:
			var got: String = STAGE_PERSPECTIVE._resolve_ground_style(stage_id, room_id, "")
			eq(got, String(rooms[room_id]), "%s/%s ground_style" % [stage_id, room_id])


func test_registered_legacy_rooms_apply_perspective_and_load_props() -> void:
	var use_3d := Stage3DBackdrop.supported()
	var total_rooms := 0
	var null_sprites: Array[String] = []
	for stage_id in GameContext.LEVELS:
		if stage_id == "gauntlet":
			continue
		var packed := load(String(GameContext.LEVELS[stage_id])) as PackedScene
		ok(packed != null, "load %s" % stage_id)
		if packed == null:
			continue
		var stage := packed.instantiate() as StageLevel
		stage.instant_room_transitions = true
		add_child(stage)
		await flush(2)
		for room_id in stage.layout.room_ids():
			total_rooms += 1
			stage.load_room_immediate(room_id, "west")
			await flush(1)
			eq(stage.current_room_id, room_id, "%s/%s loaded" % [stage_id, room_id])
			var ps := stage.get_node_or_null("PerspectiveStage")
			var uses_3d := stage.has_node("PerspectiveStage/Stage3DBackdrop")
			eq(uses_3d, use_3d, "%s/%s uses the active renderer" % [stage_id, room_id])
			ok(ps != null, "%s/%s has PerspectiveStage" % [stage_id, room_id])
			if ps != null:
				eq(bool(ps.get("_outdoors")), not stage.layout.indoors(), "%s/%s keeps the room's sky" % [stage_id, room_id])
				var want_style: String = STAGE_PERSPECTIVE._resolve_ground_style(
						stage_id, room_id, String(ps.get("_theme_id")))
				eq(String(ps.get("_ground_style")), want_style,
						"%s/%s active PerspectiveStage ground_style" % [stage_id, room_id])
			for folder_name in ["Decor", "CathedralDecor", "Props"]:
				var folder := stage.get_node_or_null(folder_name)
				if folder == null:
					continue
				for node in STAGE_PERSPECTIVE._descendants_of(folder):
					if node is Sprite2D:
						var spr := node as Sprite2D
						if spr.texture == null and spr.visible:
							null_sprites.append("%s/%s:%s" % [stage_id, room_id, spr.name])
		stage.queue_free()
		await flush(2)
	ok(total_rooms > 0, "legacy rooms are registered")
	print("Verified %d registered legacy rooms" % total_rooms)
	eq(null_sprites.size(), 0, "no visible null-texture sprites (%s)" % ", ".join(PackedStringArray(null_sprites)))
