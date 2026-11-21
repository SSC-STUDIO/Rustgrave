extends Node2D
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
## 厅尾的一层空气：横着的薄雾、熔河向上的暖反光、一道更远的尘光，和几扇会自己明灭的远窗。
##
## 和 HallFar 不在同一个视差深度上，鼠标一动就能看出墙后面还有一层。
## 自下而上的暖反光将熔河的火光往上送至远厅中段（y=180），平滑连接冷色远景与暖色前景。
## 一个节点、自己画、整像素，不加灯（灯光预算已经满了）。

const WINDOWS: Array[Vector2] = [
	Vector2(36.0, 72.0), Vector2(58.0, 96.0), Vector2(118.0, 64.0),
	Vector2(168.0, 88.0), Vector2(508.0, 70.0), Vector2(548.0, 98.0),
	Vector2(586.0, 76.0),
]

# 暖反光几何参数
const BOUNCE_TOP_Y := 180.0
const BOUNCE_BOTTOM_Y := 340.0
const BOUNCE_X := -96.0
const BOUNCE_W := 832.0
const BOUNCE_BANDS := 24

var _t := 0.0
var _heat := 0.75
var _tint := Color(0.96, 0.40, 0.12)


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()


func set_grade(heat: float, ember_tint: Color) -> void:
	_heat = clampf(heat, 0.0, 1.35)
	_tint = ember_tint


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	_draw_aerial()
	_draw_warm_bounce()

	# 两条雾带对着平滑飘动。
	var drift_a := sin(_t * 0.17) * 28.0
	var drift_b := sin(_t * 0.11 + 1.4) * -18.0
	draw_rect(Rect2(-96.0 + drift_a, 46.0, 860.0, 10.0), Color(0.55, 0.48, 0.58, 0.05))
	draw_rect(Rect2(-80.0 + drift_b, 78.0, 820.0, 16.0), Color(0.48, 0.42, 0.52, 0.07))
	draw_rect(Rect2(-64.0, 114.0, 780.0, 8.0), Color(0.42, 0.38, 0.46, 0.04))
	# 主光柱左边再漏一道更淡的尘光，远一点，所以更窄更冷。
	var shaft := 0.7 + 0.3 * sin(_t * 0.23)
	draw_rect(Rect2(186.0, 6.0, 22.0, 156.0), Color(0.75, 0.68, 0.58, 0.03 * shaft))
	draw_rect(Rect2(194.0, 6.0, 6.0, 156.0), Color(0.95, 0.86, 0.7, 0.055 * shaft))
	for i in WINDOWS.size():
		var n := sin(_t * 5.1 + float(i) * 1.7)
		if n < -0.2:
			continue
		var hot := 0.35 + 0.45 * clampf(n, 0.0, 1.0)
		var p := WINDOWS[i]
		FxParticles.draw_glow(self, p + Vector2(1.5, 2.0), 11.0, Color(1.0, 0.48, 0.18, hot * 0.38))
		FxParticles.draw_glow(self, p + Vector2(1.5, 2.0), 4.5, Color(1.0, 0.92, 0.7, hot * 0.92))


## 拱顶空气透视：越往上越冷、越薄，把远厅推远；桥面以下不盖，暖色留在近处。
## 冷色层压薄一档：中景不要抢在主光前面（老版本上拱厅是低对比的冷灰蓝）。
func _draw_aerial() -> void:
	for i in 18:
		var y := float(i) * 6.0
		var u := 1.0 - float(i) / 17.0
		draw_rect(Rect2(-80.0, y, 800.0, 6.0), Color(0.55, 0.64, 0.76, 0.019 * u * u))


func _draw_warm_bounce() -> void:
	var pulse := 0.88 + 0.12 * sin(_t * 1.4) + 0.05 * sin(_t * 2.9 + 0.7)
	var band_h := (BOUNCE_BOTTOM_Y - BOUNCE_TOP_Y) / float(BOUNCE_BANDS)

	for i in BOUNCE_BANDS:
		var y_top := BOUNCE_BOTTOM_Y - float(i + 1) * band_h
		var u := (float(i) + 0.5) / float(BOUNCE_BANDS)
		var falloff := (1.0 - u) * (1.0 - u)
		# Feather smoothly to zero at BOUNCE_BOTTOM_Y so the bounce wash never cuts horizontally over magma.
		var bottom_feather := smoothstep(0.0, 0.28, u)
		var cool_tail := Color(0.50, 0.35, 0.42)
		var mid_tone := _tint.lerp(cool_tail, 0.35)
		var col: Color
		if u < 0.5:
			col = _tint.lerp(mid_tone, u * 2.0)
		else:
			col = mid_tone.lerp(cool_tail, (u - 0.5) * 2.0)
		col.a = 0.19 * falloff * bottom_feather * pulse * clampf(0.30 + 0.76 * _heat, 0.24, 1.25)
		# Confine warm magma bounce horizontally over the central chasm pit (keep left stair bedrock cool).
		var pit_x := 170.0
		var pit_w := 310.0
		var edge_w := 56.0
		draw_rect(Rect2(pit_x, y_top, pit_w, band_h + 0.5), col)
		draw_rect(Rect2(pit_x - edge_w * 0.5, y_top, edge_w * 0.5, band_h + 0.5), Color(col.r, col.g, col.b, col.a * 0.45))
		draw_rect(Rect2(pit_x - edge_w, y_top, edge_w * 0.5, band_h + 0.5), Color(col.r, col.g, col.b, col.a * 0.16))
		draw_rect(Rect2(pit_x + pit_w, y_top, edge_w * 0.5, band_h + 0.5), Color(col.r, col.g, col.b, col.a * 0.45))
		draw_rect(Rect2(pit_x + pit_w + edge_w * 0.5, y_top, edge_w * 0.5, band_h + 0.5), Color(col.r, col.g, col.b, col.a * 0.16))

	var convection_drift := sin(_t * 0.22) * 16.0
	var mist_bands := 6
	for k in mist_bands:
		var ft := (float(k) + 0.5) / float(mist_bands)
		var bell := 1.0 - absf(ft * 2.0 - 1.0)
		var strip_col := Color(_tint.r, _tint.g * 0.92, _tint.b * 0.85, 0.028 * bell * pulse * clampf(0.25 + 0.75 * _heat, 0.20, 1.20))
		draw_rect(Rect2(145.0 + convection_drift * 0.5, 300.0 + float(k) * 3.0, 360.0, 3.5), strip_col)
