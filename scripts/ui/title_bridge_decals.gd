extends Node2D
## 标题桥面的铁件细节：铆钉、锈水、拼板缝、烟熏点——画在桥贴图之上、演员之下。
## 烘好的 QHD 桥图不动，只叠一层程序化小件，让踩人的这段钢桥有大图之外的手感。

const X0 := 82.0
const X1 := 418.0
const DECK_FACE_Y := 264.5
const GIRDER_RIVET_Y := 276.5
const RIVET := Color(0.56, 0.42, 0.28, 0.42)
const SEAM := Color(0.05, 0.04, 0.06, 0.46)
const HILITE := Color(0.52, 0.48, 0.44, 0.18)


func _ready() -> void:
	name = "BridgeDecals"
	texture_filter = DensityTextures.preferred_canvas_filter()
	queue_redraw()


func _draw() -> void:
	# Subtle metallic expansion seams confined strictly to walkable deck (never protruding into BridgeFront rail or flange)
	var x := X0 + 4.0
	while x < X1 - 4.0:
		draw_line(Vector2(x, DECK_FACE_Y), Vector2(x, DECK_FACE_Y + 5.0), SEAM, 0.75, true)
		draw_line(Vector2(x + 0.9, DECK_FACE_Y + 0.3), Vector2(x + 2.2, DECK_FACE_Y + 0.3), HILITE, 0.65, true)
		x += 46.0
	x = X0 + 12.0
	while x < X1 - 12.0:
		draw_circle(Vector2(x, GIRDER_RIVET_Y), 0.70, RIVET)
		x += 22.0
