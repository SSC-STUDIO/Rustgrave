class_name WeatherFx
extends CanvasLayer
## Screen-space weather: rain / rust rain streaks + horizontal ember motes.
## Dirt: bounce / splash / wet marks. Water: slap + ripple, no wet plates.
## Alpha follows WorldClock; a frozen clock holds the current frame.

const DROP_COUNT := 52
const FALL_SPEED := 240.0
const GRAVITY := 520.0
const EMBER_COUNT := 20
const EMBER_PATH := "res://assets/ui/ember_motes.png"
const EMBER_FRAMES := 8
const EMBER_DRIFT := 78.0
const PHASE_FALL := 0
const PHASE_BOUNCE := 1
const WET_CELL := 24.0
const WET_MAX := 16
const SPLASH_MAX := 24
const RIPPLE_MAX := 10
const BOUNCE_SHARE := 0.34
const WATER_BOUNCE_SHARE := 0.20
const DEFAULT_GROUND_Y := 320.0
const DEFAULT_TOXIN := Rect2(400.0, 336.0, 112.0, 32.0)
const HIT_NONE := 0
const HIT_WATER := 1
const HIT_GROUND := 2
## 特效不遮挡（docs/art-spec.md）：雨幕画在 backdrop（-10）与玩法画布（0）之间。
## 玩家 / 敌人 / 台缘 / 前摇都在雨滴前面；地面水痕与涟漪仍由 RainGroundFx 挂回
## 玩法画布，落在脚下而不盖住轮廓。
const WEATHER_LAYER := -5
## 全屏雨幕的 alpha 上限。再高就会把远处剪影洗成一层灰。
const RAIN_ALPHA_CAP := 0.42
## 余烬风微粒的 alpha 上限（小、暖、非加法）。
const EMBER_ALPHA_CAP := 0.22
## While it rains the ground / water spans are refreshed at most this often (seconds).
const SPAN_REFRESH_RAINING := 2.0
## 远景雨层：每 3 滴里 1 滴画得更小更暗更慢，和近景拉开纵深（不加新贴图）。
const FAR_EVERY := 3
const FAR_SCALE := 0.72
const FAR_ALPHA := 0.55
const FAR_SPEED := 0.78
## Variation stays inside the existing alpha caps and particle budgets.
const DROP_LENGTH_MIN := 0.82
const DROP_LENGTH_MAX := 1.22
const DROP_BRIGHTNESS_MIN := 0.72
const DROP_SPEED_MIN := 0.92
const DROP_SPEED_MAX := 1.08
const DROP_WIND_SCALE := 230.0
const EMBER_SIZE_MIN := 0.80
const EMBER_SIZE_MAX := 1.20
const EMBER_BRIGHTNESS_MIN := 0.75
const EMBER_FLICKER_MIN := 1.5
const EMBER_FLICKER_MAX := 3.0
## 顶板遮挡：雨滴不允许出现在这一列最近的顶板底面之上（洞里/屋檐下不下雨）。
const ROOF_PAD := 2.0

var _drops: Array[Sprite2D] = []
var _drop_vy: PackedFloat32Array = PackedFloat32Array()
var _drop_phase: PackedByteArray = PackedByteArray()
## Integrate at full precision, then round the displayed coordinates.
var _drop_pos: PackedVector2Array = PackedVector2Array()
var _drop_brightness: PackedFloat32Array = PackedFloat32Array()
var _drop_speed: PackedFloat32Array = PackedFloat32Array()
var _embers: Array[Sprite2D] = []
var _ember_pos: PackedVector2Array = PackedVector2Array()
var _ember_phase: PackedFloat32Array = PackedFloat32Array()
var _ember_flicker_rate: PackedFloat32Array = PackedFloat32Array()
var _ember_brightness: PackedFloat32Array = PackedFloat32Array()
var _ember_time := 0.0
var _alpha := 0.0
var _ember_alpha := 0.0
var _tex: Texture2D
var _ember_tex: Texture2D
var _splash_tex: Texture2D
var _wet_tex: Texture2D
var _ground: Node2D
var _splashes: Node2D
var _wets: Node2D
var _ripples: Node2D
var _wet_by_cell: Dictionary = {}
var _span_x0: PackedFloat32Array = PackedFloat32Array()
var _span_x1: PackedFloat32Array = PackedFloat32Array()
var _span_y: PackedFloat32Array = PackedFloat32Array()
## 每个实心体的底面：判断"这一列上方有没有顶板"用。
var _span_bottom: PackedFloat32Array = PackedFloat32Array()
## 每滴雨在本列上方的顶板底面（世界 y）；-INF 表示这一列没有顶板。
var _drop_roof: PackedFloat32Array = PackedFloat32Array()
## 远层标记。
var _drop_far: PackedByteArray = PackedByteArray()
## 强度换算出的活动雨滴数（池子不变，只是可见/推进的数量变）。
var _active_drops: int = DROP_COUNT
var _water_x0: PackedFloat32Array = PackedFloat32Array()
var _water_x1: PackedFloat32Array = PackedFloat32Array()
var _water_y: PackedFloat32Array = PackedFloat32Array()
var _span_t := 0.0
var _headless := false
var _drops_hidden := false
var _embers_hidden := false
var _hit_y := 0.0
var _wind_x := 0.0
var _view_ok := false
var _view_size := Vector2(640.0, 360.0)
var _surfaces_dirty := false
var _cam_origin := Vector2.ZERO
var _cam_zoom := Vector2.ONE
var _vp_half := Vector2(640.0, 360.0)
var _pool_splash: Array[SplashSpeck] = []
var _pool_water: Array[WaterSpeck] = []
var _pool_ripple: Array[WaterRipple] = []
var _pool_wet: Array[Sprite2D] = []
var _wet_dead: Array[int] = []
var _using_fallback_ember := false


