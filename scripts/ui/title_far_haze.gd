extends Node2D
## Heat-dependent bounce across the base of the distant hall.

const BOUNCE_TOP_Y := 180.0
const BOUNCE_BOTTOM_Y := 340.0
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
