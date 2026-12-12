extends Control
## 右栏左缘的"参差不齐"装饰：两块从板身伸出的箭头状铁舌，模仿左侧菜单板的
## 箭头/燕尾轮廓；使用平滑斜切多边形与柔光铆钉，颜色取自 MenuPlate 同一套调色板。
## 只画在板身之外（x < BODY_LEFT），内容区不会压到。

const OUTLINE := Color("#0E0B0A")
const RIM := Color("#8B5A2B")
const RIM_DARK := Color("#4A2A18")
const FILL := Color("#1B1513")
const DITHER := Color("#120E0D")
const RIVET := Color("#FFC14A")

## 板身左缘在 wrap 内的 x：贴图位置 24 + 箭头宽 44。
const BODY_LEFT := 68.0

## [顶部 y, 底部 y, 最远伸出 px]；板高 402，两块铁舌分居上三分之一与下三分之一。
const TABS := [
	[82.0, 140.0, 38.0],
	[300.0, 358.0, 26.0],
]


var _time := 0.0


func _ready() -> void:
	name = "DossierJag"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(408.0, 344.0)
	set_process(true)


func _process(delta: float) -> void:
	# 只让尖端余烬铆钉呼吸，不整块重绘板身。
	_time += delta
	queue_redraw()


func _draw() -> void:
	for tab in TABS:
		_draw_tab(float(tab[0]), float(tab[1]), float(tab[2]))


func _draw_tab(top: float, bottom: float, reach: float) -> void:
	var mid := (top + bottom) * 0.5
	var tip := Vector2(BODY_LEFT - reach, mid)
	var poly := PackedVector2Array([
		Vector2(BODY_LEFT, top),
		tip,
		Vector2(BODY_LEFT, bottom),
	])
	draw_colored_polygon(poly, FILL)
	draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2]]), RIM_DARK, 3.0, true)
	draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2]]), OUTLINE, 1.4, true)
	var breathe := 0.55 + 0.45 * sin(TAU * (_time / 3.6) + top)
	var rivet_pos := Vector2(BODY_LEFT - reach + 6.0, mid)
	draw_circle(rivet_pos, 3.2, RIM)
	draw_circle(rivet_pos, 1.6, Color(RIVET.r, RIVET.g, RIVET.b, breathe))
