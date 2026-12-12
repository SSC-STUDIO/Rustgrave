shader_type canvas_item;
render_mode unshaded;

// The mask affects the glass only. The controls above it keep their native
// raster and hit boxes, including at fractional window scales.
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform vec2 face_size;

void fragment() {
	vec2 p = (UV - 0.5) * face_size;
	vec2 q = abs(p) - (face_size * 0.5 - vec2(48.0));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 48.0;
	float mask = COLOR.a * (1.0 - smoothstep(-1.0, 0.5, d));
	// A single dim sweep on power-up. Text sits directly on the phosphor.
	float sweep = smoothstep(0.12, 1.0, power) * face_size.y * 0.5;
	float lit = 1.0 - smoothstep(sweep + 1.0, sweep + 3.0, abs(p.y));
	vec3 ink = mix(vec3(0.42, 0.59, 0.38), vec3(0.047, 0.094, 0.063), smoothstep(0.08, 0.34, power));
	COLOR = vec4(mix(vec3(0.012, 0.022, 0.022), ink, lit * smoothstep(0.0, 0.1, power)), mask);
}
