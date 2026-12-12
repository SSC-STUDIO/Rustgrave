extends RefCounted
## Shared high-resolution organic particle textures for non-circular 2D VFX:
## smooth Gaussian glow, directional spark streaks, irregular tumbling ash flakes,
## and rising spectral soul wisps. Falls back to runtime-synthesized smooth images if
## an on-disk HD texture is unavailable during minimal tests.

const GLOW_PATH := "res://assets/hd/fx/soft_glow.png"
const SPARK_PATH := "res://assets/hd/fx/spark_streak.png"
const ASH_PATH := "res://assets/hd/fx/ash_flake.png"
const WISP_PATH := "res://assets/hd/fx/soul_wisp.png"
const ASH_VARIANTS := 4

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func soft_glow() -> Texture2D:
	if _cache.has("glow"):
		var cached := _cache["glow"] as Texture2D
		if cached != null:
			return cached
	var tex := _load_or_build(GLOW_PATH, _build_glow_image)
	_cache["glow"] = tex
	return tex


static func spark_streak() -> Texture2D:
	if _cache.has("spark"):
		var cached := _cache["spark"] as Texture2D
		if cached != null:
			return cached
	var tex := _load_or_build(SPARK_PATH, _build_spark_image)
	_cache["spark"] = tex
	return tex


static func ash_flake() -> Texture2D:
	if _cache.has("ash"):
		var cached := _cache["ash"] as Texture2D
		if cached != null:
			return cached
	var tex := _load_or_build(ASH_PATH, _build_ash_image)
	_cache["ash"] = tex
	return tex


static func soul_wisp() -> Texture2D:
	if _cache.has("wisp"):
		var cached := _cache["wisp"] as Texture2D
		if cached != null:
			return cached
	var tex := _load_or_build(WISP_PATH, _build_wisp_image)
	_cache["wisp"] = tex
	return tex


## Draws a rotated tapered directional spark aligned along `vel`.
static func draw_spark(canvas: CanvasItem, pos: Vector2, vel: Vector2, length: float,
		thickness: float, color: Color) -> void:
	if color.a <= 0.005:
		return
	var tex := spark_streak()
	var dir := vel.normalized() if vel.length_squared() > 0.01 else Vector2.UP
	var angle := dir.angle()
	canvas.draw_set_transform(pos, angle, Vector2.ONE)
	canvas.draw_texture_rect(tex, Rect2(-length * 0.80, -thickness * 0.5, length, thickness), false, color)
	canvas.draw_set_transform(Vector2.ZERO)


## Draws an irregular tumbling ash/ember shard (not a round circle).
static func draw_ash(canvas: CanvasItem, pos: Vector2, angle: float, scale_xy: Vector2,
		variant: int, color: Color) -> void:
	if color.a <= 0.005:
		return
	var tex := ash_flake()
	var cell_w := float(tex.get_width()) / float(ASH_VARIANTS)
	var cell_h := float(tex.get_height())
	var src := Rect2(float(posmod(variant, ASH_VARIANTS)) * cell_w, 0.0, cell_w, cell_h)
	canvas.draw_set_transform(pos, angle, scale_xy)
	canvas.draw_texture_rect_region(tex, Rect2(-0.5, -0.5, 1.0, 1.0), src, color)
	canvas.draw_set_transform(Vector2.ZERO)


## Draws a smooth radial exponential glow with zero hard edge.
static func draw_glow(canvas: CanvasItem, pos: Vector2, diameter: float, color: Color) -> void:
	if color.a <= 0.004 or diameter <= 0.0:
		return
	var r := diameter * 0.5
	canvas.draw_texture_rect(soft_glow(), Rect2(pos.x - r, pos.y - r, diameter, diameter), false, color)


## Draws an upward-tapering spectral soul wisp without circular bullseye rings.
static func draw_wisp(canvas: CanvasItem, pos: Vector2, tilt: float, size: Vector2, color: Color) -> void:
	if color.a <= 0.005:
		return
	canvas.draw_set_transform(pos, tilt, Vector2.ONE)
	canvas.draw_texture_rect(soul_wisp(), Rect2(-size.x * 0.5, -size.y * 0.72, size.x, size.y), false, color)
	canvas.draw_set_transform(Vector2.ZERO)


