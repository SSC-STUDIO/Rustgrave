shader_type canvas_item;
render_mode unshaded;

// Seamless horizontally-wrapping painterly parallax plane driven by camera world X.
uniform float cam_x = 320.0;
uniform float scroll_rate = 0.36;
uniform float wrap_world_px = 640.0;
uniform vec3 layer_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float layer_alpha = 1.0;

void fragment() {
	float u = fract(UV.x + (cam_x * scroll_rate) / max(wrap_world_px, 64.0));
	vec4 tex = texture(TEXTURE, vec2(u, clamp(UV.y, 0.0, 1.0)));
	COLOR = vec4(tex.rgb * layer_tint, tex.a * layer_alpha);
}