func _ready() -> void:
	layer = WEATHER_LAYER
	follow_viewport_enabled = false
	_headless = DisplayServer.get_name() == "headless"
	if not _headless:
		_ensure_ground_fx()
	_rebuild_spans()
	var host := get_parent()
	if host != null:
		host.child_entered_tree.connect(_on_host_child_changed)
		host.child_exiting_tree.connect(_on_host_child_changed)
	if _headless:
		set_process(false)
		return
	_tex = _make_drop_tex()
	_splash_tex = _make_splash_tex()
	_wet_tex = _make_wet_tex()
	_drop_vy.resize(DROP_COUNT)
	_drop_phase.resize(DROP_COUNT)
	_drop_far.resize(DROP_COUNT)
	_drop_roof.resize(DROP_COUNT)
	_drop_pos.resize(DROP_COUNT)
	_drop_brightness.resize(DROP_COUNT)
	_drop_speed.resize(DROP_COUNT)
	_cache_view()
	for i in DROP_COUNT:
		var spr := Sprite2D.new()
		spr.texture = _tex
		spr.texture_filter = DensityTextures.preferred_canvas_filter()
		spr.centered = true
		spr.modulate = Color(0.78, 0.84, 0.92, 0.0)
		spr.visible = false
		add_child(spr)
		_drops.append(spr)
		_configure_drop(i, spr)
	_ember_tex = _load_ember_tex()
	var ember_scale := 0.85 * (0.125 if _using_fallback_ember else 1.0)
	_ember_pos.resize(EMBER_COUNT)
	_ember_phase.resize(EMBER_COUNT)
	_ember_flicker_rate.resize(EMBER_COUNT)
	_ember_brightness.resize(EMBER_COUNT)
	for i in EMBER_COUNT:
		var spr := Sprite2D.new()
		spr.texture = _ember_tex
		if _ember_tex != null and _ember_tex.get_width() >= EMBER_FRAMES:
			spr.hframes = EMBER_FRAMES
			spr.frame = randi() % EMBER_FRAMES
		spr.texture_filter = DensityTextures.preferred_canvas_filter()
		spr.centered = true
		spr.modulate = Color(1.0, 0.62, 0.38, 0.0)
		spr.visible = false
		add_child(spr)
		_embers.append(spr)
		_configure_ember(i, spr, ember_scale)
	_drops_hidden = true
	_embers_hidden = true
	_prewarm_pools()


func _configure_drop(i: int, spr: Sprite2D) -> void:
	_drop_far[i] = 1 if i % FAR_EVERY == 0 else 0
	var depth := FAR_SCALE if _drop_far[i] == 1 else 1.0
	spr.scale = Vector2(0.125 * depth, 0.125 * depth * randf_range(DROP_LENGTH_MIN, DROP_LENGTH_MAX))
	_drop_brightness[i] = randf_range(DROP_BRIGHTNESS_MIN, 1.0)
	_drop_speed[i] = randf_range(DROP_SPEED_MIN, DROP_SPEED_MAX)
	_drop_vy[i] = FALL_SPEED * _drop_speed[i] * (FAR_SPEED if _drop_far[i] == 1 else 1.0)
	_drop_phase[i] = PHASE_FALL
	_drop_roof[i] = -INF
	_drop_pos[i] = Vector2(randf() * _view_size.x, randf() * _view_size.y)
	spr.position = _drop_pos[i].round()


func _configure_ember(i: int, spr: Sprite2D, base_scale: float) -> void:
	var depth := FAR_SCALE if i % FAR_EVERY == 0 else 1.0
	spr.scale = Vector2.ONE * base_scale * depth * randf_range(EMBER_SIZE_MIN, EMBER_SIZE_MAX)
	_ember_pos[i] = Vector2(randf() * _view_size.x, randf_range(_view_size.y * 0.56, _view_size.y * 0.94))
	spr.position = _ember_pos[i].round()
	_ember_phase[i] = randf() * TAU
	_ember_flicker_rate[i] = randf_range(EMBER_FLICKER_MIN, EMBER_FLICKER_MAX)
	_ember_brightness[i] = randf_range(EMBER_BRIGHTNESS_MIN, 1.0)


func _exit_tree() -> void:
	# The splash / ripple / wet-mark pools are built up front and parked outside the tree;
	# nothing else owns them, so every level load leaked ~74 orphan nodes.
	for pool in [_pool_splash, _pool_water, _pool_ripple, _pool_wet]:
		for node in pool:
			if is_instance_valid(node) and node.get_parent() == null:
				node.free()
		pool.clear()


