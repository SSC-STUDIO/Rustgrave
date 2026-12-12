shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float flash_scale : hint_range(0.0, 1.0) = 1.0;
uniform bool overlay = false;
uniform vec2 face_size;
uniform float curvature;
uniform vec4 unlit_glass : source_color = vec4(0.016, 0.031, 0.027, 1.0);
uniform vec4 phosphor : source_color = vec4(0.058, 0.118, 0.079, 1.0);
uniform vec4 scan_light : source_color = vec4(0.32, 0.68, 0.46, 1.0);
uniform vec4 reflection : source_color = vec4(0.32, 0.45, 0.41, 1.0);

void fragment() {
	vec2 unit = UV * 2.0 - 1.0;
	// Bow the screen outline and the raster along the same surface.
	vec2 raster = unit * (1.0 + curvature * unit.yx * unit.yx);
	vec2 half_face = face_size * 0.5;
	vec2 p = raster * half_face;
	vec2 q = abs(p) - (half_face - vec2(48.0));
	float edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 48.0;
	float aa = max(fwidth(edge) * 0.5, 0.7);
	float mask = COLOR.a * (1.0 - smoothstep(-aa, aa, edge));
	float rim = smoothstep(0.0, 26.0, -edge);
	float center = 1.0 - smoothstep(0.0, 1.52, dot(unit, unit));
	float opened = smoothstep(0.12, 0.86, power) * half_face.y;
	float field = (1.0 - smoothstep(opened, opened + 3.0, abs(p.y))) * smoothstep(0.02, 0.12, power);

	if (!overlay) {
		vec3 glass = unlit_glass.rgb * mix(0.65, 1.0, rim);
		vec3 lit_glass = phosphor.rgb * mix(0.48, 1.12, center) * mix(0.25, 1.0, rim);
		float ignition = exp(-0.32 * abs(p.y)) * (1.0 - smoothstep(0.14, 0.50, power)) * field;
		vec3 tube = mix(glass, lit_glass, field) + scan_light.rgb * ignition * 0.38 * flash_scale;
		COLOR = vec4(tube * mask, mask);
	} else {
		// Filter the line pitch when the tube is small on screen.
		float line = p.y / 3.6;
		float resolved = 1.0 - smoothstep(0.30, 0.56, fwidth(line));
		float gaps = (0.5 - 0.5 * cos(TAU * line)) * resolved * field;
		float scan_y = mix(-1.13, 1.20, fract(TIME / 3.3)) * half_face.y;
		float distance_to_beam = p.y - scan_y;
		float beam = exp(-0.48 * abs(distance_to_beam));
		float trail = exp(min(distance_to_beam, 0.0) / 12.0)
				* (1.0 - smoothstep(-1.5, 1.0, distance_to_beam));
		float sweep = (0.30 * beam + 0.14 * trail) * rim * field
				* smoothstep(0.48, 0.95, power) * flash_scale;

		vec2 glint = unit - vec2(-0.46, -0.64);
		glint.y += 0.24 * glint.x + 0.27 * glint.x * glint.x;
		glint /= vec2(0.66, 0.17);
		float sheen = exp(-dot(glint, glint));
		float edge_light = exp(-0.27 * abs(edge + 5.5))
				* clamp(0.19 - 0.40 * unit.x - 0.62 * unit.y, 0.0, 1.0);
		float shade = 0.31 * (1.0 - rim) + 0.11 * (1.0 - center) + 0.19 * gaps;
		vec3 light = reflection.rgb * (0.13 * sheen + 0.20 * edge_light) + scan_light.rgb * sweep;
		// Premultiplied blending adds light to the phosphor while the scan gaps dim it.
		COLOR = vec4(light * mask, shade * mask);
	}
}
