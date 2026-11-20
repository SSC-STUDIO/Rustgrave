shader_type canvas_item;
render_mode unshaded;

uniform vec2 feather = vec2(0.20, 0.20);

void fragment() {
	vec2 edge = smoothstep(vec2(0.0), feather, min(UV, 1.0 - UV));
	COLOR.a *= edge.x * edge.y;
}
