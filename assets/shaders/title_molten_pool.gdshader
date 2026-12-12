shader_type canvas_item;
render_mode unshaded;

// The original sheet supplies the bank silhouette and dark banks beyond the pit.
// Keep the new hot channel in the basin, independent of the scrolling highlights.
uniform sampler2D slag : source_color, filter_linear_mipmap, repeat_disable;
uniform float flow_time = 0.0;
uniform float heat = 0.0;
varying vec4 heat_tint;

void vertex() {
	heat_tint = COLOR;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.12) / 0.565, UV.y);
	float basin = smoothstep(0.0, 0.15, p.x) * (1.0 - smoothstep(0.88, 1.0, p.x));
	float wave = sin(p.x * 28.0 - flow_time * 1.7 + p.y * 6.0);
	p += vec2(0.003 * sin(p.y * 11.0 + flow_time), 0.014 * wave);
	vec3 iron = texture(slag, p).rgb;
	float depth = smoothstep(0.0, 0.48, UV.y);
	float shimmer = 1.0 + 0.09 * wave;
	float lit = smoothstep(0.0, 0.28, heat);
	vec3 cooled = dot(iron, vec3(0.30, 0.59, 0.11)) * vec3(0.047, 0.039, 0.048);
	vec3 hot = iron * (heat_tint.rgb + vec3(0.14, 0.10, 0.04) * (1.0 - heat));
	vec3 surface = mix(cooled, hot, lit) * mix(0.28, 1.0, depth) * shimmer;
	COLOR.rgb = mix(COLOR.rgb * 0.36, surface, basin);
}
