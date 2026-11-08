extends Node2D
## 起点房的前景层：脚下一截粗铁管（带铆钉/锈迹）+ 右上角垂下来的断链，
## 给画面一点"镜头在场景里"的纵深（ICEY 的前后景压叠）。画在演员前面，但只占画面下缘与角落。

const PIPE_Y := 344.0
const IRON := Color(0.045, 0.038, 0.04, 0.98)
const IRON_L := Color(0.11, 0.09, 0.085, 0.95)
const RUST := Color(0.24, 0.11, 0.05, 0.85)
const BOLT := Color(0.26, 0.20, 0.14, 0.9)


func _ready() -> void:
	name = "StartForeground"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	# 底部横贯的粗铁管
	draw_rect(Rect2(-40.0, PIPE_Y, 960.0, 12.0), IRON)
	draw_rect(Rect2(-40.0, PIPE_Y, 960.0, 2.0), IRON_L)
	draw_rect(Rect2(-40.0, PIPE_Y + 10.0, 960.0, 2.0), Color(0.02, 0.017, 0.018, 1.0))
	var x := -30.0
	var i := 0
	while x < 920.0:
		draw_rect(Rect2(x, PIPE_Y + 4.0, 2.0, 2.0), BOLT)
		if i % 3 == 0:
			draw_rect(Rect2(x + 6.0, PIPE_Y + 12.0, 1.0, 4.0 + float(i % 4) * 2.0), RUST)
		x += 26.0
		i += 1
	# 右上角垂下的断链（前景遮挡）
	var cx := 902.0
	var y := 40.0
	var k := 0
	while y < 168.0:
		draw_rect(Rect2(cx + (2.0 if k % 2 == 0 else 0.0), y, 3.0, 6.0), IRON)
		if k % 6 == 2:
			draw_rect(Rect2(cx - 1.0, y - 1.0, 6.0, 2.0), IRON_L)
		y += 9.0
		k += 1
	# 左下角一段锈管接口
	draw_rect(Rect2(-40.0, 250.0, 26.0, 94.0), IRON)
	draw_rect(Rect2(-2.0, 258.0, 8.0, 8.0), IRON_L)
	draw_rect(Rect2(-1.0, 284.0, 6.0, 6.0), RUST)
