shader_type canvas_item;

// 熔河表面的流纹高光层：沿着熔河流动并在局部产生热浪脉动。
render_mode blend_add, unshaded;

uniform float scroll_px = 0.0;
uniform float flow_time = 0.0;
uniform vec2 basin_bounds = vec2(0.280, 0.740);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	float tau = 6.28318530718;
	float phi = UV.x * tau;
	float persp_y = pow(clamp(UV.y, 0.001, 1.0), 1.42);
	vec2 uv = vec2(UV.x, persp_y);
	uv.x = fract(uv.x + scroll_px * TEXTURE_PIXEL_SIZE.x + 0.004 * sin(uv.y * 14.0 + flow_time * 1.9));
	uv.y = clamp(uv.y + 0.022 * sin(phi * 6.0 - flow_time * 2.2), 0.005, 0.995);
	vec4 tex = texture(TEXTURE, uv);
	float pulse = 0.78 + 0.34 * sin(phi * 8.0 - flow_time * 2.6 + uv.y * 8.0);
	float bank_warp = 0.020 * sin(UV.y * 17.0 + 0.8) + 0.011 * cos(UV.y * 35.0 - 0.5);
	float ux_shore = UV.x + bank_warp;
	float basin_mask = smoothstep(basin_bounds.x - 0.010, basin_bounds.x + 0.052, ux_shore)
			* (1.0 - smoothstep(basin_bounds.y - 0.055, basin_bounds.y + 0.010, ux_shore));
	float shore_wave = 0.042 * sin(phi * 3.0 + 0.6) + 0.024 * cos(phi * 7.0 - 1.1);
	// Suppress bright specular stream under the bridge shadow (UV.y < 0.36) so magma depth feels grounded
	float bridge_depth = smoothstep(0.16, 0.56, UV.y + shore_wave);
	float shore_fade = smoothstep(0.0, 0.09, UV.y) * bridge_depth * basin_mask;
	COLOR = vec4(tex.rgb * v_modulate.rgb * pulse, tex.a * v_modulate.a * shore_fade);
}
