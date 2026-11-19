shader_type canvas_item;
render_mode unshaded;

// "Forged in" reveal for the title logo: a slanted front sweeps left to right; behind it
// the letters glow white-hot, cool through molten ember, and settle into metallic amber/rust.
// progress 0 = nothing visible, 1 = the plain logo.

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform float trail : hint_range(0.02, 0.8) = 0.28;
uniform float slant : hint_range(0.0, 1.0) = 0.35;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.76, 0.29, 1.0);

varying vec3 canvas_tint;

void vertex() {
	canvas_tint = COLOR.rgb;
}

void fragment() {
	if (progress < 1.0) {
		float behind = progress * (1.0 + trail + slant) - (UV.x + UV.y * slant);
		float heat = clamp(1.0 - behind / trail, 0.0, 1.0);
		float ember_w = smoothstep(0.08, 0.55, heat) * 0.92;
		float hot_w = smoothstep(0.58, 0.96, heat);
		COLOR.rgb = mix(COLOR.rgb, ember.rgb * canvas_tint, ember_w);
		COLOR.rgb = mix(COLOR.rgb, hot.rgb * canvas_tint, hot_w);
		COLOR.a *= smoothstep(0.0, 0.015, behind);
	}
	COLOR.rgb += hot.rgb * canvas_tint * flash_amount * 0.52;
}
