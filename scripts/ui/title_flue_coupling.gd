extends RefCounted
## Seamless 4x HD riveted cast-iron flue extension and bolted ceiling exhaust collar
## bridging the upper-left diagonal boiler pipe cleanly into the top horizontal roof girder.
## Built once into a cached ImageTexture (no per-frame allocation) matching mass_left.png's
## exact diagonal angle (dx/dy = -0.828), 37.6px cylinder diameter, and dark oxidized iron grain.

const LOGICAL_ORIGIN := Vector2(188.0, 0.0)
const LOGICAL_W := 136
const LOGICAL_H := 104
const SCALE := 4

# Exact measured centerline of mass_left.png's diagonal flue pipe (in MassLeft local logical px):
# At y=105 -> x=200.6; at y=80 -> x=221.3; slope dx/dy = -0.828, true cylinder diameter = 37.6px.
const PIPE_START := Vector2(219.5, 82.0)
const PIPE_END := Vector2(283.0, 5.5)
const PIPE_RADIUS := 18.8

static var _cached_tex: ImageTexture = null


static func draw_into(canvas: CanvasItem) -> void:
	if _cached_tex == null:
		_cached_tex = _build_texture()
	if _cached_tex != null:
		canvas.draw_texture_rect(_cached_tex,
				Rect2(LOGICAL_ORIGIN, Vector2(float(LOGICAL_W), float(LOGICAL_H))), false)


static func _hash(x: float, y: float) -> float:
	var n := sin(x * 127.1 + y * 311.7) * 43758.5453
	return n - floorf(n)


