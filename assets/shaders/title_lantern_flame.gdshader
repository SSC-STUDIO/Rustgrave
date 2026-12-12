shader_type canvas_item;

// 吊灯冷暖两态：底图是「点亮」帧（有真实火光渐变），
// 冷态由这里把玻璃压回蓝灰铁艺。
//   lit_amount = 0 → 冷态（蓝玻璃、无火光）
//   lit_amount = 1 → 原图（火光与暖色玻璃）
//
// 遮罩用「暖色像素」本身，而不是固定椭圆：
// 灯有三格玻璃（中央 + 两侧），椭圆只能盖住中央一格，
// 会让两侧玻璃在冷态下仍留暖橙边。
uniform float lit_amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// 玻璃判据：点亮帧里玻璃是暖色（R 明显高于 B），铁艺是中性灰。
	float warmth = smoothstep(0.035, 0.18, COLOR.r - COLOR.b);
	// 火光核心比周围玻璃更亮更黄：冷态下要压掉，只留一点灯芯。
	float lum = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	float flame = smoothstep(0.62, 0.92, lum) * warmth;
	// 冷态玻璃：保留原有明暗结构，把色相压向蓝灰。
	vec3 cold_glass = min(lum, 0.62) * vec3(0.30, 0.46, 0.60);
	vec3 cold = mix(cold_glass, vec3(0.42, 0.50, 0.58), flame * 0.55);
	COLOR.rgb = mix(COLOR.rgb, cold, warmth * (1.0 - lit_amount));
}