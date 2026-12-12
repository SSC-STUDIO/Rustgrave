extends Node2D
## 一次环境打击留下的矢量表面痕迹（焦痕 / 裂口 / 金属坑 / 水渍 / 木屑痕）。
##
## 在 _draw 里用抗锯齿矢量轮廓/裂纹绘制，不参与碰撞；寿命到了自己淡出释放。
## 形状按 (材质, 位置) 做确定性随机，同一个落点重载后仍是同一块痕迹。
## 贴花画在地形贴图之上一层（DecalField.z_index=1），所以能盖住草皮/石面；
## 位置沿法线外抬 1px，读起来是"印在表面上"而不是浮在空中。

const CELL := 2
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
## 焦痕/裂口的滞留时间（秒）。余烬贴花比冷痕短一点，免得地上一直亮。
const LIFETIME := 16.0
const FADE_TIME := 2.5

var decal_kind: StringName = &"scorch"
var _cells: Array = []
var _ember_cells: Array = []
var _age := 0.0
var _inverted := false
## 地面焚痕的寿命比墙上的裂口短得多：它只负责"刚烧过"的几秒，不长期占画面。
var _life := LIFETIME


## kind: scorch/chip/pit/puddle/gash/none（来自 ImpactCatalog 的 decal 字段）。
## normal: 命中面法线，决定贴花旋转（地面水平、墙面竖直）。
func setup(kind: StringName, pos: Vector2, normal: Vector2, weight_scale: float = 1.0) -> void:
	decal_kind = kind
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector2.UP
	# 地面碰撞面在地皮之下 ~8px（草冠/石板顶沿在地表线上方）；贴花整体上抬，
	# 让 V 形缺口咬住可见地表线，而不是埋进草叶中间。
	var lift := 1.0
	position = Vector2(pos.x + n.x * lift, pos.y + n.y * lift)
	rotation = 0.0
	_inverted = false
	if absf(n.x) > 0.5:
		# 墙面：贴花立起来；法线朝左时把可见的半边留在墙外。
		rotation = PI * 0.5 * signf(n.x)
	elif n.y > 0.5:
		# 天花板：贴花倒过来，余烬往下掉。
		rotation = PI
		_inverted = true
	_build(weight_scale)
	_age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	if _age > _life - FADE_TIME:
		modulate.a = clampf((_life - _age) / FADE_TIME, 0.0, 1.0)
	# 余烬点先冷掉：前 1/3 寿命之后不再画。
	if not _ember_cells.is_empty() and _age > LIFETIME * 0.32:
		_ember_cells.clear()
		queue_redraw()


func _build(weight_scale: float) -> void:
	_cells.clear()
	_ember_cells.clear()
	if decal_kind == &"none":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(position.x), roundi(position.y))) ^ hash(decal_kind)
	var big := clampi(int(round(weight_scale)), 1, 2)
	match decal_kind:
		&"scorch":
			_scorch(rng, big)
		&"chip":
			_chip(rng, big)
		&"pit":
			_pit(rng, big)
		&"puddle":
			_puddle(rng, big)
		&"gash":
			_gash(rng, big)
	queue_redraw()


func _add_poly(pts: PackedVector2Array, color: Color) -> void:
	_cells.append({"shape": "poly", "pts": pts, "color": color})


func _add_line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	_cells.append({"shape": "line", "a": a, "b": b, "width": width, "color": color})


func _add_circle(pos: Vector2, r: float, color: Color) -> void:
	_cells.append({"shape": "circle", "pos": pos, "r": r, "color": color})


func _add_ember_speck(pos: Vector2, r: float, color: Color) -> void:
	_ember_cells.append({"shape": "circle", "pos": pos, "r": r, "color": color})


## 地面焚痕：锯齿多瓣焦黑烟炱 + 炭裂外圈 + 热余烬点，3.5 秒内淡掉。
func _scorch(rng: RandomNumberGenerator, big: int) -> void:
	_life = 3.6
	var y_sign := -1.0 if _inverted else 1.0
	var rx := float((4 + big) * CELL) * 0.85
	var ry := float(3 + big) * CELL * 0.58
	var center := Vector2(0.0, y_sign * ry * 0.35)
	_add_poly(_jagged_ellipse(rng, center, rx, ry, 18, 0.24), Color(0.05, 0.04, 0.06, 0.44))
	_add_poly(_jagged_ellipse(rng, center, rx * 0.62, ry * 0.62, 14, 0.28), Color(0.10, 0.05, 0.04, 0.58))
	_add_poly(_jagged_ellipse(rng, center, rx * 0.34, ry * 0.36, 10, 0.22), Color(0.24, 0.11, 0.05, 0.48))
	for arm in 3 + big:
		var ang := rng.randf_range(-PI * 0.85, -PI * 0.15) if not _inverted else rng.randf_range(0.15 * PI, 0.85 * PI)
		var l := rng.randf_range(rx * 0.45, rx * 1.15)
		var p1 := center + Vector2(cos(ang), sin(ang) * 0.52) * l
		_add_line(center, p1, 1.0, Color(0.04, 0.03, 0.04, 0.72))
	for _e in rng.randi_range(3, 5):
		var ex := rng.randf_range(-rx * 0.55, rx * 0.55)
		var ey := center.y + rng.randf_range(-ry * 0.35, ry * 0.35)
		_add_ember_speck(Vector2(ex, ey), rng.randf_range(0.7, 1.35),
				Palette.EMBER.lerp(Color("#FF7A18"), rng.randf() * 0.6))


