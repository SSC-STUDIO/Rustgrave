shader_type canvas_item;
render_mode unshaded;

// Roaring blast-furnace mouth behind iron grating: advected FBM plasma inside fire core,
// crisp iron bars preserved with hot cherry-orange radiant edge bleed.
// 峰值收敛：老版本炉门是暗红炭火 + 橙金火舌，只有火焰芯允许轻度过 bloom；
// 炉门本体 / 炉栅不能整块白热（act3/act4 的「圣诞树」主因之一）。

uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.85;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.42, 0.14);

float hash21(vec2 p) {
	p = fract(p * vec2(234.12, 567.89));
	p += dot(p, p + 34.17);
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
	float a = 0.54;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.08 + vec2(7.3, 19.1);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	vec4 orig = texture(TEXTURE, UV);
	float luma = dot(orig.rgb, vec3(0.30, 0.58, 0.12));
	float fire_mask = smoothstep(0.14, 0.38, luma);
	float active = smoothstep(0.18, 0.42, heat_level);

	vec2 n_uv = vec2(UV.x * 110.0, UV.y * 12.0 + time_sec * 3.8);
	float n1 = fbm(n_uv);
	float n2 = fbm(n_uv * 2.1 - vec2(time_sec * 1.4, -time_sec * 2.2));
	vec2 warp = vec2((n1 - 0.5) * 0.0018, (n2 - 0.5) * 0.022) * fire_mask * active;
	vec4 warped = texture(TEXTURE, UV + warp);
	vec3 fire_rgb = mix(orig.rgb, warped.rgb, fire_mask * active * 0.72);

	float roar = 0.90 + 0.14 * sin(time_sec * 6.3 + n1 * 4.5) + 0.08 * sin(time_sec * 14.2 + UV.y * 12.0);
	float core_hot = smoothstep(0.56, 0.95, luma + (n2 - 0.45) * 0.30) * active;
	vec3 hdr_boost = mix(vec3(1.0), vec3(1.08, 0.92, 0.70) * roar, fire_mask * active * clamp(heat_level * 0.72, 0.0, 0.92));
	// 整体再压一档：act3/act4 的炉门是暗红炭火 + 橙金火舌，不能整块白热抢主光。
	vec3 plasma = fire_rgb * COLOR.rgb * hdr_boost * 0.82;
	plasma += vec3(1.0, 0.74, 0.40) * core_hot * 0.13 * clamp(heat_level, 0.0, 1.1);

	vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
	float neigh = max(
		max(dot(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb, vec3(0.35, 0.55, 0.1)),
			dot(texture(TEXTURE, UV - vec2(px.x, 0.0)).rgb, vec3(0.35, 0.55, 0.1))),
		max(dot(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb, vec3(0.35, 0.55, 0.1)),
			dot(texture(TEXTURE, UV - vec2(0.0, px.y)).rgb, vec3(0.35, 0.55, 0.1)))
	);
	float bar_rim = (1.0 - fire_mask) * smoothstep(0.24, 0.68, neigh) * active * clamp(heat_level, 0.0, 1.15);
	plasma += ember_tint * bar_rim * 0.42 * roar;

	COLOR = vec4(plasma, orig.a * COLOR.a);
}
