extends Node3D
## Imported room architecture with individually pivoted machines.
## Blender's origin is the midpoint of the walkable surface.

const Paint := preload("res://scripts/visuals/foundry_materials.gd")
const SETS := {1: "BurialWorks"}
const UNIT := 0.02

var _moving: Array[Dictionary] = []
const COALS := preload("res://assets/shaders/hall_coals.gdshader")
var _burner: ShaderMaterial
var _river: ShaderMaterial
var _power := 0.0
var _clock := 0.0
var _room := 0


func install(room: int, cfg: Dictionary, economy: bool) -> void:
	_room = room
	var asset := load("res://assets/models/halls/a%02d.glb" % room) as PackedScene
	var model := asset.instantiate() as Node3D
	add_child(model)
	model.name = SETS[room]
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


func palette(cfg: Dictionary) -> Dictionary:
	_burner = ShaderMaterial.new()
	_burner.shader = COALS
	_burner.set_shader_parameter("clinker", preload("res://assets/hd/title/molten_pool.png"))
	return {
		"iron": Paint.surface("iron", Color("#766b65")),
		"steel": Paint.surface("iron", Color("#998d83")),
		"brass": Paint.surface("brass", Color("#947054")),
		"stone": Paint.surface(cfg.wall_mat, Color("#646169"), 0.29),
		"dark": Paint.surface("basalt", Color("#383236")),
		"far": Paint.surface("basalt", Color("#26232b"), 0.16),
		"kiln": _burner,
		"gold": Paint.light(Color("#ffa451"), 0.92),
		"coal": Paint.light(Color("#d9824f"), 0.31)
	}


static func bind_paint(piece: MeshInstance3D, materials: Dictionary) -> void:
	for slot in piece.mesh.get_surface_count():
		var identifier := piece.mesh.surface_get_material(slot).resource_name
		if materials.has(identifier):
			piece.set_surface_override_material(slot, materials[identifier])
		else:
			push_error("Missing finish %s on %s" % [identifier, piece.name])


func _rotor(piece: Node3D, speed: float) -> void:
	_moving.append({"node": piece, "rate": speed})


func power(value: float) -> void:
	_power = value
	_burner.set_shader_parameter("power", value)
	if _river:
		_river.set_shader_parameter("power", value)


func advance(delta: float) -> void:
	_clock += delta
	_burner.set_shader_parameter("seconds", _clock)
	if _river:
		_river.set_shader_parameter("seconds", _clock)
	for joint in _moving:
		joint.node.rotation.z += joint.rate * delta * _power



func _vista() -> void:
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.disable_fog = true
	sky.albedo_texture = preload("res://assets/hd/title/foundry_vault.png")
	sky.albedo_color = Color("#a89b92")
	sky.texture_repeat = true
	sky.uv1_scale = Vector3(3, 1, 1)
	_panel("Clerestory", Vector3(-118, -135, -1050), Vector2(2940, 1470), sky)


func river() -> void:
	_river = _burner.duplicate()
	_river.set_shader_parameter("river", true)
	var pool := _panel("Crucible", Vector3(0, -104, -328), Vector2(1980, 910), _river)
	pool.rotation.x = -PI * 0.5


func _panel(label: String, center: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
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
