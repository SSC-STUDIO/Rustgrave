extends Node2D
## 标题桥面的铁件细节：铆钉、锈水、拼板缝、烟熏点——画在桥贴图之上、演员之下。
## 烘好的 QHD 桥图不动，只叠一层程序化小件，让踩人的这段钢桥有大图之外的手感。

const X0 := 150.0
const X1 := 494.0
const DECK_FACE_Y := 269.0
const RAIL_Y := 247.0
const RIVET := Color(0.72, 0.56, 0.36, 0.78)
const RUST := Color(0.42, 0.20, 0.09, 0.55)
const SEAM := Color(0.06, 0.05, 0.07, 0.55)
const SOOT := Color(0.03, 0.02, 0.03, 0.45)
const HILITE := Color(0.62, 0.56, 0.52, 0.28)


func _ready() -> void:
	name = "BridgeDecals"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _draw() -> void:
	# 甲板前脸：拼板缝 + 顶沿受光
	var x := X0 + 4.0
	while x < X1 - 4.0:
		draw_rect(Rect2(x, DECK_FACE_Y - 1.0, 1.0, 9.0), SEAM)
		draw_rect(Rect2(x + 1.0, DECK_FACE_Y - 1.0, 2.0, 1.0), HILITE)
		x += 46.0
	# 铆钉 + 锈水 + 点蚀
	var i := 0
	x = X0 + 10.0
	while x < X1 - 10.0:
		var n := (int(x) * 374761393 + i * 668265263) & 0x7FFFFFFF
		draw_rect(Rect2(x, DECK_FACE_Y + 1.0, 2.0, 2.0), RIVET)
		var run := 2 + int(n % 6)
		if n % 3 != 0:
			for k in run:
				draw_rect(Rect2(x + 1.0, DECK_FACE_Y + 3.0 + float(k), 1.0, 1.0),
						Color(RUST.r, RUST.g, RUST.b, RUST.a * (1.0 - float(k) / float(run + 1))))
		if n % 7 == 0:
			draw_rect(Rect2(x + 5.0, DECK_FACE_Y + 4.0, 2.0, 1.0), SOOT)
		x += 22.0
		i += 1
	# 近侧栏顶：受光边 + 少量锈迹（栏杆本体在 BridgeFront，z 更高）
	x = X0 + 8.0
	while x < X1 - 8.0:
		draw_rect(Rect2(x, RAIL_Y, 8.0, 1.0), HILITE)
		if (int(x) * 13) % 5 == 0:
			draw_rect(Rect2(x + 3.0, RAIL_Y + 1.0, 2.0, 1.0), RUST)
		x += 26.0
