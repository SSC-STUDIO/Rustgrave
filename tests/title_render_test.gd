extends TestCase

const TITLE := preload("res://scenes/ui/TitleScreen.tscn")
const Terminal := preload("res://scripts/ui/title_terminal.gd")
const SwordChain := preload("res://scripts/ui/title_sword_chain.gd")
const SWATCH_SIZE := Vector2i(16, 16)
const MIDTONE := Color(0.35, 0.53, 0.72)


func test_control_room_tracking_shot_and_interruptions() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var old_state := TitleWorld.forced_state
	var old_shake := Settings.shake_scale
	TitleWorld.forced_state = TitleWorld.build_state({"has_save": false})
	Settings.set_shake_scale(1.0, false)
	var title := TITLE.instantiate() as TitleScreen
	add_child(title)
	title.skip_intro()
	var world := title.world()
	var room := world.control_room_stage() as TitleControlRoomStage
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true

	title._open_control_room(&"settings")
	ok(world.is_walking_to_control_room() and not title._menu.active, "上桥后锁住菜单")
	world._knight_walk.custom_step(0.30)
	ok(world._knight_visual.position.x < world._knight_home_x and world.knight_facing() == -1,
			"骑士沿桥面向左走")
	var stage := world.knight().get_parent() as Node2D
	var feet := stage.to_local(world._knight_visual.global_position)
	almost(feet.y, TitleWorld.DECK_Y, 0.01, "骑士沿桥面高度行走")
	var rail := stage.get_node("BridgeFront") as Sprite2D
	ok(world.knight().z_index < rail.z_index and not room.visible, "行走时位于近侧栏杆后方")
	title._input(cancel)
	ok(title._menu.active and not room.visible, "桥上取消恢复主菜单")
	eq(world._knight_visual.position.x, world._knight_home_x, "骑士回到桥中央")

	title._open_control_room(&"settings")
	world._knight_walk.custom_step(2.0)
	var end_x := stage.to_local(world._knight_visual.global_position).x
	almost(end_x, TitleWorld.LEFT_PASSAGE_END_X, 0.01, "到达桥左侧通道尽头后切入控制室")
	var station_x := stage.to_local(world.station().global_position).x
	ok(end_x < station_x, "通道尽头在机务台左侧")
	eq(room._knight_root.position, TitleControlRoomStage.DOOR, "骑士从门洞深处出现")
	ok(not world._knight_visual.visible and not world._glow_layer.visible, "室内不透出桥上骑士和火星")
	room._sequence.custom_step(0.75)
	ok(room._knight_root.position.x > 28 and room._knight_root.position.x < TitleControlRoomStage.DESK_KNIGHT_X,
			"从门口走向桌边")
	ok(room._power == 0 and not title._settings.visible, "碰到开关之前屏幕保持熄灭")
	room._sequence.custom_step(0.70)
	ok(room._arm.visible and room._power > 0 and room._power < 1, "按下开关才开始通电")
	ok(not title._settings.visible, "推进镜头前不能操作屏幕")
	room._sequence.custom_step(1.0)
	ok(title._settings.visible and room._power == 1 and room._knight_root.scale.x < 0, "面向通电的终端")
	eq(title._settings._terminal._ui.modulate.a, 0.0, "终端文字从透明开始，第一帧不闪烁")
	title._settings.close(true)
	ok(title._control_room_pending and not title._menu.active, "返程不能误选菜单")
	eq(room._knight_anim.current(), "idle", "镜头拉远期间保持站立")
	title._input(cancel)
	ok(title._menu.active and world._knight_visual.visible and world._glow_layer.visible, "跳过返程后恢复炉厅")

	title._open_control_room(&"settings")
	title._input(accept)
	ok(title._settings.visible and not title._control_room_pending, "确认键直达设置")
	title._settings.close(true)
	room._sequence.custom_step(1.1)
	ok(not room.visible and world.is_walking_to_control_room(), "离开室内后接续桥上步伐")
	almost(stage.to_local(world._knight_visual.global_position).x, end_x, 0.01, "从左侧通道原路返回")
	world._knight_walk.custom_step(0.30)
	ok(world.knight_facing() == 1 and stage.to_local(world._knight_visual.global_position).x > end_x,
			"返回时沿桥面向右走")
	world._knight_walk.custom_step(2.0)
	ok(title._menu.active, "走回桥中央后恢复菜单")
	eq(world._knight_visual.position.x, world._knight_home_x, "返回桥中央后站定")
	Settings.set_shake_scale(0.0, false)
	title._open_control_room(&"settings")
	ok(title._settings.visible and not title._menu.active, "关闭震屏后直接操作电脑")
	title._settings.close()
	ok(title._menu.active and not room.visible, "关闭震屏后直接回桥")
	title.queue_free()
	await get_tree().process_frame
	Settings.set_shake_scale(old_shake, false)
	TitleWorld.forced_state = old_state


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


