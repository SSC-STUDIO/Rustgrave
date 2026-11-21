shader_type canvas_item;
render_mode blend_add, unshaded;

// Volumetric rising thermal heat-shimmer filaments & incandescent fume veil:
// Pure additive shader (no hint_screen_texture / BackBufferCopy artifacts).
// Localizes softly over the open magma pouring bay, submerged caisson collars,
// furnace mouth, and lit bridge braziers. Zero effect in cold/snuff forge.
// 峰值收敛：热浪是空气，不是一层亮膜；同时给炉门右侧墙体 / 机械一层很淡的暖溢光。

uniform float time_sec = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.75;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;
uniform float brazier_l : hint_range(0.0, 1.5) = 0.0;
uniform float brazier_r : hint_range(0.0, 1.5) = 0.0;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.42, 0.14);
// 吊灯排的暖色空气也走这一层（整屏加法，不加节点）：
//   lantern_warmth  亮灯数驱动的头顶屋架 / 空气烤暖强度（只做薄薄一层光晕，不做暖雾）
uniform float lantern_warmth : hint_range(0.0, 0.5) = 0.0;
uniform vec3 lantern_tint : source_color = vec3(1.0, 0.64, 0.32);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

float ellipse_mask(vec2 uv, vec2 center, vec2 radii) {
	vec2 d = (uv - center) / radii;
	return smoothstep(1.0, 0.08, dot(d, d));
}

void fragment() {
	vec2 suv = SCREEN_UV;
	float h = smoothstep(0.14, 0.95, clamp(heat_level, 0.0, 1.35)) * mix(0.45, 1.0, motion_scale);

	// 1. Open magma pouring bay rising thermal filaments (world x ~ 215..360 -> suv.x ~ 0.34..0.56)
	float m_pit = smoothstep(0.82, 0.98, suv.y)
			* smoothstep(0.28, 0.36, suv.x) * (1.0 - smoothstep(0.60, 0.67, suv.x));
	// 2. Submerged magma caisson collars (world x ~ 200 & 365 -> suv.x ~ 0.312 & 0.570)
	float m_pier_l = ellipse_mask(suv, vec2(0.312, 0.965), vec2(0.048, 0.055));
	float m_pier_r = ellipse_mask(suv, vec2(0.570, 0.965), vec2(0.048, 0.055));
	// 3. Roaring furnace mouth thermal plume
	float m_furnace = ellipse_mask(suv, vec2(0.752, 0.645), vec2(0.078, 0.130)) * smoothstep(0.30, 0.70, heat_level);
	// 3b. 炉门对右侧墙体 / 机械的暖溢光：宽而淡，让墙接住炉门的光而不是让炉门孤零零白着。
	float m_spill = ellipse_mask(suv, vec2(0.756, 0.636), vec2(0.190, 0.230)) * smoothstep(0.26, 0.72, heat_level);
	// 4. Lit bridge braziers rising warm air plumes
	float m_bl = ellipse_mask(suv, vec2(0.425, 0.59), vec2(0.030, 0.075)) * clamp(brazier_l, 0.0, 1.1);
	float m_br = ellipse_mask(suv, vec2(0.625, 0.59), vec2(0.030, 0.075)) * clamp(brazier_r, 0.0, 1.1);

	float mask = clamp(m_pit * 0.58 + (m_pier_l + m_pier_r) * 0.46 + m_furnace * 0.40
			+ m_spill * 0.22 + (m_bl + m_br) * 0.34, 0.0, 1.0) * h;

	// 吊灯排的暖色梯度：亮灯越多，头顶屋架 / 吊链 / 吊灯周围空气越暖（不是只亮灯芯）。
	// 只做薄薄一层（强度压在 bloom 阈值下），大面的暖来自材质受光而不是全屏暖雾。
	vec2 lamp_d = (suv - vec2(0.500, 0.135)) / vec2(0.460, 0.150);
	float m_upper = exp(-dot(lamp_d, lamp_d) * 2.6)
			* smoothstep(0.06, 0.16, suv.x) * (1.0 - smoothstep(0.84, 0.94, suv.x));

	vec3 glow = vec3(0.0);
	if (mask > 0.004) {
		// Rising sinuous thermal shimmer waves
		vec2 p = vec2(suv.x * 26.0, suv.y * 14.0 + time_sec * 2.4 * mix(0.2, 1.0, motion_scale));
		float n1 = vnoise(p);
		float n2 = vnoise(p * 2.25 + vec2(3.7, time_sec * 1.8));
		float wisps = smoothstep(0.32, 0.88, n1 * 0.62 + n2 * 0.38);
		vec3 tint = mix(ember_tint, vec3(1.0, 0.68, 0.28), wisps * 0.42);
		glow += tint * (mask * wisps * 0.084);
	}
	glow += lantern_tint * (m_upper * clamp(lantern_warmth, 0.0, 0.5) * 0.06);
	COLOR = vec4(glow, max(glow.r, max(glow.g, glow.b)));
}
