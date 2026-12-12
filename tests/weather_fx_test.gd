extends TestCase
## Rain hits standable ground (wet + splash) and water film (ripple, no wet).


func setup() -> void:
	WorldClock.reset()
	WorldClock.menu_hold = false
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)
	WorldClock.set_weather(WorldClock.Weather.RAIN, true)


func teardown() -> void:
	WorldClock.reset()
	WorldClock.menu_hold = false


func test_ground_fx_nodes_exist() -> void:
	var host := Node2D.new()
	add_child(host)
	var fx := WeatherFx.new()
	fx.name = "WeatherFx"
	host.add_child(fx)
	var ground := fx.ground_fx()
	ok(ground != null, "RainGroundFx is planted")
	if ground != null:
		eq(ground.name, "RainGroundFx")
		ok(ground.get_node_or_null("Splashes") != null, "splash bucket exists")
		ok(ground.get_node_or_null("WetMarks") != null, "wet-mark bucket exists")
		ok(ground.get_node_or_null("Ripples") != null, "water-ripple bucket exists")


func test_hit_spawns_splash_and_wet() -> void:
	var host := Node2D.new()
	add_child(host)
	var fx := WeatherFx.new()
	host.add_child(fx)
	fx.simulate_hit(Vector2(120.0, 320.0))
	ok(fx.wet_mark_count() >= 1, "standable ground keeps a wet patch")
	ok(fx.splash_count() >= 2, "landing spatters 2–5 specks")
	var wets := host.get_node_or_null("RainGroundFx/WetMarks")
	ok(wets != null)
	if wets != null:
		ok(wets.get_child_count() >= 1, "wet sprite sits on the ground host")
		var spr := wets.get_child(0) as Sprite2D
		ok(spr != null)
		if spr != null:
			almost(spr.position.y, 321.0, 1.5, "wet mark hugs the ground top")
			eq(spr.texture_filter, DensityTextures.preferred_canvas_filter())


func test_water_hit_splashes_without_wet() -> void:
	var host := Node2D.new()
	add_child(host)
	var pool := ToxinPool.new()
	pool.position = Vector2(400.0, 336.0)
	host.add_child(pool)
	pool.configure(Vector2(112.0, 32.0))
	var fx := WeatherFx.new()
	host.add_child(fx)
	fx.simulate_hit(Vector2(120.0, 320.0))
	var wet := fx.wet_mark_count()
	var splash := fx.splash_count()
	fx.simulate_hit(Vector2(456.0, 368.0))
	eq(fx.wet_mark_count(), wet, "water already wet — no dirt plates")
	ok(fx.splash_count() > splash, "water film throws 2–4 specks")
	ok(fx.ripple_count() >= 1, "water film grows a pixel ripple")
	almost(fx.water_y_at(456.0), 336.0, 0.51, "hit plane is the scum top, not y=320 dirt")
	ok(fx.water_y_at(120.0) < 0.0, "dirt span is not a pool")


## 用户报告「没下雨却有水花」：雨势退去时水花必须一起变暗，不能留下全亮残留。
## 强度 0 = 雨已经停了，水花 alpha 应≈0（几何仍在，只是不可见）。
func test_water_splash_fades_with_the_rain_strength() -> void:
	var host := Node2D.new()
	add_child(host)
	var pool := ToxinPool.new()
	pool.position = Vector2(400.0, 336.0)
	host.add_child(pool)
	pool.configure(Vector2(112.0, 32.0))
	var fx := WeatherFx.new()
	host.add_child(fx)
	fx._on_water_hit(Vector2(456.0, 336.0), 0.0)
	var ground := fx.ground_fx()
	var splashes := ground.get_node_or_null("Splashes")
	ok(splashes != null and splashes.get_child_count() >= 1, "dry hits still allocate (pool reuse)")
	if splashes != null:
		for child in splashes.get_children():
			var spr := child as Sprite2D
			ok(spr != null and spr.modulate.a <= 0.02,
					"a stopped-rain splash is invisible (a=%.2f)" % (spr.modulate.a if spr else -1.0))


