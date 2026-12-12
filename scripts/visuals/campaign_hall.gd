extends Node3D
## Imported room architecture with individually pivoted machines.
## Blender's origin is the midpoint of the walkable surface.

const Paint := preload("res://scripts/visuals/foundry_materials.gd")
const SETS := {
	1: "BurialWorks",
	2: "Quay",
	3: "StampingLine",
	4: "SlagPots",
	5: "Forecourt",
	6: "Scaffold",
	7: "Outfall",
	8: "Reservoir",
	9: "Floodgate",
	10: "PumpHouse",
	11: "Windlass",
	12: "Narthex",
	13: "Votives",
	14: "LanternWheel",
	15: "Reliquary",
	16: "Organ",
	17: "Hoist",
	18: "Salvage",
	19: "BellWell",
	20: "CastingClock",
	21: "BronzeMould",
	22: "OuterRing",
	23: "Bastion",
	24: "CinderSpan",
	25: "MotherFurnace",
	26: "Incline",
	27: "Bellows",
	28: "Sprue",
	29: "Mess",
	30: "Register",
	31: "Overflow",
	32: "Gauge",
	33: "Undertow",
	34: "Settling",
	35: "Wellhead",
	36: "Chandler",
	37: "Stair",
	38: "Choir",
	39: "Archive",
	40: "Chapel",
	41: "Billets",
	42: "Pendulums",
	43: "Tuning",
	44: "HoistShaft",
	45: "Carillon",
	46: "Relay",
	47: "Valves",
	48: "Quench",
	49: "Afterburn",
	50: "Coal",
}
const UNIT := 0.02

const COALS := preload("res://assets/shaders/hall_coals.gdshader")
var _moving: Array[Dictionary] = []
var _water: ShaderMaterial
var _burner: ShaderMaterial
var _river: ShaderMaterial
var _power := 0.0
var _clock := 0.0


func install(room: int, cfg: Dictionary, economy: bool) -> void:
	var key := "a%02d" % room if room <= 25 else "b%02d" % (room - 25)
	var asset := load("res://assets/models/halls/%s.glb" % key) as PackedScene
	var model := asset.instantiate() as Node3D
	add_child(model)
	model.name = SETS[room]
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
