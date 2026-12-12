shader_type canvas_item;
// Real-time World-Layer Style Unification Post-Process (Part B).
// Combines four complementary stylistic layers exclusively over the world canvas (below HUD/UI):
//   1. Oriented Anisotropic Kuwahara filter (PPMagic / Acerola Post-Processing)
//   2. 32^3 horizontal-strip 3D LUT grading (godot-color-lut-shader)
//   3. Watercolor cold-press paper tooth + Sobel pigment edge pooling (WatercolorShader)
//   4. Luminance-aware analog film grain + 4x4 Bayer ordered color dither (Film_Grain / color-dither)

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D lut_tex : filter_linear, repeat_disable;

group_uniforms kuwahara;
uniform float kuwahara_mix : hint_range(0.0, 1.0) = 0.42;
uniform float kuwahara_radius : hint_range(1.0, 5.0) = 2.4;
uniform float kuwahara_sharpness : hint_range(1.0, 18.0) = 8.0;
uniform float anisotropy_strength : hint_range(0.0, 1.5) = 0.85;

group_uniforms watercolor_medium;
uniform float edge_pigment_strength : hint_range(0.0, 1.0) = 0.16;
uniform float paper_strength : hint_range(0.0, 0.25) = 0.036;
uniform float paper_scale : hint_range(0.25, 4.0) = 1.35;

group_uniforms film_lut_and_grain;
uniform float lut_amount : hint_range(0.0, 1.0) = 0.52;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.028;
uniform float grain_speed : hint_range(0.0, 30.0) = 0.0;
uniform float dither_strength : hint_range(0.0, 0.05) = 0.004;

