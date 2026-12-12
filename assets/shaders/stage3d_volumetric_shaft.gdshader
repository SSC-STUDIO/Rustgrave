shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;

uniform vec3 beam_color : source_color = vec3(0.55, 0.72, 0.86);
uniform float intensity : hint_range(0.0, 2.0) = 0.24;
uniform float time_sec = 0.0;
uniform float phase = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

void fragment() {
	// UV.x across beam width (0..1), UV.y from window top (0) down to floor (1)
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * PI);
	edge_x = pow(max(edge_x, 0.0), 1.9);

	float top_fade = smoothstep(0.0, 0.14, UV.y);
	float bot_fade = 1.0 - smoothstep(0.32, 1.0, UV.y);
	float len_fade = top_fade * bot_fade;

	// Soft Fresnel view-angle fade so grazing views never show hard plane edges
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fresnel = smoothstep(0.08, 0.55, ndv);

	// Internal volumetric dust streaks + slow atmospheric shimmer
	float n1 = vnoise(vec2(UV.x * 5.0 + phase, UV.y * 2.2 - time_sec * 0.14));
	float n2 = vnoise(vec2(UV.x * 11.0 - time_sec * 0.07 + phase * 2.0, UV.y * 4.5 + time_sec * 0.09));
	float dust = 0.68 + 0.32 * (n1 * 0.65 + n2 * 0.35);
	float breathe = 0.90 + 0.10 * sin(time_sec * 0.55 + phase * 3.1);

	float a = edge_x * len_fade * fresnel * dust * breathe * intensity;
	ALBEDO = beam_color * a;
	ALPHA = clamp(a, 0.0, 0.85);
}