## 落水只往上溅（单方向）：入水方向竖直，水花不该横向乱飞，更不该是径向扩散环。
func test_water_splash_is_a_small_upward_fan() -> void:
	var speck := WeatherFx.WaterSpeck.new(null)
	add_child(speck)
	speck.arm(1.0)
	var launch: Vector2 = speck.get("_vel")
	ok(launch.y < 0.0, "launch velocity points up from the surface (%.1f)" % launch.y)
	ok(absf(launch.x) <= 12.0, "lateral fan stays narrow (%.1f)" % launch.x)
	var y0 := speck.position.y
	speck.tick(0.04)
	ok(speck.position.y <= y0, "the first frame never pushes the spray down")
	speck.queue_free()
	# 涟漪寿命短、只在水平方向张开（不做 8 点径向环）。
	var ring := WeatherFx.WaterRipple.new()
	add_child(ring)
	ring.arm(1.0)
	ok(ring.get("_life") <= 0.25, "the surface impact read is short, not a lingering sonar ring")
	ring.queue_free()


func test_water_stops_rain_above_the_pit_floor() -> void:
	var host := Node2D.new()
	add_child(host)
	var pool := ToxinPool.new()
	pool.position = Vector2(400.0, 336.0)
	host.add_child(pool)
	pool.configure(Vector2(112.0, 32.0))
	var fx := WeatherFx.new()
	host.add_child(fx)
	var hit := fx._hit_surface(Vector2(456.0, 350.0))
	eq(String(hit.get("kind", "")), "water", "a drop at the pit hits water")
	almost(float(hit.get("y", -1.0)), 336.0, 0.51, "collision is the film, not the floor")
	var dirt := fx._hit_surface(Vector2(120.0, 321.0))
	eq(String(dirt.get("kind", "")), "ground", "dirt still hits standable top")
	almost(float(dirt.get("y", -1.0)), 320.0, 0.51)


func test_screen_to_world_uses_world_viewport_transform() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 360)
	add_child(viewport)
	var host := Node2D.new()
	viewport.add_child(host)
	var fx := WeatherFx.new()
	host.add_child(fx)
	viewport.canvas_transform = Transform2D(0.0, Vector2(-240, -90))
	fx._cache_view()
	eq(fx._view_size, Vector2(640, 360), "weather uses the world viewport, not native UI dimensions")
	eq(fx._screen_to_world(Vector2(120, 180)), Vector2(360, 270), "rain hit testing uses the full canvas inverse")


func test_surfaces_rebuild_when_terrain_changes() -> void:
	var host := Node2D.new()
	add_child(host)
	var fx := WeatherFx.new()
	host.add_child(fx)
	ok(not fx._surfaces_dirty, "initial terrain cache is ready")
	var terrain := SolidPlatform.new()
	terrain.position = Vector2(100, 200)
	terrain.size = Vector2(80, 16)
	host.add_child(terrain)
	ok(fx._surfaces_dirty, "adding terrain invalidates the cache")
	fx._rebuild_spans()
	almost(fx._ground_y_at(120), 200, 0.01, "new ledge becomes the rain hit plane")
	ok(not fx._surfaces_dirty, "cached geometry remains clean between changes")


## 特效不遮挡（docs/art-spec.md「特效不遮挡原则」）：雨是全屏氛围层，画在
## backdrop（-10）与玩法画布（0）之间；角色 / 前摇 / 台缘都在雨滴前面。
## 地面水痕 / 涟漪属于地面，也在角色脚下，不遮轮廓。
func test_weather_fx_stay_below_the_play_layer() -> void:
	var host := Node2D.new()
	add_child(host)
	var fx := WeatherFx.new()
	fx.name = "WeatherFx"
	host.add_child(fx)
	eq(fx.layer, WeatherFx.WEATHER_LAYER)
	ok(fx.layer > -10, "weather draws in front of the backdrop")
	ok(fx.layer < 0, "weather draws behind the play canvas — never over silhouettes")
	ok(WeatherFx.RAIN_ALPHA_CAP <= 0.45, "the full-screen rain veil stays thin")
	ok(WeatherFx.EMBER_ALPHA_CAP <= 0.25, "ember-wind specks never read as fire over an actor")
	eq(fx.follow_viewport_enabled, false, "weather does its own camera math")
	fx.simulate_hit(Vector2(120.0, 320.0))
	var ground := fx.ground_fx()
	ok(ground != null, "RainGroundFx is planted")
	if ground != null:
		eq(ground.z_index, 2, "RainGroundFx is a floor effect, not a screen wash")
	var wets := ground.get_node_or_null("WetMarks") if ground != null else null
	if wets != null and wets.get_child_count() > 0:
		var mark := wets.get_child(0) as Node2D
		ok(mark.z_index == 1, "wet marks hug the ground, never over characters (%d)" % mark.z_index)


