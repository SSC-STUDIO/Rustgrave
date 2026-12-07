extends "res://scripts/ui/title_prop.gd"
## 破旗：挂在屋架下的一面撕烂的旗，被熔河升上来的热气吹得摆动。
##
## 画法：旗布是一摞 4px 高的横条，越往下横向位移越大（8 帧/秒一档，整像素），
## 左右两边各有一道锯齿撕口，下沿撕成长短不一的几缕。炉火旺，热气足，摆幅大；
## 熄火的炉子旗布是软的，几乎不动。gust 是菜单聚焦「操作说明」时的一阵风（0..1，由 TitleWorld 衰减）。
## 节点：1 个（旗不需要光晕）。节点原点 = 旗杆正中的下沿。

const SLING_HEIGHT := 42.0
const WIDTH := 16
const HALF := 8
const ROWS := 11
const ROW_H := 4
## 每一行左边 / 右边被撕掉的宽度。
const TEAR_L: Array[int] = [0, 1, 0, 0, 2, 1, 0, 1, 0, 2, 3]
const TEAR_R: Array[int] = [0, 0, 1, 0, 0, 2, 1, 3, 1, 0, 4]
## 下沿的几缕：每缕 [起点 x, 宽, 额外长度（像素）]。
const FRINGE: Array = [[1, 3, 6], [5, 2, 2], [8, 3, 9], [12, 2, 4]]
const CLOTH := Color("#5C2A26")
const CLOTH_LIGHT := Color("#7C3A30")
const CLOTH_DARK := Color("#3A1A1C")
const EMBLEM := Color("#B08A4A")
const POLE := Color("#3C343C")

## 这面旗自己的相位（两面旗不同步）。
var phase := 0.0
## 一阵风：0..1，TitleWorld 每帧写进来并衰减。
var gust := 0.0


func _init() -> void:
	has_glow = false


## 摆幅（像素）：炉温越高越大，再加上阵风。
func amplitude() -> float:
	return lerpf(0.8, 3.0, clampf(heat, 0.0, 1.3) / 1.3) + clampf(gust, 0.0, 1.0) * 3.0


## 此刻第 row 行的横向平滑位移。
func shift_of(row: int) -> float:
	var f := float(row) / float(ROWS - 1)
	return sin(_t * 2.4 + phase + float(row) * 0.62) * amplitude() * f


func _draw() -> void:
	var left := float(-HALF)
	# A two-leg sling loads both ends of the crossbar. Its eye sits within the roof ironwork.
	var eye := Vector2(0.0, -SLING_HEIGHT)
	for tip_x: float in [-8.0, 8.0]:
		draw_line(eye, Vector2(tip_x, -1.2), IRON_DARK, 1.6, true)
		draw_line(eye, Vector2(tip_x, -1.2), IRON_LIGHT, 0.55, true)
	# Molded iron rod & end caps
	draw_line(Vector2(left - 2.0, -1.2), Vector2(left + WIDTH + 2.0, -1.2), OUTLINE, 3.2, true)
	draw_line(Vector2(left - 1.5, -1.2), Vector2(left + WIDTH + 1.5, -1.2), POLE, 2.0, true)
	draw_line(Vector2(left - 1.5, -1.8), Vector2(left + WIDTH + 1.5, -1.8), IRON_LIGHT, 0.7, true)
	draw_circle(Vector2(left - 2.0, -1.2), 1.8, IRON_LIGHT)
	draw_circle(Vector2(left + WIDTH + 2.0, -1.2), 1.8, IRON_LIGHT)
	var warm := em(Color(0.9, 0.38, 0.14, 0.55 * heat01()))
	# Continuous flowing polygon cloth quads across banner rows (eliminating 4px stairsteps)
	for r in ROWS - 1:
		var s0 := shift_of(r)
		var s1 := shift_of(r + 1)
		var x0_l := left + float(TEAR_L[r]) + s0
		var x0_r := left + float(WIDTH - TEAR_R[r]) + s0
		var x1_l := left + float(TEAR_L[r + 1]) + s1
		var x1_r := left + float(WIDTH - TEAR_R[r + 1]) + s1
		var y0 := float(r * ROW_H)
		var y1 := float((r + 1) * ROW_H)
		var wave := sin(_t * 2.4 + phase + float(r) * 0.62)
		var shade := CLOTH.lerp(CLOTH_LIGHT if wave > 0.0 else CLOTH_DARK, absf(wave) * 0.35)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0_l, y0), Vector2(x0_r, y0), Vector2(x1_r, y1), Vector2(x1_l, y1),
		]), shade)
		# Crisp fabric fold crease lines
		draw_line(Vector2(x0_l + 3.5, y0), Vector2(x1_l + 3.5, y1), CLOTH_LIGHT, 1.1, true)
		draw_line(Vector2(x0_r - 3.5, y0), Vector2(x1_r - 3.5, y1), CLOTH_DARK, 1.1, true)
	# Tapered torn fringe swallowtails at hem
	var last := ROWS - 1
	var bottom_shift := shift_of(last)
	var tip_shift := bottom_shift * 1.15
	var hem_y := float(last * ROW_H)
	for strip in FRINGE:
		var sx := float(int(strip[0]))
		var sw := float(int(strip[1]))
		var extra := float(int(strip[2])) + float(ROW_H)
		draw_colored_polygon(PackedVector2Array([
			Vector2(left + sx + bottom_shift, hem_y),
			Vector2(left + sx + sw + bottom_shift, hem_y),
			Vector2(left + sx + sw * 0.5 + tip_shift, hem_y + extra),
		]), CLOTH)
	# Gold-embroidered broken sword insignia
	var mid := shift_of(4)
	draw_line(Vector2(mid, 6.0), Vector2(mid + (shift_of(5) - mid) * 0.5, 18.0), EMBLEM, 1.6, true)
	draw_line(Vector2(-3.5 + mid, 12.0), Vector2(3.5 + mid, 12.0), EMBLEM, 1.5, true)
	# Warm furnace underglow caressing lower frayed edge
	draw_line(
			Vector2(left + float(TEAR_L[last]) + bottom_shift, hem_y),
			Vector2(left + float(WIDTH - TEAR_R[last]) + bottom_shift, hem_y),
			warm, 1.4, true)
