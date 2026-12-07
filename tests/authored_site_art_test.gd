extends TestCase

const SITE := preload("res://scripts/levels/authored_site_art.gd")


func test_factory_samples_have_native_interior_layers() -> void:
	for stage_id in ["stage01", "stage04"]:
		var host := StageLevel.new()
		host.stage_id = stage_id
		# Do not run StageLevel._ready; only exercise the renderer component.
		ok(SITE.build_backdrop(host), "site provides an interior backdrop")
		var backdrop := host.get_node("ParallaxBackdrop")
		eq(backdrop.get_child_count(), SITE.STAGE01_PLATE.size(), "every authored depth layer is rendered")
		for layer in backdrop.get_children():
			var sprite := layer.get_node("Sprite") as Sprite2D
			ok(DensityTextures.source_path(sprite.texture).contains("/authored/factory_"), "interior source only")
			eq(sprite.scale, Vector2.ONE, "native scale")
			eq(sprite.texture_filter, DensityTextures.preferred_canvas_filter(), "the live art filter applies")
			ok(layer.repeat_times >= 4, "no horizontal coverage gaps")
		host.free()


func test_old_outdoor_keys_do_not_leak_into_factory_replacements() -> void:
	eq(SITE.path_for("stage01", "broken_machine", "old"), SITE.ROOT + "press_machine.png", "factory machine")
	eq(SITE.path_for("stage01", "pipe_valve", "old"), SITE.ROOT + "drain_pump.png", "pressure equipment")
	eq(SITE.path_for("stage01", "tree_1", "old"), "old", "no automatic tree planting")
	eq(SITE.path_for("stage03", "broken_machine", "old"), "old", "other chapters keep their identity")
