shader_type canvas_item;

// Oblique 2.5D walkable deck surface + front bevel lip.
// Maps a shallow 21px band (y = 304..325, player feet at y = 320 -> UV.y ~ 0.76)
// into a foreshortened ground plane with perspective paver seams, puddles, and moss trim.

uniform float time_sec = 0.0;
uniform float cam_x = 320.0;
uniform float rain_level : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.35;
uniform float slab_width = 34.0;
uniform float span_x0 = 0.0;
uniform float span_x1 = 1280.0;
uniform float pit_left = 0.0;
uniform float pit_right = 0.0;
uniform float is_metal : hint_range(0.0, 1.0) = 0.0;
uniform float is_outdoors : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D surface_tex : repeat_enable, filter_linear_mipmap;
uniform float tex_blend : hint_range(0.0, 1.0) = 0.0;
uniform float tex_scale = 0.012;

uniform vec3 top_stone_col : source_color = vec3(0.45, 0.44, 0.39);
uniform vec3 stone_var_col : source_color = vec3(0.36, 0.38, 0.34);
uniform vec3 bevel_rim_col : source_color = vec3(0.60, 0.58, 0.50);
uniform vec3 grout_col : source_color = vec3(0.14, 0.16, 0.17);
uniform vec3 sky_refl_col : source_color = vec3(0.56, 0.68, 0.72);
uniform vec3 grass_col : source_color = vec3(0.24, 0.32, 0.22);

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
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float wx = v_world.x;
	float v = UV.y;

	// Subtle perspective convergence of slab joints toward horizontal screen center.
	float depth_k = clamp((v - 0.12) / 0.88, 0.0, 1.0);
	float persp_shift = (wx - cam_x) * (1.0 - depth_k) * 0.028;
	float px = wx + persp_shift;

	// Irregular natural stone edge at the rear curb (v = 0.0 .. 0.14) and broken pit ends.
	float back_noise = vnoise(vec2(wx * 0.16, 3.1));
	float tuft_wave = vnoise(vec2(wx * 0.42, 7.7));
	float rear_cutoff = 0.12 - 0.055 * back_noise;
	if (is_outdoors > 0.5 && tuft_wave > 0.58) {
		rear_cutoff -= (tuft_wave - 0.58) * 0.19;
	}

	float end_mask = 1.0;
	if (pit_left > 0.5) {
		float d_left = wx - span_x0;
		float jagged = 4.0 + 7.5 * vnoise(vec2(v * 6.0, span_x0 * 0.1));
		end_mask *= smoothstep(0.0, 2.2, d_left - jagged * (1.0 - v * 0.65));
	}
	if (pit_right > 0.5) {
		float d_right = span_x1 - wx;
		float jagged = 4.0 + 7.5 * vnoise(vec2(v * 6.0, span_x1 * 0.1 + 5.0));
		end_mask *= smoothstep(0.0, 2.2, d_right - jagged * (1.0 - v * 0.65));
	}

	float top_alpha = smoothstep(rear_cutoff - 0.04, rear_cutoff + 0.05, v) * end_mask;
	if (top_alpha <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		// Two staggered foreshortened paver rows across the oblique deck.
		float row_v = smoothstep(0.10, 0.90, v);
		float row_idx = row_v < 0.44 ? 0.0 : 1.0;
		float row_offset = row_idx * slab_width * 0.5;
		float cell_f = (px + row_offset) / slab_width;
		float cell_id = floor(cell_f);
		float cell_u = fract(cell_f);

		// Small organic jitter on each paver seam width and tint.
		float id_hash = hash12(vec2(cell_id, row_idx * 17.3 + 2.1));
		float seam_x = (is_metal > 0.5) ? 0.042 : 0.055;
		float v_seam_dist = min(cell_u, 1.0 - cell_u);
		float h_seam_dist = abs(row_v - 0.44);
		float joint_mask = 1.0 - smoothstep(0.0, seam_x, v_seam_dist);
		float mid_joint = 1.0 - smoothstep(0.0, 0.075, h_seam_dist);
		float mortar = clamp(max(joint_mask, mid_joint * 0.85), 0.0, 1.0);

		float stone_tex = fbm(vec2(px * 0.11, row_v * 5.0 + id_hash * 8.0));
		vec3 base = mix(top_stone_col, stone_var_col, id_hash * 0.65 + stone_tex * 0.35);

		// Metal grate striations for factory/foundry biomes.
		if (is_metal > 0.5) {
			float grate = smoothstep(0.65, 0.92, sin(px * 0.95));
			float rivet = smoothstep(0.88, 0.96, vnoise(vec2(cell_u * 8.0, row_v * 6.0)));
			base *= mix(0.88, 1.08, grate);
			base += bevel_rim_col * rivet * 0.14;
		} else {
			// Fine sandstone pits & damp weathering variation.
			base *= 0.88 + 0.24 * stone_tex;
		}
		if (tex_blend > 0.01) {
			vec3 painted = texture(surface_tex, vec2(px * tex_scale, v * 0.45)).rgb;
			vec3 detail = clamp(0.62 + 2.0 * painted, vec3(0.62), vec3(1.45));
			base = mix(base, base * detail, tex_blend);
		}

		// Perspective shadow gradient: slightly darker near rear moss edge, brighter toward front bevel.
		float rear_ao = smoothstep(0.08, 0.36, v);
		base *= mix(0.62, 1.04, rear_ao);

		// Rear curb grass / moss fringe for outdoor biomes.
		if (is_outdoors > 0.5) {
			float moss_patch = smoothstep(0.45, 0.78, fbm(vec2(wx * 0.06, 9.0))) * (1.0 - smoothstep(0.10, 0.34, v));
			base = mix(base, grass_col * (0.85 + 0.35 * tuft_wave), clamp(moss_patch * 0.85, 0.0, 0.85));
		}

		// Mortar groove darkening + faint sunlit edge along right/front paver lip.
		float edge_lip = smoothstep(0.05, 0.11, v_seam_dist) * (1.0 - smoothstep(0.11, 0.18, v_seam_dist));
		base += bevel_rim_col * edge_lip * 0.10 * (1.0 - mortar);
		base = mix(base, grout_col, mortar * 0.78);

		// Rain puddles & wet specular sky sheen across horizontal pavers.
		float rain_wet = clamp(max(wetness, rain_level * 0.95), 0.0, 1.0);
		float puddle_field = fbm(vec2(wx * 0.025 + 3.1, v * 3.8));
		float puddle_mask = smoothstep(0.56 - rain_wet * 0.24, 0.78 - rain_wet * 0.16, puddle_field)
				* smoothstep(0.18, 0.35, v) * (1.0 - smoothstep(0.82, 0.95, v));
		float spec_ripple = 0.82 + 0.18 * sin(wx * 0.35 + time_sec * 4.5 + v * 12.0);
		if (rain_level > 0.04) {
			float drop_cell = hash12(floor(vec2(wx * 0.22, time_sec * 4.0)));
			float glint = smoothstep(0.92, 0.99, drop_cell) * rain_level;
			spec_ripple += glint * 0.55;
		}
		// Puddle darkens diffuse slightly while mirroring bright misty sky horizon.
		base = mix(base, base * 0.55 + sky_refl_col * (0.48 * spec_ripple), clamp(puddle_mask * (0.28 + 0.58 * rain_wet), 0.0, 0.82));

		// Damp ambient gloss even between puddles during rain.
		base += sky_refl_col * (0.06 + 0.12 * stone_tex) * rain_wet * (1.0 - mortar) * smoothstep(0.22, 0.75, v);

		// Crisp bright front-edge bevel right where the top plane folds into the front curb (v = 0.86..1.0).
		float front_bevel = smoothstep(0.84, 0.94, v) * (1.0 - smoothstep(0.96, 1.0, v));
		base = mix(base, bevel_rim_col * (1.05 - 0.30 * mortar), clamp(front_bevel * 0.72, 0.0, 0.72));

		COLOR = vec4(base * v_mod.rgb, top_alpha * v_mod.a);
	}
}
