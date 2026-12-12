shader_type spatial;
render_mode cull_back;

uniform vec3 deep_col : source_color = vec3(0.03, 0.06, 0.07);
uniform vec3 sky_refl_col : source_color = vec3(0.16, 0.28, 0.30);
uniform vec3 foam_col : source_color = vec3(0.50, 0.68, 0.70);
uniform float is_forge : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.07;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	// Bridge shadow occlusion directly beneath the walkway span (Z in -4.3 .. +1.1)
	float under_bridge = smoothstep(1.6, 0.7, xz.y) * smoothstep(-5.2, -3.8, xz.y);

	if (is_forge > 0.5) {
		// Convective molten slag river: dark cooled volcanic basalt crust plates + fiery glowing veins
		vec2 flow = vec2(xz.x * 0.42 - time_sec * 0.14, xz.y * 0.62);
		float n1 = fbm(flow);
		float n2 = fbm(flow * 2.3 + vec2(3.7, -time_sec * 0.10));
		float field = n1 * 0.62 + n2 * 0.44;
		float cracks = smoothstep(0.46, 0.76, field);
		float hot = smoothstep(0.68, 0.90, field);
		vec3 crust = deep_col * 0.55;
		vec3 magma = mix(sky_refl_col, foam_col, hot);
		float shadow_k = mix(1.0, 0.78, under_bridge);
		ALBEDO = mix(crust, magma * 0.45, cracks) * shadow_k;
		EMISSION = magma * (0.48 * cracks + 1.45 * hot) * shadow_k;
		ROUGHNESS = mix(0.92, 0.30, cracks);
		METALLIC = 0.08;
	} else {
		// Deep moody reflective subterranean canal / coastal water with crisp caustic ripples
		vec2 p1 = vec2(xz.x * 1.15 - time_sec * 0.42, xz.y * 1.9 + time_sec * 0.18);
		vec2 p2 = vec2(xz.x * 2.6 + time_sec * 0.28, xz.y * 4.2 - time_sec * 0.24);
		float w1 = fbm(p1);
		float w2 = vnoise(p2);
		float ripple = w1 * 0.62 + w2 * 0.38;

		// Perturb surface normal subtly for organic shimmering reflections
		float dx = vnoise(p1 + vec2(0.08, 0.0)) - w1;
		float dz = vnoise(p1 + vec2(0.0, 0.08)) - w1;
		NORMAL = normalize(NORMAL + vec3(dx * 0.65, 0.0, dz * 0.65));

		float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float fresnel = pow(1.0 - ndv, 3.2);
		float glint = smoothstep(0.66, 0.88, ripple) * (0.28 + 0.72 * fresnel);

		float bridge_dim = mix(1.0, 0.42, under_bridge);
		vec3 col = mix(deep_col * 0.72, sky_refl_col * 0.68, clamp(fresnel * 0.65 + ripple * 0.24, 0.0, 1.0));
		col = mix(col, foam_col * 0.78, glint * 0.42);
		col *= bridge_dim;

		ALBEDO = col;
		EMISSION = (sky_refl_col * (0.04 + 0.11 * fresnel) + foam_col * glint * 0.10) * bridge_dim;
		ROUGHNESS = mix(0.18, 0.42, ripple);
		METALLIC = 0.18;
	}
}
