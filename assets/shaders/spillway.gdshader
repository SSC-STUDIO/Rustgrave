shader_type spatial;
render_mode cull_disabled;
uniform sampler2D foam : source_color, filter_linear_mipmap, repeat_enable;
uniform float seconds;
varying vec3 position;

void vertex() {
	position = VERTEX;
	VERTEX.z += 0.018 * sin(34.0 * VERTEX.x + 3.0 * seconds + 6.0 * VERTEX.y);
}

void fragment() {
	vec2 p = vec2(position.x, position.y + seconds * 1.9);
	float eddy = texture(foam, p * vec2(0.81, 0.40)).r;
	vec3 streak = texture(foam, p * vec2(2.9, 0.22) + vec2(eddy * 0.13, 0.0)).rgb;
	float froth = smoothstep(0.09, 0.44, streak.r + eddy * 0.28);
	ALBEDO = mix(vec3(0.029,0.070,0.069), vec3(0.108,0.19,0.217), froth);
	EMISSION = ALBEDO * 0.19;
	ROUGHNESS = 0.34;
	METALLIC = 0.05;
}
