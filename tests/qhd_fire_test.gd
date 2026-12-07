extends TestCase


func test_shrine_fire_has_physical_detail_and_a_fixed_fuel_root() -> void:
	var tex := DensityTextures.load_texture(EmberNest.FLAME_PATH)
	eq(tex.get_size(), Vector2(128, 24), "logical flame canvas unchanged")
	eq(DensityTextures.source_path(tex), EmberNest.FLAME_PATH)
	ok(bool(tex.get_meta("hd_active", false)), "HD regen strip is the live texel source")
	var image := tex.get_image()
	ok(image.get_height() > tex.get_height(), "HD flame has more physical texels")
	var cell_size := Vector2i(image.get_width() / 8, image.get_height())
	var poses := {}
	for frame in 8:
		var cell := image.get_region(Rect2i(Vector2i(frame * cell_size.x, 0), cell_size))
		poses[hash(cell.get_data())] = true
		ok(cell.get_pixel(cell_size.x / 2, cell_size.y - 1).a > 0.9, "flame grows from fixed bottom root")
		almost(cell.get_pixel(0, 0).a, 0.0)
		almost(cell.get_pixel(cell_size.x - 1, 0).a, 0.0)
		var rect := cell.get_used_rect()
		ok(rect.end.y == cell_size.y and rect.position.y > 0, "root never floats; tip has transparent headroom")
	eq(poses.size(), 8)


func test_live_title_forge_selects_and_advances_the_native_mouth_strip() -> void:
	var world := TitleWorld.new()
	world.state = TitleWorld.build_state({"has_save": true, "ending": "keep", "flags": PackedStringArray()})
	add_child(world)
	world.set_process(false)
	var mouth := world.get_node("MassRight/ForgeMouth") as Sprite2D
	eq(mouth.hframes, 16)
	eq(mouth.texture.resource_path, "res://hd-runtime/title/forge_mouth.png")
	eq(mouth.get_rect().size, Vector2(60, 66), "same aperture placement")
	eq(mouth.texture.get_image().get_size(), Vector2i(3840, 264))
	world.set("_t", 0.0)
	world.call("_animate_actors", 0.0)
	var before := mouth.frame
	world.set("_t", 0.12)
	world.call("_animate_actors", 0.0)
	ok(mouth.frame != before, "actual title animates the furnace")
	world.queue_free()
	await flush(2)
