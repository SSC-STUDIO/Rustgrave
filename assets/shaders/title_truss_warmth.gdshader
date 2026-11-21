shader_type canvas_item;

// 标题厅头顶桁架 / 屋架的「被吊灯烤暖」层：
// 十几盏吊灯亮起时，只靠五个小点光池照不到屋架，头顶所以是死黑的。
// 这里不新增 PointLight2D，只在屋架贴图上叠一层随亮灯数增强的暖色加法梯度：
//   warmth 0 = 全暗（冷厅 / 熄火），1 = 十四盏全亮；
// 越靠近屋架下缘（吊灯悬挂的那一排）越热，上缘只留一点点，峰值压在 bloom 阈值以下。
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.62, 0.30);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	// 只烤铁件（暗部留黑，不要给黑缝打暖光）
	float metal = smoothstep(0.05, 0.52, luma);
	// 下缘（UV.y = 1，靠近吊灯排）最热，往屋脊退到约 15%。
	float low = smoothstep(0.10, 1.0, UV.y);
	// 屋架整体压暗一档：老版本头顶比新版暗；亮度由下方吊灯排的暖色补回来（暖而不亮）。
	vec3 base = tex.rgb * COLOR.rgb * mix(0.76, 0.70, clamp(warmth, 0.0, 1.0));
	vec3 warm = ember_tint * warmth * (0.020 + 0.070 * low) * (0.30 + 0.70 * metal);
	COLOR = vec4(base + warm, tex.a * COLOR.a);
}
