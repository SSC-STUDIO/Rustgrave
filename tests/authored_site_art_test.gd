extends TestCase

const SITE := preload("res://scripts/levels/authored_site_art.gd")


func test_factory_samples_have_three_native_interior_layers() -> void:
	for stage_id in ["stage01", "stage04"]:
		var host := StageLevel.new()
		host.stage_id = stage_id
		# Do not run StageLevel._ready; only exercise the renderer component.
		ok(SITE.build_backdrop(host), "site provides an interior backdrop")
		var backdrop := host.get_node("ParallaxBackdrop")
		eq(backdrop.get_child_count(), 3, "three functional depth layers")
		for layer in backdrop.get_children():
			var sprite := layer.get_node("Sprite") as Sprite2D
			ok(DensityTextures.source_path(sprite.texture).contains("/authored/factory_"), "interior source only")
			eq(sprite.scale, Vector2.ONE, "native scale")
			eq(sprite.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "crisp filter")
			ok(layer.repeat_times >= 4, "no horizontal coverage gaps")
		host.free()


func test_uhd_companions_match_source_pixels_and_logical_sizes() -> void:
	var previous := DensityTextures.world_density
	DensityTextures._cache.clear()
	DensityTextures.set_world_density(6)
	for name in ["factory_sky", "factory_far", "factory_mid", "press_machine", "iron_slab_a"]:
		var path: String = SITE.ROOT + String(name) + ".png"
		var source := Image.load_from_file(path)
		var uhd := Image.load_from_file(path.replace("res://assets/", "res://assets/uhd/"))
		var expected := source.duplicate() as Image
		expected.resize(source.get_width() * 6, source.get_height() * 6, Image.INTERPOLATE_NEAREST)
		eq(uhd.get_data(), expected.get_data(), "UHD exact integer pixels: " + name)
		var loaded := DensityTextures.load_texture(path)
		eq(loaded.get_size(), Vector2(source.get_size()), "UHD preserves geometry: " + name)
		eq(loaded.get_image().get_size(), uhd.get_size(), "4K actually selects UHD: " + name)
	DensityTextures.set_world_density(previous)
	DensityTextures._cache.clear()


func test_old_outdoor_keys_do_not_leak_into_factory_replacements() -> void:
	eq(SITE.path_for("stage01", "broken_machine", "old"), SITE.ROOT + "press_machine.png", "factory machine")
	eq(SITE.path_for("stage01", "pipe_valve", "old"), SITE.ROOT + "drain_pump.png", "pressure equipment")
	eq(SITE.path_for("stage01", "tree_1", "old"), "old", "no automatic tree planting")
	eq(SITE.path_for("stage03", "broken_machine", "old"), "old", "other chapters keep their identity")
