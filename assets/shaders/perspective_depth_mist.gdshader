shader_type canvas_item;
render_mode unshaded;

// Soft drifting volumetric depth mist / smoke band separating Far and Mid parallax planes.
uniform float time_sec = 0.0;
uniform float cam_x = 320.0;
uniform float scroll_rate = 0.24;
uniform float drift_speed = 0.012;
uniform vec3 mist_col : source_color = vec3(0.45, 0.55, 0.62);
uniform float mist_alpha = 0.28;
uniform float band_center = 0.68;
uniform float band_half_h = 0.34;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * vnoise(p);
		p *= 2.04;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float px = UV.x + (cam_x * scroll_rate) / 640.0 + time_sec * drift_speed;
	float n1 = fbm(vec2(px * 3.4, UV.y * 2.6));
	float n2 = fbm(vec2(px * 6.2 - time_sec * drift_speed * 1.4, UV.y * 4.2 + 3.1));
	float cloud = smoothstep(0.28, 0.82, n1 * 0.65 + n2 * 0.35);
	float dy = abs(UV.y - band_center) / max(band_half_h, 0.05);
	float band = clamp(1.0 - dy * dy, 0.0, 1.0);
	float a = cloud * band * mist_alpha;
	COLOR = vec4(mist_col, a);
}
