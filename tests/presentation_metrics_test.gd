extends TestCase


func test_standard_desktops_fill_with_world_texels() -> void:
	for item in [Vector3i(1280, 720, 2), Vector3i(1920, 1080, 3), Vector3i(2560, 1440, 4), Vector3i(3840, 2160, 6)]:
		var metrics := PresentationMetrics.calculate(Vector2i(item.x, item.y))
		eq(metrics["scale"], item.z)
		eq(metrics["physical_rect"], Rect2(0, 0, item.x, item.y))


func test_unusual_windows_have_integer_centered_content() -> void:
	var laptop_smooth := PresentationMetrics.calculate(Vector2i(1366, 768))
	almost(laptop_smooth["physical_rect"].size.y, 768.0, 0.01, "default ADAPTIVE smoothly fills height")
	var laptop := PresentationMetrics.calculate(Vector2i(1366, 768), DisplayFit.FitMode.INTEGER)
	eq(laptop["physical_rect"], Rect2(43, 24, 1280, 720))
	var deck := PresentationMetrics.calculate(Vector2i(1280, 800), DisplayFit.FitMode.INTEGER)
	eq(deck["physical_rect"], Rect2(0, 40, 1280, 720))
	var ultra := PresentationMetrics.calculate(Vector2i(3440, 1440), DisplayFit.FitMode.INTEGER)
	eq(ultra["physical_rect"], Rect2(440, 0, 2560, 1440))
	var small := PresentationMetrics.calculate(Vector2i(640, 360), DisplayFit.FitMode.INTEGER)
	eq(small["scale"], 1)


## 根窗口里的普通 Control（标题屏）也必须吃同一条 ui_transform，而不是铺满带黑边的窗口。
func test_control_ui_uses_the_selected_content_rect() -> void:
	var previous := DisplayFit.get_fit_mode()
	var control := Control.new()
	add_child(control)
	var fake := Window.new()
	fake.size = Vector2i(1366, 768)
	for mode in [DisplayFit.FitMode.INTEGER, DisplayFit.FitMode.ADAPTIVE, DisplayFit.FitMode.EXPAND]:
		DisplayFit.apply_fit_mode(mode)
		PresentationMetrics.apply_control(control, fake)
		var expected: Transform2D = PresentationMetrics.calculate(Vector2i(1366, 768), mode)["ui_transform"]
		ok(control.position.is_equal_approx(expected.origin),
				"control origin equals the selected UI layer origin at 1366x768")
		ok(control.scale.is_equal_approx(expected.get_scale()),
				"control scale equals the selected UI layer scale at 1366x768")
		almost(control.rotation, expected.get_rotation(), 0.0001, "control has no extra rotation")
	DisplayFit.apply_fit_mode(previous)
	fake.free()
	control.queue_free()
	await flush(1)


func test_ui_and_world_share_the_same_final_physical_rect() -> void:
	for size in [Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(3440, 1440), Vector2i(3841, 2161)]:
		var metrics := PresentationMetrics.calculate(size)
		var ui: Transform2D = metrics["ui_transform"]
		var canvas_rect: Rect2 = metrics["canvas_rect"]
		ok(ui.origin.is_equal_approx(canvas_rect.position), "UI starts at the world image")
		ok((ui * Vector2(PresentationMetrics.UI_SIZE)).is_equal_approx(canvas_rect.end), "UI covers the exact world image")
		var physical_scale := Vector2(size) / Vector2(PresentationMetrics.UI_SIZE)
		var physical: Rect2 = metrics["physical_rect"]
		ok((canvas_rect.position * physical_scale).is_equal_approx(physical.position))
		ok((canvas_rect.size * physical_scale).is_equal_approx(physical.size))


