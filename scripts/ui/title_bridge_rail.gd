extends Node2D
## Iron railing seen in elevation, with its feet on the same level as the actors.

const HEIGHT := 33.0
const BAY := 36.0
const BAYS := 12
const SHADOW := Color("#171519")
const STEEL := Color("#484446")
const EDGE := Color("#77706A")
const RIVET := Color("#765E48")


func _draw() -> void:
	var length := BAY * BAYS
	for y in [-HEIGHT + 4.0, -4.0]:
		draw_line(Vector2(0.0, y), Vector2(length, y), SHADOW, 4.5, true)
		draw_line(Vector2(0.0, y - 0.8), Vector2(length, y - 0.8), STEEL, 2.2, true)
		draw_line(Vector2(0.0, y - 1.5), Vector2(length, y - 1.5), EDGE, 0.65, true)
	for i in BAYS:
		var left := float(i) * BAY
		for offset in [9.0, 18.0, 27.0]:
			var x := left + float(offset)
			draw_line(Vector2(x, -HEIGHT + 5.0), Vector2(x, -4.0), SHADOW, 2.6, true)
			draw_line(Vector2(x - 0.4, -HEIGHT + 5.0), Vector2(x - 0.4, -4.0), STEEL, 0.9, true)
		for offset in [9.0, 27.0]:
			var x := left + float(offset)
			var arch := PackedVector2Array([
				Vector2(x - 8.0, -13.0), Vector2(x - 7.0, -17.0),
				Vector2(x, -23.0), Vector2(x + 7.0, -17.0), Vector2(x + 8.0, -13.0),
			])
			draw_polyline(arch, SHADOW, 2.8, true)
			draw_polyline(arch, STEEL, 1.0, true)
	for i in range(BAYS + 1):
		var x := float(i) * BAY
		draw_rect(Rect2(x - 3.0, -3.0, 6.0, 3.0), SHADOW)
		draw_rect(Rect2(x - 2.2, -HEIGHT, 4.4, HEIGHT - 1.0), SHADOW)
		draw_rect(Rect2(x - 1.25, -HEIGHT + 1.0, 2.5, HEIGHT - 3.0), STEEL)
		draw_line(Vector2(x - 0.8, -HEIGHT + 1.0), Vector2(x - 0.8, -3.0), EDGE, 0.7, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 3.0, -HEIGHT + 1.0), Vector2(x, -HEIGHT - 4.0),
			Vector2(x + 3.0, -HEIGHT + 1.0),
		]), STEEL)
		draw_circle(Vector2(x, -HEIGHT + 5.0), 0.8, RIVET, true, -1.0, true)
