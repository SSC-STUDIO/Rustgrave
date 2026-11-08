extends Node2D
## 主桥下面的支撑：三根打进熔河里的铁桩 + 交叉撑 + 系梁。
## 之前主桥是"全空"的（用户：桥都是全空的，不合理），现在从桥板下沿伸到河面，
## 让这段桥读作有支承的结构，而不是浮在岩浆上。

const XS := [214.0, 322.0, 430.0]
const DECK_BOTTOM := 288.0
const RIVER_Y := 334.0
const IRON := Color(0.10, 0.08, 0.075, 0.98)
const IRON_L := Color(0.22, 0.17, 0.14, 0.95)
const RUST := Color(0.30, 0.13, 0.05, 0.85)
const BOLT := Color(0.40, 0.30, 0.20, 0.9)
const WARM := Color(0.65, 0.30, 0.10, 0.30)


func _ready() -> void:
	name = "BridgeSupports"


func _draw() -> void:
	# 河面附近的暖反光（支撑桩脚附近）
	for x in XS:
		draw_rect(Rect2(x - 9.0, RIVER_Y - 6.0, 18.0, 8.0), WARM)
	for x in XS:
		# 桩身
		draw_rect(Rect2(x - 3.0, DECK_BOTTOM, 6.0, RIVER_Y - DECK_BOTTOM), IRON)
		draw_rect(Rect2(x - 1.0, DECK_BOTTOM, 1.0, RIVER_Y - DECK_BOTTOM), IRON_L)
		draw_rect(Rect2(x - 3.0, DECK_BOTTOM, 1.0, RIVER_Y - DECK_BOTTOM), RUST)
		# 顶部连接板与螺栓
		draw_rect(Rect2(x - 7.0, DECK_BOTTOM - 2.0, 14.0, 4.0), IRON_L)
		draw_rect(Rect2(x - 5.0, DECK_BOTTOM - 1.0, 2.0, 2.0), BOLT)
		draw_rect(Rect2(x + 3.0, DECK_BOTTOM - 1.0, 2.0, 2.0), BOLT)
		# 锈水
		draw_rect(Rect2(x + 1.0, DECK_BOTTOM + 6.0, 1.0, 12.0), RUST)
		draw_rect(Rect2(x - 2.0, DECK_BOTTOM + 22.0, 1.0, 8.0), RUST)
	# 系梁（两跨）
	for i in XS.size() - 1:
		var x0: float = XS[i]
		var x1: float = XS[i + 1]
		var tie_y := DECK_BOTTOM + 16.0
		draw_rect(Rect2(x0, tie_y, x1 - x0, 2.0), IRON)
		draw_rect(Rect2(x0, tie_y, x1 - x0, 1.0), IRON_L)
		# X 交叉撑（细线，像素风用 1px 阶梯）
		var steps := int((x1 - x0) / 2.0)
		for s in steps:
			var px := x0 + float(s) * 2.0
			var py := tie_y + (DECK_BOTTOM + 8.0 - tie_y) * (float(s) / float(steps))
			draw_rect(Rect2(px, py, 2.0, 1.0), IRON_L)
			var py2 := DECK_BOTTOM + 8.0 + (tie_y - (DECK_BOTTOM + 8.0)) * (float(s) / float(steps))
			draw_rect(Rect2(px, py2, 2.0, 1.0), IRON)
	# 桩脚加固板
	for x in XS:
		draw_rect(Rect2(x - 5.0, RIVER_Y - 8.0, 10.0, 3.0), IRON_L)
		draw_rect(Rect2(x - 2.0, RIVER_Y - 8.0, 2.0, 2.0), BOLT)
