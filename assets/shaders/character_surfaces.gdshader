shader_type canvas_item;

// Four painted samples in one atlas. UVs stay in the pose's own canvas so
// panning the camera never drags the texture through a character.
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 canvas;
uniform float strength = 1.0;
varying vec4 tint;
varying float facing;

void vertex() {
	tint = COLOR;
	facing = sign(MODEL_MATRIX[0].x);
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

	// Bevels follow each action's painted contours at logical resolution.
	vec2 offset = vec2(facing * 0.86, 1.25) / canvas;
	float above = lightness(texture(TEXTURE, UV - offset));
	float below = lightness(texture(TEXTURE, UV + offset));
	float lip = clamp(below - above, -0.48, 0.48);
	float shine = max(lip, 0.0) * (1.0 - 0.55 * cloth);
	vec3 metal = mix(base, value * vec3(0.85, 0.92, 1.03), 0.30);
	vec3 shaded = metal * (0.91 + 1.32 * grain + 0.5 * lip);
	shaded += shine * vec3(0.38, 0.44, 0.49);
	shaded += vec3(0.016, 0.021, 0.026) * (1.0 - value);
	COLOR = vec4(mix(base, clamp(shaded, 0.0, 1.0), strength * (1.0 - heat)), src.a) * tint;
}
