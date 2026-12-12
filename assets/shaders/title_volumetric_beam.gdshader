shader_type canvas_item;
render_mode blend_add, unshaded;

// Volumetric cathedral skylight shaft: crisp diagonal cold steel-blue crepuscular rays,
// swirling FBM dust haze, floating motes, and subtle lower furnace atmospheric scatter.

uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.75;
uniform float cloud_level : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.44, 0.14);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.04 + vec2(13.7, 7.1);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	// Combine beam.png's authored diagonal shaft with a wide, soft cathedral skylight envelope
	// so sweeping multi-shaft steel-blue moonbeams span the entire vaulted arch with zero hard box edges.
	float x_env = smoothstep(0.01, 0.18, UV.x) * (1.0 - smoothstep(0.82, 0.99, UV.x));
	float y_env = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.70, 0.97, UV.y));
	float cone_env = x_env * y_env * 0.76;
	float tex_env = pow(clamp(base.a, 0.0, 1.0), 0.54);
	float env = max(tex_env, cone_env);
	if (env <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		// Multiple sweeping diagonal crepuscular moonbeam shafts descending down-right through clerestory arches
		float ray_coord = UV.x - UV.y * 0.42;
		float ray_main = pow(0.5 + 0.5 * sin(ray_coord * 25.0 + 0.45 + time_sec * 0.14), 2.5);
		float ray_mid = pow(0.5 + 0.5 * sin(ray_coord * 41.0 - time_sec * 0.22 + 2.1), 2.8);
		float ray_broad = 0.5 + 0.5 * sin(ray_coord * 13.0 + 1.15 + time_sec * 0.08);
		float rays = 0.24 + 0.78 * ray_main + 0.42 * ray_mid + 0.28 * ray_broad;

		vec2 dust_uv = vec2(UV.x * 4.2 - time_sec * 0.035, UV.y * 4.8 - time_sec * 0.085);
		float smoke = fbm(dust_uv + vec2(fbm(dust_uv * 1.45 + time_sec * 0.04) * 0.42, 0.0));
		float dust_body = mix(0.66, 1.44, smoothstep(0.24, 0.80, smoke));

		vec2 mote_grid = UV * vec2(28.0, 19.0) + vec2(time_sec * 0.10, -time_sec * 0.15);
		vec2 mote_cell = floor(mote_grid);
		vec2 mote_local = fract(mote_grid) - vec2(0.5);
		float mote_seed = hash21(mote_cell);
		float mote_shape = 1.0 - smoothstep(0.025, 0.095, length(mote_local * vec2(1.0, 1.35)));
		float motes = mote_shape * smoothstep(0.91, 0.985, mote_seed);

		float top_boost = mix(1.52, 0.64, smoothstep(0.02, 0.90, UV.y));
		float bottom_fade = 1.0 - smoothstep(0.70, 0.96, UV.y);

		// Crisp cold steel-blue cathedral moonlight with gentle warm foundry bounce near the lower bridge
		vec3 moon_rgb = mix(vec3(0.36, 0.62, 0.92), vec3(0.66, 0.85, 1.0), ray_main * 0.65);
		vec3 cool_col = mix(base.rgb * COLOR.rgb, moon_rgb * max(COLOR.b, 0.82), 0.72);
		float warm_mix = smoothstep(0.64, 0.96, UV.y) * clamp(heat_level * 0.30, 0.0, 0.34);
		vec3 col = mix(cool_col, ember_tint * 1.15 + cool_col * 0.60, warm_mix);

		float intensity = rays * dust_body * top_boost * (0.80 + 0.20 * cloud_level);
		float mote_gate = smoothstep(0.06, 0.30, env) * bottom_fade * (0.55 + 0.45 * cloud_level);
		float out_alpha = env * COLOR.a * bottom_fade * clamp(0.42 + 0.56 * rays + motes * 0.14, 0.0, 1.15);
		COLOR = vec4(col * (intensity + motes * mote_gate * 0.24), clamp(out_alpha, 0.0, 1.0));
	}
}