func ground_fx() -> Node2D:
	return _ensure_ground_fx()


func wet_mark_count() -> int:
	return _wet_by_cell.size()


func splash_count() -> int:
	if _splashes == null:
		return 0
	return _splashes.get_child_count()


func ripple_count() -> int:
	if _ripples == null:
		return 0
	return _ripples.get_child_count()


func water_y_at(world_x: float) -> float:
	return _water_y_at(world_x)


func simulate_hit(world: Vector2) -> void:
	_ensure_ground_fx()
	_rebuild_spans()
	if _water_y_at(world.x) >= 0.0:
		_on_water_hit(Vector2(world.x, _water_y_at(world.x)))
		return
	_on_ground_hit(world)


func _process(delta: float) -> void:
	if _headless or delta <= 0.0:
		return
	if WorldClock.is_frozen():
		# Keep positions, alpha, animation and ground effects exactly as they are.
		return
	_cache_view()
	var target := WorldClock.rain_opacity()
	_alpha = move_toward(_alpha, target, delta / 4.5)
	var rust := WorldClock.rust_rain_mix() if WorldClock.weather_fx_allowed() else 0.0
	var rain_col := Color(0.78, 0.84, 0.92).lerp(Color(0.80, 0.48, 0.34), clampf(rust, 0.0, 1.0))
	# Spans only matter while drops can land. Walking the whole level tree every 0.45 s in
	# clear weather cost 2-7 ms per call for nothing; refresh on demand or slowly while raining.
	_span_t += delta
	if (target > 0.0 or _alpha > 0.001) and (_surfaces_dirty or _span_t >= SPAN_REFRESH_RAINING):
		_span_t = 0.0
		_rebuild_spans()
		_settle_drops_under_roofs()
	if _alpha <= 0.001 and target <= 0.0:
		if not _drops_hidden:
			for spr in _drops:
				spr.modulate.a = 0.0
				spr.visible = false
			_drops_hidden = true
	else:
		if _drops_hidden:
			for spr in _drops:
				spr.visible = true
			_drops_hidden = false
		# 强度决定"这一片下多大"：可见雨滴数按强度收放，池子本身不变。
		var intensity := clampf(WorldClock.weather_intensity(), 0.0, 1.0)
		_active_drops = clampi(roundi(float(DROP_COUNT) * intensity), 0, DROP_COUNT)
		var vis := _alpha * RAIN_ALPHA_CAP
		for i in _drops.size():
			if i >= _active_drops:
				_drops[i].modulate.a = 0.0
				_drops[i].visible = false
				continue
			_drops[i].visible = true
			_tick_drop(i, delta, rain_col, vis * _drop_brightness[i] * (FAR_ALPHA if _drop_far[i] == 1 else 1.0))
	_tick_embers(delta)
	_tick_wets(delta)
	_tick_ground_fx(delta)


func _tick_drop(i: int, delta: float, rain_col: Color, vis: float) -> void:
	var spr := _drops[i]
	var p := _drop_pos[i]
	if _drop_phase[i] == PHASE_BOUNCE:
		_drop_vy[i] += GRAVITY * delta
	p.y += _drop_vy[i] * delta
	p.x += _wind_x * delta
	var world := _screen_to_world(p)
	var kind := _classify_hit(world)
	if kind != HIT_NONE:
		if _drop_phase[i] == PHASE_FALL:
			var hy := _hit_y
			# 水花强度跟当前雨势走：雨刚停（alpha 趋零）时不再有全亮的溅落残留。
			var strength := clampf(_alpha * 1.15, 0.0, 1.0)
			if kind == HIT_WATER:
				_on_water_hit(Vector2(world.x, hy), strength)
				if randf() < WATER_BOUNCE_SHARE:
					_drop_phase[i] = PHASE_BOUNCE
					_drop_vy[i] = -randf_range(28.0, 52.0)
					p.y -= 1.0
				else:
					_recycle_drop(i, spr)
					return
			else:
				_on_ground_hit(Vector2(world.x, hy), strength)
				if randf() < BOUNCE_SHARE:
					_drop_phase[i] = PHASE_BOUNCE
					_drop_vy[i] = -randf_range(88.0, 140.0)
					p.y -= 2.0
				else:
					_recycle_drop(i, spr)
					return
		else:
			_recycle_drop(i, spr)
			return
	elif p.y > _view_size.y + 8.0:
		_recycle_drop(i, spr)
		return
	elif p.x < -8.0:
		p.x = _view_size.x + 8.0
	elif p.x > _view_size.x + 8.0:
		p.x = -8.0
	_drop_pos[i] = p
	spr.position = p.round()
	# A Sprite2D streak points down its local Y axis; rotate it along velocity.
	spr.rotation = -atan2(_wind_x, maxf(absf(_drop_vy[i]), FALL_SPEED * 0.4))
	var a := vis
	if _drop_phase[i] == PHASE_BOUNCE:
		a *= 0.72
	spr.modulate.r = rain_col.r
	spr.modulate.g = rain_col.g
	spr.modulate.b = rain_col.b
	spr.modulate.a = a


