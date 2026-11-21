extends Node2D
## 标题桥面的铁件细节：铆钉、锈水、拼板缝、烟熏点——画在桥贴图之上、演员之下。
## 烘好的 QHD 桥图不动，只叠一层程序化小件，让踩人的这段钢桥有大图之外的手感。

const X0 := 28.0
const X1 := 446.0
const DECK_FACE_Y := 269.0
const RAIL_Y := 247.0
const RIVET := Color(0.72, 0.56, 0.36, 0.78)
const RUST := Color(0.42, 0.20, 0.09, 0.55)
const SEAM := Color(0.06, 0.05, 0.07, 0.55)
const SOOT := Color(0.03, 0.02, 0.03, 0.45)
const HILITE := Color(0.62, 0.56, 0.52, 0.28)


func _ready() -> void:
	name = "BridgeDecals"
	texture_filter = DensityTextures.preferred_canvas_filter()
	queue_redraw()


func _draw() -> void:
	# Subtle metallic specular plate seams & warm bronze rivet glints over HD bridge deck
	var x := X0 + 4.0
	while x < X1 - 4.0:
		draw_line(Vector2(x, DECK_FACE_Y - 1.0), Vector2(x, DECK_FACE_Y + 7.5), Color(SEAM, 0.35), 0.8, true)
		draw_line(Vector2(x + 1.0, DECK_FACE_Y - 0.5), Vector2(x + 3.0, DECK_FACE_Y - 0.5), Color(HILITE, 0.22), 0.7, true)
		x += 46.0
	var i := 0
	x = X0 + 10.0
	while x < X1 - 10.0:
		draw_circle(Vector2(x + 0.5, DECK_FACE_Y + 1.5), 0.85, Color(RIVET, 0.55))
		x += 22.0
		i += 1
	# Soft moonlight highlight ticks along near rail crown
	x = X0 + 8.0
	while x < X1 - 8.0:
		draw_line(Vector2(x, RAIL_Y + 0.5), Vector2(x + 8.0, RAIL_Y + 0.5), Color(HILITE, 0.20), 0.8, true)
		x += 26.0
