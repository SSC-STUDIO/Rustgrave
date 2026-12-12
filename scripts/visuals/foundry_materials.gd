extends RefCounted
## A single paint library for the architecture, moving machines and actors.
## Triplanar projection is local on all moving parts. Only static batches
## project in world coordinates, so adjacent stones share the same mortar.

const TILES := "res://assets/textures/foundry/"


static func surface(key: String, tint := Color.WHITE, density := 0.42, fixed := false) -> ORMMaterial3D:
	var mat := ORMMaterial3D.new()
	var prefix := TILES + key
	mat.resource_name = key
	mat.albedo_texture = load(prefix + "_color.webp")
	mat.normal_texture = load(prefix + "_normal.webp")
	mat.orm_texture = load(prefix + "_ormh.webp")
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_scale = 0.72
	mat.ao_enabled = true
	mat.ao_light_affect = 0.45
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = fixed
	mat.uv1_scale = Vector3.ONE * density
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func light(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color * 0.54
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.42
	return mat
