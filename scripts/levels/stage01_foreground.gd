class_name StartForeground
extends Node2D
## Subtle foreground framing vignette in S1 without blocking center sightlines.

var width_px: float = 960.0
var floor_y: float = 320.0


func _ready() -> void:
	z_index = 40
	queue_redraw()


func _draw() -> void:
	if not DensityTextures.hd_enabled:
		return
	var silhouette := Color(0.018, 0.022, 0.028, 0.92)
	var rim := Color(0.075, 0.095, 0.115, 0.65)
	# Foreground lower sub-floor edge lip + corner gantry chains far from center focus.
	draw_rect(Rect2(0.0, floor_y + 132.0, width_px, 36.0), silhouette)
	draw_line(Vector2(0.0, floor_y + 132.0), Vector2(width_px, floor_y + 132.0), rim, 1.0)
	for cx in [28.0, width_px - 36.0]:
		draw_rect(Rect2(cx, -32.0, 6.0, 92.0), silhouette)
		draw_line(Vector2(cx + 1.0, -32.0), Vector2(cx + 1.0, 60.0), rim, 0.8)