func test_world_viewport_uses_native_raster_density_without_changing_logical_view() -> void:
	var viewport := SubViewport.new()
	add_child(viewport)
	var previous := DisplayFit.get_fit_mode()
	var cases := [
		[Vector2i(1280, 720), DisplayFit.FitMode.INTEGER, Vector2i(1280, 720)],
		[Vector2i(1920, 1080), DisplayFit.FitMode.INTEGER, Vector2i(1920, 1080)],
		[Vector2i(2560, 1440), DisplayFit.FitMode.INTEGER, Vector2i(2560, 1440)],
		[Vector2i(3840, 2160), DisplayFit.FitMode.INTEGER, Vector2i(3840, 2160)],
		[Vector2i(3440, 1440), DisplayFit.FitMode.EXPAND, Vector2i(3440, 1440)],
	]
	for item in cases:
		var metrics := PresentationMetrics.calculate(item[0], item[1])
		PresentationMetrics.configure_world(viewport, metrics)
		eq(viewport.size, item[2], "%s raster uses the expected physical density" % str(item[0]))
		eq(viewport.size_2d_override, metrics["world_size"], "logical view keeps its selected fit mode")
		ok(viewport.size_2d_override_stretch, "logical coordinates map across the native raster")
		var rect: Rect2 = metrics["canvas_rect"]
		var transform := PresentationMetrics.world_input_transform(metrics["world_size"], rect)
		ok((transform * rect.position).is_zero_approx(), "mouse input starts at logical world origin")
		ok((transform * rect.end).is_equal_approx(Vector2(metrics["world_size"])),
				"mouse input ends at the logical view edge")
	DisplayFit.apply_fit_mode(previous)
	viewport.queue_free()


func test_world_image_runs_the_pixel_smoothing_shader() -> void:
	var shader := load("res://assets/shaders/pixel_smooth.gdshader") as Shader
	ok(shader != null, "pixel_smooth shader compiles and loads")
	if shader == null:
		return
	var code := shader.code
	ok(code.contains("uniform bool smoothing"), "shader exposes the smoothing toggle")
	ok(code.contains("uniform int scale_hint"), "shader is told the integer content scale")
	ok(code.contains("scale_hint == 3"), "3x (1080p) uses the Scale3x rule set")
	var was := GamePresentation.pixel_smoothing
	var was_hd := DensityTextures.hd_enabled
	GamePresentation.pixel_smoothing = true

	# Default HD baseline: LINEAR_WITH_MIPMAPS, no pixel reconstruction shader
	DensityTextures.set_hd_enabled(true)
	var hd_pres := GamePresentation.new()
	add_child(hd_pres)
	await flush(2)
	ok(hd_pres.world_image != null and hd_pres.world_image.material == null,
			"HD presentation bypasses pixel_smooth shader")
	if hd_pres.world_image != null:
		eq(hd_pres.world_image.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
				"HD world image uses LINEAR_WITH_MIPMAPS")
	ok(not hd_pres.world_viewport.snap_2d_transforms_to_pixel, "HD world viewport disables pixel snap")
	hd_pres.queue_free()
	await flush(1)

	# Legacy pixel fallback mode: keeps pixel_smooth shader and Nearest filter
	DensityTextures.set_hd_enabled(false)
	var presentation := GamePresentation.new()
	add_child(presentation)
	await flush(2)
	var image := presentation.world_image
	ok(image != null and image.material is ShaderMaterial, "fallback world image carries the smoothing material")
	if image != null and image.material is ShaderMaterial:
		var mat := image.material as ShaderMaterial
		eq(mat.shader, shader)
		eq(mat.get_shader_parameter("smoothing"), true, "on by default")
		eq(int(mat.get_shader_parameter("scale_hint")), 1,
				"native raster bypasses low resolution reconstruction")
		eq(image.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "fallback neighbour samples stay exact texels")
		GamePresentation.set_pixel_smoothing(false)
		eq(mat.get_shader_parameter("smoothing"), false, "pause-menu toggle reaches the live material")
		eq(GamePresentation.pixel_smoothing_label(), "像 素 平 滑: 关")
		GamePresentation.set_pixel_smoothing(true)
		eq(GamePresentation.pixel_smoothing_label(), "像 素 平 滑: 开")
	GamePresentation.pixel_smoothing = was
	presentation.queue_free()
	DensityTextures.set_hd_enabled(was_hd)


