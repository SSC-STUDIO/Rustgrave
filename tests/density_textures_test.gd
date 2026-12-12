extends TestCase


func test_density_changes_texel_count_without_changing_geometry() -> void:
	for path in ["res://assets/env/ember_nest.png", "res://assets/title/forge_mouth.png", "res://assets/title/gear_big.png", "res://assets/ui/title_logo.png"]:
		if not DensityTextures.image_exists(path):
			continue
		var detail := DensityTextures.load_texture(path)
		ok(detail is ImageTexture, "HD route is active: " + path)
		var logical := DensityTextures.logical_image(detail)
		eq(Vector2i(detail.get_size()), logical.get_size(), "sprite size / atlas geometry is unchanged")
		var hd_size := detail.get_image().get_size()
		ok(hd_size.x >= logical.get_width() * 3 and hd_size.y >= logical.get_height() * 3,
				"HD runtime texture upscales dense texels (>=3x) without changing geometry: " + path)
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
	var frames := CharFrames.anim("player_ember_knight", "idle")
	ok(not frames.is_empty())
	for frame in frames:
		# P4: the retired base pixel frame only defined the logical canvas; the HD route
		# keeps that canvas via size_override and supplies 12x authored texels.
		eq(frame.get_image().get_size(), Vector2i(frame.get_size()) * 12, "combat / foot anchors unchanged at 12x")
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



func test_hd_override_priority_mipmaps_size_override_and_fallback() -> void:
	var base_path := "res://assets/title/_test_hd_probe.png"
	var hd_path := "res://assets/hd/title/_test_hd_probe.png"
	var base_abs := ProjectSettings.globalize_path(base_path)
	var hd_abs := ProjectSettings.globalize_path(hd_path)
	DirAccess.make_dir_recursive_absolute(hd_abs.get_base_dir())

	var base_img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	base_img.fill(Color(0.2, 0.3, 0.4, 1.0))
	eq(base_img.save_png(base_abs), OK, "wrote temporary base png")

	var hd_img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	hd_img.fill(Color(0.9, 0.5, 0.2, 1.0))
	eq(hd_img.save_png(hd_abs), OK, "wrote temporary HD png")

	var prev_hd := DensityTextures.hd_enabled
	var prev_mip := DensityTextures.generate_mipmaps
	DensityTextures.set_hd_enabled(true)
	DensityTextures.set_generate_mipmaps(true)
	DensityTextures._cache.clear()


	var tex := DensityTextures.load_texture(base_path)
	ok(tex != null, "DensityTextures resolves HD override")
	if tex != null:
		eq(tex.get_size(), Vector2(64, 32), "HD texture preserves logical size_override")
		ok(bool(tex.get_meta("hd_active", false)), "hd_active meta is set")
		eq(tex.resource_path, "res://hd-runtime/title/_test_hd_probe.png")
		ok(int(tex.get_meta("physical_bytes", 0)) < 512 * 512 * 4, "HD texture uses compressed VRAM budget")
		var loaded_img := tex.get_image()
		ok(loaded_img != null, "HD texture has backing image")
		if loaded_img != null:
			eq(loaded_img.get_size(), Vector2i(512, 512), "HD physical pixels match 512x512")
			ok(loaded_img.has_mipmaps(), "HD texture generates mipmaps")

	var art_tex := DensityTextures.load_texture(base_path)
	ok(art_tex != null and bool(art_tex.get_meta("hd_active", false)),
			"ArtTexture prioritizes assets/hd when hd_enabled is true")

	# Fallback switch recovers non-HD path cleanly
	DensityTextures.set_hd_enabled(false)
	var fallback := DensityTextures.load_texture(base_path)
	ok(fallback != null, "fallback returns base texture")
	if fallback != null:
		ok(not bool(fallback.get_meta("hd_active", false)), "fallback skips assets/hd")
		eq(fallback.get_size(), Vector2(64, 32), "fallback preserves logical size")

	DensityTextures.set_hd_enabled(prev_hd)
	DensityTextures.set_generate_mipmaps(prev_mip)
	DensityTextures._cache.clear()

	DirAccess.remove_absolute(hd_abs)
	DirAccess.remove_absolute(hd_abs.get_base_dir())
	DirAccess.remove_absolute(base_abs)