func _recycle_drop(i: int, spr: Sprite2D) -> void:
	_drop_phase[i] = PHASE_FALL
	_drop_vy[i] = FALL_SPEED * _drop_speed[i] * (FAR_SPEED if _drop_far[i] == 1 else 1.0)
	var sx := randf() * _view_size.x
	var sy := -8.0
	# 顶板遮挡：这一列盖着顶板/屋檐就从它下面开始下，别让雨穿过天花板落进屋。
	var roof := roof_y_at(_screen_to_world(Vector2(sx, 0.0)).x)
	if roof > -INF:
		var roof_screen := _world_to_screen(Vector2(0.0, roof)).y + ROOF_PAD
		if roof_screen > sy:
			sy = roof_screen
	_drop_pos[i] = Vector2(sx, ceilf(sy))
	spr.position = _drop_pos[i].round()


## 这一列上方最近的顶板底面（世界 y）。上面什么都没有就返回 -INF。
## 用实心底面而不是顶面：屋檐下、坑道里、室内都一样成立。
func roof_y_at(world_x: float) -> float:
	var best := -INF
	for i in _span_x0.size():
		if world_x < _span_x0[i] or world_x >= _span_x1[i]:
			continue
		var bottom := _span_bottom[i]
		if bottom > best:
			best = bottom
	return best


func _world_to_screen(world: Vector2) -> Vector2:
	if _view_ok:
		return (world - _cam_origin) * _cam_zoom + _vp_half
	var vp := get_viewport()
	if vp == null:
		return world
	return vp.get_canvas_transform() * world


## 顶板数据刚刷新：已经在天上的雨滴按新顶板重新落位，别留一屏穿顶的雨。
func _settle_drops_under_roofs() -> void:
	for i in _drops.size():
		if i >= _active_drops:
			continue
		var spr := _drops[i]
		var roof := roof_y_at(_screen_to_world(spr.position).x)
		if roof <= -INF:
			continue
		var floor_screen := _world_to_screen(Vector2(0.0, roof)).y + ROOF_PAD
		if _drop_pos[i].y < floor_screen:
			_drop_pos[i].y = ceilf(floor_screen)
			spr.position = _drop_pos[i].round()


func _on_ground_hit(world: Vector2, strength: float = 1.0) -> void:
	if _water_y_at(world.x) >= 0.0:
		return
	if _ground_y_at(world.x) < 0.0 and not _is_default_standable(world.x):
		return
	_spawn_splash(world, strength)
	_soak_wet(world)


func _on_water_hit(world: Vector2, strength: float = 1.0) -> void:
	_spawn_water_splash(world, strength)
	_spawn_ripple(world, strength)


func _spawn_splash(world: Vector2, strength: float = 1.0) -> void:
	var host := _ensure_ground_fx()
	if host == null or _splashes == null:
		return
	if _splashes.get_child_count() >= SPLASH_MAX:
		return
	if _splash_tex == null:
		_splash_tex = _make_splash_tex()
	var n := randi_range(2, 5)
	if strength < 0.55:
		n = maxi(1, roundi(float(n) * clampf(strength, 0.25, 1.0)))
	for _i in n:
		if _splashes.get_child_count() >= SPLASH_MAX:
			break
		var speck := _take_splash()
		_splashes.add_child(speck)
		speck.global_position = world.round()
		speck.arm(strength)


func _spawn_water_splash(world: Vector2, strength: float = 1.0) -> void:
	var host := _ensure_ground_fx()
	if host == null or _splashes == null:
		return
	if _splash_tex == null:
		_splash_tex = _make_splash_tex()
	var n := randi_range(2, 4)
	if strength < 0.55:
		n = maxi(1, roundi(float(n) * clampf(strength, 0.25, 1.0)))
	for _i in n:
		if _splashes.get_child_count() >= SPLASH_MAX:
			break
		var speck := _take_water()
		_splashes.add_child(speck)
		speck.global_position = world.round()
		speck.arm(strength)


func _spawn_ripple(world: Vector2, strength: float = 1.0) -> void:
	_ensure_ground_fx()
	if _ripples == null:
		return
	if _ripples.get_child_count() >= RIPPLE_MAX:
		return
	var ring := _take_ripple()
	_ripples.add_child(ring)
	ring.global_position = world.round()
	ring.arm(strength)


func _soak_wet(world: Vector2) -> void:
	if _wets == null:
		return
	if _wet_tex == null:
		_wet_tex = _make_wet_tex()
	var cell := int(floor(world.x / WET_CELL))
	if _wet_by_cell.has(cell):
		var spr: Sprite2D = _wet_by_cell[cell]
		if is_instance_valid(spr):
			spr.set_meta("wet", minf(1.0, float(spr.get_meta("wet")) + 0.28))
			return
	if _wet_by_cell.size() >= WET_MAX:
		_evict_driest_wet()
	var mark := _take_wet()
	var gy := _ground_y_at(world.x)
	if gy < 0.0:
		gy = DEFAULT_GROUND_Y
	mark.modulate = Color(0.18, 0.16, 0.24, 0.22)
	mark.set_meta("wet", 0.42)
	mark.visible = true
	_wets.add_child(mark)
	mark.global_position = Vector2((float(cell) + 0.5) * WET_CELL, gy + 1.0).round()
	_wet_by_cell[cell] = mark


