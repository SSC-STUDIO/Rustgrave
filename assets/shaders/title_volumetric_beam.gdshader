shader_type canvas_item;
render_mode blend_add, unshaded;

// Volumetric cathedral skylight shaft: crepuscular sub-rays, swirling FBM dust,
// cloud-shadow breathing, and cool-to-warm furnace atmospheric scattering.

uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.75;
uniform float cloud_level : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.44, 0.14);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.04 + vec2(13.7, 7.1);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float ray_coord = UV.x - UV.y * 0.27;
		float ray_a = 0.5 + 0.5 * sin(ray_coord * 28.0 + time_sec * 0.24);
		float ray_b = 0.5 + 0.5 * sin(ray_coord * 52.0 - time_sec * 0.37 + 1.9);
		float ray_c = 0.5 + 0.5 * sin(ray_coord * 14.0 + time_sec * 0.14 + 0.7);
		float rays = 0.50 + 0.30 * pow(ray_a, 2.2) + 0.22 * pow(ray_b, 2.8) + 0.26 * ray_c;

		vec2 dust_uv = vec2(UV.x * 4.5 - time_sec * 0.045, UV.y * 5.2 - time_sec * 0.11);
		float smoke = fbm(dust_uv + vec2(fbm(dust_uv * 1.4 + time_sec * 0.05) * 0.45, 0.0));
		float dust_body = mix(0.65, 1.44, smoothstep(0.22, 0.82, smoke));

		float top_boost = mix(1.38, 0.80, smoothstep(0.05, 0.92, UV.y));
		float bottom_fade = 1.0 - smoothstep(0.76, 1.0, UV.y);

		vec3 cool_col = base.rgb * COLOR.rgb;
		float warm_mix = smoothstep(0.46, 0.95, UV.y) * clamp(heat_level * 0.58, 0.0, 0.65);
		vec3 col = mix(cool_col, ember_tint * 1.38 + cool_col * 0.45, warm_mix);

		float intensity = rays * dust_body * top_boost * (0.78 + 0.22 * cloud_level);
		COLOR = vec4(col * intensity, base.a * COLOR.a * bottom_fade * clamp(0.75 + 0.38 * rays, 0.0, 1.18));
	}
}
