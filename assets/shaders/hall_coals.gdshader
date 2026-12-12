shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D clinker : source_color, repeat_enable, filter_linear_mipmap;
uniform float power = 0.0;
uniform float seconds = 0.0;
uniform bool river = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 uv = river ? UV : local.xy * vec2(0.20, 0.49);
	float flow = seconds * (0.03 + power * 0.035);
	vec2 drift = river ? vec2(flow,0.) : vec2(0., -flow);
	vec3 surface = texture(clinker, uv + drift).rgb;
	vec3 deep = texture(clinker, uv * 1.6 - drift * 0.28).rgb;
	vec3 heat = surface * (0.58 + deep.r) + deep * 0.18;
	ALBEDO = heat * (river ? 0.19 : 0.65) * (0.72 + 0.53 * power);
}