func _evict_driest_wet() -> void:
	var driest := -1
	var least := 99.0
	for cell in _wet_by_cell:
		var spr: Sprite2D = _wet_by_cell[cell]
		if not is_instance_valid(spr):
			driest = int(cell)
			least = 0.0
			break
		var w := float(spr.get_meta("wet"))
		if w < least:
			least = w
			driest = int(cell)
	if driest < 0:
		return
	var gone: Sprite2D = _wet_by_cell[driest]
	_wet_by_cell.erase(driest)
	if is_instance_valid(gone):
		_recycle_wet(gone)


func _tick_wets(delta: float) -> void:
	if _wets == null:
		return
	var rain := WorldClock.rain_opacity()
	var drain := 0.08 if rain > 0.05 else 0.22
	_wet_dead.clear()
	for cell in _wet_by_cell:
		var spr: Sprite2D = _wet_by_cell[cell]
		if not is_instance_valid(spr):
			_wet_dead.append(int(cell))
			continue
		var w := float(spr.get_meta("wet"))
		w = maxf(0.0, w - drain * delta)
		spr.set_meta("wet", w)
		spr.modulate.a = 0.10 + 0.38 * w
		if w <= 0.01:
			_wet_dead.append(int(cell))
			_recycle_wet(spr)
	for cell in _wet_dead:
		_wet_by_cell.erase(cell)


## Whether any rain sprite is currently visible.
func _drops_active() -> bool:
	for spr in _drops:
		if spr.visible:
			return true
	return false


func _tick_embers(delta: float) -> void:
	var target := WorldClock.ember_wind_opacity()
	_ember_alpha = move_toward(_ember_alpha, target, delta / 4.0)
	if _ember_alpha <= 0.001 and target <= 0.0:
		if not _embers_hidden:
			for spr in _embers:
				spr.modulate.a = 0.0
				spr.visible = false
			_embers_hidden = true
		return
	if _embers_hidden:
		for spr in _embers:
			spr.visible = true
		_embers_hidden = false
	var vis := _ember_alpha * EMBER_ALPHA_CAP
	_ember_time += delta
	for i in _embers.size():
		var spr := _embers[i]
		var p := _ember_pos[i]
		var far := i % FAR_EVERY == 0
		p.x += _wind_x * (EMBER_DRIFT / 36.0) * (FAR_SPEED if far else 1.0) * delta
		p.y += sin(p.x * 0.04 + p.y * 0.01) * 10.0 * delta
		if p.x < -10.0:
			p.x = _view_size.x + 10.0
			p.y = randf_range(_view_size.y * 0.56, _view_size.y * 0.94)
		elif p.x > _view_size.x + 10.0:
			p.x = -10.0
			p.y = randf_range(_view_size.y * 0.56, _view_size.y * 0.94)
		elif p.y < _view_size.y * 0.53:
			p.y = _view_size.y * 0.94
		elif p.y > _view_size.y + 10.0:
			p.y = randf_range(_view_size.y * 0.56, _view_size.y * 0.67)
		_ember_pos[i] = p
		spr.position = p.round()
		if spr.hframes > 1 and randf() < delta * 6.0:
			spr.frame = (spr.frame + 1) % spr.hframes
		var flicker := 0.84 + 0.16 * sin(_ember_time * _ember_flicker_rate[i] + _ember_phase[i])
		spr.modulate.a = vis * (FAR_ALPHA if far else 1.0) * _ember_brightness[i] * flicker


func rain_wind_x() -> float:
	return WorldClock.wind_vector().x * DROP_WIND_SCALE


func _ensure_ground_fx() -> Node2D:
	if _ground != null and is_instance_valid(_ground):
		return _ground
	var host := get_parent()
	if host == null:
		return null
	var n := host.get_node_or_null("RainGroundFx") as Node2D
	if n == null:
		n = Node2D.new()
		n.name = "RainGroundFx"
		n.z_index = 2
		host.add_child(n)
	_ground = n
	_splashes = n.get_node_or_null("Splashes") as Node2D
	if _splashes == null:
		_splashes = Node2D.new()
		_splashes.name = "Splashes"
		n.add_child(_splashes)
	_wets = n.get_node_or_null("WetMarks") as Node2D
	if _wets == null:
		_wets = Node2D.new()
		_wets.name = "WetMarks"
		n.add_child(_wets)
	_ripples = n.get_node_or_null("Ripples") as Node2D
	if _ripples == null:
		_ripples = Node2D.new()
		_ripples.name = "Ripples"
		n.add_child(_ripples)
	return _ground


