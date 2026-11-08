extends Node2D
## 左下菜单的「挂板」：一块铆进墙里的旧铁板，菜单行刻在它前面，而不是浮在空中。
## 只画铁板/铆钉/锈迹与上下两端的收口，不抢菜单文字的注意力。

const W := 16.0
const H := 430.0
const PLATE := Color(0.115, 0.088, 0.078, 0.94)
const EDGE := Color(0.045, 0.035, 0.04, 0.95)
const HILITE := Color(0.30, 0.24, 0.20, 0.55)
const RUST := Color(0.34, 0.16, 0.08, 0.6)
const BOLT := Color(0.42, 0.33, 0.24, 0.9)


func _ready() -> void:
	name = "MenuMount"


func _draw() -> void:
	# 板身：左亮右暗的锈铁，两端收圆
	draw_rect(Rect2(0.0, 0.0, W, H), PLATE)
	draw_rect(Rect2(0.0, 0.0, 1.0, H), EDGE)
	draw_rect(Rect2(W - 1.0, 0.0, 1.0, H), EDGE)
	draw_rect(Rect2(1.0, 0.0, 1.0, H), HILITE)
	# 上下收口
	draw_rect(Rect2(1.0, 0.0, W - 2.0, 3.0), Color(0.16, 0.12, 0.10, 0.95))
	draw_rect(Rect2(1.0, H - 3.0, W - 2.0, 3.0), Color(0.06, 0.05, 0.05, 0.95))
	# 铆钉
	var y := 16.0
	var i := 0
	while y < H - 12.0:
		var off := 1.0 if i % 2 == 0 else 0.0
		draw_rect(Rect2(4.0 + off, y, 2.0, 2.0), BOLT)
		draw_rect(Rect2(W - 6.0 - off, y, 2.0, 2.0), Color(BOLT.r * 0.8, BOLT.g * 0.8, BOLT.b * 0.8, 0.8))
		if i % 3 == 0:
			draw_rect(Rect2(5.0, y + 3.0, 1.0, 6.0), RUST)
		y += 26.0
		i += 1
