extends Node2D
## 连根火舌用普通混合与自发光；光晕/飞火仍由父节点单独加色。
## 两口火共享一个绘制节点，不新建逐帧精灵，也不增加PointLight2D。

static var STRIP: Texture2D = DensityTextures.load_texture("res://assets/fx/connected_flame.png")
const CELL := Vector2(32.0, 40.0)
const ROOT := Vector2(16.0, 36.0)
const FRAMES := 16
const FPS := 12.0

var origins := PackedVector2Array([Vector2.ZERO])
var levels := PackedFloat32Array([0.0])
var offsets := PackedFloat32Array([0.0])
var blend_frames := true
var size_scale := 0.8
var time := 0.0


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	if material == null:
		var flame_material := CanvasItemMaterial.new()
		flame_material.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
		flame_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = flame_material


func frame_at(seconds: float, offset: float = 0.0) -> int:
	return posmod(int(floor((seconds + offset) * FPS)), FRAMES)


func _draw() -> void:
	for i in origins.size():
		var level := clampf(levels[i], 0.0, 1.4)
		if level <= 0.04:
			continue
		var factor := size_scale * (0.68 + 0.32 * minf(level, 1.25))
		var size := CELL * factor
		var root := ROOT * size / CELL
		var sway := sin(time * 4.3 + offsets[i] * 2.1 + float(i)) * 0.03 * minf(level, 1.0)
		draw_set_transform(origins[i], sway, Vector2.ONE)
		var local_dest := Rect2(-root, size)
		if not blend_frames:
			var frame := frame_at(time, offsets[i])
			draw_texture_rect_region(STRIP, local_dest, Rect2(Vector2(frame * CELL.x, 0.0), CELL))
			draw_set_transform(Vector2.ZERO)
			continue
		var phase_frames := fposmod((time + offsets[i]) * FPS, float(FRAMES))
		var f0 := posmod(int(floorf(phase_frames)), FRAMES)
		var f1 := posmod(f0 + 1, FRAMES)
		var frac: float = phase_frames - floorf(phase_frames)
		var smooth: float = frac * frac * (3.0 - 2.0 * frac)
		var a0 := 1.0 if smooth <= 0.5 else clampf((1.0 - smooth) * 2.0, 0.0, 1.0)
		var a1 := clampf(smooth * 2.0, 0.0, 1.0) if smooth < 0.5 else 1.0
		draw_texture_rect_region(STRIP, local_dest,
				Rect2(Vector2(float(f0) * CELL.x, 0.0), CELL),
				Color(1.0, 1.0, 1.0, a0))
		if a1 > 0.01:
			draw_texture_rect_region(STRIP, local_dest,
					Rect2(Vector2(float(f1) * CELL.x, 0.0), CELL),
					Color(1.0, 1.0, 1.0, a1))
		draw_set_transform(Vector2.ZERO)
