shader_type canvas_item;

// Biome-aware 2.5D stage foundation below the oblique walkway (wy = 323..482):
//   ground_mode == 0 : arched_viaduct       — open masonry/iron arches over canal / slag river
//   ground_mode == 1 : factory_subfloor     — solid riveted steel bulkheads, I-beam ribs & floor grates
//   ground_mode == 2 : earth_mound          — solid graveyard loam/roots or subterranean ossuary brick-earth
//   ground_mode == 3 : cathedral_foundation — solid gothic ashlar plinth with opaque carved blind niches
//   ground_mode == 4 : battlement_wall      — solid basalt fortress curtain wall with projecting buttresses

uniform float time_sec = 0.0;
uniform float cam_x = 320.0;
uniform float rain_level : hint_range(0.0, 1.0) = 0.0;
uniform float span_x0 = 0.0;
uniform float span_x1 = 1280.0;
uniform float pit_left = 0.0;
uniform float pit_right = 0.0;
uniform float slab_width = 34.0;
uniform float arch_start_x = 56.0;
uniform float arch_period = 224.0;
uniform float arch_count = 4.0;
uniform float arch_rx = 74.0;
uniform float arch_ry = 78.0;
uniform float soffit_depth = 11.0;
uniform float is_metal : hint_range(0.0, 1.0) = 0.0;
uniform float is_forge : hint_range(0.0, 1.0) = 0.0;
uniform int ground_mode = 0;
uniform float is_ossuary : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D surface_tex : repeat_enable, filter_linear_mipmap;
uniform float tex_blend : hint_range(0.0, 1.0) = 0.0;
uniform float tex_scale = 0.012;

