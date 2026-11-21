shader_type canvas_item;

// 标题大厅底部熔河（升级版）：
// - 透视景深压缩（近阔远窄的对流岩浆裂隙）；
// - 桥下真实投影压暗（消除旧版桥底浑浊橙雾带）；
// - 与新铸铁石墩（pier_u0 / pier_u1）的物理熔浆接触：
//   墩脚炽热弯月光环 + 顺流冷却矿渣尾迹 + 左岸玄武岩冷却结壳过渡。
render_mode unshaded;

uniform float flow_time = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 1.0;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.44, 0.14);
uniform vec2 basin_bounds = vec2(0.280, 0.740);
// 浸入熔河的两座主石墩 + 右侧炉壁支墩在 PitRiver UV.x 中的精确位置（世界 x = -32 + u * 704）
uniform float pier_u0 = 0.3293;
uniform float pier_u1 = 0.5642;
uniform float pier_v = 0.780;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

vec3 magma_blackbody(float h) {
	vec3 slag = vec3(0.045, 0.022, 0.024);
	vec3 cherry = vec3(0.50, 0.065, 0.018);
	vec3 orange = vec3(1.0, 0.35, 0.04) * mix(vec3(1.0), ember_tint * 1.42, 0.45);
	vec3 gold = vec3(1.0, 0.76, 0.19);
	vec3 white_hot = vec3(1.0, 0.95, 0.74);
	vec3 c = mix(slag, cherry, smoothstep(0.11, 0.33, h));
	c = mix(c, orange, smoothstep(0.31, 0.62, h));
	c = mix(c, gold, smoothstep(0.58, 0.88, h));
	c = mix(c, white_hot, smoothstep(0.84, 1.18, h));
	return c;
}