func _prepare_drops(fx: WeatherFx, count: int) -> void:
	fx._drop_vy.resize(count)
	fx._drop_phase.resize(count)
	fx._drop_far.resize(count)
	fx._drop_roof.resize(count)
	fx._drop_pos.resize(count)
	fx._drop_brightness.resize(count)
	fx._drop_speed.resize(count)
	fx._view_size = Vector2(1280, 720)
	for i in count:
		var sprite := Sprite2D.new()
		fx.add_child(sprite)
		fx._drops.append(sprite)
		fx._configure_drop(i, sprite)


func test_headless_weather_does_not_automatically_create_nodes() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var host := Node2D.new()
	add_child(host)
	var fx := WeatherFx.new()
	host.add_child(fx)
	eq(host.get_child_count(), 1, "headless startup creates no ground-effect host")
	eq(fx.get_child_count(), 0, "headless startup creates no rain or ember sprites")
	fx._process(1.0)
	eq(host.get_child_count(), 1, "headless ticks do not create effects")


func test_rain_depth_variation_and_gust_slant() -> void:
	var fx := WeatherFx.new()
	add_child(fx)
	_prepare_drops(fx, 12)
	ok(fx._drop_far[0] == 1 and fx._drop_far[1] == 0, "both depth tiers exist")
	ok(fx._drops[0].scale.x < fx._drops[1].scale.x, "far rain is narrower")
	ok(fx._drop_vy[0] < fx._drop_vy[1], "far rain falls more slowly")
	var min_length := INF
	var max_length := 0.0
	var min_brightness := INF
	var max_brightness := 0.0
	for i in fx._drops.size():
		var length := fx._drops[i].scale.y / fx._drops[i].scale.x
		min_length = minf(min_length, length)
		max_length = maxf(max_length, length)
		min_brightness = minf(min_brightness, fx._drop_brightness[i])
		max_brightness = maxf(max_brightness, fx._drop_brightness[i])
	ok(max_length - min_length > 0.001, "individual streak lengths vary")
	ok(max_brightness - min_brightness > 0.001, "individual streak brightness varies")
	WorldClock.wind_heading = 1.0
	WorldClock.wind_speed = 0.6
	WorldClock.gust = 0.7
	fx._wind_x = fx.rain_wind_x()
	fx._drop_pos[1] = Vector2(300, -200)
	fx._tick_drop(1, 0.05, Color.WHITE, 0.3)
	var weak_slant := -fx._drops[1].rotation
	ok(weak_slant > 0.0, "the streak leans in the wind direction")
	WorldClock.gust = 1.25
	fx._wind_x = fx.rain_wind_x()
	fx._tick_drop(1, 0.05, Color.WHITE, 0.3)
	ok(-fx._drops[1].rotation > weak_slant, "a gust increases the streak slant")
	eq(fx._drops[1].position, fx._drops[1].position.round(), "screen-space rain stays pixel aligned")
	WorldClock.wind_heading = -1.0
	fx._wind_x = fx.rain_wind_x()
	fx._tick_drop(1, 0.05, Color.WHITE, 0.3)
	ok(fx._drops[1].rotation > 0.0, "reversing wind reverses the slant")


func test_rain_uses_depth_opacity_and_preserves_roof_on_recycle() -> void:
	var fx := WeatherFx.new()
	add_child(fx)
	_prepare_drops(fx, 2)
	fx._headless = false
	fx._alpha = 1.0
	for i in 2:
		fx._drop_pos[i] = Vector2(300, -200)
		fx._drop_brightness[i] = 1.0
	fx._process(0.01)
	almost(fx._drops[0].modulate.a, fx._drops[1].modulate.a * WeatherFx.FAR_ALPHA, 0.001,
			"far rain uses the depth opacity during the real update")
	# Use an identity camera transform and a fractional roof to exercise the
	# precise pool position as well as the rounded screen position.
	fx._view_ok = true
	fx._cam_origin = Vector2.ZERO
	fx._cam_zoom = Vector2.ONE
	fx._vp_half = Vector2.ZERO
	fx._span_x0 = PackedFloat32Array([0.0])
	fx._span_x1 = PackedFloat32Array([1280.0])
	fx._span_bottom = PackedFloat32Array([20.4])
	fx._drop_pos[0] = Vector2(300, -10)
	fx._settle_drops_under_roofs()
	eq(fx._drop_pos[0].y, 23.0, "roof settling updates the precise position below the roof")
	eq(fx._drops[0].position.y, 23.0, "roof settling keeps the visible position aligned")
	fx._recycle_drop(0, fx._drops[0])
	eq(fx._drop_pos[0].y, 23.0, "recycled rain also starts below the roof")
	almost(fx._drop_vy[0], WeatherFx.FALL_SPEED * fx._drop_speed[0] * WeatherFx.FAR_SPEED, 0.001,
			"recycling retains the far tier's speed")


