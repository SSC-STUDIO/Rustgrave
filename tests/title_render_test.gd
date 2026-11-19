extends TestCase

const TITLE := preload("res://scenes/ui/TitleScreen.tscn")
const SWATCH_SIZE := Vector2i(16, 16)
const MIDTONE := Color(0.35, 0.53, 0.72)


func test_title_composites_hdr_only_on_forward_plus() -> void:
	var title := TITLE.instantiate() as TitleScreen
	add_child(title)
	var forward_plus := DisplayServer.get_name() != "headless" \
			and RenderingServer.get_current_rendering_method() == "forward_plus"
	var world := title._world_viewport
	var bloom := world.get_node_or_null("TitleEnv") as WorldEnvironment
	eq(world.use_hdr_2d, forward_plus, "只有 Forward+ 实机开启标题世界 HDR")
	eq(bloom != null, forward_plus, "SDR 回退不创建泛光环境")
	eq(title._smooth_material.get_shader_parameter("encode_srgb"),
			forward_plus and not get_viewport().use_hdr_2d, "只在 HDR 输出到 SDR 时编码 sRGB")
	almost(title._keyart.modulate.a, 1.0, 0.001, "开屏只淡出帷幕，不重复淡入背景")
	if bloom != null:
		ok(bloom.environment.glow_enabled, "HDR 修正不能关闭炉厅泛光")
		ok(world.find_world_3d() != get_viewport().find_world_3d(), "泛光环境不串到外层视口")
		if not get_viewport().use_hdr_2d:
			eq(title._keyart.material, title._smooth_material, "HDR 纹理通过合成材质绘制")
			await _check_displayed_midtone(title._smooth_material.duplicate() as ShaderMaterial)
	title.queue_free()
	await get_tree().process_frame


func _make_viewport(hdr: bool) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.world_2d = World2D.new()
	viewport.use_hdr_2d = hdr
	viewport.disable_3d = true
	viewport.size = SWATCH_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	return viewport


func _check_displayed_midtone(material: ShaderMaterial) -> void:
	var source := _make_viewport(true)
	var swatch := ColorRect.new()
	swatch.color = MIDTONE
	swatch.size = SWATCH_SIZE
	source.add_child(swatch)
	var output := _make_viewport(false)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = SWATCH_SIZE
	output.add_child(black)
	var blit := TextureRect.new()
	blit.texture = source.get_texture()
	blit.material = material
	output.add_child(blit)
	for filtered in [false, true]:
		material.set_shader_parameter("filtered_blit", filtered)
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		var shown := output.get_texture().get_image().get_pixelv(SWATCH_SIZE / 2)
		almost(shown.r, MIDTONE.r, 0.015)
		almost(shown.g, MIDTONE.g, 0.015)
		almost(shown.b, MIDTONE.b, 0.015)
	blit.modulate.a = 0.5
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var dimmed := output.get_texture().get_image().get_pixelv(SWATCH_SIZE / 2)
	almost(dimmed.g, MIDTONE.g * 0.5, 0.015, "合成材质保留外层画布的淡出透明度")
	output.queue_free()
	source.queue_free()