void fragment() {
	float tau = 6.28318530718;
	float phi = UV.x * tau;

	// 透视深度重映射（以屏幕中心 u=0.5 对称收束，避免斜向拉扯）：
	// 远岸（UV.y 小）岩浆裂隙更细密深远，前景（UV.y 大）裂隙更宽阔厚重。
	float persp_y = pow(clamp(UV.y, 0.001, 1.0), 1.32);
	float persp_x_scale = mix(1.30, 1.0, smoothstep(0.0, 0.82, UV.y));
	float persp_x = 0.5 + (UV.x - 0.5) * persp_x_scale;

	// 绕墩流场扰动：熔浆绕过两座浸没桥墩时产生微弱流线偏折。
	vec2 d0 = vec2((UV.x - pier_u0) * 18.0, (UV.y - pier_v) * 4.2);
	vec2 d1 = vec2((UV.x - pier_u1) * 18.0, (UV.y - pier_v) * 4.2);
	float r0 = length(d0);
	float r1 = length(d1);
	float wake_deflect = exp(-r0 * r0 * 1.4) * d0.y * 0.020 + exp(-r1 * r1 * 1.4) * d1.y * 0.020;

	float wx = 0.008 * sin(persp_y * 18.0 + flow_time * 1.25 + 1.6 * sin(phi * 3.0 - flow_time * 0.80))
			+ 0.004 * cos(phi * 7.0 + persp_y * 9.0 - flow_time * 1.65);
	float wy = 0.042 * cos(phi * 4.0 - flow_time * 1.0)
			+ 0.022 * sin(phi * 11.0 + persp_y * 6.0 + flow_time * 1.55)
			+ wake_deflect;

	vec2 uv_crust = vec2(
			fract(persp_x - flow_time * 0.014 + wx * 0.5),
			clamp(persp_y + wy * 0.28, 0.01, 0.99));
	vec2 uv_under = vec2(
			fract(persp_x - flow_time * 0.030 + 0.39 - wx * 0.80),
			clamp(persp_y - wy * 0.52, 0.01, 0.99));

	vec4 s_crust = texture(TEXTURE, uv_crust);
	vec4 s_under = texture(TEXTURE, uv_under);

	float lum1 = dot(s_crust.rgb, vec3(0.45, 0.42, 0.13));
	float lum2 = dot(s_under.rgb, vec3(0.45, 0.42, 0.13));

	// 熔岩河床边界：左岸紧贴玄武岩斜坡有机冷却结壳，右岸没入炉房深坑。
	float bank_warp = 0.020 * sin(UV.y * 17.0 + 0.8)
			+ 0.011 * cos(UV.y * 35.0 - 0.5)
			+ 0.016 * (lum2 - 0.25);
	float ux_shore = UV.x + bank_warp;
	float basin_cool = smoothstep(basin_bounds.x - 0.012, basin_bounds.x + 0.052, ux_shore)
			* (1.0 - smoothstep(basin_bounds.y - 0.055, basin_bounds.y + 0.015, ux_shore));
	float basin_alpha = smoothstep(basin_bounds.x - 0.018, basin_bounds.x + 0.028, ux_shore)
			* (1.0 - smoothstep(basin_bounds.y - 0.030, basin_bounds.y + 0.020, ux_shore));

	float surge = 0.5 + 0.5 * sin(phi * 5.0 - flow_time * 2.0 + persp_y * 10.0 + wy * 8.0);
	float ripple = 0.5 + 0.5 * cos(phi * 13.0 - flow_time * 3.0 - persp_y * 13.0);
	// 保持清晰玄武岩黑壳与炽热深裂隙对比：仅高亮脉络发白金，避免热态过曝发白。
	float fissure = smoothstep(0.24, 0.66, max(lum1, lum2 * 0.86) + 0.24 * lum1 * lum2);

	// 桥体与墩脚投下的深沉阴影：直接位于主桥底梁下方的深渊（UV.y < 0.42）保持暗沉对比，
	// 仅炽热岩浆裂隙微弱透亮，彻底取代过去浑浊发白的橙色雾带。
	float bridge_shadow = mix(0.26, 1.0, smoothstep(0.14, 0.56, UV.y));

	// 桥墩浸入熔河的炽热弯月环（环绕两座主石墩底部）：熔浆顶撞墩基处涌起亮红-金橙热浪。
	float collar0 = exp(-pow((r0 - 0.85) / 0.36, 2.0)) * smoothstep(0.45, 0.72, UV.y);
	float collar1 = exp(-pow((r1 - 0.85) / 0.36, 2.0)) * smoothstep(0.45, 0.72, UV.y);
	float pier_collar = clamp(collar0 + collar1, 0.0, 1.0);
	// 墩基内侧微暗接触影，让墩身真正"压进"河面
	float pier_ao = 1.0 - 0.46 * (exp(-r0 * r0 * 2.2) + exp(-r1 * r1 * 2.2));

	float heat_drive = clamp(heat_level, 0.0, 1.40) * mix(0.22, 1.0, basin_cool);
	float molten_h = clamp(
			(fissure * (0.72 + 0.24 * surge + 0.14 * ripple) + pier_collar * 0.30 * (0.72 + 0.28 * ripple))
			* mix(0.34, 1.04, clamp(heat_drive, 0.0, 1.15))
			* mix(0.60, 1.0, bridge_shadow),
			0.0, 1.14);

	// 粗糙暗玄武岩矿渣壳 + 下层熔浆透红
	vec3 basalt = s_crust.rgb * mix(0.24, 0.44, clamp(heat_drive, 0.0, 1.0)) * bridge_shadow * pier_ao;
	float rim_heat = smoothstep(0.14, 0.46, max(lum1, lum2 * 0.78)) * clamp(heat_drive + 0.08, 0.0, 1.0);
	basalt += vec3(0.44, 0.08, 0.015) * rim_heat * bridge_shadow;
	vec3 glowing = magma_blackbody(molten_h);

	float mask = smoothstep(0.18, 0.56, fissure + 0.10 * surge * clamp(heat_drive, 0.0, 1.0) + pier_collar * 0.24)
			* mix(0.35, 1.0, basin_cool);
	vec3 final_col = mix(basalt, glowing, clamp(mask * mix(0.55, 1.0, clamp(heat_drive * 1.08, 0.0, 1.0)), 0.0, 1.0));

	// 远岸深渊自然隐入暗黑玄武深影（彻底消除桥底发亮橙色横条）
	float shore_wave = 0.042 * sin(phi * 3.0 + 0.6)
			+ 0.024 * cos(phi * 7.0 - 1.1)
			+ 0.034 * (lum2 - 0.22);
	float edge_guard = smoothstep(0.0, 0.12, UV.y);
	float shore_blend = edge_guard * smoothstep(0.08, 0.44, UV.y + shore_wave) * basin_alpha;
	float deep_mist = (1.0 - smoothstep(0.06, 0.46, UV.y + shore_wave * 0.65)) * basin_cool;
	vec3 chasm_tint = mix(vec3(0.028, 0.018, 0.024), ember_tint * vec3(0.18, 0.065, 0.025), clamp(heat_drive * 0.70, 0.06, 0.85));
	final_col = mix(final_col, chasm_tint + glowing * (0.20 * mask), clamp(deep_mist * 0.88, 0.0, 0.90));

	COLOR = vec4(final_col * v_modulate.rgb, s_crust.a * v_modulate.a * shore_blend);
}
