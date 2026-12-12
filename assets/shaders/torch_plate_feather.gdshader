shader_type canvas_item;

// Softly feathers the outer brick backing borders (including RuinPlate crown cuts up to UV.y ~ 0.25)
// while keeping the iron torch sconce & flame completely crisp at center.
void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float edge_x = smoothstep(0.02, 0.28, UV.x) * smoothstep(0.98, 0.72, UV.x);
	float edge_top = smoothstep(0.16, 0.36, UV.y);
	float edge_bot = smoothstep(0.99, 0.86, UV.y);
	// Radial torch halo focus centered around the sconce & flame (0.5, 0.56)
	vec2 d = (UV - vec2(0.5, 0.56)) * vec2(1.9, 1.35);
	float oval = 1.0 - smoothstep(0.42, 0.92, length(d));
	float mask = edge_x * edge_top * edge_bot * (0.45 + 0.55 * oval);
	float flame = clamp((tex.r - tex.b) * 1.5, 0.0, 1.0);
	float final_a = tex.a * clamp(mix(mask, 1.0, flame * 0.90), 0.0, 1.0);
	COLOR = vec4(tex.rgb, final_a);
}