static func _load_or_build(path: String, fallback_builder: Callable) -> Texture2D:
	var img: Image = null
	if ResourceLoader.exists(path):
		var res := DensityTextures.load_texture(path)
		if res == null:
			res = load(path) as Texture2D
		if res != null:
			img = res.get_image()
	if (img == null or img.is_empty()) and not OS.has_feature("standalone"):
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			img = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		img = fallback_builder.call()
	if DensityTextures.generate_mipmaps and not img.has_mipmaps():
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	tex.set_meta("source_path", path)
	return tex


static func _build_glow_image() -> Image:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		var ny := (float(y) + 0.5) / float(s) * 2.0 - 1.0
		for x in s:
			var nx := (float(x) + 0.5) / float(s) * 2.0 - 1.0
			var r2 := nx * nx + ny * ny
			var edge := clampf(1.0 - r2, 0.0, 1.0)
			edge = edge * edge * (3.0 - 2.0 * edge)
			var a := (0.48 * exp(-3.8 * r2) + 0.36 * exp(-11.5 * r2) + 0.16 * exp(-30.0 * r2)) * edge
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	return img


static func _build_spark_image() -> Image:
	var w := 64
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v := (float(y) + 0.5) / float(h) * 2.0 - 1.0
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var head := 0.80
			var dx := (head - u) / 0.72 if u <= head else (u - head) / 0.16
			var wp := (0.14 + 0.34 * exp(-dx * 2.6)) if u <= head else 0.48 * clampf(1.0 - dx, 0.0, 1.0)
			var perp := exp(-pow(v / maxf(wp, 0.03), 2.0) * 2.8)
			var lon := exp(-pow(maxf(dx, 0.0), 1.45) * 2.9) * clampf(1.0 - absf(v), 0.0, 1.0)
			var a := clampf(perp * lon * 1.35, 0.0, 1.0)
			var core := clampf(exp(-pow((u - head) / 0.18, 2.0) - pow(v / 0.18, 2.0)) * 1.2, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, clampf(0.55 + 0.43 * core, 0.0, 1.0), clampf(0.18 + 0.76 * core, 0.0, 1.0), a))
	return img


static func _build_ash_image() -> Image:
	var cell := 32
	var img := Image.create(cell * ASH_VARIANTS, cell, false, Image.FORMAT_RGBA8)
	for k in ASH_VARIANTS:
		var ph := float(k) * 1.7
		for y in cell:
			var ny := (float(y) + 0.5) / float(cell) * 2.0 - 1.0
			for x in cell:
				var nx := (float(x) + 0.5) / float(cell) * 2.0 - 1.0
				var ang := atan2(ny, nx)
				var bound := 0.56 + 0.14 * cos(2.0 * ang + ph) + 0.09 * sin(3.0 * ang - ph) + 0.06 * cos(5.0 * ang)
				var sq := 0.72 if k % 2 == 0 else 0.88
				var d := sqrt(nx * nx + pow(ny / sq, 2.0))
				var a := clampf((bound - d) / 0.14, 0.0, 1.0)
				img.set_pixel(k * cell + x, y, Color(0.92, 0.86, 0.82, a * a))
	return img


static func _build_wisp_image() -> Image:
	var w := 48
	var h := 72
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		for x in w:
			var u := (float(x) + 0.5) / float(w) * 2.0 - 1.0
			var head_y := 0.72
			var curve := 0.14 * sin((1.0 - v) * 5.2) * (1.0 - v)
			var spread := (0.16 + 0.26 * pow(v / head_y, 0.75)) if v < head_y else 0.42 * clampf(1.0 - (v - head_y) / 0.26, 0.0, 1.0)
			var lat := exp(-pow((u - curve) / maxf(spread, 0.04), 2.0) * 2.2)
			var vert := clampf(pow(v / head_y, 0.85), 0.0, 1.0) if v < head_y else exp(-pow((v - head_y) / 0.12, 2.0))
			var core := exp(-pow(u / 0.16, 2.0) - pow((v - head_y) / 0.09, 2.0))
			var a := clampf(lat * vert * 0.85 + core * 0.75, 0.0, 1.0)
			img.set_pixel(x, y, Color(clampf(0.5 + 0.5 * core, 0.0, 1.0), clampf(0.78 + 0.22 * core, 0.0, 1.0), 1.0, a))
	return img
