extends TestCase

const PERSPECTIVE := preload("res://scripts/levels/stage_perspective.gd")


func test_3d_deck_and_ledges_follow_the_play_plane() -> void:
	var play := SubViewport.new()
	play.disable_3d = true
	play.render_target_update_mode = SubViewport.UPDATE_DISABLED
	play.size_2d_override_stretch = true
	add_child(play)
	var room := Node2D.new()
	play.add_child(room)
	var camera := Camera2D.new()
	camera.ignore_rotation = false
	room.add_child(camera)
	camera.make_current()

	var stage := Stage3DBackdrop.new()
	room.add_child(stage)
	var spans: Array[Dictionary] = [{"x0": 64.0, "x1": 620.0, "y": 318.0}]
	var ledge := Rect2(356, 230, 92, 16)
	var ledges: Array[Rect2] = [ledge]
	stage.setup(room, "industrial", 1, false, 880, spans, [], ledges, PERSPECTIVE.THEME_PALETTES["industrial"])
	stage._viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED

	var deck := Rect2(Vector2(64, 318), Vector2(556, 9))
	# The headless dummy server has no instance buffers to read back.
	if DisplayServer.get_name() != "headless":
		ok(_has_front_edge(stage, "WalkableStage3D", deck), "deck starts at its actual collision height")
		ok(_has_front_edge(stage, "ElevatedPlatforms3D", ledge), "ledge starts on the collision plane")
	for logical_size: Vector2i in [Vector2i(640, 360), Vector2i(853, 360), Vector2i(640, 462)]:
		play.size_2d_override = logical_size
		play.size = logical_size * 3
		for zoom in [1.0, 1.45]:
			camera.position = Vector2(395.25, 259.0)
			camera.zoom = Vector2.ONE * zoom
			camera.offset = Vector2(-7.0, 4.3) if zoom > 1.0 else Vector2.ZERO
			camera.rotation = 0.012 if zoom > 1.0 else 0.0
			camera.force_update_scroll()
			stage.sync_camera_now()
			var view := play.get_visible_rect().size
			var raster := Vector2(stage._viewport_3d.size)
			eq(stage._image.size, view, "render fills the play viewport at %s" % logical_size)
			for point: Vector2 in [deck.position, Vector2(deck.end.x, deck.position.y), ledge.position]:
				var p3 := Vector3(point.x, -point.y, 0.0) * Stage3DBackdrop.UNIT
				var expected := room.get_global_transform_with_canvas() * point
				var actual := stage._camera_3d.unproject_position(p3) * view / raster
				almost(actual.distance_to(expected), 0.0, 0.5, "collision edge at %s with zoom %.2f" % [point, zoom])


func _has_front_edge(stage: Stage3DBackdrop, group_name: String, surface: Rect2) -> bool:
	var root := stage._world_root.get_node(group_name)
	var unit := Stage3DBackdrop.UNIT
	for child: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := child.multimesh
		for i in batch.instance_count:
			var instance := child.global_transform * batch.get_instance_transform(i)
			var half := instance.basis.get_scale() * 0.5
			var top_left := instance.origin + Vector3(-half.x, half.y, half.z)
			if top_left.is_equal_approx(Vector3(surface.position.x * unit, -surface.position.y * unit, 0.0)) \
					and is_equal_approx(half.x * 2.0, surface.size.x * unit):
				return true
	return false


func test_arch_faces_wind_toward_their_normal() -> void:
	var mesh := Stage3DBackdrop._make_arch_spandrel_mesh(4, 3, 1.4, 2.4, 0.8, true)
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0, vertices.size(), 3):
		var outward := (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i])
		ok(outward.dot(normals[i]) > 0.0, "triangle %d faces its normal" % (i / 3))


func test_legacy_flat_quality_retains_an_economical_3d_room() -> void:
	for economy in [false, true]:
		eq(Stage3DBackdrop.resolve_quality(2, economy), Stage3DBackdrop.Quality.PERFORMANCE)
		for value in Stage3DBackdrop.Quality.values():
			eq(Stage3DBackdrop.resolve_quality(value, economy), value)
		for invalid in [null, -1, 3, "2", false]:
			eq(Stage3DBackdrop.resolve_quality(invalid, economy), 1 if economy else 0)
	if OS.get_environment("RUSTGRAVE_STAGE_3D") != "0":
		eq(Stage3DBackdrop.supported(), DisplayServer.get_name() != "headless")