func test_embers_have_depth_flicker_and_gust_drift() -> void:
	WorldClock.set_weather(WorldClock.Weather.EMBER_WIND, true)
	WorldClock.wind_heading = 1.0
	WorldClock.wind_speed = 0.6
	WorldClock.gust = 0.7
	var fx := WeatherFx.new()
	add_child(fx)
	fx._view_size = Vector2(1280, 720)
	fx._ember_pos.resize(2)
	fx._ember_phase.resize(2)
	fx._ember_flicker_rate.resize(2)
	fx._ember_brightness.resize(2)
	for i in 2:
		var sprite := Sprite2D.new()
		fx.add_child(sprite)
		fx._embers.append(sprite)
		fx._configure_ember(i, sprite, 1.0)
		fx._ember_pos[i] = Vector2(600, 500)
		fx._ember_phase[i] = 0.0
		fx._ember_flicker_rate[i] = 2.0
		fx._ember_brightness[i] = 1.0
	fx._ember_alpha = 1.0
	fx._wind_x = fx.rain_wind_x()
	fx._tick_embers(0.1)
	var far_a := fx._embers[0].modulate.a
	var near_a := fx._embers[1].modulate.a
	almost(far_a, near_a * WeatherFx.FAR_ALPHA, 0.001, "far embers are dimmer")
	ok(fx._ember_pos[0].x < fx._ember_pos[1].x, "far embers drift more slowly")
	var weak_drift := fx._ember_pos[1].x - 600.0
	WorldClock.gust = 1.25
	fx._wind_x = fx.rain_wind_x()
	var previous_x := fx._ember_pos[1].x
	fx._tick_embers(0.1)
	ok(fx._ember_pos[1].x - previous_x > weak_drift, "a gust carries embers farther")
	ok(absf(fx._embers[1].modulate.a - near_a) > 0.001, "ember brightness flickers over time")
	eq(fx._embers[1].position, fx._embers[1].position.round(), "screen-space embers stay pixel aligned")


func test_weather_freeze_preserves_particle_state() -> void:
	var fx := WeatherFx.new()
	add_child(fx)
	_prepare_drops(fx, 1)
	fx._headless = false
	fx._drops[0].visible = true
	fx._drops[0].modulate.a = 0.3
	var before_pos := fx._drop_pos[0]
	WorldClock.menu_hold = true
	fx._process(1.0)
	eq(fx._drop_pos[0], before_pos, "frozen rain does not move")
	ok(fx._drops[0].visible, "freezing does not hide the current frame")
	almost(fx._drops[0].modulate.a, 0.3, 0.001, "freezing does not change opacity")


func test_ground_particles_use_rounded_world_positions_without_losing_motion() -> void:
	var host := Node2D.new()
	host.position = Vector2(0.3, 0.2)
	add_child(host)
	var fx := WeatherFx.new()
	host.add_child(fx)
	fx.simulate_hit(Vector2(120.4, 320.4))
	var ground := fx.ground_fx()
	var speck := ground.get_node("Splashes").get_child(0) as WeatherFx.SplashSpeck
	var mark := ground.get_node("WetMarks").get_child(0) as Sprite2D
	eq(speck.global_position, speck.global_position.round(), "splash begins on the world pixel grid")
	eq(mark.global_position, mark.global_position.round(), "wet mark uses rounded world coordinates")
	var start_x := speck.global_position.x
	speck._vel = Vector2(4.0, 0.0)
	speck._life = 1.0
	for i in 3:
		speck.tick(0.05)
	eq(speck.global_position.x, start_x + 1.0, "fractional movement accumulates instead of sticking")
	eq(speck.global_position, speck.global_position.round(), "moving splash remains pixel aligned")
