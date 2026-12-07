shader_type canvas_item;
render_mode unshaded;

// Multi-plane slanted atmospheric rain streaks (distant mist streaks + brighter
// key-lit near streaks angled dynamically by wind) capped so combat actors remain clear.

uniform float time_sec = 0.0;
uniform float rain_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float wind_x = -24.0;
uniform vec2 cam_pos = vec2(320.0, 288.0);
uniform vec3 streak_col : source_color = vec3(0.76, 0.86, 0.92);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float rain_plane(vec2 uv, float t, float speed, float cols, float slant, float thin, float cutoff, float seed) {
	vec2 p = vec2(uv.x * cols + uv.y * cols * slant, uv.y * 2.8 - t * speed);
	vec2 id = floor(p);
	vec2 f = fract(p);
	float h = hash12(id + seed);
	float active = step(cutoff, h);
	float x_off = (hash12(id + seed + 19.3) - 0.5) * 0.76;
	float y_off = (hash12(id + seed + 43.1) - 0.5) * 0.42;
	float len_half = 0.09 + 0.16 * hash12(id + seed + 61.7);
	float dx = abs(f.x - 0.5 - x_off);
	float line = 1.0 - smoothstep(0.0, thin, dx);
	float y_dist = abs(f.y - 0.5 - y_off);
	float len_fade = 1.0 - smoothstep(len_half * 0.25, len_half, y_dist);
	return active * line * len_fade * (0.42 + 0.58 * hash12(id + seed + 7.1));
}

void fragment() {
	if (rain_alpha <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		float slant = clamp(wind_x / -140.0, -0.42, 0.42) + 0.22;
		vec2 w_uv = SCREEN_UV + vec2(cam_pos.x / 920.0, cam_pos.y / 640.0);
		float far_r = rain_plane(w_uv * vec2(1.0, 1.35), time_sec, 6.4, 145.0, slant * 0.85, 0.055, 0.85, 3.1);
		float mid_r = rain_plane(w_uv * vec2(1.0, 1.05), time_sec, 9.2, 92.0, slant, 0.045, 0.88, 11.7);
		float near_r = rain_plane(SCREEN_UV + vec2(cam_pos.x / 480.0, cam_pos.y / 380.0), time_sec, 13.5, 48.0, slant * 1.15, 0.040, 0.92, 29.4);

		float combined = clamp(far_r * 0.30 + mid_r * 0.52 + near_r * 0.68, 0.0, 1.0);
		float final_a = combined * rain_alpha * 0.34;
		COLOR = vec4(streak_col, final_a);
	}
}
