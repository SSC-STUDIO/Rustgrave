shader_type canvas_item;

uniform float furnace_heat : hint_range(0.0, 1.5) = 0.75;
uniform float shaft_level : hint_range(0.0, 1.5) = 0.85;
uniform float facing_sign = -1.0;
uniform vec2 logical_texel = vec2(0.015625, 0.0125);
uniform vec4 ember_tint : source_color = vec4(1.0, 0.48, 0.16, 1.0);
uniform vec4 shaft_tint : source_color = vec4(0.55, 0.76, 0.92, 1.0);

varying vec4 item_tint;

void vertex() {
	item_tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 px = logical_texel * 0.85;
		float a_right = texture(TEXTURE, UV + vec2(px.x * facing_sign, 0.0)).a;
		float a_top_left = texture(TEXTURE, UV + vec2(-px.x * facing_sign, -px.y)).a;
		float a_bottom = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float rim_furnace = smoothstep(0.05, 0.75, tex.a - a_right);
		float rim_sky = max(0.0, tex.a - a_top_left) * (1.0 - smoothstep(0.55, 0.92, UV.y));
		float rim_pit = max(0.0, tex.a - a_bottom) * smoothstep(0.55, 0.95, UV.y);
		float f_energy = clamp(furnace_heat, 0.0, 1.25);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float spec = mix(0.55, 1.0, smoothstep(0.15, 0.62, luma));

		vec3 lit = tex.rgb;
		lit += ember_tint.rgb * rim_furnace * f_energy * 0.36 * spec;
		lit += ember_tint.rgb * rim_pit * f_energy * 0.18;
		// 主光（铁水 / 熔池）从右下方漫上甲胄的暖色：下缘与受光面各加一点，
		// 让骑士读成「站在暖光里」，不是贴在黑桥上的剪影。峰值远低于 bloom 阈值。
		float body = smoothstep(0.0, 0.80, tex.a);
		float lower = smoothstep(0.30, 0.96, UV.y);
		float facing = 0.5 + 0.5 * facing_sign;
		lit += ember_tint.rgb * body * f_energy * (0.060 + 0.130 * lower) * (0.55 + 0.45 * facing);
		lit += shaft_tint.rgb * rim_sky * clamp(shaft_level, 0.0, 1.3) * 0.24 * spec;

		COLOR = vec4(lit * item_tint.rgb, tex.a * item_tint.a);
	}
}