func _cache_view() -> void:
	_wind_x = rain_wind_x()
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp != null else null
	if cam == null:
		_view_ok = false
		_view_size = vp.get_visible_rect().size if vp != null else Vector2(640.0, 360.0)
		return
	_view_ok = true
	_cam_origin = cam.get_screen_center_position()
	_cam_zoom = cam.zoom
	if _cam_zoom.x == 0.0:
		_cam_zoom = Vector2.ONE
	_view_size = vp.get_visible_rect().size
	_vp_half = _view_size * 0.5


func _screen_to_world(screen: Vector2) -> Vector2:
	if not _view_ok:
		var vp := get_viewport()
		var cam := vp.get_camera_2d() if vp != null else null
		if cam == null:
			return vp.get_canvas_transform().affine_inverse() * screen if vp != null else screen
		var zoom := cam.zoom
		if zoom.x == 0.0:
			zoom = Vector2.ONE
		return cam.get_screen_center_position() + (screen - vp.get_visible_rect().size * 0.5) / zoom
	return _cam_origin + (screen - _vp_half) / _cam_zoom


func _rebuild_spans() -> void:
	_span_x0.clear()
	_span_x1.clear()
	_span_y.clear()
	_span_bottom.clear()
	_water_x0.clear()
	_water_x1.clear()
	_water_y.clear()
	var host := get_parent()
	if host != null:
		_collect_ground(host)
	if _span_x0.is_empty():
		_span_x0.append(0.0)
		_span_x1.append(400.0)
		_span_y.append(DEFAULT_GROUND_Y)
		_span_bottom.append(DEFAULT_GROUND_Y + 80.0)
		_span_x0.append(512.0)
		_span_x1.append(2240.0)
		_span_y.append(DEFAULT_GROUND_Y)
		_span_bottom.append(DEFAULT_GROUND_Y + 80.0)
	if _water_x0.is_empty():
		_water_x0.append(DEFAULT_TOXIN.position.x)
		_water_x1.append(DEFAULT_TOXIN.end.x)
		_water_y.append(DEFAULT_TOXIN.position.y)
	_surfaces_dirty = false


func _on_host_child_changed(_node: Node) -> void:
	_surfaces_dirty = true


func _collect_ground(n: Node) -> void:
	if n is Light2D or n is CineFx or n is WeatherFx:
		return
	if n is Parallax2D or n is CanvasModulate:
		return
	if n is CanvasLayer and String(n.name).begins_with("Parallax"):
		return
	if String(n.name) == "RainGroundFx":
		return
	if n is SolidPlatform:
		var p := n as SolidPlatform
		_span_x0.append(p.global_position.x)
		_span_x1.append(p.global_position.x + p.size.x)
		_span_y.append(p.global_position.y)
		_span_bottom.append(p.global_position.y + p.size.y)
	_try_append_water(n)
	for child in n.get_children():
		_collect_ground(child)


func _try_append_water(n: Node) -> void:
	if n is ToxinPool:
		var r := (n as ToxinPool).surface_rect()
		_water_x0.append(r.position.x)
		_water_x1.append(r.end.x)
		_water_y.append(r.position.y)
		return
	if n.has_method("water_surface"):
		var raw: Variant = n.call("water_surface")
		if raw is Rect2:
			var wr: Rect2 = raw
			_water_x0.append(wr.position.x)
			_water_x1.append(wr.end.x)
			_water_y.append(wr.position.y)
		return
	if n.is_in_group("water"):
		_append_water_collision(n)
		return
	var nm := String(n.name)
	if nm.contains("Water") or nm.ends_with("Pond"):
		_append_water_collision(n)


func _append_water_collision(n: Node) -> void:
	var node := n as Node2D
	if node == null:
		return
	for child in node.get_children():
		var col := child as CollisionShape2D
		if col == null:
			continue
		var rect := col.shape as RectangleShape2D
		if rect == null:
			continue
		var top: float = node.global_position.y + col.position.y - rect.size.y * 0.5
		var x0: float = node.global_position.x + col.position.x - rect.size.x * 0.5
		_water_x0.append(x0)
		_water_x1.append(x0 + rect.size.x)
		_water_y.append(top)
		return
	_water_x0.append(node.global_position.x)
	_water_x1.append(node.global_position.x + 64.0)
	_water_y.append(node.global_position.y)


func _ground_y_at(world_x: float) -> float:
	var best := -1.0
	for i in _span_x0.size():
		if world_x < _span_x0[i] or world_x >= _span_x1[i]:
			continue
		var y := _span_y[i]
		if best < 0.0 or y < best:
			best = y
	return best


func _water_y_at(world_x: float) -> float:
	var best := -1.0
	for i in _water_x0.size():
		if world_x < _water_x0[i] or world_x >= _water_x1[i]:
			continue
		var y := _water_y[i]
		if best < 0.0 or y < best:
			best = y
	return best


func _classify_hit(world: Vector2) -> int:
	var wy := _water_y_at(world.x)
	var gy := _ground_y_at(world.x)
	var kind := HIT_NONE
	var hy := 0.0
	if wy >= 0.0 and world.y >= wy:
		kind = HIT_WATER
		hy = wy
	if gy >= 0.0 and world.y >= gy:
		if kind == HIT_NONE or gy < hy:
			kind = HIT_GROUND
			hy = gy
	_hit_y = hy
	return kind