func test_native_world_density_preserves_logical_camera_and_input_space() -> void:
	var viewport := SubViewport.new()
	add_child(viewport)
	for physical in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]:
		var metrics := PresentationMetrics.calculate(physical)
		PresentationMetrics.configure_world(viewport, metrics)
		var expected_size: Vector2i
		if physical == Vector2i(1366, 768):
			expected_size = Vector2i(roundi(metrics["physical_rect"].size.x), roundi(metrics["physical_rect"].size.y))
		else:
			var density := mini(PresentationMetrics.MAX_WORLD_DENSITY, int(metrics["scale"]))
			expected_size = PresentationMetrics.WORLD_SIZE * density
		eq(viewport.size, expected_size, "HD physical raster matches display without integer downscaling")
		eq(viewport.size_2d_override, Vector2i(640, 360), "logical coordinates remain unchanged")
		ok(viewport.size_2d_override_stretch)
		eq(viewport.get_visible_rect().size, Vector2(640, 360), "camera and UI see the same logical view")
	viewport.queue_free()


func test_native_expanded_world_keeps_the_additional_logical_view() -> void:
	var viewport := SubViewport.new()
	add_child(viewport)
	for item in [
		[Vector2i(3440, 1440), Vector2i(860, 360), Vector2i(3440, 1440)],
		[Vector2i(1280, 800), Vector2i(640, 400), Vector2i(1280, 800)],
	]:
		var metrics := PresentationMetrics.calculate(item[0], DisplayFit.FitMode.EXPAND)
		PresentationMetrics.configure_world(viewport, metrics)
		eq(viewport.size, item[2], "expanded raster fills the selected display")
		eq(viewport.size_2d_override, item[1], "expanded camera keeps the additional world area")
		eq(viewport.get_visible_rect().size, Vector2(item[1]), "input and camera use the expanded logical view")
	viewport.queue_free()


func test_scene_routing_keeps_the_authored_save_identifier() -> void:
	eq(GameContext.route_scene(GameContext.WORLD_PATH), "res://scenes/ui/GamePresentation.tscn")
	eq(GameContext.route_scene("res://scenes/ui/TitleScreen.tscn"), "res://scenes/ui/TitleScreen.tscn")
	eq(GameContext.route_scene(GameContext.WORLD_PATH),
			"res://scenes/ui/GamePresentation.tscn")


func test_level_registers_as_the_game_world() -> void:
	var presentation := Node.new()
	add_child(presentation)
	var viewport := Node.new()
	presentation.add_child(viewport)
	var level := (load(GameContext.WORLD_PATH) as PackedScene).instantiate() as StageLevel
	viewport.add_child(level)
	ok(level.is_in_group("game_world"))
	eq(GameContext.world_root(level), level)
	eq(GameContext.world_scene_path(level), GameContext.WORLD_PATH)
	eq(GameContext.route_scene(GameContext.world_scene_path(level)), GameContext.PRESENTATION_PATH)

func test_native_ui_uses_smooth_filter_and_automatic_font_raster_size() -> void:
	eq(int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")),
			2, "project root canvas uses linear with mipmaps filtering")
	ok(get_tree().root.canvas_item_default_texture_filter in [
		CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
	], "root canvas uses linear with mipmaps filtering")
	var font := load("res://assets/fonts/NotoSerifCJKsc-Regular.otf") as FontFile
	ok(font != null, "HD vector serif UI font loads")
	if font != null:
		eq(font.antialiasing, TextServer.FONT_ANTIALIASING_GRAY, "HD font uses gray antialiasing")
		almost(font.oversampling, 0.0, 0.001, "font uses automatic oversampling for native UI")
