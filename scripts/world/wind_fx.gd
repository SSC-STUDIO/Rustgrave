class_name WindFx
extends Node2D
## 可见的风：随风横飞的尘屑 / 草屑 / 叶屑，从镜头的上风侧生成，穿过画面后消失。
## 密度读 WorldClock.wind_mote_density()（风速 + 阵风），室内 / 标题 / 冻结时为 0；
## 方向和速度读 wind_vector()，所以树摆、雨丝、雾带、云和这些尘屑永远同向同步。
## 纯表现，不进物理；坐标取整；headless 不生成。

const MAX_MOTES := 18
## px/s = BASE + |wind_vector.x| * PER_WIND；静风 0.28 → ≈90，余烬风 0.85 → ≈170。
const BASE_SPEED := 48.0
const SPEED_PER_WIND := 145.0
const SPAWN_PER_SECOND := 12.0
const MOTE_FADE_OUT := 0.35
## 生成 / 消失在视口外这么多像素，进出都不会「凭空出现」。
const EDGE_PAD := 16.0

var _accum := 0.0
var _headless := false


func _ready() -> void:
	z_index = 1
	_headless = DisplayServer.get_name() == "headless"


func _process(delta: float) -> void:
	if _headless or delta <= 0.0 or WorldClock.is_frozen():
		return
	var density := clampf(WorldClock.wind_mote_density(), 0.0, 1.0)
	var target := clampi(roundi(float(MAX_MOTES) * density), 0, MAX_MOTES)
	var motes: Array[Mote] = []
	var occupied := 0
	for child in get_children():
		if child is Mote and not child.is_queued_for_deletion():
			occupied += 1
			if not (child as Mote).is_retiring():
				motes.append(child as Mote)
	# Fade excess motes out when a gust or the weather subsides; do not pop them.
	while motes.size() > target:
		motes.pop_back().retire()
	if density <= 0.0:
		_accum = 0.0
		return
	_accum = minf(_accum + delta * SPAWN_PER_SECOND * density, float(MAX_MOTES))
	var room := mini(target - motes.size(), MAX_MOTES - occupied)
	var amount := mini(floori(_accum), maxi(room, 0))
	if amount > 0:
		var rect := view_rect()
		for _i in amount:
			spawn_mote(rect)
		_accum -= float(amount)
	if occupied + amount >= target:
		_accum = minf(_accum, 1.0)


func mote_count() -> int:
	var n := 0
	for child in get_children():
		if child is Mote and not child.is_queued_for_deletion():
			n += 1
	return n


## World-space view of the camera that owns this viewport; a fixed 640×360
## box around the origin when no camera exists (tests).
func view_rect() -> Rect2:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp != null else null
	if cam == null:
		return Rect2(Vector2(-320.0, -180.0), Vector2(640.0, 360.0))
	var size := vp.get_visible_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)


static func wind_heading() -> float:
	var h := signf(WorldClock.wind_vector().x)
	return h if h != 0.0 else -1.0


func spawn_mote(rect: Rect2) -> Mote:
	var heading := wind_heading()
	var mote := Mote.new()
	mote.heading = heading
	var x := rect.position.x - EDGE_PAD if heading > 0.0 else rect.end.x + EDGE_PAD
	var y := randf_range(rect.position.y + rect.size.y * 0.12, rect.position.y + rect.size.y * 0.92)
	mote.position = to_local(Vector2(x, y).round())
	mote.exit_x = rect.end.x + EDGE_PAD * 2.0 if heading > 0.0 else rect.position.x - EDGE_PAD * 2.0
	add_child(mote)
	return mote


## 一粒风屑：细长斜菱形尘 / 尖叶草屑 / 椭叶屑。横向随风，
## 竖向平滑起伏；进场 0.3s 淡入，越过出口线即释放。
class Mote extends Node2D:
	const LIFE_MAX := 7.0

	var heading := -1.0
	var exit_x := 0.0
	var _pos := Vector2.ZERO
	var _t := 0.0
	var _phase := 0.0
	var _speed_k := 1.0
	var _drift_y := 0.0
	var _alpha := 0.55
	var _spin_rate := 0.0
	var _angle := 0.0
	var _retire_age := -1.0
	var _poly: Polygon2D


	func _init() -> void:
		_phase = randf() * TAU
		_speed_k = randf_range(0.70, 1.35)
		_drift_y = randf_range(-6.0, 6.0)
		var poly := Polygon2D.new()
		_poly = poly
		var roll := randf()
		if roll < 0.55:
			poly.polygon = PackedVector2Array([
				Vector2(-1.8, 0.0), Vector2(-0.6, -0.55), Vector2(1.8, 0.0), Vector2(-0.6, 0.55),
			])
			poly.color = Color(0.66, 0.62, 0.68)
			_alpha = 0.50
		elif roll < 0.85:
			poly.polygon = PackedVector2Array([
				Vector2(-1.4, 0.15), Vector2(0.0, -0.6), Vector2(1.5, -0.15), Vector2(0.0, 0.6),
			])
			poly.color = Color(0.46, 0.54, 0.24)
			_alpha = 0.60
		else:
			poly.polygon = PackedVector2Array([
				Vector2(-1.6, 0.0), Vector2(-0.5, -0.95), Vector2(0.8, -0.75), Vector2(1.7, 0.0),
				Vector2(0.8, 0.75), Vector2(-0.5, 0.95),
			])
			poly.color = LeafShed.LEAF_TINTS[randi_range(0, LeafShed.LEAF_TINTS.size() - 1)]
			_alpha = 0.75
			_speed_k *= 0.85
		var brightness := randf_range(0.82, 1.08)
		poly.color = poly.color * Color(brightness, brightness, brightness, 1.0)
		poly.scale = Vector2.ONE * randf_range(0.7, 1.35)
		_spin_rate = randf_range(1.2, 3.5) * (-1.0 if randf() < 0.5 else 1.0)
		_angle = _phase
		poly.rotation = _angle
		add_child(poly)
		modulate.a = 0.0


	func _ready() -> void:
		_pos = global_position
		global_position = _pos.round()

	func is_retiring() -> bool:
		return _retire_age >= 0.0

	func retire() -> void:
		if _retire_age < 0.0:
			_retire_age = 0.0


	func _process(delta: float) -> void:
		if delta <= 0.0 or WorldClock.is_frozen():
			return
		_t += delta
		var wind := WorldClock.wind_vector().x
		var gust_strength := clampf(absf(wind), 0.0, 1.0)
		var speed := (WindFx.BASE_SPEED + absf(wind) * WindFx.SPEED_PER_WIND) * lerpf(1.0, _speed_k, 0.35 + 0.65 * gust_strength)
		_pos.x += heading * speed * delta
		_pos.y += (sin(_t * 2.6 + _phase) * 9.0 + _drift_y) * delta
		global_position = _pos.round()
		_angle += _spin_rate * (0.65 + gust_strength) * delta
		_poly.rotation = _angle
		var fade := 1.0
		if _retire_age >= 0.0:
			_retire_age += delta
			fade = maxf(0.0, 1.0 - _retire_age / WindFx.MOTE_FADE_OUT)
		modulate.a = minf(_t / 0.3, 1.0) * _alpha * fade
		var past := _pos.x > exit_x if heading > 0.0 else _pos.x < exit_x
		if past or _t > LIFE_MAX or (_retire_age >= WindFx.MOTE_FADE_OUT):
			queue_free()
