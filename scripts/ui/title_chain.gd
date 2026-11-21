class_name TitleChain
extends Node2D
## A hanging chain for the live title scene. The origin is the ceiling anchor
## (y = 0) and `length` is the drop in pixels. The whole column shares one integer
## x, so it stays a single vertical line: no curve, no second run, no gap under
## the ceiling or above the lantern. It may sway by whole pixels as a rigid column.
## TitleLantern extends this and hangs a lit cage on the end.

const LINK_H := 6
const CHAIN_TEX_PATH := "res://assets/title/title_chain.png"
const OUTLINE := Color("#0B0910")

var length := 80.0
## Horizontal swing of the lower end, in pixels.
var swing_amp := 2.0
var swing_period := 6.0
var swing_phase := 0.0
## Plain chains end in a small iron weight; lanterns hang their own body instead.
var weight := true
var col_dark := Color("#241C22")
var col_mid := Color("#4A3E44")
var col_light := Color("#7A6258")

var _t := 0.0
var _off := 0.0
var _chain_tex: Texture2D


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	_chain_tex = TitleSignboard.load_cached_tex(CHAIN_TEX_PATH)
	_t = swing_phase * 0.37


func _process(delta: float) -> void:
	_t += delta
	var off := sin(_t * TAU / maxf(swing_period, 0.1) + swing_phase) * swing_amp
	if not is_equal_approx(off, _off):
		_off = off
		_on_sway()
		queue_redraw()


## The lower end of the chain in this node's coordinates.
func bottom_point() -> Vector2:
	return Vector2(_off, length)


func _on_sway() -> void:
	pass


func _draw() -> void:
	var reach := length
	if reach <= 0.0:
		return
	var x := _off
	if _chain_tex != null:
		var cw := 3.6
		var seg_h := 14.4
		var y_tex := 0.0
		var tint := Color(0.84, 0.78, 0.74, 0.96)
		while y_tex < reach:
			var draw_h := minf(seg_h, reach - y_tex)
			var src_h := _chain_tex.get_size().y * (draw_h / seg_h)
			draw_texture_rect_region(_chain_tex,
					Rect2(x - cw * 0.5, y_tex, cw, draw_h),
					Rect2(0.0, 0.0, _chain_tex.get_size().x, src_h), tint)
			y_tex += draw_h
	else:
		var y := 0.0
		var i := 0
		while y < reach:
			var h := minf(float(LINK_H), reach - y)
			var mid := y + h * 0.5
			if i % 2 == 0:
				draw_line(Vector2(x - 0.9, y + 0.5), Vector2(x - 0.9, y + h - 0.5), col_light, 0.9, true)
				draw_line(Vector2(x + 0.9, y + 0.5), Vector2(x + 0.9, y + h - 0.5), col_dark, 0.9, true)
				draw_line(Vector2(x - 0.9, y + 0.5), Vector2(x + 0.9, y + 0.5), col_light, 0.8, true)
				if h > 1.5:
					draw_line(Vector2(x - 0.9, y + h - 0.5), Vector2(x + 0.9, y + h - 0.5), col_dark, 0.8, true)
			else:
				draw_line(Vector2(x + 0.3, y), Vector2(x + 0.3, y + h), OUTLINE, 1.6, true)
				draw_line(Vector2(x, mid - h * 0.42), Vector2(x, mid + h * 0.42), col_mid, 1.0, true)
			y += h
			i += 1
	if weight:
		var cap := PackedVector2Array([
			Vector2(x - 2.6, reach), Vector2(x + 2.6, reach),
			Vector2(x + 2.0, reach + 3.5), Vector2(x, reach + 5.2),
			Vector2(x - 2.0, reach + 3.5),
		])
		draw_colored_polygon(cap, OUTLINE)
		draw_polyline(cap, col_mid, 0.8, true)
		draw_line(Vector2(x - 1.5, reach + 1.0), Vector2(x + 1.5, reach + 1.0), col_light, 0.9, true)
