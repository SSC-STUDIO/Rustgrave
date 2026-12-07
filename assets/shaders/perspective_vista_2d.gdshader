shader_type canvas_item;
render_mode unshaded;

// Pan over one continuous painting from the western camera limit to the eastern limit.

uniform float cam_x = 320.0;
uniform float room_w = 960.0;
uniform float pan_span = 0.16;
uniform float parallax_x = 0.09;
uniform vec3 vista_tint : source_color = vec3(0.92, 0.95, 0.98);

void fragment() {
	float t = clamp((cam_x - 320.0) / max(room_w - 640.0, 1.0), 0.0, 1.0);
	float u = UV.x * (1.0 - pan_span) + t * pan_span;
	vec4 tex = texture(TEXTURE, vec2(u, clamp(UV.y, 0.0, 1.0)));
	COLOR = vec4(tex.rgb * vista_tint, tex.a);
}
