shader_type spatial;
render_mode unshaded;

uniform vec3 core_col : source_color = vec3(1.0, 0.44, 0.14);
uniform vec3 hot_col : source_color = vec3(1.0, 0.80, 0.36);
uniform vec3 edge_col : source_color = vec3(0.14, 0.035, 0.015);
uniform float stability = 0.0;
uniform float time_sec = 0.0;
uniform float phase = 0.0;
uniform float bars : hint_range(0.0, 14.0) = 5.0;
uniform float glow_energy : hint_range(0.0, 3.0) = 1.25;
uniform float arched : hint_range(0.0, 1.0) = 1.0;
uniform float subfloor : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 uv = UV;
	float flick = 0.86 + 0.09 * sin(time_sec * 4.1 + phase * 3.7)
		+ 0.05 * sin(time_sec * 10.7 + phase * 6.3 + uv.x * 5.0);

	flick = mix(flick, 0.88, stability);
	if (subfloor > 0.5) {
		// Soft moody low-rising slag-pit furnace radiance from below recessed subfloor pipes (no grid!)
		float up = smoothstep(0.05, 0.92, uv.y); // UV.y = 1 at bottom of QuadMesh, 0 at top
		float horiz = sin(clamp(uv.x, 0.0, 1.0) * PI);
		horiz = pow(max(horiz, 0.0), 0.75);
		float n = vnoise(vec2(uv.x * 4.5 + phase, uv.y * 3.0 + time_sec * 0.65));
		float heat = pow(up, 1.45) * horiz * (0.72 + 0.38 * n);
		vec3 col = mix(vec3(0.02, 0.018, 0.022), mix(edge_col, core_col, heat), clamp(heat * 1.35, 0.0, 1.0));
		col += hot_col * pow(heat, 3.2) * 0.55;
		ALBEDO = col * flick * glow_energy;
	} else {
		// Organic arched cast-iron smelter hearth: white-hot coal bed near bottom, smoky ember flames rising
		float inside = 1.0;
		if (arched > 0.5) {
			vec2 ap = vec2((uv.x - 0.5) * 2.0, (0.42 - uv.y) / 0.40);
			if (uv.y < 0.42) {
				float r = length(ap);
				inside = 1.0 - smoothstep(0.92, 1.0, r);
			}
			// Side frame bevels
			inside *= smoothstep(0.0, 0.06, uv.x) * smoothstep(0.0, 0.06, 1.0 - uv.x);
			inside *= smoothstep(0.0, 0.06, 1.0 - uv.y);
		}

		// Rising flame convection noise
		float flame_n = vnoise(vec2(uv.x * 6.0 + phase, uv.y * 5.0 + time_sec * 2.4)) * 0.65
			+ vnoise(vec2(uv.x * 13.0 - time_sec * 0.6, uv.y * 10.0 + time_sec * 4.1)) * 0.35;
		float coal_bed = smoothstep(0.32, 0.96, uv.y) * (0.75 + 0.25 * sin(uv.x * PI));
		float tongues = smoothstep(0.12, 0.85, uv.y + (flame_n - 0.5) * 0.36) * sin(clamp(uv.x, 0.0, 1.0) * PI);
		float heat = clamp(max(coal_bed * 1.15, tongues * 0.92), 0.0, 1.0);

		vec3 fire = mix(edge_col, core_col, smoothstep(0.08, 0.68, heat));
		fire = mix(fire, hot_col, smoothstep(0.62, 0.98, heat * (0.85 + 0.3 * flame_n)));
		fire *= flick * glow_energy;

		// Heavy vertical cast-iron grate bars only (authentic smelter firebox, no tile checkerboard!)
		if (bars > 0.5) {
			float bx = fract(uv.x * bars);
			float bar_open = smoothstep(0.09, 0.16, bx) * smoothstep(0.09, 0.16, 1.0 - bx);
			// Single iron cross-strap at lower third
			float strap = 1.0 - smoothstep(0.0, 0.028, abs(uv.y - 0.66));
			float iron_mask = clamp(1.0 - bar_open + strap, 0.0, 1.0);
			fire = mix(fire, vec3(0.035, 0.025, 0.025), iron_mask * 0.92);
		}

		ALBEDO = fire;
		ALPHA = inside;
	}
}
