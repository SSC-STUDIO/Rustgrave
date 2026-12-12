shader_type canvas_item;

// Four painted samples in one atlas. UVs stay in the pose's own canvas so
// panning the camera never drags the texture through a character.
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 canvas;
uniform float strength = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float lightness(vec4 sample_color) {
	return dot(sample_color.rgb, vec3(0.26, 0.62, 0.12)) * sample_color.a;
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 base = src.rgb;
	float value = dot(base, vec3(0.26, 0.62, 0.12));
	// Preserve hot vents and other saturated signals. Read material masks
	// before tint, so a flash or a new boss phase cannot swap surface types.
	float heat = smoothstep(0.25, 0.5, base.r - base.b) * smoothstep(0.48, 0.8, base.r);
	float cloth = smoothstep(0.045, 0.17, base.b - base.g);
	float brass = smoothstep(0.07, 0.26, base.r - base.b);
	float bone = smoothstep(0.55, 0.80, value) * (1.0 - brass);
	vec2 tile = UV * 0.46 + 0.02;
	vec3 iron_tex = texture(surfaces, tile).rgb;
	vec3 brass_tex = texture(surfaces, tile + vec2(0.5, 0.0)).rgb;
	vec3 bone_tex = texture(surfaces, tile + vec2(0.0, 0.5)).rgb;
	vec3 cloth_tex = texture(surfaces, tile + vec2(0.5)).rgb;
	vec3 grain = mix(iron_tex - 0.26, cloth_tex - 0.12, cloth);
	grain = mix(grain, brass_tex - 0.36, brass);
	grain = mix(grain, bone_tex - 0.68, bone);

	// Read the relief at two scales. The broad cast shadow sits under each
	// plate, the short bevel catches light along the top left edge.
	// Both flip_h and a negative parent scale reverse the screen-to-UV axis.
	vec2 offset = sign(vec2(dFdx(UV.x), dFdy(UV.y))) * vec2(0.65, 0.92) / canvas;
	float above = lightness(texture(TEXTURE, UV - offset));
	float below = lightness(texture(TEXTURE, UV + offset));
	float top = lightness(texture(TEXTURE, UV - offset * 2.8));
	float bottom = lightness(texture(TEXTURE, UV + offset * 2.8));
	float lip = clamp(below - above, -0.48, 0.48);
	float shine = max(lip, 0.0) * (1.0 - 0.55 * cloth);
	float relief = clamp((bottom - top) * 0.78, -0.29, 0.24);
	float seam = smoothstep(0.025, 0.28, max(above, below) - value);
	float light = clamp(1.12 - UV.y * 0.38 + relief, 0.54, 1.23);
	vec3 metal = mix(base, value * vec3(0.94, 0.95, 0.99), 0.38);
	vec3 shaded = metal * (0.83 + 2.15 * grain + 0.67 * lip) * light;
	shaded += shine * vec3(0.54, 0.57, 0.61);
	shaded *= 1.0 - seam * 0.48;
	shaded += vec3(0.012, 0.014, 0.019) * (1.0 - value);
	COLOR = vec4(mix(base, clamp(shaded, 0.0, 1.0), strength * (1.0 - heat)), src.a) * tint;
}