func _jagged_ellipse(rng: RandomNumberGenerator, center: Vector2, rx: float, ry: float,
		segs: int, jitter: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var ang := TAU * float(i) / float(segs)
		var n := rng.randf_range(1.0 - jitter, 1.0 + jitter)
		pts.append(center + Vector2(cos(ang) * rx * n, sin(ang) * ry * n))
	return pts


## 石面裂口：深色碎坑 + 分叉抗锯齿岩缝 + 高光石沿与碎屑点。
func _chip(rng: RandomNumberGenerator, big: int) -> void:
	var pit := Color("#0B090D")
	var rim := Color("#8A8680").lerp(Palette.CONCRETE, 0.62)
	_add_poly(_jagged_ellipse(rng, Vector2.ZERO, 2.2 + float(big) * 0.7, 1.6 + float(big) * 0.45, 8, 0.3), pit)
	for arm in 4 + big:
		var ang := TAU * float(arm) / float(4 + big) + rng.randf_range(-0.35, 0.35)
		var len_px := rng.randf_range(5.0, 9.5 + float(big) * 2.0)
		var elbow := Vector2(cos(ang + rng.randf_range(-0.28, 0.28)), sin(ang + rng.randf_range(-0.28, 0.28))) * (len_px * 0.52)
		var tip := Vector2(cos(ang), sin(ang)) * len_px
		_add_line(Vector2.ZERO, elbow, 1.35, pit)
		_add_line(elbow, tip, 0.9, Color(pit.r, pit.g, pit.b, 0.78))
		_add_line(Vector2(0.4, 0.6), elbow + Vector2(0.5, 0.6), 0.7, Color(rim.r, rim.g, rim.b, 0.45))
		if rng.randf() < 0.6:
			var fork := elbow + Vector2(cos(ang + 0.55), sin(ang + 0.55)) * (len_px * 0.35)
			_add_line(elbow, fork, 0.75, Color(pit.r, pit.g, pit.b, 0.68))


## 金属坑：凿痕凹坑 + 撕裂铁边高光与溅射划痕。
func _pit(rng: RandomNumberGenerator, big: int) -> void:
	var hole := Color("#0A090C")
	var steel := Color("#B8C2CC")
	var bright := Color("#FFC14A").lerp(Palette.RUST_LIGHT, 0.45)
	_add_poly(_jagged_ellipse(rng, Vector2(0.0, 0.3), 2.4 + float(big) * 0.5, 1.5 + float(big) * 0.4, 7, 0.25), hole)
	for i in 4 + big * 2:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(2.8, 6.8 + float(big))
		var tangent := Vector2(-sin(ang), cos(ang))
		var pos := Vector2(cos(ang) * r, sin(ang) * r * 0.75)
		_add_line(pos - tangent * 1.1, pos + tangent * 1.2, 1.0, steel if i % 2 == 0 else bright)


## 水渍：柔和椭圆湿痕 + 光泽反光线。
func _puddle(rng: RandomNumberGenerator, big: int) -> void:
	var wet := Color(0.10, 0.14, 0.16, 0.72)
	var glint := Color("#7FA8A0")
	_add_poly(_jagged_ellipse(rng, Vector2.ZERO, 8.5 + float(big) * 1.6, 3.8 + float(big) * 0.6, 12, 0.15), wet)
	for _i in 2 + big:
		var gx := rng.randf_range(-4.5, 3.5)
		var gy := rng.randf_range(-2.2, 1.8)
		_add_line(Vector2(gx, gy), Vector2(gx + rng.randf_range(1.5, 3.0), gy), 0.9, glint)


## 木屑痕：深劈木裂隙 + 撕裂浅木纤维。
func _gash(rng: RandomNumberGenerator, big: int) -> void:
	var pale := Color("#E8B090").lerp(Palette.RUST_DARK, 0.35)
	var dark := Color("#120E14")
	for _arm in 3 + big:
		var x := rng.randf_range(-5.5, 3.5)
		var y := rng.randf_range(-3.5, 3.5)
		var ang := rng.randf_range(-0.32, 0.32)
		var d := Vector2(cos(ang), sin(ang)) * rng.randf_range(2.8, 5.0)
		_add_line(Vector2(x, y), Vector2(x, y) + d, 1.5, dark)
		_add_line(Vector2(x, y + 0.8), Vector2(x, y + 0.8) + d * 0.9, 0.8, pale)


func _draw() -> void:
	for entry in _cells:
		var d: Dictionary = entry
		match String(d.get("shape", "")):
			"poly":
				draw_colored_polygon(d["pts"] as PackedVector2Array, d["color"] as Color)
			"line":
				draw_line(d["a"] as Vector2, d["b"] as Vector2, d["color"] as Color, float(d["width"]), true)
			"circle":
				var rr := float(d["r"])
				var cc: Color = d["color"] as Color
				FxParticles.draw_glow(self, d["pos"] as Vector2, rr * 4.5, Color(cc.r, cc.g, cc.b, cc.a * 0.7))
	for idx in _ember_cells.size():
		var d: Dictionary = _ember_cells[idx]
		var rr := float(d["r"])
		var cc: Color = d["color"] as Color
		FxParticles.draw_glow(self, d["pos"] as Vector2, rr * 5.0, Color(cc.r, cc.g, cc.b, cc.a * 0.45))
		FxParticles.draw_ash(self, d["pos"] as Vector2, float(idx) * 1.37,
				Vector2.ONE * (rr * 3.2), idx, cc)


## 测试用：当前痕迹的格子总数（0 = none）。
func cell_count() -> int:
	return _cells.size() + _ember_cells.size()