func _hit_surface(world: Vector2) -> Dictionary:
	var kind := _classify_hit(world)
	if kind == HIT_NONE:
		return {}
	if kind == HIT_WATER:
		return {"kind": "water", "y": _hit_y}
	return {"kind": "ground", "y": _hit_y}


func _is_default_standable(world_x: float) -> bool:
	return (world_x >= 0.0 and world_x <= 400.0) or (world_x >= 512.0 and world_x <= 2240.0)


func _prewarm_pools() -> void:
	for _i in SPLASH_MAX:
		_pool_splash.append(SplashSpeck.new(_splash_tex))
		_pool_water.append(WaterSpeck.new(_splash_tex))
	for _i in RIPPLE_MAX:
		_pool_ripple.append(WaterRipple.new())
	for _i in WET_MAX:
		_pool_wet.append(_make_wet_sprite())


func _make_wet_sprite() -> Sprite2D:
	var mark := Sprite2D.new()
	mark.texture = _wet_tex
	mark.centered = true
	mark.scale = Vector2(0.125, 0.125)
	mark.texture_filter = DensityTextures.preferred_canvas_filter()
	mark.z_index = 1
	mark.visible = false
	mark.set_process(false)
	return mark


func _take_splash() -> SplashSpeck:
	if _pool_splash.is_empty():
		return SplashSpeck.new(_splash_tex)
	return _pool_splash.pop_back()


func _take_water() -> WaterSpeck:
	if _pool_water.is_empty():
		return WaterSpeck.new(_splash_tex)
	return _pool_water.pop_back()


func _take_ripple() -> WaterRipple:
	if _pool_ripple.is_empty():
		return WaterRipple.new()
	return _pool_ripple.pop_back()


func _take_wet() -> Sprite2D:
	if _pool_wet.is_empty():
		return _make_wet_sprite()
	return _pool_wet.pop_back()


func _recycle_wet(spr: Sprite2D) -> void:
	var parent := spr.get_parent()
	if parent != null:
		parent.remove_child(spr)
	spr.visible = false
	_pool_wet.append(spr)


func _tick_ground_fx(delta: float) -> void:
	if _splashes != null:
		var i := 0
		while i < _splashes.get_child_count():
			var n := _splashes.get_child(i)
			var alive := true
			if n is SplashSpeck:
				alive = (n as SplashSpeck).tick(delta)
			elif n is WaterSpeck:
				alive = (n as WaterSpeck).tick(delta)
			if alive:
				i += 1
				continue
			_splashes.remove_child(n)
			if n is SplashSpeck:
				_pool_splash.append(n as SplashSpeck)
			elif n is WaterSpeck:
				_pool_water.append(n as WaterSpeck)
	if _ripples == null:
		return
	var j := 0
	while j < _ripples.get_child_count():
		var ring := _ripples.get_child(j) as WaterRipple
		if ring != null and ring.tick(delta):
			j += 1
			continue
		if ring != null:
			_ripples.remove_child(ring)
			_pool_ripple.append(ring)
		else:
			j += 1


func _load_ember_tex() -> Texture2D:
	if DensityTextures.image_exists(EMBER_PATH):
		var tex := DensityTextures.load_texture(EMBER_PATH)
		if tex != null:
			_using_fallback_ember = false
			return tex
	_using_fallback_ember = true
	return _make_ember_tex()


