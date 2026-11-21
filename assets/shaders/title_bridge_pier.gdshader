shader_type canvas_item;

// Hero bridge gothic caisson piers & rocky chasm abutments:
// Uses vertex varying v_modulate (never fragment COLOR, which is pre-multiplied by TEXTURE)
// so hand-painted dark iron, bronze rivets, gothic arches, and basalt masonry preserve
// full tonal richness while catching animated upward magma reflections & molten meniscus glow.

uniform float flow_time = 0.0;
uniform float heat_level : hint_range(0.0, 1.5) = 0.85;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.42, 0.14);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		// bridge_piers.png spans world x = 24..459 (435px), world y = 304..372 (68px).
		// Visible viewport bottom is world y = 360 -> UV.y = 56/68 = 0.824.
		// Magma basin sits across UV.x = 0.31 .. 0.94 (left rocky stairs UV.x < 0.28 stay dry).
		float in_magma = smoothstep(0.28, 0.37, UV.x) * (1.0 - smoothstep(0.92, 0.99, UV.x));
		float shore_kiss = smoothstep(0.23, 0.34, UV.x) * (1.0 - smoothstep(0.37, 0.44, UV.x));
		float h = clamp(heat_level, 0.0, 1.45);
		float heat_drive = smoothstep(0.06, 0.95, h);

		// Organic undulating molten waterline wave along the pier footings
		float wave = 0.016 * sin(UV.x * 42.0 - flow_time * 1.9)
				+ 0.009 * cos(UV.x * 88.0 + flow_time * 2.6);
		float shimmer = 0.78 + 0.22 * sin(UV.x * 26.0 - flow_time * 2.4 + UV.y * 9.0)
				+ 0.12 * cos(UV.x * 58.0 + flow_time * 3.1 - UV.y * 14.0);

		// 1. Subtle contact AO shadow right beneath the bridge's bottom I-beam flange (UV.y = 0.13..0.24)
		float top_ao = mix(0.76, 1.0, smoothstep(0.14, 0.27, UV.y));
		vec3 col = tex.rgb * 1.14 * top_ao;

		// 2. Subtle cool foundry skylight catch on upper dry rocky embankment / ironwork
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float facet = smoothstep(0.04, 0.32, luma);
		col += vec3(0.045, 0.060, 0.085) * (1.0 - in_magma * 0.65) * facet * (1.0 - smoothstep(0.25, 0.75, UV.y));

		// 3. Upward molten magma bounce illuminating lower basalt masonry, rivets & gothic arch ribs
		float bounce_grad = smoothstep(0.22, 0.80, UV.y);
		float bounce_arch = smoothstep(0.15, 0.50, UV.y) * (1.0 - smoothstep(0.55, 0.84, UV.y));
		vec3 magma_warm = mix(vec3(0.72, 0.18, 0.04), ember_tint * vec3(1.18, 0.60, 0.22), clamp(h, 0.0, 1.0));

		col += magma_warm * (0.36 * bounce_grad * bounce_grad + 0.12 * bounce_arch) * (0.42 + 0.72 * facet) * shimmer * in_magma * heat_drive;
		// Subtle warm cherry-orange lick along the right slope edge of the volcanic rocky bank
		col += magma_warm * 0.28 * smoothstep(0.52, 0.86, UV.y) * shore_kiss * shimmer * heat_drive;

		// 4. Incandescent molten waterline meniscus & liquid slag lap right where caissons enter the lava
		// Keep the glowing waterline rim clearly visible above FooterShade (UV.y ~ 0.72..0.79 -> world y = 353..358)
		float waterline = 0.742 + wave;
		float creep = smoothstep(waterline - 0.13, waterline + 0.04, UV.y) * in_magma;
		float meniscus = exp(-pow((UV.y - waterline) / 0.036, 2.0)) * in_magma;

		vec3 cherry_heat = vec3(0.92, 0.20, 0.03);
		vec3 gold_hot = mix(vec3(1.0, 0.46, 0.09), vec3(1.0, 0.85, 0.36), clamp(h * 0.85, 0.0, 1.0));
		// 峰值收敛：桥墩浸入熔河的那圈弯月高光收在 bloom 阈值下，只留暖色受光边。
		col = mix(col, col * 0.72 + cherry_heat * (0.42 + 0.28 * shimmer), clamp(creep * 0.56 * (0.14 + 0.86 * heat_drive), 0.0, 0.66));
		col += gold_hot * meniscus * (0.40 * shimmer * heat_drive) * (0.52 + 0.48 * facet);

		// Below the waterline rim, softly blend submerged slag edge into glowing magma tone
		float submerge = smoothstep(waterline + 0.012, waterline + 0.075, UV.y) * in_magma;
		vec3 submerge_lava = mix(vec3(0.20, 0.04, 0.015), gold_hot * 0.74, clamp(heat_drive * (0.52 + 0.48 * shimmer), 0.0, 1.0));
		col = mix(col, submerge_lava, clamp(submerge * 0.44 * (0.20 + 0.80 * heat_drive), 0.0, 0.55));

		COLOR = vec4(col * v_modulate.rgb, tex.a * v_modulate.a);
	}
}
