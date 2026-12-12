shader_type canvas_item;

// Only the title opens the central bay. The storyboard still uses the intact wall.
// 704 logical pixels across, with clearance for the camera pan into the control room.
void fragment() {
	float from_center = abs(UV.x - 0.5) * 704.0;
	float wall = smoothstep(90.0, 109.0, from_center);
	float height = smoothstep(0.025, 0.075, UV.y) * (1.0 - smoothstep(0.86, 0.94, UV.y));
	COLOR.a *= mix(1.0, wall, height);
}
