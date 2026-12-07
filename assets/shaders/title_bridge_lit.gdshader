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
		float basin = smoothstep(0.21, 0.33, SCREEN_UV.x) * (1.0 - smoothstep(0.62, 0.74, SCREEN_UV.x));
		float lower = smoothstep(0.57, 0.97, UV.y);
		float wave = 0.95 + 0.05 * sin(SCREEN_UV.x * 34.0 - flow_time * 1.8 + UV.y * 8.0);
		float luma = dot(tex.rgb, vec3(0.2126, 0.7152, 0.0722));
		float reflectance = 0.15 + 0.60 * smoothstep(0.025, 0.38, luma);
		vec3 bounce = mix(ember_tint, vec3(0.68, 0.48, 0.32), 0.32);
		vec3 col = tex.rgb + bounce * (0.16 * lower * lower) * basin * wave * reflectance * clamp(heat_level, 0.0, 1.0);
		COLOR = vec4(col * v_modulate.rgb, tex.a * v_modulate.a);
	}
}