func test_raster_caps_preserve_aspect_and_never_supersample() -> void:
	var qhd := Vector2(2560, 1440)
	eq(Stage3DBackdrop.raster_size(qhd, 16.0 / 9, false), Vector2i(2560, 1440))
	eq(Stage3DBackdrop.raster_size(qhd, 16.0 / 9, true), Vector2i(1280, 720))
	eq(Stage3DBackdrop.raster_size(Vector2(960, 600), 1.6, false), Vector2i(960, 600))
	eq(Stage3DBackdrop.raster_size(Vector2(3440, 1440), 2.5, false), Vector2i(2560, 1024))


func test_power_is_local_to_the_section_and_survives_backtracking() -> void:
	var flags := SaveData.flags.duplicate()
	var original_path := SaveData.save_path
	SaveData.save_path = "user://region_probe.cfg"
	SaveData.flags = PackedStringArray()
	var stage := preload("res://scenes/levels/Gauntlet.tscn").instantiate() as StageLevel
	add_child(stage)
	for n in [6, 11, 16, 21, 25]:
		stage.load_room_immediate("A%d" % n)
		var room := stage.get_node("PerspectiveStage")
		eq(room._region_end, n)
		if room._rig == null:
			eq(room._votive != null, n == 16, "only the nave has leaded glass")
			if n == 16:
				eq(room._votive.texture, Stage3DBackdrop.CAMPAIGN_GLASS)
				var glass := room._votive as Polygon2D
				ok(glass.get_parent() is Sprite2D, "glass has its own stone surround")
				eq(glass.uv.size(), glass.polygon.size())
				var crown := 0
				for coord in glass.uv:
					if is_zero_approx(coord.y):
						crown += 1
						eq(coord.x, glass.texture.get_width() * 0.5)
				eq(crown, 1, "pointed arch hides the top corners")
				var dim: Color = room._votive.modulate
				room._power = 1.0
				room._apply_power()
				ok(room._votive.modulate.v > dim.v, "restoration brightens the glass")
				room._power = 0.0
				room._apply_power()
		elif n == 16:
			var pane: MeshInstance3D = room._rig._world_root.get_node("VaultedHall3D/VotiveWindow")
			eq(pane.material_override.albedo_texture, Stage3DBackdrop.CAMPAIGN_GLASS)
			ok(pane.position.z < -4.6, "the arch stands in front of the glass")
		GameEvents.battle_room_cleared.emit("A3")
		eq(room._power, 0.0)
		GameEvents.battle_room_cleared.emit("A%d" % n)
		ok(room._restoring)
		SaveData.mark_flag("a%d_boss_dead" % n)
		stage.load_room_immediate("A%d" % (n - 1), "east")
		eq(stage.get_node("PerspectiveStage")._power, 1.0)
	stage.queue_free()
	await flush(1)
	SaveData.delete_save()
	SaveData.flags = flags
	SaveData.save_path = original_path


func test_recessed_frames_and_temporary_decks_match_the_hazard_state() -> void:
	var stage := preload("res://scenes/levels/Gauntlet.tscn").instantiate() as StageLevel
	add_child(stage)
	for room in ["A14", "B19"]:
		stage.load_room_immediate(room)
		var rig := (stage.get_node("PerspectiveStage") as PERSPECTIVE)._rig as Stage3DBackdrop
		if rig == null:
			rig = Stage3DBackdrop.new()
			stage.add_child(rig)
			rig.setup(stage, "cathedral", 3, false, 960, [], [], [], PERSPECTIVE.THEME_PALETTES["cathedral"])
		eq(rig._moving_decks.size(), 3)
		for node in stage.get_node("Platforms").find_children("*", "Node2D", true, false):
			if node.get_script() == preload("res://scripts/world/structure_sketch.gd"):
				ok(not node.visible, "double support in " + room)
		for link in rig._moving_decks:
			if link.body is CandleBridge:
				link.body.ignite()
				rig._sync_decks()
				ok(link.deck.visible)
				link.body.extinguish()
				rig._sync_decks()
				ok(not link.deck.visible)
			else:
				var slab := link.body as CollapsingPlatform
				slab.trigger()
				slab.tick(slab.shake_time + 0.1)
				slab.tick(0.15)
				rig._sync_decks()
				ok(link.deck.position.y < 0.0)
				slab.tick(0.6)
				rig._sync_decks()
				ok(not link.deck.visible)
				slab.tick(slab.respawn_time)
				slab.tick(0.5)
				rig._sync_decks()
				ok(link.deck.visible)
				eq(link.deck.position, Vector3.ZERO)
	Director.abort()
