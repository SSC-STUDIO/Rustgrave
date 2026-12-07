shader_type canvas_item;

// Full-depth 2.5D perspective water surface:
// - Above waterline (y < waterline_y): distant calm horizon & lake visible through bridge arches and pit gaps
// - Below waterline (y >= waterline_y): inverted pier shadows, bright arch sky reflections,
//   perspective-squashed elliptical raindrop ripple rings, and gentle wind wavelets.

uniform float time_sec = 0.0;
uniform float wind_x = -24.0;
uniform float rain_level : hint_range(0.0, 1.0) = 0.0;
uniform float room_w = 1280.0;
uniform float water_top_y = 294.0;
uniform float waterline_y = 424.0;
uniform float horizon_fade_band = 14.0;
uniform float is_forge : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D bridge_mask_tex : filter_linear, repeat_disable;

uniform vec3 sky_refl_col : source_color = vec3(0.48, 0.60, 0.62);
uniform vec3 deep_water_col : source_color = vec3(0.11, 0.17, 0.19);
uniform vec3 pier_refl_col : source_color = vec3(0.05, 0.08, 0.08);
uniform vec3 foam_col : source_color = vec3(0.76, 0.86, 0.88);

varying vec2 v_world;
varying vec4 v_mod;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_mod = COLOR;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float rain_ripple_layer(vec2 pos, float t, float scale_x, float seed) {
	// Squash y by ~4.4:1 for oblique 2.5D elliptical ripple projection; sparse organic placement.
	vec2 p = vec2(pos.x * scale_x, pos.y * scale_x * 4.4);
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash12(cell + seed);
	float phase = fract(t * (0.68 + 0.42 * h) + h * 17.3);
	vec2 jitter = (vec2(hash12(cell + 17.3), hash12(cell + 41.9)) - 0.5) * 0.46;
	float d = length(f - jitter);
	float radius = 0.05 + phase * 0.34;
	float ring = exp(-pow((d - radius) / 0.024, 2.0));
	float fade = sin(phase * 3.1415926) * (1.0 - phase * 0.35);
	return ring * fade * step(0.79, h);
}

void fragment() {
	float wx = v_world.x;
	float wy = v_world.y;

	float top_fade = smoothstep(water_top_y, water_top_y + horizon_fade_band, wy);
	if (top_fade <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		float total_span = max(480.0 - water_top_y, 20.0);
		float depth_t = clamp((wy - water_top_y) / total_span, 0.0, 1.0);
		float persp_t = pow(depth_t, 1.55);

		float drift = time_sec * clamp(wind_x * 0.14, -8.0, 8.0);
		float wave_a = sin(wx * 0.045 - time_sec * 1.4 + persp_t * 32.0 + drift * 0.1);
		float wave_b = cos(wx * 0.11 + time_sec * 1.9 - persp_t * 68.0);
		float ripple_tex = vnoise(vec2(wx * 0.055 + time_sec * 0.4, persp_t * 28.0));
		float sheen = clamp(0.50 + 0.25 * wave_a + 0.15 * wave_b + 0.30 * (ripple_tex - 0.5), 0.0, 1.0);

		// Base horizon-to-foreground water reflection gradient.
		vec3 col = mix(sky_refl_col, deep_water_col, smoothstep(0.05, 0.88, depth_t));
		col = mix(col, sky_refl_col * (1.02 + 0.14 * sheen), (1.0 - smoothstep(0.0, 0.55, depth_t)) * 0.45);

		// Horizontal wave highlight ribbons catching sky glow.
		float ribbon = smoothstep(0.62, 0.94, sheen) * (0.20 + 0.32 * (1.0 - depth_t * 0.5));
		col += sky_refl_col * ribbon * 0.35;

		// Forge theme: simmer molten crust veins in the canal.
		if (is_forge > 0.5) {
			float veins = smoothstep(0.66, 0.92, vnoise(vec2(wx * 0.035 + time_sec * 0.35, persp_t * 16.0)));
			col += vec3(0.96, 0.42, 0.12) * veins * 0.65;
		}

		// Sample per-room bridge/pier layout mask along u = wx / room_w so foreground water
		// accurately casts dark pier reflections and bright arch-opening sky reflections!
		float wave_wobble = (wave_a * 2.5 + (ripple_tex - 0.5) * 4.5) * smoothstep(waterline_y, 468.0, wy);
		float mask_u = clamp((wx + wave_wobble) / max(room_w, 1.0), 0.0, 1.0);
		vec2 mask = texture(bridge_mask_tex, vec2(mask_u, 0.5)).rg;
		float has_bridge = mask.r;
		float is_pier = mask.g;

		float fg_t = smoothstep(waterline_y - 2.0, waterline_y + 10.0, wy);
		if (fg_t > 0.01 && has_bridge > 0.15) {
			// Dark inverted pier reflection below stone piers; lighter misty reflection under open arches.
			float pier_shadow_len = smoothstep(474.0, waterline_y, wy);
			float pier_refl_k = is_pier * pier_shadow_len * (0.72 + 0.28 * ripple_tex);
			col = mix(col, pier_refl_col, clamp(pier_refl_k * 0.78 * fg_t, 0.0, 0.80));

			// Brighter reflected horizon column directly under open arches.
			float under_arch = (1.0 - is_pier) * has_bridge * (0.55 + 0.45 * sheen);
			col += sky_refl_col * under_arch * fg_t * 0.22 * smoothstep(472.0, waterline_y + 4.0, wy);

			// Ambient contact shadow right where pier enters waterline.
			float contact_ao = exp(-pow((wy - waterline_y - 2.0) / 5.5, 2.0)) * is_pier;
			col *= (1.0 - contact_ao * 0.45);
		}

		// Raindrop elliptical ripple rings + subtle glint droplets.
		float r_active = mix(0.08, 0.92, rain_level);
		float rip1 = rain_ripple_layer(vec2(wx, wy), time_sec, 0.034, 1.3) * smoothstep(325.0, 440.0, wy);
		float rip2 = rain_ripple_layer(vec2(wx + 29.0, wy), time_sec * 1.12, 0.024, 7.9) * smoothstep(375.0, 466.0, wy);
		float rip_sum = clamp((rip1 * 0.85 + rip2 * 0.70) * r_active, 0.0, 0.75);
		col = mix(col, foam_col, clamp(rip_sum * (0.14 + 0.28 * rain_level), 0.0, 0.36));

		// Subtle drifting floating debris / leaf specks in foreground water.
		float leaf_n = vnoise(vec2(wx * 0.14 - time_sec * 0.65, wy * 0.62));
		float leaf_m = smoothstep(0.885, 0.94, leaf_n) * fg_t;
		col = mix(col, foam_col * 0.72, leaf_m * 0.45);

		COLOR = vec4(col * v_mod.rgb, top_fade * v_mod.a);
	}
}