func _make_ember_tex() -> Texture2D:
	var cell := 24
	var img := Image.create(cell * EMBER_FRAMES, cell, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var half := float(cell) * 0.5 - 0.5
	for f in EMBER_FRAMES:
		var phase := TAU * float(f) / float(EMBER_FRAMES)
		var pulse := 0.86 + 0.14 * sin(phase)
		var ox := cos(phase) * 0.8
		var oy := sin(phase) * 0.8
		for y in cell:
			for x in cell:
				var dx := (float(x) - half - ox) / (half * pulse)
				var dy := (float(y) - half - oy) / (half * pulse)
				var r := sqrt(dx * dx + dy * dy)
				if r >= 1.0:
					continue
				var g := (1.0 - r)
				g = g * g * (0.78 + 0.22 * pulse)
				var col := Color(1.0, lerpf(0.46, 0.82, g), lerpf(0.20, 0.44, g), clampf(g * 0.92, 0.0, 1.0))
				img.set_pixel(f * cell + x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_drop_tex() -> Texture2D:
	var w := 16
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var v := float(y) / float(h - 1)
		var env := sin(v * PI)
		env = pow(maxf(env, 0.0), 0.7) * lerpf(0.35, 1.0, 1.0 - absf(v - 0.38) * 1.1)
		for x in w:
			var u := absf(float(x) - (float(w) - 1.0) * 0.5) / (float(w) * 0.5)
			var core := maxf(0.0, 1.0 - u)
			core = core * core
			var a := clampf(core * env * 0.78, 0.0, 1.0)
			if a <= 0.004:
				continue
			img.set_pixel(x, y, Color(lerpf(0.72, 0.92, core), lerpf(0.80, 0.95, core), lerpf(0.90, 0.99, core), a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_splash_tex() -> Texture2D:
	var sz := 16
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(sz - 1) * 0.5
	for y in sz:
		for x in sz:
			var r := sqrt(pow((float(x) - c) / c, 2.0) + pow((float(y) - c) / c, 2.0))
			if r >= 1.0:
				continue
			var k := (1.0 - r)
			k = k * k
			img.set_pixel(x, y, Color(0.82, 0.90, 0.97, clampf(k * 0.85, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_wet_tex() -> Texture2D:
	var w := 160
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(w - 1) * 0.5
	var cy := float(h - 1) * 0.5
	for y in h:
		for x in w:
			var nx := (float(x) - cx) / (float(w) * 0.5)
			var ny := (float(y) - cy) / (float(h) * 0.5)
			var d := sqrt(nx * nx + ny * ny)
			if d >= 1.0:
				continue
			var falloff := pow(1.0 - d, 1.35)
			var sheen := clampf((0.65 - absf(ny + 0.18)) * 0.45, 0.0, 0.35) * (1.0 - d * d)
			var col := Color(lerpf(0.12, 0.38, sheen), lerpf(0.13, 0.42, sheen), lerpf(0.20, 0.48, sheen), clampf(falloff * 0.55, 0.0, 0.58))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


class SplashSpeck extends Sprite2D:
	var _age := 0.0
	var _life := 0.22
	var _vel := Vector2.ZERO
	var _pos := Vector2.ZERO
	var _alpha0 := 0.75

	func _init(tex: Texture2D) -> void:
		texture = tex
		centered = true
		scale = Vector2(0.125, 0.125)
		texture_filter = DensityTextures.preferred_canvas_filter()
		set_process(false)
		visible = false

	func arm(strength: float = 1.0) -> void:
		_age = 0.0
		_pos = global_position
		_vel = Vector2(randf_range(-38.0, 38.0), randf_range(-52.0, -18.0))
		_life = randf_range(0.16, 0.28)
		_alpha0 = 0.75 * clampf(strength, 0.0, 1.0)
		modulate = Color(0.80, 0.86, 0.94, _alpha0)
		visible = true

	func tick(delta: float) -> bool:
		_age += delta
		if _age >= _life:
			visible = false
			return false
		_vel.y += 260.0 * delta
		_pos += _vel * delta
		global_position = _pos.round()
		modulate.a = _alpha0 * (1.0 - _age / _life)
		return true


class WaterSpeck extends Sprite2D:
	var _age := 0.0
	var _life := 0.20
	var _vel := Vector2.ZERO
	var _pos := Vector2.ZERO
	var _alpha0 := 0.80

	func _init(tex: Texture2D) -> void:
		texture = tex
		centered = true
		scale = Vector2(0.125, 0.125)
		texture_filter = DensityTextures.preferred_canvas_filter()
		set_process(false)
		visible = false

	func arm(strength: float = 1.0) -> void:
		_age = 0.0
		_pos = global_position
		# 落水只往上溅：入水方向是竖直的，水花朝上收束（用户反馈"单方向"），
		# 不再用 8 点径向扩散环去表现水面。
		_vel = Vector2(randf_range(-11.0, 11.0), randf_range(-36.0, -16.0))
		_life = randf_range(0.14, 0.24)
		_alpha0 = 0.80 * clampf(strength, 0.0, 1.0)
		modulate = Color(0.70, 0.88, 0.86, _alpha0)
		visible = true

	func tick(delta: float) -> bool:
		_age += delta
		if _age >= _life:
			visible = false
			return false
		_vel.y += 220.0 * delta
		_pos += _vel * delta
		global_position = _pos.round()
		modulate.a = _alpha0 * (1.0 - _age / _life)
		return true


## 雨滴落水的水面反馈：沿水面横向张开的平滑亮线。
class WaterRipple extends Node2D:
	var _age := 0.0
	var _life := 0.22
	var _strength := 1.0

	func _init() -> void:
		z_index = 3
		set_process(false)
		visible = false

	func arm(strength: float = 1.0) -> void:
		_age = 0.0
		_strength = clampf(strength, 0.0, 1.0)
		visible = true
		queue_redraw()

	func tick(delta: float) -> bool:
		_age += delta
		queue_redraw()
		if _age >= _life:
			visible = false
			return false
		return true

	func _draw() -> void:
		var k := clampf(_age / _life, 0.0, 1.0)
		var a := 0.60 * _strength * (1.0 - k)
		if a <= 0.01:
			return
		var col := Color(0.72, 0.90, 0.88, a)
		var half := 1.0 + 3.0 * k
		draw_line(Vector2(-half, 0.0), Vector2(half, 0.0), Color(col.r, col.g, col.b, a * 0.35), 2.2, true)
		draw_line(Vector2(-half, 0.0), Vector2(half, 0.0), col, 1.0, true)
		if k > 0.30:
			var b := Color(col.r, col.g, col.b, a * 0.55)
			draw_circle(Vector2(-half - 0.6, 0.8), 0.65, b)
			draw_circle(Vector2(half + 0.6, 0.8), 0.65, b)
