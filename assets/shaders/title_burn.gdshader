shader_type canvas_item;
// 退场字幕的"烧掉"：噪波阈值自下而上抬升，边界先白热后焦黑，
// 只作用于这一句墓志（Label 的 canvas item），不碰其它 UI。

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float edge : hint_range(0.01, 0.35) = 0.10;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float n = vnoise(UV * vec2(10.0, 26.0) + vec2(0.0, TIME * 0.35));
	// 自下而上烧：底部的阈值先到 1
	float biased = n * 0.72 + (1.0 - UV.y) * 0.28;
	float th = mix(0.0, 1.05, progress);
	float burned = smoothstep(th, th + 0.04, biased);
	float rim = smoothstep(th - edge, th, biased) * (1.0 - burned);
	vec3 ember = mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.92, 0.55), rim);
	vec3 col = tex.rgb * (1.0 - rim) + ember * rim * 1.35;
	float a = tex.a * burned;
	// 完全烧尽后不再残留
	a *= 1.0 - smoothstep(0.94, 1.0, progress);
	COLOR = vec4(col, a);
}