func test_terminal_glass_bows_inward_and_keeps_scanning_after_boot() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var old_flash := Settings.flash_scale
	Settings.set_flash_scale(0.0, false)
	var viewport := _make_viewport(false)
	viewport.size = Vector2i(Terminal.FACE.size)
	var backing := ColorRect.new()
	backing.color = Color("#512721")
	backing.size = viewport.size
	viewport.add_child(backing)
	for overlay in [false, true]:
		var glass := Terminal.TubeGlass.new(overlay)
		glass.position = Vector2.ZERO
		glass.set_power(1.0)
		viewport.add_child(glass)

	var middle := viewport.size / 2
	var steady := await _draw_viewport(viewport)
	almost(steady.get_pixel(6, middle.y / 2).r, backing.color.r, 0.015, "凸屏边缘向角部收进外壳")
	ok(steady.get_pixel(6, middle.y).r < backing.color.r - 0.1, "玻璃两侧在中线向外鼓起")
	ok(steady.get_pixelv(middle).g > steady.get_pixelv(middle + Vector2i(0, 1)).g + 0.008,
			"关闭闪光后仍能看到逐行光栅")

	Settings.set_flash_scale(1.0, false)
	var beam_positions := PackedInt32Array()
	for i in range(5):
		if i > 0:
			await get_tree().create_timer(0.25).timeout
		var frame := await _draw_viewport(viewport)
		var brightest := 0.05
		var beam_y := -1
		for y in range(24, viewport.size.y - 24):
			var lift := frame.get_pixel(middle.x, y).g - steady.get_pixel(middle.x, y).g
			if lift > brightest:
				brightest = lift
				beam_y = y
		if beam_y >= 0:
			beam_positions.append(beam_y)
	ok(beam_positions.size() >= 2 and abs(beam_positions[0] - beam_positions[-1]) > 20,
			"通电完成后扫描束继续沿屏幕移动")
	Settings.set_flash_scale(old_flash, false)
	viewport.queue_free()


func test_title_preserves_4k_raster_without_loading_legacy_upscales() -> void:
	var previous_density := DensityTextures.world_density
	var title := TITLE.instantiate() as TitleScreen
	add_child(title)
	var resolution := Vector2i(3840, 2160)
	title._configure_world_raster(PresentationMetrics.calculate(resolution))
	eq(title._world_viewport.size, resolution, "实际渲染分辨率仍为 4K")
	eq(title._world_viewport.size_2d_override, PresentationMetrics.WORLD_SIZE, "4K 保留逻辑场景比例")
	eq(DensityTextures.world_density, 4, "4K 标题保持手绘 HD 素材档，不启用旧超分图")
	title.queue_free()
	await get_tree().process_frame
	DensityTextures.set_world_density(previous_density)


func test_title_layers_atmosphere_behind_the_crest_and_keeps_ink_steady() -> void:
	var title := TITLE.instantiate() as TitleScreen
	add_child(title)
	title._skip_intro()
	var world := title.world()
	for atmosphere_name in ["Motes", "Souls"]:
		var atmosphere := world.get_node_or_null(atmosphere_name) as Node2D
		ok(atmosphere != null, "浮尘和魂光留在有遮挡的世界层")
		if atmosphere != null:
			ok(atmosphere.z_index < world.signboard().z_index, "环境粒子在招牌后面")
			ok(atmosphere.z_index < world.get_node("Stage/BridgeFront").z_index + world.get_node("Stage").z_index,
					"环境粒子被近桥围栏遮挡")
	var ink := title._journey_ink
	title._pulse_journey()
	var idle_alpha := ink.modulate.a
	ok(idle_alpha >= 0.80, "没有焦点时也能读右侧档案")
	for step in 24:
		world._t = float(step) / 12.0
		title._pulse_journey()
		almost(ink.modulate.a, idle_alpha, 0.0001, "厅灯明灭不能影响档案文字")
	title.queue_free()
	await get_tree().process_frame


