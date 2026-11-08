shader_type canvas_item;
// 进关/退场的「熔铁幕」：一道炽热的渣口从一角（或中心）推过去，后面留下焦黑。
// 0 = 全透明，1 = 全盖住；band 是白热前缘，spark 是沿前缘迸的渣点。

uniform float progress : hint_range(0.0, 1.2) = 0.0;
uniform float style = 0.0;                 // 0 = 斜扫（进关） 1 = 从中心烧开（竞技场）
uniform vec4 charred : source_color = vec4(0.030, 0.018, 0.016, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.38, 0.08, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.66, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float d;
	if (style < 0.5) {
		d = (uv.x * 0.72 + uv.y * 0.28);
	} else {
		d = length(uv - vec2(0.5)) * 1.55;
	}
	float reach = progress * 1.5 - 0.22;
	float covered = step(d, reach);
	float band = smoothstep(0.16, 0.0, abs(d - reach));
	// 前缘不是一条平滑的线：噪声把白热带撕出缺口。
	float n = hash(floor(uv * vec2(160.0, 96.0)));
	float torn = smoothstep(0.42, 0.62, n);
	float edge = band * mix(0.55, 1.0, torn);
	vec3 col = mix(charred.rgb, ember.rgb, clamp(edge * 1.1, 0.0, 1.0));
	col = mix(col, hot.rgb, clamp(edge * edge * 1.6, 0.0, 1.0));
	float spark = step(0.988, hash(floor(uv * vec2(220.0, 140.0)) + vec2(progress * 7.0))) * edge;
	col = mix(col, hot.rgb, spark);
	float alpha = clamp(covered + edge * 0.95 + spark, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
