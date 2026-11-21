shader_type canvas_item;

// Hero bridge lower steel truss & underside I-beam molten under-lighting:
// Uses vertex varying v_modulate (never fragment COLOR, which is pre-multiplied by TEXTURE)
// so the bridge keeps 100% of its rich hand-painted steel/bronze brushwork while its lower
// trusses and bottom flange catch animated warm reflections from the magma river below.

uniform float flow_time = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.85;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.42, 0.14);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		// Magma basin sits roughly across SCREEN_UV.x = 0.26..0.68 beneath the central span
		float basin = smoothstep(0.22, 0.32, SCREEN_UV.x) * (1.0 - smoothstep(0.64, 0.72, SCREEN_UV.x));
		// Apply ONLY to the lower girder/truss & bottom flange (UV.y = 0.54..1.0)
		float lower = smoothstep(0.54, 0.96, UV.y);
		float bottom_rim = smoothstep(0.87, 0.99, UV.y);

		float h = smoothstep(0.06, 1.0, clamp(heat_level, 0.0, 1.35));
		float wave = 0.80 + 0.20 * sin(SCREEN_UV.x * 34.0 - flow_time * 2.1 + UV.y * 8.0)
				+ 0.10 * cos(SCREEN_UV.x * 67.0 + flow_time * 2.9);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float metal_catch = 0.45 + 0.65 * smoothstep(0.06, 0.38, luma);
		vec3 warm_bounce = mix(vec3(0.75, 0.22, 0.06), ember_tint * vec3(1.15, 0.56, 0.20), clamp(heat_level, 0.0, 1.0));

		vec3 col = tex.rgb;
		col += warm_bounce * (0.18 * lower * lower + 0.20 * bottom_rim) * metal_catch * wave * basin * h;
		COLOR = vec4(col * v_modulate.rgb, tex.a * v_modulate.a);
	}
}