uniform vec3 curb_col : source_color = vec3(0.46, 0.44, 0.38);
uniform vec3 masonry_col : source_color = vec3(0.20, 0.22, 0.21);
uniform vec3 moss_col : source_color = vec3(0.14, 0.20, 0.14);
uniform vec3 soffit_col : source_color = vec3(0.08, 0.10, 0.11);
uniform vec3 water_bounce_col : source_color = vec3(0.28, 0.42, 0.42);
uniform vec3 mortar_col : source_color = vec3(0.07, 0.08, 0.09);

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
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		s += a * vnoise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	float wx = v_world.x;
	float wy = v_world.y; // world y: 323 .. 482 (solid) or 323 .. 430 (viaduct)

	// Tapered fractured edge on broken spans next to open pits.
	float end_alpha = 1.0;
	float frac_y = clamp((wy - 323.0) / 107.0, 0.0, 1.0);
	if (pit_left > 0.5) {
		float d_l = wx - span_x0;
		float chip = 2.0 + 16.0 * frac_y * (0.45 + 0.55 * vnoise(vec2(wy * 0.12, span_x0)));
		end_alpha *= smoothstep(0.0, 1.8, d_l - chip);
	}
	if (pit_right > 0.5) {
		float d_r = span_x1 - wx;
		float chip = 2.0 + 16.0 * frac_y * (0.45 + 0.55 * vnoise(vec2(wy * 0.12, span_x1 + 3.0)));
		end_alpha *= smoothstep(0.0, 1.8, d_r - chip);
	}

	float n_coarse = fbm(vec2(wx * 0.045, wy * 0.045));
	float n_fine = vnoise(vec2(wx * 0.24, wy * 0.24));
	vec3 surface_tint = vec3(1.0);
	if (tex_blend > 0.01) {
		vec3 painted = texture(surface_tex, fract(vec2(wx * tex_scale, wy * tex_scale))).rgb;
		vec3 detail = clamp(0.58 + 2.15 * painted, vec3(0.56), vec3(1.48));
		surface_tint = mix(vec3(1.0), detail, tex_blend);
	}

	// =========================================================================
	// MODE 0: ARCHED VIADUCT (aqueduct, slag river iron bridge, furnace viaduct)
	// =========================================================================
	if (ground_mode == 0) {
		float wave_line = 424.5 + 1.4 * sin(wx * 0.07 - time_sec * 1.9) + 0.8 * cos(wx * 0.16 + time_sec * 2.4);
		float water_fade = 1.0 - smoothstep(wave_line - 1.5, wave_line + 1.5, wy);

		float arch_cut = 1.0;
		float in_soffit = 0.0;
		float extrados_ring = 0.0;
		float e_outer_min = 9.0;
		float arch_angle = 0.0;

		if (arch_count >= 0.5 && wy > 331.0) {
			float rel_x = wx - (span_x0 + arch_start_x);
			float idx = clamp(floor(rel_x / arch_period), 0.0, max(0.0, arch_count - 1.0));
			float cx = span_x0 + arch_start_x + (idx + 0.5) * arch_period;
			float cy = 428.0;
			vec2 p_rel = vec2((wx - cx) / max(arch_rx, 1.0), (wy - cy) / max(arch_ry, 1.0));
			float e_outer = length(p_rel);
			e_outer_min = e_outer;
			arch_angle = atan(-p_rel.y, p_rel.x);

			float cam_bias = clamp((cam_x - cx) * 0.038, -soffit_depth, soffit_depth);
			vec2 soffit_offset = vec2(cam_bias, soffit_depth * 0.62);
			vec2 p_inner = vec2((wx - cx - soffit_offset.x) / max(arch_rx - 2.0, 1.0),
					(wy - cy - soffit_offset.y) / max(arch_ry - 2.0, 1.0));
			float e_inner = length(p_inner);

			if (e_outer < 1.0 && wy < cy) {
				if (e_inner < 1.0) {
					arch_cut = smoothstep(0.975, 1.0, e_inner);
				} else {
					in_soffit = smoothstep(1.0, 0.975, e_outer) * smoothstep(0.985, 1.01, e_inner);
				}
			}
			extrados_ring = smoothstep(0.995, 1.02, e_outer) * (1.0 - smoothstep(1.13, 1.18, e_outer));
		}

		float alpha = end_alpha * water_fade * arch_cut;
		if (alpha <= 0.005) {
			COLOR = vec4(0.0);
		} else {
			float course_h = 15.0;
			float row = floor((wy - 332.0) / course_h);
			float row_v = fract((wy - 332.0) / course_h);
			float brick_w = 34.0 + 8.0 * hash12(vec2(row, 11.3));
			float brick_u = fract((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
			float brick_id = floor((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
			float brick_tone = hash12(vec2(brick_id, row + 4.7));

			float m_v = 1.0 - smoothstep(0.0, 0.08, min(row_v, 1.0 - row_v));
			float m_h = 1.0 - smoothstep(0.0, 0.045, min(brick_u, 1.0 - brick_u));
			float mortar = max(m_v, m_h);

			vec3 wall = masonry_col * (0.76 + 0.36 * brick_tone + 0.22 * (n_coarse - 0.5)) * surface_tint;
			wall = mix(wall, mortar_col, mortar * 0.72);

			if (extrados_ring > 0.01) {
				float rad_seg = fract(arch_angle * 5.4);
				float rad_seam = 1.0 - smoothstep(0.0, 0.09, min(rad_seg, 1.0 - rad_seg));
				float block_shade = hash12(vec2(floor(arch_angle * 5.4), 19.0));
				vec3 voussoir = mix(masonry_col * 1.18, curb_col * 0.72, 0.35 + 0.25 * block_shade) * surface_tint;
				voussoir = mix(voussoir, mortar_col, max(rad_seam, smoothstep(1.14, 1.18, e_outer_min) * 0.6));
				wall = mix(wall, voussoir, extrados_ring * 0.92);
			}

			if (arch_count >= 1.5 && wy > 346.0 && wy < 414.0 && e_outer_min > 1.16) {
				float dist_to_pier = abs(mod(wx - (span_x0 + arch_start_x), arch_period) - 0.0);
				dist_to_pier = min(dist_to_pier, arch_period - dist_to_pier);
				if (is_metal > 0.5) {
					float flange = smoothstep(14.0, 12.0, dist_to_pier) - smoothstep(6.0, 4.0, dist_to_pier);
					float rivet_y = smoothstep(0.84, 0.95, sin(wy * 0.75)) * smoothstep(10.0, 7.0, dist_to_pier);
					wall = mix(wall, curb_col * 0.85, clamp(flange * 0.45 + rivet_y * 0.35, 0.0, 0.65));
				} else {
					float niche_outer = smoothstep(20.0, 17.0, dist_to_pier) * smoothstep(350.0, 355.0, wy) * (1.0 - smoothstep(405.0, 412.0, wy));
					float niche_inner = smoothstep(13.0, 10.0, dist_to_pier) * smoothstep(358.0, 362.0, wy) * (1.0 - smoothstep(398.0, 405.0, wy));
					wall *= mix(1.0, 1.15, niche_outer * 0.6);
					wall *= mix(1.0, 0.78, niche_inner * 0.55);
				}
			}

			float moss_mask = smoothstep(0.46, 0.78, n_coarse) * smoothstep(334.0, 368.0, wy) * (1.0 - is_forge);
			wall = mix(wall, moss_col * (0.8 + 0.4 * n_fine), clamp(moss_mask * 0.72, 0.0, 0.72));

			float damp_band = smoothstep(392.0, 424.0, wy);
			wall *= mix(1.0, 0.44, damp_band * 0.78);

			float bounce_k = (smoothstep(388.0, 423.0, wy) * 0.55 + extrados_ring * 0.35) * (0.65 + 0.35 * sin(wx * 0.14 + time_sec * 2.1));
			wall += water_bounce_col * bounce_k * (is_forge > 0.5 ? 0.42 : 0.32);

			if (in_soffit > 0.01) {
				float vault_ribs = 0.82 + 0.18 * sin(arch_angle * 16.0);
				vec3 soffit = soffit_col * vault_ribs + water_bounce_col * ((is_forge > 0.5 ? 0.24 : 0.16) * smoothstep(340.0, 420.0, wy));
				wall = mix(wall, soffit, clamp(in_soffit, 0.0, 1.0));
			}

			float under_shadow = smoothstep(329.5, 332.0, wy) * (1.0 - smoothstep(332.5, 337.0, wy));
			wall *= mix(1.0, 0.36, under_shadow * 0.85);

			if (wy < 332.0) {
				float curb_f = clamp((wy - 323.0) / 8.5, 0.0, 1.0);
				float c_id = floor(wx / slab_width);
				float c_u = fract(wx / slab_width);
				float c_hash = hash12(vec2(c_id, 91.7));
				float c_joint = 1.0 - smoothstep(0.0, 0.055, min(c_u, 1.0 - c_u));
				vec3 curb = curb_col * (0.86 + 0.24 * c_hash + 0.14 * (n_fine - 0.5)) * surface_tint;
				curb *= mix(1.16, 0.62, pow(curb_f, 1.35));
				curb = mix(curb, mortar_col, c_joint * 0.72);
				float drip = (1.0 - smoothstep(0.0, 0.08, min(c_u, 1.0 - c_u))) * rain_level * 0.35;
				float curb_mask = 1.0 - smoothstep(330.0, 331.8, wy);
				wall = mix(wall * (1.0 - drip), curb, curb_mask);
			}

			float meniscus = exp(-pow((wy - wave_line + 1.2) / 1.8, 2.0));
			wall += water_bounce_col * meniscus * 0.22;
			COLOR = vec4(wall * v_mod.rgb, alpha * v_mod.a);
		}
	} else {
		// =========================================================================
		// SOLID GROUNDED FOUNDATIONS (Modes 1..4 — NO open arches, NO water holes!)
		// =========================================================================
		if (end_alpha <= 0.005) {
			COLOR = vec4(0.0);
		} else {
			float depth_t = clamp((wy - 331.0) / 138.0, 0.0, 1.0);
			vec3 wall = masonry_col * surface_tint;

			if (ground_mode == 1) {
				// MODE 1: FACTORY SUBFLOOR — solid riveted steel bulkhead, vertical I-beams & floor vents
				float bay_w = 112.0;
				float bay_u = fract(wx / bay_w);
				float bay_id = floor(wx / bay_w);
				float bay_dist = min(bay_u, 1.0 - bay_u) * bay_w;

				// Riveted bulkhead steel plates
				float plate_row = floor((wy - 332.0) / 36.0);
				float plate_v = fract((wy - 332.0) / 36.0);
				float p_seam = max(1.0 - smoothstep(0.0, 0.055, min(plate_v, 1.0 - plate_v)),
						1.0 - smoothstep(0.0, 2.4, bay_dist));
				float p_tone = hash12(vec2(bay_id, plate_row + 3.1));
				wall = masonry_col * (0.72 + 0.26 * p_tone + 0.16 * (n_coarse - 0.5)) * surface_tint;
				wall = mix(wall, mortar_col * 0.85, p_seam * 0.78);

				// Recessed shadowed iron floor drainage louver grille between I-beams (wy = 344..382)
				float in_bay_x = smoothstep(20.0, 24.0, bay_dist);
				float in_vent_y = smoothstep(344.0, 348.0, wy) * (1.0 - smoothstep(378.0, 383.0, wy));
				float vent_mask = in_bay_x * in_vent_y;
				if (vent_mask > 0.01) {
					float slats = smoothstep(0.28, 0.52, fract(wy * 0.22));
					vec3 vent_dark = soffit_col * mix(0.45, 1.15, slats) + water_bounce_col * 0.06;
					wall = mix(wall, vent_dark, vent_mask * 0.84);
				}

				// Horizontal structural riveted steel girder flange at wy = 386..398
				float girder_h = smoothstep(385.0, 387.0, wy) * (1.0 - smoothstep(396.0, 399.0, wy));
				float g_rivet = smoothstep(0.84, 0.96, sin(wx * 0.42)) * girder_h;
				wall = mix(wall, curb_col * 0.62 * surface_tint, girder_h * 0.68);
				wall += curb_col * g_rivet * 0.18;

				// Heavy vertical I-beam stanchions at bay edges (bay_dist < 10)
				float beam_body = 1.0 - smoothstep(8.0, 11.5, bay_dist);
				float beam_hilite = smoothstep(5.5, 7.5, bay_dist) * (1.0 - smoothstep(8.0, 10.5, bay_dist));
				float beam_rivets = smoothstep(0.84, 0.95, sin(wy * 0.55)) * (1.0 - smoothstep(3.5, 6.5, bay_dist));
				wall = mix(wall, masonry_col * 1.18 * surface_tint, beam_body * 0.65);
				wall += curb_col * (beam_hilite * 0.22 + beam_rivets * 0.16);

				// Subtle warm under-floor furnace ambient hint deep in lower steel bays
				wall += water_bounce_col * (0.07 * smoothstep(375.0, 445.0, wy) * (1.0 - beam_body));
				// Deep subfloor shadow fade toward bottom
				wall *= mix(1.0, 0.22, smoothstep(0.28, 0.96, depth_t));

			} else if (ground_mode == 2) {
				// MODE 2: EARTH MOUND — cemetery dark damp soil & roots (stage04b) OR subterranean ossuary brick-earth (branch01)
				float soil_border = 345.0 + 10.0 * fbm(vec2(wx * 0.055, 1.7));
				float in_soil = smoothstep(soil_border - 4.0, soil_border + 7.0, wy);

				// Upper retaining stone / brick border immediately beneath curb (wy = 331..soil_border)
				float row = floor((wy - 331.0) / 14.0);
				float row_v = fract((wy - 331.0) / 14.0);
				float bw = 32.0 + 10.0 * hash12(vec2(row, 8.2));
				float bu = fract((wx + mod(row, 2.0) * bw * 0.5) / bw);
				float b_tone = hash12(vec2(floor((wx + mod(row, 2.0) * bw * 0.5) / bw), row));
				float bm = max(1.0 - smoothstep(0.0, 0.09, min(row_v, 1.0 - row_v)),
						1.0 - smoothstep(0.0, 0.05, min(bu, 1.0 - bu)));
				vec3 retain = masonry_col * (0.76 + 0.34 * b_tone) * surface_tint;
				retain = mix(retain, mortar_col, bm * 0.76);

				// Deep earth strata + embedded dark rocks + subtle gnarled subterranean roots
				float strata = fbm(vec2(wx * 0.032, wy * 0.095));
				float clod = vnoise(vec2(wx * 0.18, wy * 0.16));
				float embedded_stone = smoothstep(0.68, 0.80, fbm(vec2(wx * 0.085 + 4.1, wy * 0.11 + 2.3)));
				float root_wave = abs(sin(wx * 0.055 + fbm(vec2(wx * 0.04, wy * 0.06)) * 5.2) + 0.15 * sin(wy * 0.09));
				float root_vein = (1.0 - smoothstep(0.02, 0.11, root_wave)) * smoothstep(344.0, 362.0, wy) * (1.0 - smoothstep(420.0, 456.0, wy));

				vec3 soil_base = (is_ossuary > 0.5)
						? mix(masonry_col * 0.62, soffit_col * 0.72, strata) * surface_tint
						: mix(vec3(0.095, 0.10, 0.095), vec3(0.045, 0.052, 0.058), strata);
				soil_base *= (0.78 + 0.40 * clod);
				soil_base = mix(soil_base, masonry_col * 0.82 * surface_tint, embedded_stone * (is_ossuary > 0.5 ? 0.72 : 0.45));
				soil_base = mix(soil_base, vec3(0.14, 0.12, 0.10), root_vein * (is_ossuary > 0.5 ? 0.16 : 0.42));

				// Damp moss tufts tucked along retaining wall transition
				float damp_moss = smoothstep(0.50, 0.78, n_coarse) * (1.0 - smoothstep(334.0, 360.0, wy));
				retain = mix(retain, moss_col * 0.9, damp_moss * 0.58);

				wall = mix(retain, soil_base, in_soil);
				wall *= mix(1.0, 0.24, smoothstep(0.24, 0.96, depth_t));

			} else if (ground_mode == 3) {
				// MODE 3: CATHEDRAL / BELLTOWER FOUNDATION — solid gothic ashlar stonework + opaque carved blind niches
				float course_h = 16.0;
				float row = floor((wy - 332.0) / course_h);
				float row_v = fract((wy - 332.0) / course_h);
				float brick_w = 38.0 + 8.0 * hash12(vec2(row, 13.7));
				float brick_u = fract((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
				float brick_id = floor((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
				float brick_tone = hash12(vec2(brick_id, row + 6.3));
				float mortar = max(1.0 - smoothstep(0.0, 0.075, min(row_v, 1.0 - row_v)),
						1.0 - smoothstep(0.0, 0.042, min(brick_u, 1.0 - brick_u)));

				wall = masonry_col * (0.78 + 0.34 * brick_tone + 0.18 * (n_coarse - 0.5)) * surface_tint;
				wall = mix(wall, mortar_col, mortar * 0.74);

				// Opaque carved blind pointed-arch niches spaced rhythmically along the solid crypt wall
				float bay_w = 112.0;
				float rel_x = mod(wx, bay_w) - bay_w * 0.5;
				float niche_w = 28.0;
				float niche_top = 348.0 + pow(abs(rel_x) / niche_w, 1.65) * 20.0;
				float in_niche = smoothstep(niche_w, niche_w - 3.0, abs(rel_x))
						* smoothstep(niche_top - 2.0, niche_top + 2.5, wy)
						* (1.0 - smoothstep(422.0, 427.0, wy));
				float niche_rim = (smoothstep(niche_w + 5.0, niche_w + 1.0, abs(rel_x)) - smoothstep(niche_w, niche_w - 3.0, abs(rel_x)))
						* smoothstep(niche_top - 4.0, niche_top + 2.0, wy)
						* (1.0 - smoothstep(424.0, 429.0, wy));
				wall = mix(wall, wall * 0.50, clamp(in_niche * 0.85, 0.0, 0.85));
				wall = mix(wall, curb_col * 0.74 * surface_tint, clamp(niche_rim * 0.55, 0.0, 0.55));

				// Vertical stone pilaster ribs separating blind bays
				float pil_dist = abs(abs(rel_x) - bay_w * 0.5);
				float pilaster = 1.0 - smoothstep(10.0, 14.0, pil_dist);
				wall = mix(wall, masonry_col * 1.16 * surface_tint, pilaster * 0.45);
				wall *= mix(1.0, 0.25, smoothstep(0.32, 0.96, depth_t));

			} else {
				// MODE 4: BATTLEMENT WALL — massive dark basalt fortress curtain wall with projecting buttresses
				float course_h = 18.0;
				float row = floor((wy - 333.0) / course_h);
				float row_v = fract((wy - 333.0) / course_h);
				float brick_w = 42.0 + 10.0 * hash12(vec2(row, 19.1));
				float brick_u = fract((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
				float brick_id = floor((wx + mod(row, 2.0) * brick_w * 0.5) / brick_w);
				float brick_tone = hash12(vec2(brick_id, row + 2.9));
				float mortar = max(1.0 - smoothstep(0.0, 0.07, min(row_v, 1.0 - row_v)),
						1.0 - smoothstep(0.0, 0.04, min(brick_u, 1.0 - brick_u)));

				wall = masonry_col * (0.74 + 0.34 * brick_tone + 0.20 * (n_coarse - 0.5)) * surface_tint;
				wall = mix(wall, mortar_col, mortar * 0.76);

				// Projecting fortress buttress piers every 160px + horizontal iron tie-band at wy = 368..376
				float butt_w = 160.0;
				float butt_d = abs(mod(wx + butt_w * 0.5, butt_w) - butt_w * 0.5);
				float buttress = 1.0 - smoothstep(18.0, 22.0, butt_d);
				float butt_edge = smoothstep(16.0, 19.0, butt_d) * (1.0 - smoothstep(19.5, 22.5, butt_d));
				wall = mix(wall, masonry_col * 1.18 * surface_tint, buttress * 0.55);
				wall += curb_col * butt_edge * 0.16;

				// Horizontal iron reinforcement strap with dark rivets across fortress wall
				float iron_band = smoothstep(366.0, 368.0, wy) * (1.0 - smoothstep(374.0, 376.5, wy));
				float band_riv = smoothstep(0.86, 0.96, sin(wx * 0.36)) * iron_band;
				wall = mix(wall, soffit_col * 1.45, iron_band * 0.72);
				wall += curb_col * band_riv * 0.18;

				// Dark shadowed narrow arrow/weep slits centered between buttresses
				float slit_d = abs(mod(wx, butt_w) - butt_w * 0.5);
				float weep = (1.0 - smoothstep(2.5, 4.5, slit_d))
						* smoothstep(388.0, 392.0, wy) * (1.0 - smoothstep(416.0, 420.0, wy));
				wall = mix(wall, soffit_col * 0.45, weep * 0.90);

				wall *= mix(1.0, 0.20, smoothstep(0.28, 0.96, depth_t));
			}

			// Shared crisp top front beveled coping curb (wy = 323..331) + contact AO shadow below (wy = 331..336)
			float under_shadow = smoothstep(329.5, 332.0, wy) * (1.0 - smoothstep(332.5, 338.0, wy));
			wall *= mix(1.0, 0.34, under_shadow * 0.88);

			if (wy < 332.0) {
				float curb_f = clamp((wy - 323.0) / 8.5, 0.0, 1.0);
				float c_id = floor(wx / slab_width);
				float c_u = fract(wx / slab_width);
				float c_hash = hash12(vec2(c_id, 91.7));
				float c_joint = 1.0 - smoothstep(0.0, 0.055, min(c_u, 1.0 - c_u));
				vec3 curb = curb_col * (0.86 + 0.24 * c_hash + 0.14 * (n_fine - 0.5)) * surface_tint;
				curb *= mix(1.16, 0.62, pow(curb_f, 1.35));
				curb = mix(curb, mortar_col, c_joint * 0.72);
				float drip = (1.0 - smoothstep(0.0, 0.08, min(c_u, 1.0 - c_u))) * rain_level * 0.35;
				float curb_mask = 1.0 - smoothstep(330.0, 331.8, wy);
				wall = mix(wall * (1.0 - drip), curb, curb_mask);
			}

			COLOR = vec4(wall * v_mod.rgb, end_alpha * v_mod.a);
		}
	}
}