float luma709(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float bayer4x4(vec2 frag_xy) {
	int x = int(mod(frag_xy.x, 4.0));
	int y = int(mod(frag_xy.y, 4.0));
	int idx = x + y * 4;
	float m[16] = float[16](
		0.0,  8.0,  2.0, 10.0,
		12.0, 4.0, 14.0,  6.0,
		3.0, 11.0,  1.0,  9.0,
		15.0, 7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

vec3 sample_lut_32(vec3 color_in) {
	vec3 c = clamp(color_in, vec3(0.0), vec3(1.0));
	float blue = c.b * 31.0;
	float b0 = floor(blue);
	float b1 = min(b0 + 1.0, 31.0);
	float fb = blue - b0;

	float v = (0.5 + c.g * 31.0) / 32.0;
	float u0 = (b0 * 32.0 + 0.5 + c.r * 31.0) / 1024.0;
	float u1 = (b1 * 32.0 + 0.5 + c.r * 31.0) / 1024.0;

	vec3 slice0 = textureLod(lut_tex, vec2(u0, v), 0.0).rgb;
	vec3 slice1 = textureLod(lut_tex, vec2(u1, v), 0.0).rgb;
	return mix(slice0, slice1, fb);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 center = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;

	// --- 1. Sobel gradients + smoothed structure tensor for Anisotropic Kuwahara & Watercolor Edge ---
	float tl = luma709(textureLod(screen_tex, SCREEN_UV + vec2(-px.x, -px.y), 0.0).rgb);
	float tc = luma709(textureLod(screen_tex, SCREEN_UV + vec2(0.0,   -px.y), 0.0).rgb);
	float tr = luma709(textureLod(screen_tex, SCREEN_UV + vec2( px.x, -px.y), 0.0).rgb);
	float ml = luma709(textureLod(screen_tex, SCREEN_UV + vec2(-px.x,  0.0),  0.0).rgb);
	float mr = luma709(textureLod(screen_tex, SCREEN_UV + vec2( px.x,  0.0),  0.0).rgb);
	float bl = luma709(textureLod(screen_tex, SCREEN_UV + vec2(-px.x,  px.y), 0.0).rgb);
	float bc = luma709(textureLod(screen_tex, SCREEN_UV + vec2(0.0,    px.y), 0.0).rgb);
	float br = luma709(textureLod(screen_tex, SCREEN_UV + vec2( px.x,  px.y), 0.0).rgb);

	float gx = (-tl - 2.0 * ml - bl + tr + 2.0 * mr + br) * 0.25;
	float gy = (-tl - 2.0 * tc - tr + bl + 2.0 * bc + br) * 0.25;
	float edge_mag = length(vec2(gx, gy));

	vec3 col = center;
	if (kuwahara_mix > 0.001) {
		// Structure tensor smoothed slightly using local neighbor gradient approximation
		float jxx = gx * gx;
		float jyy = gy * gy;
		float jxy = gx * gy;

		float trace = jxx + jyy;
		float diff = jxx - jyy;
		float disc = sqrt(max(diff * diff + 4.0 * jxy * jxy, 0.0));
		float lambda1 = 0.5 * (trace + disc);
		float lambda2 = 0.5 * (trace - disc);

		vec2 dir = vec2(-jxy, lambda1 - jxx);
		float dlen = length(dir);
		vec2 t = dlen > 1e-5 ? (dir / dlen) : vec2(1.0, 0.0);
		float aniso = trace > 1e-5 ? clamp((lambda1 - lambda2) / trace, 0.0, 1.0) : 0.0;
		aniso *= anisotropy_strength;

		float sx = kuwahara_radius * (1.0 + aniso);
		float sy = kuwahara_radius / (1.0 + aniso);
		mat2 rot = mat2(t, vec2(-t.y, t.x));

		vec3 kuw_num = vec3(0.0);
		float kuw_den = 0.0;
		const float STEP_ANGLE = 0.78539816339; // PI / 4 (8 sectors)

		for (int s = 0; s < 8; s++) {
			float ang0 = float(s) * STEP_ANGLE;
			float ang1 = ang0 + 0.34;
			vec2 u0 = vec2(cos(ang0), sin(ang0));
			vec2 u1 = vec2(cos(ang1), sin(ang1));

			vec3 s1 = textureLod(screen_tex, SCREEN_UV + (rot * (u0 * vec2(sx, sy) * 0.50)) * px, 0.0).rgb;
			vec3 s2 = textureLod(screen_tex, SCREEN_UV + (rot * (u0 * vec2(sx, sy) * 1.00)) * px, 0.0).rgb;
			vec3 s3 = textureLod(screen_tex, SCREEN_UV + (rot * (u1 * vec2(sx, sy) * 0.78)) * px, 0.0).rgb;

			vec3 mean_c = (center + s1 + s2 + s3) * 0.25;
			float c_l = luma709(center);
			float l1 = luma709(s1);
			float l2 = luma709(s2);
			float l3 = luma709(s3);
			float mean_l = (c_l + l1 + l2 + l3) * 0.25;
			float var = (
				(c_l - mean_l) * (c_l - mean_l) +
				(l1 - mean_l) * (l1 - mean_l) +
				(l2 - mean_l) * (l2 - mean_l) +
				(l3 - mean_l) * (l3 - mean_l)
			) * 0.25;

			float w = 1.0 / (1.0 + pow(var * 64.0 * kuwahara_sharpness, 2.0));
			kuw_num += mean_c * w;
			kuw_den += w;
		}
		vec3 kuw_col = kuw_num / max(kuw_den, 1e-5);
		// Slightly preserve delicate high-detail foreground edges so silhouettes stay crisp
		float detail_guard = smoothstep(0.06, 0.26, edge_mag) * 0.28;
		col = mix(center, kuw_col, kuwahara_mix * (1.0 - detail_guard));
	}

	// --- 2. Watercolor Edge Pigment Pooling (subtle iron-umber pooling at painted stroke rims) ---
	if (edge_pigment_strength > 0.001) {
		float pool = smoothstep(0.025, 0.14, edge_mag) * (1.0 - smoothstep(0.18, 0.45, edge_mag));
		col *= vec3(1.0) - edge_pigment_strength * pool * vec3(0.14, 0.17, 0.20);
	}

	// --- 3. 3D LUT Color Grading (hardware trilinear via strip LUT texture) ---
	if (lut_amount > 0.001) {
		vec3 graded = sample_lut_32(col);
		col = mix(col, graded, lut_amount);
	}

	// --- 4. Watercolor Cold-Press Paper Tooth + Film Grain + Ordered Dither ---
	float luma_cur = luma709(col);
	float mid_mask = clamp(1.0 - abs(luma_cur * 2.0 - 1.0) * 0.72, 0.18, 1.0);

	if (paper_strength > 0.0005) {
		vec2 p_uv = FRAGCOORD.xy / (paper_scale * 2.6);
		float n_coarse = value_noise(p_uv * 0.42);
		float n_fine = value_noise(p_uv * 1.85);
		float weave = sin(FRAGCOORD.x * 0.75) * sin(FRAGCOORD.y * 0.75) * 0.15;
		float paper = (n_coarse * 0.55 + n_fine * 0.45 - 0.5) + weave * 0.25;
		col += vec3(paper * paper_strength * mid_mask);
	}

	if (grain_strength > 0.0005) {
		float t_phase = grain_speed > 0.0 ? floor(TIME * grain_speed) * 0.173 : 0.0;
		float grain = (hash12(FRAGCOORD.xy + vec2(t_phase * 17.1, t_phase * 31.7)) - 0.5);
		col += vec3(grain * grain_strength * mid_mask);
	}

	if (dither_strength > 0.0001) {
		col += vec3(bayer4x4(FRAGCOORD.xy) * dither_strength);
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
