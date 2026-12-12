extends RefCounted
## Title artwork measured at the same scale as the collision deck. Keep the
## sensor, occluder, light and prompt owned by the gameplay node.
const ARCH := preload("res://assets/hd/title/terminal_arch.webp")
const LAMP := preload("res://assets/hd/title/lantern.png")
const BOWL := preload("res://assets/hd/title/brazier_furnace.png")
const WATER := preload("res://assets/shaders/channel_flow.gdshader")
const GRAIN := preload("res://assets/textures/foundry/stone_color.webp")


static func install(host: Node2D) -> void:
	for area in host.find_children("*", "Area2D", true, false):
		if area is ToxinPool:
			for part in area.get_children():
				if part is Sprite2D:
					part.hide()
			_water(area, area.surface_rect().size, true)
		elif area is ForceZone and area.skin == "water":
			_water(area, area.size, false)
		elif area is EmberNest:
			var fill := area.get_node_or_null("Fill") as Sprite2D
			if fill != null:
				fill.texture = BOWL
				fill.position = Vector2(-10, -22)
				fill.region_enabled = true
				fill.region_rect = Rect2(0, 480, 256, 288)
				fill.scale = Vector2.ONE / 8.0
				fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				fill.modulate = Color(1.23, 1.15, 1.04)
		elif (area is RoomGate and area.mode == RoomGate.Mode.INTERACT) or area is ArenaDoor or area is RustyGate:
			_portal(area)


static func _portal(gate: Interactable) -> void:
	var fill := gate.get_node_or_null("Fill") as Sprite2D
	if fill == null:
		return
	fill.texture = ARCH
	fill.scale = Vector2(34, 66) / ARCH.get_size()
	fill.position += Vector2(-1, -2)
	fill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fill.modulate = Color(1.1, 1.04, 0.97) if not gate is RustyGate else Color(1.52, 0.86, 0.49)
	var lamp := Sprite2D.new()
	lamp.name = "ThresholdLantern"
	lamp.texture = LAMP
	lamp.position = fill.position + Vector2(17, 10)
	lamp.scale = Vector2(12, 17) / LAMP.get_size()
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lamp.modulate = Color(1.4, 1.28, 1.13)
	gate.add_child(lamp)
	if gate is RoomGate:
		# The depth of the arch belongs behind the knight crossing it.
		fill.z_index = -3
		lamp.z_index = -2


static func _water(area: Area2D, extent: Vector2, pool: bool) -> void:
	var layer := ColorRect.new()
	layer.name = "Current"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = extent
	layer.position = Vector2.ZERO if pool else -extent * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter("grain", GRAIN)
	mat.set_shader_parameter("extent", extent)
	mat.set_shader_parameter("pool", pool)
	layer.material = mat
	area.add_child(layer)
	if pool:
		area.set_meta(&"liquid_material", mat)
	else:
		area.set_meta(&"stream_material", mat)
