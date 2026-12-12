extends Node3D
## Imported room architecture with individually pivoted machines.
## Blender's origin is the midpoint of the walkable surface.

const Paint := preload("res://scripts/visuals/foundry_materials.gd")
const SETS := {
	1: ["BurialWorks", "vault"],
	2: ["Quay", "biome_factory_sky"],
	3: ["StampingLine", "vista_factory_pressworks"],
	4: ["SlagPots", "biome_forge_sky"],
	5: ["Forecourt", "vista_factory_pressworks"],
	6: ["Scaffold", "biome_factory_sky"],
	7: ["Outfall", "vista_undercroft_sluice_basin"],
	8: ["Reservoir", "biome_undercroft_sky"],
	9: ["Floodgate", "vista_undercroft_drowned_belfry"],
	10: ["PumpHouse", "vista_undercroft_sluice_basin"],
	11: ["Windlass", "vista_undercroft_drowned_belfry"],
	12: ["Narthex", "biome_cathedral_sky"],
	13: ["Votives", "vista_cathedral_wax_archive"],
	14: ["LanternWheel", "vault"],
	15: ["Reliquary", "vista_cathedral_ruined_nave"],
	16: ["Organ", "biome_cathedral_sky"],
	17: ["Hoist", "biome_belltower_sky"],
	18: ["Salvage", "biome_ramparts_sky"],
	19: ["BellWell", "biome_belltower_sky"],
	20: ["CastingClock", "vista_belltower_casting_shaft"],
	21: ["BronzeMould", "vista_belltower_casting_shaft"],
	22: ["OuterRing", "biome_forge_sky"],
	23: ["Bastion", "biome_factory_sky"],
	24: ["CinderSpan", "vista_graveyard_storm_ridge"],
	25: ["MotherFurnace", "vista_forge_mother_mold"],
	26: ["Incline", "vista_factory_pressworks"],
	27: ["Bellows", "biome_forge_sky"],
	28: ["Sprue", "biome_factory_sky"],
	29: ["Mess", "vault"],
	30: ["Register", "vista_ossuary_bone_vault"],
	31: ["Overflow", "biome_undercroft_sky"],
	32: ["Gauge", "vista_undercroft_sluice_basin"],
	33: ["Undertow", "vista_undercroft_drowned_belfry"],
	34: ["Settling", "biome_undercroft_sky"],
	35: ["Wellhead", "vista_undercroft_sluice_basin"],
	36: ["Chandler", "vista_cathedral_wax_archive"],
	37: ["Stair", "biome_cathedral_sky"],
	38: ["Choir", "vista_cathedral_ruined_nave"],
	39: ["Archive", "vista_cathedral_wax_archive"],
	40: ["Chapel", "vista_ossuary_bone_vault"],
	41: ["Billets", "vista_factory_pressworks"],
	42: ["Pendulums", "vista_belltower_casting_shaft"],
	43: ["Tuning", "biome_belltower_sky"],
	44: ["HoistShaft", "vista_ramparts_cliff_stables"],
	45: ["Carillon", "vault"],
	46: ["Relay", "vista_graveyard_storm_ridge"],
	47: ["Valves", "vista_forge_mother_mold"],
	48: ["Quench", "biome_forge_sky"],
	49: ["Afterburn", "vista_factory_pressworks"],
	50: ["Coal", "biome_forge_sky"],
}
const UNIT := 0.02

const COALS := preload("res://assets/shaders/hall_coals.gdshader")
var _moving: Array[Dictionary] = []
var _water: ShaderMaterial
var _burner: ShaderMaterial
var _river: ShaderMaterial
var _power := 0.0
var _clock := 0.0
var _room := 0


func install(room: int, cfg: Dictionary, economy: bool) -> void:
	_room = room
	var key := "a%02d" % room if room <= 25 else "b%02d" % (room - 25)
	var asset := load("res://assets/models/halls/%s.glb" % key) as PackedScene
	var model := asset.instantiate() as Node3D
	add_child(model)
	model.name = SETS[room][0]
	_vista()
	var materials := palette(cfg)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		bind_paint(mesh, materials)
		if economy:
			mesh.lod_bias = 0.45
		match String(mesh.name):
			"Rotor":
				_rotor(mesh, 0.21)
			"Counter":
				_rotor(mesh, -0.57)
			"Hand":
				_rotor(mesh, -0.034)
			"Sluice":
				_moving.append({"node": mesh, "type": "gate", "y": mesh.position.y})
			_:
				var label := String(mesh.name)
				if label.begins_with("Bell") or label.begins_with("Piston"):
					_moving.append({"node": mesh, "type": "bell" if label.begins_with("Bell") else "piston",
							"y": mesh.position.y, "phase": float(label.to_int()) * 1.57})
				elif label.begins_with("Fire") or label.begins_with("Ice"):
					add_glow(mesh.position, label.begins_with("Ice"))
	if room == 1:
		add_glow(Vector3(207, 122, -185) * UNIT)


