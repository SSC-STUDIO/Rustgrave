shader_type canvas_item;
render_mode blend_add, unshaded;

// Soft diagonal crepuscular sky/skylight rays drifting across distant mist and bridge arches.

uniform float time_sec = 0.0;
uniform float cam_x = 320.0;
uniform float strength : hint_range(0.0, 1.0) = 0.28;
uniform vec3 ray_col : source_color = vec3(0.72, 0.84, 0.90);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	if (strength <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		float drift_x = cam_x * 0.00022;
		float coord = UV.x + drift_x - UV.y * 0.48;
		float b1 = pow(0.5 + 0.5 * sin(coord * 17.0 + time_sec * 0.16), 2.4);
		float b2 = pow(0.5 + 0.5 * sin(coord * 31.0 - time_sec * 0.23 + 1.8), 3.0);
		float b3 = 0.5 + 0.5 * sin(coord * 8.5 + time_sec * 0.09);
		float beams = b1 * 0.48 + b2 * 0.34 + b3 * 0.25;

		float mist = vnoise(vec2((UV.x + drift_x) * 4.2, UV.y * 3.0 - time_sec * 0.05));
		float y_env = smoothstep(0.02, 0.24, UV.y) * (1.0 - smoothstep(0.58, 0.92, UV.y));
		float x_env = smoothstep(0.0, 0.28, UV.x) * (1.0 - smoothstep(0.68, 1.0, UV.x));
		float val = beams * (0.65 + 0.55 * mist) * y_env * x_env * strength;
		COLOR = vec4(ray_col * val, val);
	}
}
