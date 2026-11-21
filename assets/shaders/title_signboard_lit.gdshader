shader_type canvas_item;
render_mode unshaded;

// Unified forged-metal signboard shader shared by BOTH the wrought-iron truss frame AND
// the riveted RUSTGRAVE relief letters so they light, glint, and breathe as ONE physical
// steel structure suspended over the forge hall.

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float trail : hint_range(0.02, 0.8) = 0.28;
uniform float slant : hint_range(0.0, 1.0) = 0.35;
uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.75;
uniform float shaft_level : hint_range(0.0, 1.5) = 0.85;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 board_uv_offset = vec2(0.0, 0.0);
uniform vec2 board_uv_scale = vec2(1.0, 1.0);
uniform vec3 ember_tint : source_color = vec3(1.0, 0.45, 0.16);
uniform vec3 shaft_tint : source_color = vec3(0.54, 0.74, 0.88);
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.90, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.72, 0.24, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 buv = UV * board_uv_scale + board_uv_offset;

	float edge_mask = 1.0;
	float forge_heat = 0.0;
	if (progress < 0.999) {
		float pos = UV.x + UV.y * slant;
		float front = progress * (1.0 + trail + slant);
		float behind = front - pos;
		edge_mask = smoothstep(0.0, 0.015, behind);
		forge_heat = clamp(1.0 - behind / trail, 0.0, 1.0);
	}

	if (edge_mask <= 0.001 || tex.a < 0.005) {
		COLOR = vec4(tex.rgb, 0.0);
	} else {
		vec3 c = tex.rgb * COLOR.rgb;
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float metal = smoothstep(0.10, 0.68, luma);

		// Unified flickering furnace firelight creeping up across lower girders & letter bevels.
		float flick = 0.84 + 0.16 * sin(time_sec * 8.4 + buv.x * 5.0) + 0.08 * sin(time_sec * 16.7 - buv.x * 9.0);
		float under = smoothstep(0.22, 0.98, buv.y);
		float furnace_bias = mix(0.72, 1.25, smoothstep(0.15, 0.90, buv.x));
		vec3 warm_bounce = ember_tint * vec3(1.18, 0.88, 0.58) * under * furnace_bias
				* clamp(heat_level, 0.0, 1.35) * flick * (0.14 + 0.30 * metal);

		// Cool cathedral skylight grazing the top girder and upper letter serifs.
		float sky_top = 1.0 - smoothstep(0.0, 0.58, buv.y);
		vec3 cool_rim = shaft_tint * sky_top * clamp(shaft_level, 0.0, 1.2) * (0.06 + 0.15 * metal);

		// Slow stately specular steel glint sweeping across BOTH frame & letters seamlessly.
		float sweep_pos = fract(time_sec * 0.135) * 2.4 - 0.7;
		float diag = buv.x + buv.y * 0.32;
		float glint_band = exp(-pow((diag - sweep_pos) / 0.065, 2.0));
		vec3 glint = mix(vec3(0.95, 0.86, 0.72), vec3(1.0, 0.82, 0.56), clamp(heat_level * 0.6, 0.0, 1.0))
				* glint_band * metal * 0.38;

		c += warm_bounce + cool_rim + glint;

		if (forge_heat > 0.001) {
			float ember_w = smoothstep(0.08, 0.55, forge_heat) * 0.94;
			float hot_w = smoothstep(0.56, 0.95, forge_heat);
			c = mix(c, ember.rgb * 1.25, ember_w);
			c = mix(c, hot.rgb * 1.45, hot_w);
		}

		if (flash_amount > 0.001) {
			c += vec3(1.0, 0.90, 0.68) * flash_amount * (0.45 + 0.55 * metal);
		}

		COLOR = vec4(c, tex.a * COLOR.a * edge_mask);
	}
}