func add_glow(origin: Vector3, cool := false) -> void:
	var light := OmniLight3D.new()
	light.position = origin + Vector3(0, 0.16, 0.16)
	light.light_color = Color("#73bbca") if cool else Color("#ff843c")
	light.omni_range = 3.8
	light.light_specular = 0.32
	light.light_energy = 1.12
	add_child(light)
	_moving.append({"node": light, "type": "lamp", "phase": origin.x})


func palette(cfg: Dictionary) -> Dictionary:
	_burner = ShaderMaterial.new()
	_burner.shader = COALS
	_burner.set_shader_parameter("clinker", preload("res://assets/hd/title/molten_pool.png"))
	_water = ShaderMaterial.new()
	_water.shader = preload("res://assets/shaders/spillway.gdshader")
	_water.set_shader_parameter("foam", preload("res://assets/textures/foundry/stone_color.webp"))
	return {
		"water": _water,
		"glass": Paint.light(Color("#6fb8c3"), 0.48),
		"wax": Paint.surface("bone", Color("#dbbe8c")),
		"iron": Paint.surface("iron", Color("#706c75"), 0.25),
		"steel": Paint.surface("iron", Color("#8c8c93"), 0.29),
		"brass": Paint.surface("brass", Color("#806956"), 0.31),
		"stone": Paint.surface(cfg.wall_mat, Color("#646169"), 0.29),
		"dark": Paint.surface("basalt", Color("#383236")),
		"far": Paint.surface("basalt", Color("#26232b"), 0.16),
		"kiln": _burner,
		"gold": Paint.light(Color("#ffaf62"), 0.92),
		"coal": Paint.light(Color("#d49062"), 0.15)
	}


static func bind_paint(piece: MeshInstance3D, materials: Dictionary) -> void:
	for slot in piece.mesh.get_surface_count():
		var identifier := piece.mesh.surface_get_material(slot).resource_name
		if materials.has(identifier):
			piece.set_surface_override_material(slot, materials[identifier])
		else:
			push_error("Missing finish %s on %s" % [identifier, piece.name])


func _rotor(piece: Node3D, speed: float) -> void:
	_moving.append({"node": piece, "rate": speed, "type": "wheel"})


func power(value: float) -> void:
	_power = value
	for part in _moving:
		if part.type == "gate":
			part.node.position.y = part.y + value * 2.4
	_burner.set_shader_parameter("power", value)
	if _river:
		_river.set_shader_parameter("power", value)


func advance(delta: float) -> void:
	_clock += delta
	_burner.set_shader_parameter("seconds", _clock)
	if _river:
		_river.set_shader_parameter("seconds", _clock)
	_water.set_shader_parameter("seconds", _clock)
	for joint in _moving:
		match joint.type:
			"wheel":
				joint.node.rotation.z += joint.rate * delta * _power
			"bell":
				joint.node.rotation.z = sin(_clock * 1.6 + joint.phase) * (0.015 + 0.16 * _power)
			"piston":
				var stroke := pow(0.5 - 0.5 * cos(_clock * 1.9 + joint.phase), 2.0)
				joint.node.position.y = joint.y - stroke * _power * 1.34
			"lamp":
				joint.node.light_energy = 1.1 + 0.12 * sin(_clock * 4.5 + joint.phase) + _power * 0.33


func _vista() -> void:
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.disable_fog = true
	var art: String = SETS[_room][1]
	if art != "vault":
		sky.albedo_texture = load("res://assets/hd/env/authored/%s.png" % art)
		sky.albedo_color = Color("#9ea8bc")
		var width := 3140.0 + (_room % 3) * 140
		var x := (_room % 5 - 2) * 95.0
		panel("Horizon", Vector3(x, 92, -1100), Vector2(width, width * 0.5625), sky)
		return
	sky.albedo_texture = preload("res://assets/hd/title/foundry_vault.png")
	sky.albedo_color = Color("#948880")
	sky.texture_repeat = true
	sky.uv1_scale = Vector3(3, 1, 1)
	panel("Clerestory", Vector3(-118, -135, -1050), Vector2(2940, 1470), sky)


func river() -> void:
	_river = _burner.duplicate()
	_river.set_shader_parameter("river", true)
	var pool := panel("Crucible", Vector3(0, -104, -328), Vector2(1980, 910), _river)
	pool.rotation.x = -PI * 0.5


func panel(label: String, center: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var quad := QuadMesh.new()
	quad.size = size * UNIT
	node.mesh = quad
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = center * UNIT
	add_child(node)
	return node