func test_readability_scrim_has_fully_feathered_edges() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := _make_viewport(false)
	var backing := ColorRect.new()
	backing.color = Color.WHITE
	backing.size = SWATCH_SIZE
	viewport.add_child(backing)
	var scrim := TitleScreen.FeatheredScrim.new(Vector2(0.30, 0.30), 0.40)
	scrim.size = SWATCH_SIZE
	viewport.add_child(scrim)
	var image := await _draw_viewport(viewport)
	for point in [Vector2i(0, 8), Vector2i(15, 8), Vector2i(8, 0), Vector2i(8, 15)]:
		almost(image.get_pixelv(point).r, 1.0, 0.025, "衬底四边没有黑线")
	var center_luma := image.get_pixel(8, 8).r
	var feather_luma := image.get_pixel(2, 8).r
	ok(center_luma < feather_luma and feather_luma < 0.95, "场景由边缘到文字下方逐渐压暗")
	viewport.queue_free()


func test_title_lettering_fades_and_flashes_within_its_own_silhouette() -> void:
	var title := TITLE.instantiate() as TitleScreen
	add_child(title)
	await get_tree().process_frame
	var sign := title.world().signboard()
	var body := sign.get_node("BoardBody") as Node2D
	var frame := body.get_node("IronFrame") as Node2D
	var logo := body.get_node("LogoSprite") as Sprite2D
	var subtitle := body.get_node("SubtitlePlate") as Node2D
	eq(title._logo.self_modulate.a, 0.0, "活景只绘制铁架内的字标")
	ok(body.get_node_or_null("LogoShadow") == null, "镂空处不投影出第二套字形")
	var iron_sprite := frame as Sprite2D
	ok(iron_sprite != null, "标题使用手绘 X 撑铁架而不是细梁")
	if iron_sprite != null:
		eq(iron_sprite.texture.resource_path, "res://assets/hd/title/title_signboard_x_braced.png")
		eq(iron_sprite.get_rect().size * iron_sprite.scale, Vector2(394.0, 85.0), "铁架保持原版逻辑尺寸")
		eq((iron_sprite.material as CanvasItemMaterial).light_mode, CanvasItemMaterial.LIGHT_MODE_UNSHADED,
				"构件的金属高光不受场景点光闪动影响")
	var logo_size := logo.get_rect().size * logo.scale
	var logo_bay := Rect2(94.0, 4.0, 206.0, 54.25)
	ok(logo_bay.encloses(Rect2(logo.position, logo_size)), "字标不伸入 X 撑或铭牌横梁")
	ok(Rect2(94.0, 63.6, 206.0, 13.0).has_point(subtitle.position), "副题在铜边铭牌内")
	var offset := logo.global_position - frame.global_position
	var subtitle_offset := subtitle.global_position - frame.global_position
	sign.drop = -12.0
	eq(body.position.y, -12.0)
	eq(logo.global_position - frame.global_position, offset)
	eq(subtitle.global_position - frame.global_position, subtitle_offset)
	var spark_bounds := Rect2(logo.global_position, logo_size)
	ok(sign.logo_world_rect().is_equal_approx(spark_bounds), "锻入火星落在字标实际范围内")
	title.queue_free()
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return

	var viewport := _make_viewport(false)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = SWATCH_SIZE
	viewport.add_child(black)
	var image := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	image.set_pixel(0, 0, MIDTONE)
	var lettering := TextureRect.new()
	lettering.texture = ImageTexture.create_from_image(image)
	lettering.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lettering.size = SWATCH_SIZE
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/title_forge.gdshader")
	lettering.material = material
	viewport.add_child(lettering)
	var ink_pixel := Vector2i(4, 8)
	var gap_pixel := Vector2i(12, 8)
	var settled := await _draw_viewport(viewport)
	almost(settled.get_pixelv(ink_pixel).g, MIDTONE.g, 0.015, "落位后保留原贴图的中间调")
	material.set_shader_parameter("flash_amount", 1.0)
	var flash := await _draw_viewport(viewport)
	ok(flash.get_pixelv(ink_pixel).g > MIDTONE.g + 0.1, "锻入闪光可见")
	almost(flash.get_pixelv(gap_pixel).g, 0.0, 0.01, "闪光不填充透明区")
	lettering.self_modulate.a = 0.5
	material.set_shader_parameter("flash_amount", 0.0)
	var faded := await _draw_viewport(viewport)
	almost(faded.get_pixelv(ink_pixel).g, MIDTONE.g * 0.5, 0.015, "字标跟随画布透明度")
	material.set_shader_parameter("progress", 0.0)
	var hidden := await _draw_viewport(viewport)
	almost(hidden.get_pixelv(ink_pixel).g, 0.0, 0.01, "锻入前不露字标")
	viewport.queue_free()


