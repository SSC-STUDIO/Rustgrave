shader_type canvas_item;
render_mode unshaded, blend_mix;

// Roaring turbulent volumetric brazier & nest fire shader:
// replaces flat teardrop strip silhouettes with advected FBM licking flames,
// wind shear, incandescent white-gold core, and glowing ember fringes.

uniform float time_sec = 0.0;
uniform float wind_push = 0.0;
uniform float heat_boost : hint_range(0.0, 2.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.05 + vec2(9.2, 5.7);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	vec2 cell = vec2(fract(UV.x * 16.0), UV.y);
	// Local normalized coordinates around flame center (x in -1..1, y=0 bottom, y=1 top).
	float h_norm = clamp(1.0 - cell.y / 0.92, 0.0, 1.0);
	float wind_shift = wind_push * 0.0085 * h_norm * h_norm;
	float x_centered = (cell.x - 0.5 - wind_shift) / max(0.24, 0.34 * (1.0 - 0.58 * h_norm));

	// Advected upward FBM flame turbulence.
	vec2 n_uv = vec2((cell.x - wind_shift) * 8.5, cell.y * 5.2 + time_sec * 4.4);
	float n1 = fbm(n_uv);
	float n2 = fbm(n_uv * 2.1 - vec2(time_sec * 1.1, -time_sec * 3.1));
	float turb = (n1 * 0.65 + n2 * 0.35);

	// Organic tapered fire density field + licking side tongues.
	float side_lick = 0.28 * sin(h_norm * 7.0 - time_sec * 8.5 + n1 * 4.0) * h_norm;
	float radial = abs(x_centered + side_lick);
	float shape = (1.0 - radial * radial) * (1.0 - pow(h_norm, 1.35));
	float density = shape + (turb - 0.44) * (0.62 + 0.48 * h_norm);

	// Blend subtly with base strip mask so brazier bowl seating stays anchored cleanly.
	float dx = (cell.x - 0.5) / 0.24;
	float cut = 0.916 - 0.068 * dx * dx;
	float cradle = smoothstep(cut, cut - 0.06, cell.y);
	float alpha = smoothstep(0.12, 0.40, density) * cradle * smoothstep(0.0, 0.14, 1.0 - h_norm);

	// Blackbody fire ramp: deep crimson outer wisps -> vivid molten orange -> incandescent white-gold heart.
	float temp = clamp(density * 1.32 + (1.0 - h_norm) * 0.34 + (n2 - 0.45) * 0.24, 0.0, 1.30)
			* clamp(0.80 + 0.24 * heat_boost, 0.6, 1.32);
	vec3 c_tip = vec3(0.58, 0.08, 0.02);
	vec3 c_red = vec3(0.94, 0.25, 0.04);
	vec3 c_org = vec3(1.02, 0.56, 0.12);
	vec3 c_hot = vec3(1.14, 1.00, 0.72);
	vec3 col = mix(c_tip, c_red, smoothstep(0.18, 0.48, temp));
	col = mix(col, c_org, smoothstep(0.45, 0.78, temp));
	col = mix(col, c_hot, smoothstep(0.76, 1.12, temp));

	COLOR = vec4(col * COLOR.rgb, alpha * COLOR.a);
}
