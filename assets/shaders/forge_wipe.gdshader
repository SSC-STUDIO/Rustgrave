shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 hearth = vec2(0.75, 0.66);
uniform float style = 0.0;
uniform float motion = 1.0;
uniform float edge_light = 1.0;
uniform vec4 ember : source_color = vec4(0.65, 0.30, 0.11, 1.0);

void fragment() {
	// The furnace is the last visible light. Measure distance in design-space pixels.
	vec2 aspect = vec2(16.0 / 9.0, mix(0.78, 1.0, style));
	float radius = length(max(hearth, vec2(1.0) - hearth) * aspect);
	float d = length((UV - hearth) * aspect) / radius;
	float boundary = mix(1.09, -0.09, progress);
	float covered = smoothstep(boundary - 0.08, boundary + 0.08, d);
	float rim = 1.0 - smoothstep(0.0, 0.035, abs(d - boundary));
	float alpha = mix(progress, covered, motion);
	COLOR = vec4(ember.rgb * rim * edge_light * motion, alpha);
}
