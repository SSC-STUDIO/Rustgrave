extends TestCase


func test_density_changes_texel_count_without_changing_geometry() -> void:
	for path in ["res://assets/title/forge_mouth.png", "res://assets/title/bridge.png", "res://assets/title/gear_big.png"]:
		var detail := DensityTextures.load_texture(path)
		ok(detail is ImageTexture and detail.has_meta("hd_path"), "HD route is active: " + path)
		if detail == null:
			continue
		var logical := DensityTextures.logical_image(detail)
		eq(Vector2i(detail.get_size()), logical.get_size(), "sprite and atlas geometry stay logical")
		var physical := detail.get_image().get_size()
		ok(physical.x > detail.get_width() and physical.y > detail.get_height(),
				"the HD image contains more texels than the logical canvas")
		eq(DensityTextures.source_path(detail), path, "audits retain original asset identity")
		eq(DensityTextures.load_texture(path), detail, "live assets share the same texture")


func test_missing_companion_preserves_original_and_missing_asset_returns_null() -> void:
	var path := "res://assets/title/glow.png"
	eq(DensityTextures.load_texture(path), load(path), "soft light stays on the original texture")
	eq(DensityTextures.load_texture("res://assets/does_not_exist.png"), null)


func test_transparent_bottom_margin_keeps_props_on_the_same_ground_line() -> void:
	var path := "res://assets/env/grave_cross.png"
	var detail := DensityTextures.load_texture(path)
	ok(detail != null and detail.has_meta("hd_path"), "painted grave marker resolves")
	if detail == null:
		return
	eq(detail.get_size(), Vector2(77, 65), "the original marker footprint is preserved")
	Level01Env._opaque_bottom_cache.clear()
	eq(Level01Env.opaque_bottom_px(detail), 64, "the painted foot stays on the last row")
	var host := Node2D.new()
	add_child(host)
	var feet := Vector2(140, 260)
	var prop := Level01Env.plant_texture(host, detail, path, feet, 1.0)
	eq(Level01Env.sprite_opaque_bottom_y(prop), feet.y, "the visible bottom rests on the requested world ground")
	host.queue_free()


func test_animation_frames_and_atlas_regions_keep_their_authored_size() -> void:
	var frames := SkinCatalog.frames_for(SkinCatalog.DEFAULT_SKIN, &"idle")
	ok(not frames.is_empty())
	for frame in frames:
		eq(frame.get_size(), Vector2(120, 80), "combat and foot anchors stay on the authored canvas")
	var atlas := AtlasTexture.new()
	atlas.atlas = DensityTextures.load_texture("res://assets/title/forge_mouth.png")
	atlas.region = Rect2(60, 0, 60, 66)
	eq(atlas.get_size(), Vector2(60, 66), "frame 1 remains a logical 60x66 region")


func test_high_density_images_contain_subpixel_material_information() -> void:
	var texture := DensityTextures.load_texture("res://assets/title/bridge.png")
	var detail := texture.get_image()
	var expanded := DensityTextures.logical_image(texture)
	expanded.resize(detail.get_width(), detail.get_height(), Image.INTERPOLATE_NEAREST)
	var different := 0
	for y in detail.get_height():
		for x in detail.get_width():
			if detail.get_pixel(x, y) != expanded.get_pixel(x, y):
				different += 1
	ok(different > 100, "companion contains detail beyond a nearest-expanded original")
