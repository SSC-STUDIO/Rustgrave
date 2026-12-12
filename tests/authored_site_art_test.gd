extends TestCase

const SITE := preload("res://scripts/levels/authored_site_art.gd")


func test_factory_samples_have_layered_interior_depth() -> void:
	for stage_id in ["stage01", "stage04", "branch01"]:
		var host := StageLevel.new()
		host.stage_id = stage_id
		# Do not run StageLevel._ready; only exercise the renderer component.
		ok(SITE.build_backdrop(host), "site provides an interior backdrop")
		var backdrop := host.get_node("ParallaxBackdrop")
		eq(backdrop.get_child_count(), 6, "six functional depth layers in backdrop")
		var expected_prefix := "/authored/branch01_" if stage_id == "branch01" else "/authored/factory_"
		var prev_scroll := -1.0
		for child in backdrop.get_children():
			var layer := child as Parallax2D
			ok(layer != null, "backdrop layer is Parallax2D")
			ok(layer.scroll_scale.x > prev_scroll, "depth parallax strictly increases toward camera")
			prev_scroll = layer.scroll_scale.x
			var sprite := layer.get_node("Sprite") as Sprite2D
			ok(DensityTextures.source_path(sprite.texture).contains(expected_prefix), "interior source only")
			eq(sprite.scale, Vector2.ONE, "native scale")
			eq(sprite.texture_filter, DensityTextures.preferred_canvas_filter(), "pipeline filter")
			ok(layer.repeat_times >= 4, "no horizontal coverage gaps")
		var fg := host.get_node_or_null("ParallaxForeground") as CanvasLayer
		ok(fg != null and fg.layer > 0 and fg.layer < 10, "foreground framing canvas sits above world and under HUD")
		var fg_plate := fg.get_node_or_null("Authored_fg") as Parallax2D
		ok(fg_plate != null and fg_plate.scroll_scale.x > 1.0, "foreground plate scrolls faster than camera")
		host.free()


## P4: UHD 6x companion audit retired together with the legacy density chain.


func test_hd_painterly_companions_override_when_enabled() -> void:
	var previous_hd := DensityTextures.hd_enabled
	DensityTextures.set_hd_enabled(true)
	DensityTextures._cache.clear()
	for name in [
		"factory_sky", "factory_deep_mist", "factory_far", "factory_mid_mist", "factory_mid", "factory_near_bg", "factory_fg",
		"branch01_sky", "branch01_deep_mist", "branch01_far", "branch01_mid_mist", "branch01_mid", "branch01_near_bg", "branch01_fg",
		"press_machine", "iron_slab_a",
	]:
		var path: String = SITE.ROOT + String(name) + ".png"
		var loaded := DensityTextures.load_texture(path)
		ok(loaded != null, "HD texture loads: " + name)
		ok(DensityTextures.has_hd(path), "HD companion present: " + name)
		var hd_source := path.replace("res://assets/", "res://assets/hd/")
		var hd_res := load(hd_source) as Texture2D if ResourceLoader.exists(hd_source) else null
		var hd_w := hd_res.get_width() if hd_res != null else Image.load_from_file(ProjectSettings.globalize_path(hd_source)).get_width()
		ok(loaded.get_image().get_width() > hd_w / 4, "HD texture is multi-res: " + name)
	DensityTextures.set_hd_enabled(previous_hd)
	DensityTextures._cache.clear()


func test_old_outdoor_keys_do_not_leak_into_factory_replacements() -> void:
	eq(SITE.path_for("stage01", "broken_machine", "old"), SITE.ROOT + "press_machine.png", "factory machine")
	eq(SITE.path_for("stage01", "pipe_valve", "old"), SITE.ROOT + "drain_pump.png", "pressure equipment")
	eq(SITE.path_for("stage01", "tree_1", "old"), "old", "no automatic tree planting")
	eq(SITE.path_for("stage03", "broken_machine", "old"), "old", "other chapters keep their identity")