func test_suspended_swords_reflect_ambient_light_without_a_halo() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var viewport := _make_viewport(false)
	viewport.size = Vector2i(32, 24)
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.size = viewport.size
	viewport.add_child(backdrop)
	var diffuse_white := ColorRect.new()
	diffuse_white.size = Vector2(2.0, 2.0)
	viewport.add_child(diffuse_white)
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.4, 0.4, 0.4)
	viewport.add_child(ambient)
	var chain := SwordChain.new()
	chain.position = Vector2(16.0, -16.0) - chain.point_at(chain.sword_s(1))
	chain.set_look(1.0, Color(2.5, 2.5, 2.5))
	viewport.add_child(chain)
	chain.set_process(false)
	for mode in [SwordChain.MODE_RUN, SwordChain.MODE_STILL]:
		chain.set_mode(mode)
		chain.advance(0.0)
		var image := await _draw_viewport(viewport)
		var diffuse_limit := image.get_pixel(1, 1).r
		var blade_peak := 0.0
		for pixel_y in viewport.size.y:
			for pixel_x in range(10, 22):
				blade_peak = maxf(blade_peak, image.get_pixel(pixel_x, pixel_y).r)
		ok(blade_peak > 0.06, "吊剑仍可见")
		ok(blade_peak <= diffuse_limit + 0.015, "刻纹是受场景光照的金属，不是自发光")
		almost(image.get_pixel(8, 14).r, 0.0, 0.01, "剑身外没有光晕")
	viewport.queue_free()


func test_knight_skylight_catches_the_raised_edge_without_lighting_the_floor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var view := _make_viewport(false)
	view.transparent_bg = true
	var plate := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	plate.fill_rect(Rect2i(2, 2, 12, 14), Color(0.08, 0.08, 0.08))
	plate.fill_rect(Rect2i(5, 2, 6, 14), Color(0.26, 0.26, 0.26))
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = ImageTexture.create_from_image(plate)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/title_knight_rim.gdshader")
	material.set_shader_parameter("logical_texel", Vector2.ONE / Vector2(SWATCH_SIZE))
	material.set_shader_parameter("furnace_heat", 0.0)
	material.set_shader_parameter("shaft_level", 0.55)
	sprite.material = material
	view.add_child(sprite)
	for facing in [1.0, -1.0]:
		material.set_shader_parameter("facing_sign", facing)
		var image := await _draw_viewport(view)
		var bevel := image.get_pixel(5 if facing > 0.0 else 10, 6)
		var flat := image.get_pixel(8, 6)
		ok(bevel.b > flat.b + 0.04 and bevel.b > bevel.r, "转身后仍从天窗一侧照亮甲片")
		almost(image.get_pixel(5, 15).b, 0.26, 0.02, "靴底不受顶光影响")
		almost(image.get_pixel(1, 6).a, 0.0, 0.01, "轮廓外保持透明")
	view.queue_free()


func _draw_viewport(viewport: SubViewport) -> Image:
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	return viewport.get_texture().get_image()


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