static func _vnoise(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _hash(ix, iy)
	var b := _hash(ix + 1.0, iy)
	var c := _hash(ix, iy + 1.0)
	var d := _hash(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


static func _build_texture() -> ImageTexture:
	var pw := LOGICAL_W * SCALE
	var ph := LOGICAL_H * SCALE
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var axis := (PIPE_END - PIPE_START).normalized()
	var pipe_len := (PIPE_END - PIPE_START).length()
	# Normal pointing up-left (the moonlit/catch-light side of the cylinder)
	var n_lit := Vector2(-axis.y, axis.x)
	if n_lit.x > 0.0:
		n_lit = -n_lit

	# Ceiling horizontal circular exhaust flange centered flush into the top roof girder (y = 0..19)
	var flange_cx := 272.5
	var flange_y0 := 0.0
	var flange_y1 := 19.5
	var flange_hw := 33.5

	# Two riveted collar bands along the straight extension matching mass_left's existing collars
	var band_ts := [0.06, 0.56]

	for py in ph:
		var ly := LOGICAL_ORIGIN.y + (float(py) + 0.5) / float(SCALE)
		for px in pw:
			var lx := LOGICAL_ORIGIN.x + (float(px) + 0.5) / float(SCALE)
			var p := Vector2(lx, ly)
			var rel := p - PIPE_START
			var along := rel.dot(axis)
			var across := rel.dot(n_lit)  # positive = upper-left lit edge, negative = lower-right shadow edge
			var t := along / pipe_len

			var col := Color(0.0, 0.0, 0.0, 0.0)
			var hit := false

			# 1. Main diagonal riveted iron cylinder
			if t >= -0.05 and ly >= flange_y1 - 4.0 and absf(across) <= PIPE_RADIUS + 2.8:
				var r_eff := PIPE_RADIUS
				var on_band := false
				var band_local := 0.0
				for bt in band_ts:
					var dist_b := absf(along - bt * pipe_len)
					if dist_b < 4.2:
						on_band = true
						band_local = dist_b / 4.2
						r_eff = PIPE_RADIUS + 2.3 * (1.0 - band_local * band_local)
				var abs_a := absf(across)
				if abs_a <= r_eff:
					hit = true
					var u := across / r_eff  # +1 = upper-left edge, -1 = lower-right edge
					# Cylindrical dark forged iron shading matching mass_left.png
					var spec := exp(-pow((u - 0.42) / 0.30, 2.0))
					var rim_cool := exp(-pow((u - 0.86) / 0.14, 2.0))
					var rim_warm := exp(-pow((u + 0.82) / 0.18, 2.0))
					var edge_dark := smoothstep(0.76, 1.0, absf(u))

					var grain := _vnoise(lx * 0.42, ly * 0.42) * 0.6 + _vnoise(lx * 1.15, ly * 1.15) * 0.4
					var rust := smoothstep(0.60, 0.88, _vnoise(lx * 0.22 + 9.0, ly * 0.22 + 3.0))

					var base_r := 0.115 + 0.115 * spec + 0.045 * grain + 0.040 * rust
					var base_g := 0.112 + 0.110 * spec + 0.040 * grain + 0.020 * rust
					var base_b := 0.122 + 0.118 * spec + 0.042 * grain - 0.008 * rust

					# Cool moonlit upper-left bevel + subtle warm foundry bounce on lower-right underside
					base_r += 0.055 * rim_cool + 0.085 * rim_warm
					base_g += 0.082 * rim_cool + 0.042 * rim_warm
					base_b += 0.115 * rim_cool + 0.014 * rim_warm

					# Cast shadow on underside of cylinder
					var shadow_side := smoothstep(0.10, -0.88, u)
					var shade := lerpf(1.0, 0.44, shadow_side) * lerpf(1.0, 0.32, edge_dark)
					base_r *= shade
					base_g *= shade
					base_b *= shade

					# Riveted seam lines & rivets on collar bands
					if on_band:
						var ridge := 1.0 - band_local
						var b_mul := 0.86 + 0.28 * ridge
						if band_local > 0.78:
							b_mul *= 0.42
						base_r *= b_mul
						base_g *= b_mul
						base_b *= b_mul
						# Rivets spaced across the band
						for rv in [-14.0, -7.0, 0.0, 7.0, 14.0]:
							var d_rv := Vector2(across - rv, along - (band_ts[0] if along < pipe_len * 0.3 else band_ts[1]) * pipe_len).length()
							if d_rv < 1.85:
								var dome := 1.0 - d_rv / 1.85
								base_r = lerpf(base_r * 0.45, 0.28, dome * 0.85)
								base_g = lerpf(base_g * 0.45, 0.24, dome * 0.85)
								base_b = lerpf(base_b * 0.45, 0.22, dome * 0.85)
					else:
						# Longitudinal riveted plate seam running along upper-center
						if absf(across - 3.5) < 0.7:
							base_r *= 0.52
							base_g *= 0.52
							base_b *= 0.52
						var step_s := fposmod(along, 10.5) - 5.25
						if Vector2(across - 6.8, step_s).length() < 1.35 or Vector2(across + 9.2, step_s).length() < 1.35:
							base_r *= 1.24
							base_g *= 1.18
							base_b *= 1.12

					# Soft contact shadow just beneath the top ceiling flange
					var top_ao := smoothstep(flange_y1 - 2.0, flange_y1 + 8.5, ly)
					var ao := lerpf(0.38, 1.0, top_ao)
					# Smooth alpha feather ONLY along the bottom splice edge into mass_left.png
					var alpha := smoothstep(-0.05, 0.08, t)
					# Crisp 1px outer anti-aliasing on cylinder edges
					alpha *= 1.0 - smoothstep(r_eff - 0.8, r_eff, abs_a)
					col = Color(clampf(base_r * ao, 0.0, 1.0), clampf(base_g * ao, 0.0, 1.0),
							clampf(base_b * ao, 0.0, 1.0), clampf(alpha, 0.0, 1.0))

			# 2. Heavy bolted horizontal circular ceiling exhaust flange collar (seated into top girder)
			if ly >= flange_y0 and ly <= flange_y1 + 2.5:
				var dx_f := lx - flange_cx
				var fy := (ly - flange_y0) / (flange_y1 - flange_y0)
				# Stepped industrial bell-collar profile: wider rim plate at bottom, heavy collar above
				var hw := flange_hw if (fy > 0.35 and fy < 0.92) else (flange_hw - 3.0 if fy <= 0.35 else flange_hw - 2.0)
				if absf(dx_f) <= hw and fy <= 1.04:
					var fu := dx_f / hw
					var f_spec := exp(-pow((fu + 0.34) / 0.38, 2.0))
					var f_edge := smoothstep(0.80, 1.0, absf(fu))
					var f_grain := _vnoise(lx * 0.55, ly * 0.55)
					var f_r := (0.12 + 0.13 * f_spec + 0.04 * f_grain) * lerpf(1.0, 0.34, f_edge)
					var f_g := (0.118 + 0.124 * f_spec + 0.036 * f_grain) * lerpf(1.0, 0.34, f_edge)
					var f_b := (0.130 + 0.135 * f_spec + 0.038 * f_grain) * lerpf(1.0, 0.34, f_edge)
					# Horizontal flange lip bevel highlights & dark groove
					if absf(fy - 0.36) < 0.08 or absf(fy - 0.92) < 0.08:
						f_r *= 1.38
						f_g *= 1.36
						f_b *= 1.40
					elif absf(fy - 0.50) < 0.07:
						f_r *= 0.45
						f_g *= 0.45
						f_b *= 0.45
					elif fy > 0.96:
						f_r *= 0.35
						f_g *= 0.35
						f_b *= 0.35
					# Heavy hex flange bolts along the collar rim
					for bx in [-24.0, -14.5, -5.0, 5.0, 14.5, 24.0]:
						var db := Vector2(dx_f - bx, ly - (flange_y0 + 10.2)).length()
						if db < 2.2:
							var dome_b := 1.0 - db / 2.2
							f_r = lerpf(f_r * 0.35, 0.30, dome_b * 0.85)
							f_g = lerpf(f_g * 0.35, 0.25, dome_b * 0.85)
							f_b = lerpf(f_b * 0.35, 0.22, dome_b * 0.85)
					var fa := (1.0 - smoothstep(hw - 0.9, hw, absf(dx_f))) * (1.0 - smoothstep(0.96, 1.04, fy))
					if fa > 0.01:
						col = Color(clampf(f_r, 0.0, 1.0), clampf(f_g, 0.0, 1.0),
								clampf(f_b, 0.0, 1.0), clampf(maxf(fa, col.a if hit else 0.0), 0.0, 1.0))

			if col.a > 0.002:
				img.set_pixel(px, py, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
