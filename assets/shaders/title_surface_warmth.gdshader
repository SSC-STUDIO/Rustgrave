shader_type canvas_item;

// 近景铁件山体（MassLeft / MassRight）的「掠射暖光」：
// 主光在画面中央偏下，两侧近景不是被均匀提亮，而是靠近主光的边缘/下缘先被烤暖，
// 往里迅速衰减（旧版左菜单背后 warm_frac 11%，新版丢了）。
// 只作用在铁件自身的像素上（跟着 alpha 走），是材质受光，不是全屏暖雾。
uniform float heat : hint_range(0.0, 1.4) = 0.0;
uniform vec3 warm_tint : source_color = vec3(1.0, 0.52, 0.24);
// 主光在哪一侧：MassLeft 在右侧（1.0），MassRight 在左侧（0.0）。
uniform float light_on_right = 1.0;
uniform vec2 joint_fade = vec2(-1.0, 0.0);

varying vec4 item_tint;

void vertex() {
	item_tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a <= 0.004) {
		COLOR = vec4(0.0);
	} else {
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float near = light_on_right > 0.5 ? UV.x : (1.0 - UV.x);
		// 掠射：横向高次幂（只有靠主光那一侧亮），再加上下缘（熔池向上漫的暖光）。
		float w = pow(clamp(near, 0.0, 1.0), 2.4) * 0.90
				+ pow(clamp(UV.y, 0.0, 1.0), 2.6) * 0.45;
		w = clamp(w, 0.0, 1.0) * clamp(heat, 0.0, 1.4);
		// 暖色乘色：受光面 R 抬、B 压，保留锈铁的纹理与锈斑层次。
		vec3 tint = mix(vec3(1.0), vec3(1.22, 1.04, 0.82), clamp(w, 0.0, 1.0));
		vec3 col = tex.rgb * item_tint.rgb * tint;
		// 只加很薄的一层暖反光（暗铁也会被远处熔池烤到，但保持颗粒感，不铺成雾）。
		col += warm_tint * w * (0.015 + 0.035 * smoothstep(0.06, 0.45, luma));
		float joint = smoothstep(joint_fade.x, joint_fade.y, UV.x);
		COLOR = vec4(col, tex.a * item_tint.a * joint);
	}
}
