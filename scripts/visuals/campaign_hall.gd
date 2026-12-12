extends Node3D
## Imported room architecture with individually pivoted machines.
## Blender's origin is the midpoint of the walkable surface.

const Paint := preload("res://scripts/visuals/foundry_materials.gd")
const SETS := {1: "BurialWorks"}
const UNIT := 0.02

var _moving: Array[Dictionary] = []
var _burner: StandardMaterial3D
var _power := 0.0
var _clock := 0.0
var _room := 0


func install(room: int, cfg: Dictionary, economy: bool) -> void:
	_room = room
	var asset := load("res://assets/models/halls/a%02d.glb" % room) as PackedScene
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


func palette(cfg: Dictionary) -> Dictionary:
	_burner = Paint.light(Color("#ff7c28"), 1.35)
	return {
		"iron": Paint.surface("iron", Color("#737584")),
		"steel": Paint.surface("iron", Color("#adb2ba")),
		"brass": Paint.surface("brass", Color("#c4a892")),
		"stone": Paint.surface(cfg.wall_mat, Color("#868794"), 0.29),
		"dark": Paint.surface("basalt", Color("#615359")),
		"far": Paint.surface("basalt", Color("#463b47"), 0.16),
		"kiln": _burner,
		"gold": Paint.light(Color("#ffbb58"), 1.76),
		"coal": Paint.light(Color("#ff8235"), 0.7)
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
	_burner.emission_energy_multiplier = lerpf(0.62, 2.1, value)


func advance(delta: float) -> void:
	_clock += delta
	for joint in _moving:
		joint.node.rotation.z += joint.rate * delta * _power
