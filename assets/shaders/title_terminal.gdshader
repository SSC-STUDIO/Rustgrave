shader_type canvas_item;
render_mode unshaded;

// The mask affects the glass only. The controls above it keep their native
// raster and hit boxes, including at fractional window scales.
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform bool overlay = false;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(908.0, 548.0);
	vec2 q = abs(p) - vec2(406.0, 226.0);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 48.0;
	float mask = COLOR.a * (1.0 - smoothstep(-1.0, 0.5, d));
	vec2 unit = p / vec2(454.0, 274.0);
	float edge = pow(max(abs(unit.x), abs(unit.y)), 5.0);
	float open = smoothstep(0.10, 1.0, power);
	float beam = 1.0 - smoothstep(1.0 + open * 274.0, 4.0 + open * 298.0, abs(p.y));
	float line = exp(-abs(p.y) * 0.26) * (1.0 - smoothstep(0.18, 0.57, power));
	if (!overlay) {
		vec3 phosphor = mix(vec3(0.038, 0.148, 0.121), vec3(0.011, 0.050, 0.049), clamp(dot(unit, unit) * 0.54, 0.0, 1.0));
		vec3 ignition = (line + 0.12 * (1.0 - open)) * vec3(0.45, 1.0, 0.68);
		COLOR = vec4(vec3(0.012,0.022,0.022) + beam * (phosphor + ignition) * smoothstep(0.0, 0.1, power), mask);
	} else {
		float scan = 0.032 * (1.0 + cos(p.y * 2.0944 + unit.x * unit.x * 3.0));
		float curve = UV.y + 0.14 * UV.x + 0.20 * unit.x * unit.x;
		float glare = (1.0 - smoothstep(0.13, 0.32, curve)) * 0.055;
		float reflection = exp(-abs(d + 5.5) * 0.43) * (0.045 + 0.11 * (1.0 - UV.y));
		COLOR = vec4(mix(vec3(0.01,0.02,0.02),vec3(0.6,0.9,0.85),clamp((glare+reflection)*10.0,0.0,1.0)),
			(scan + glare + reflection + edge * 0.07) * mask);
	}
}
