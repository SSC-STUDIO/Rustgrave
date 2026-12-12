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
		// Sample towards the skylight in world space even when the sprite is mirrored.
		vec2 px = logical_texel * 0.95;
		float a_right = texture(TEXTURE, UV + vec2(px.x * facing_sign, 0.0)).a;
		vec4 upper = texture(TEXTURE, UV + vec2(-px.x * facing_sign, -px.y));
		float a_bottom = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float rim_furnace = smoothstep(0.05, 0.75, tex.a - a_right);
		float overhead = 1.0 - smoothstep(0.56, 0.96, UV.y);
		float rim_sky = max(0.0, tex.a - upper.a);
		float rim_pit = max(0.0, tex.a - a_bottom) * smoothstep(0.55, 0.95, UV.y);
		float f_energy = clamp(furnace_heat, 0.0, 1.25);

		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float spec = mix(0.55, 1.0, smoothstep(0.15, 0.62, luma));
		// Catch the high side of painted bevels inside the silhouette. Reuse the
		// rim tap, so dark recesses and transparent padding receive no fill.
		float upper_luma = dot(upper.rgb, vec3(0.299, 0.587, 0.114));
		float bevel = max(luma - upper_luma, 0.0) * upper.a;
		float sky = clamp(shaft_level, 0.0, 1.0) * overhead;
		float metal = 1.0 - smoothstep(0.04, 0.22, tex.r - tex.b);
		vec3 steel = mix(shaft_tint.rgb, vec3(0.63, 0.79, 0.94), 0.50);

		vec3 lit = tex.rgb;
		lit += ember_tint.rgb * rim_furnace * f_energy * 0.19 * spec;
		lit += ember_tint.rgb * rim_pit * f_energy * 0.08 * spec;
		lit += steel * sky * (0.72 * rim_sky * spec + metal * (1.85 * bevel + 1.18 * luma));

		COLOR = vec4(lit * item_tint.rgb, tex.a * item_tint.a);
	}
}
