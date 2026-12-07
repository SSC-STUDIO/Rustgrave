extends TestCase
## Multi-level & multi-room routing: presentation shell picks the pending level,
## save paths are namespaced per stage + room,
## and Continue returns to the saved stage/room.


func teardown() -> void:
	GameContext.pending_world_path = GameContext.WORLD_PATH
	SaveData.data = {}
	SaveData.consumed.clear()
	SaveData.lit_nests.clear()


func test_levels_are_registered_and_routed_through_the_presentation() -> void:
	ok(GameContext.is_world_scene(GameContext.WORLD_PATH))
	ok(not GameContext.is_world_scene(SaveData.RETIRED_LEVEL_SCENES["level01"]))
	ok(GameContext.is_world_scene(GameContext.LEVELS["stage02"]))
	ok(not GameContext.is_world_scene("res://scenes/ui/TitleScreen.tscn"))
	ok(ResourceLoader.exists(GameContext.WORLD_PATH), "Stage01 scene exists on disk")
	ok(ResourceLoader.exists(String(GameContext.LEVELS["stage02"])), "Stage02 scene exists on disk")
	eq(GameContext.route_scene(String(GameContext.LEVELS["stage02"])), GameContext.PRESENTATION_PATH)
	eq(GameContext.pending_world_path, String(GameContext.LEVELS["stage02"]), "routing remembers pending level")
	eq(GameContext.route_scene(GameContext.WORLD_PATH), GameContext.PRESENTATION_PATH)
	eq(GameContext.pending_world_path, GameContext.WORLD_PATH)
	eq(GameContext.route_scene("res://scenes/ui/TitleScreen.tscn"), "res://scenes/ui/TitleScreen.tscn")
	eq(GameContext.pending_world_path, GameContext.WORLD_PATH, "non-level routes leave pending level alone")


func test_level_ids_resolve_registered_stages_only() -> void:
	eq(GameContext.level_id(GameContext.WORLD_PATH), GameContext.LEVEL_ORDER[0])
	eq(GameContext.level_id(GameContext.LEVELS["stage02"]), "stage02")
	eq(GameContext.scene_for("level01"), "")
	eq(GameContext.level_id("res://nowhere.tscn"), "")


func test_campaign_registry_and_scene_builders_agree() -> void:
	var seen := {}
	for id in GameContext.LEVELS:
		ok(not seen.has(id), "%s appears once" % id)
		seen[id] = true
		ok(GameContext.LEVELS.has(id), "%s has a scene" % id)
		ok(ResourceLoader.exists(String(GameContext.LEVELS[id])), "%s scene exists on disk" % id)
		var builder := GameContext.create_stage_layout(id) as StageRoomBuilder
		ok(builder != null, "%s has an authored builder" % id)
		if builder != null:
			eq(builder.level_id(), id)
			builder.free()
		eq(GameContext.level_id(String(GameContext.LEVELS[id])), id, "%s save namespace" % id)

	for i in GameContext.LEVEL_ORDER.size():
		var id: String = GameContext.LEVEL_ORDER[i]
		var spec := NarrativeCatalog.node_spec(id)
		if spec.is_empty():
			var expected: String = "" if i + 1 >= GameContext.LEVEL_ORDER.size() else GameContext.LEVEL_ORDER[i + 1]
			eq(GameContext.next_level_id(id), expected, "fallback order after %s" % id)
		else:
			var next := GameContext.next_level_id(id)
			ok(next == "" or GameContext.LEVEL_ORDER.has(next), "next node belongs to the campaign")


func _world(scene_path: String, world_name: String) -> Node2D:
	var world := Node2D.new()
	world.name = world_name
	world.scene_file_path = scene_path
	world.add_to_group("game_world")
	add_child(world)
	var props := Node2D.new()
	props.name = "Props"
	world.add_child(props)
	var thing := Node2D.new()
	thing.name = "EmberNest"
	props.add_child(thing)
	return world


func test_save_paths_are_namespaced_across_stages() -> void:
	var world2 := _world(String(GameContext.LEVELS["stage02"]), "Stage02_Conduit")
	var nest2 := world2.get_node("Props/EmberNest")
	eq(SaveData.persist_path(nest2), "stage02:Props/EmberNest")
	eq(SaveData.resolve_saved_node(world2, "stage02:Props/EmberNest"), nest2)
	ok(SaveData.resolve_saved_node(world2, "Props/EmberNest") == null)
	SaveData.mark_consumed(String(nest2.get_path()))
	ok(SaveData.is_consumed("stage02:Props/EmberNest"))
	world2.free()

	var gauntlet := _world(GameContext.WORLD_PATH, "Gauntlet")
	var nest1 := gauntlet.get_node("Props/EmberNest")
	eq(SaveData.persist_path(nest1), "gauntlet:Props/EmberNest")
	eq(SaveData.resolve_saved_node(gauntlet, "gauntlet:Props/EmberNest"), nest1)
	ok(SaveData.resolve_saved_node(gauntlet, "Props/EmberNest") == null)
	ok(not SaveData.is_consumed(String(nest1.get_path())))
	gauntlet.free()


func test_saved_scene_falls_back_to_world_path_and_records_arrival() -> void:
	var stage2 := String(GameContext.LEVELS["stage02"])
	SaveData.data = {"meta": {"scene": stage2}}
	eq(SaveData.saved_scene(), stage2)
	SaveData.data = {"meta": {"scene": "res://scenes/levels/Deleted.tscn"}}
	eq(SaveData.saved_scene(), GameContext.WORLD_PATH)
	SaveData.data = {}
	eq(SaveData.saved_scene(), GameContext.WORLD_PATH)

	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var player := await spawn_player(arena)
	var previous_path := SaveData.save_path
	SaveData.save_path = "user://test_level_routing.cfg"
	var entry := Vector2(88.0, 320.0)
	var saved := SaveData.save_game(stage2, player, entry)
	ok(saved)
	eq(SaveData.data["meta"]["scene"], stage2)
	eq(SaveData.data["player"]["pos"], entry)
	ok(SaveData.load_game())
	eq(SaveData.saved_scene(), stage2)
	SaveData.delete_save()
	SaveData.save_path = previous_path
	arena.free()
