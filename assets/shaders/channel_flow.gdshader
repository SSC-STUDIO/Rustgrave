shader_type canvas_item;
render_mode unshaded;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform bool pool;
uniform float seconds;
uniform float flow = 1.0;
uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * extent;
	float t = seconds * flow;
	vec2 scroll = vec2(-t * (pool ? 9.0 : 42.0), 0.0);
	float ripple = texture(grain, (p + scroll * 0.68) / vec2(124.0, 61.0)).r;
	vec2 drift = vec2(ripple * 0.23, ripple * 0.10 + 0.04 * sin(p.x * 0.09 + t * 1.9));
	float lace = texture(grain, (p + scroll) / vec2(87.0, 11.0) + drift).r;
	float fleck = smoothstep(0.57, 0.74, lace * 0.8 + ripple * 0.32);
	if (pool) {
		float depth = p.y - 0.7 * sin(p.x * 0.18 + t * 2.4) - 1.5 * ripple;
		float rim = 1.0 - smoothstep(0.4, 2.2, abs(depth));
		float film = exp(-max(0.0, depth) * 0.18);
		float edge_fade = smoothstep(0.0, 2.5, UV.y * extent.y) * smoothstep(0.0, 0.25, 1.0 - UV.y);
		vec3 ink = mix(vec3(0.025, 0.045, 0.045), vec3(0.08, 0.14, 0.10), ripple);
		ink += vec3(0.14, 0.22, 0.11) * (film * (0.20 + 0.75 * lace + 0.55 * fleck) + rim * 0.85);
		COLOR = vec4(ink, smoothstep(-1.4, 0.0, depth) * (0.48 + 0.26 * (film + rim)) * max(0.35, edge_fade));
	} else {
		float fade = smoothstep(0.0, 0.18, UV.x) * smoothstep(0.0, 0.18, 1.0-UV.x);
		fade *= smoothstep(0.0, 0.42, UV.y) * smoothstep(0.0, 0.20, 1.0-UV.y);
		float alpha = (0.13 + 0.36 * ripple + 0.58 * fleck) * fade;
		COLOR = vec4(mix(vec3(0.20,0.43,0.48), vec3(0.78,0.95,0.99), fleck), strength * alpha);
	}
}
