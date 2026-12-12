shader_type canvas_item;
render_mode unshaded;

// Roaring blast-furnace mouth behind iron grating: advected FBM plasma inside fire core,
// crisp iron bars preserved with hot cherry-orange radiant edge bleed.
// 峰值收敛：老版本炉门是暗红炭火 + 橙金火舌，只有火焰芯允许轻度过 bloom；
// 炉门本体 / 炉栅不能整块白热（act3/act4 的「圣诞树」主因之一）。
//
// 噪声定标：炉口一帧在 1080p 世界栅格下只有约 180x198 屏幕像素（HD 贴图一帧 240x264，
// 约 0.75 屏幕像素 / 贴图像素）。老版本把噪声写死在 UV 空间（UV.x*110 再叠 4 个 2.08 倍频），
// 最高倍频单格不到 0.2 屏幕像素，混叠成方块 / 棋盘格。现在用 fwidth(UV) 求出「每屏幕像素
// 多少贴图像素」，噪声一律按屏幕像素定标，并按帧宽高比还原成等比；倍频超过「单格 < 3 屏幕
// 像素」的部分直接丢弃，不再采样后被屏幕像素混叠掉。分辨率变化时噪声跟着屏幕走，不再闪。

uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.85;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.42, 0.14);
// forge_mouth.png 的 hframes（一条带里横向排了几帧）；必须与 TitleWorld.MOUTH_FRAMES 一致。
uniform float hframes = 16.0;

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

// 带倍频上限的 FBM：超过 max_freq 的倍频直接丢弃。
float fbm(vec2 p, float max_freq) {
	float v = 0.0;
	float a = 0.54;
	float freq = 1.0;
	for (int i = 0; i < 4; i++) {
		if (freq > max_freq) {
			break;
		}
		v += a * vnoise(p);
		p = p * 2.08 + vec2(7.3, 19.1);
		a *= 0.48;
		freq *= 2.08;
	}
	return v;
}

void fragment() {
	vec4 orig = texture(TEXTURE, UV);
	float luma = dot(orig.rgb, vec3(0.30, 0.58, 0.12));
	float fire_mask = smoothstep(0.14, 0.38, luma);
	float active = smoothstep(0.18, 0.42, heat_level);

	// 帧内贴图像素坐标（x 归一到单帧 0..frame_w）。
	float frame_w = 1.0 / (TEXTURE_PIXEL_SIZE.x * hframes);
	vec2 texel = vec2(fract(UV.x * hframes) * frame_w, UV.y) / TEXTURE_PIXEL_SIZE;
	// 每屏幕像素多少贴图像素（fwidth 在帧边界两侧都连续，不受 fract 影响）。
	float texels_per_px = max(fwidth(UV.x) / TEXTURE_PIXEL_SIZE.x, 1e-6);
	vec2 screen_px = texel / texels_per_px;

	// 基础噪声单格 9 屏幕像素；只保留单格 >= 3 屏幕像素的倍频。
	float base_cell = 9.0;
	float max_freq = base_cell / 3.0;
	vec2 n_uv = vec2(screen_px.x / (frame_w / (1.0 / TEXTURE_PIXEL_SIZE.y)), screen_px.y) / base_cell;
	n_uv.y += time_sec * 3.8;
	float n1 = fbm(n_uv, max_freq);
	float n2 = fbm(n_uv * 2.1 - vec2(time_sec * 1.4, -time_sec * 2.2), max_freq);
	// 扰动量保持老版本的条带 UV 幅度（约 7 贴图像素），不再随噪声频率缩放。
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
