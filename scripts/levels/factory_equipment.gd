extends Node2D
## Structural factory dressing for the first playable industrial site.
## All dimensions are world pixels. Rear-plane equipment is inactive: it never
## adds hidden collisions or damage to a movement/interaction tutorial.

const ART := "res://assets/env/authored/"
const FUNCTIONS := {
	"S1": "receiving_and_restart", "S1_PATH": "stock_feed_and_press",
	"S2": "coolant_drainage", "S2_FORK": "maintenance_access",
	"S2_BRIDGE": "suspended_service_walkway", "S4": "maintenance_rest",
	"S3": "boiler_watch", "S3_KEEPER": "shift_control",
	"S4_GATE": "heat_lock", "S5": "furnace_execution_bay",
}
const INK := Color("#1a1412")
const DARK := Color("#2a3434")
const IRON := Color("#3a3a3a")
const EDGE := Color("#5e5a56")
const RUST := Color("#4a2a18")
const RIVET := Color("#8a8680")

var room_id: String
var room_width: int
var floor_y: int = 320
## Draw specifications also make the structural endpoints inspectable in tests.
var columns: Array[Vector2i] = []
var pipe_routes: Array[PackedVector2Array] = []
var platform_supports: Array[Dictionary] = []


static func decorate(layout: ChapterLayout, host: Node2D, p_room_id: String, width: int) -> Node2D:
	var previous := layout.decor_layer(host).get_node_or_null("FactoryEquipment")
	if previous != null:
		return previous as Node2D
	var node := load("res://scripts/levels/factory_equipment.gd").new() as Node2D
	node.name = "FactoryEquipment"
	node.room_id = p_room_id
	node.room_width = width
	node.floor_y = int(ChapterLayout.FLOOR_Y)
	node.z_index = -5
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.set_meta("room_function", FUNCTIONS.get(p_room_id, "service"))
	node.set_meta("rear_plane_only", true)
	layout.decor_layer(host).add_child(node)
	node.configure(host)
	return node


func configure(host: Node2D) -> void:
	columns.assign([Vector2i(40, floor_y), Vector2i(room_width - 40, floor_y)])
	# Utility riser feeds the ceiling header, with joints returning into machines
	# rather than isolated decorative pipe segments.
	pipe_routes.append(PackedVector2Array([
		Vector2(24, floor_y), Vector2(24, 104), Vector2(room_width - 24, 104),
		Vector2(room_width - 24, floor_y),
	]))
	var platforms := host.get_node_or_null("Platforms")
	if platforms != null:
		for child in platforms.get_children():
			if not child is SolidPlatform:
				continue
			var platform := child as SolidPlatform
			if platform.size.y != 16.0 or platform.size.x < 48.0 or platform.position.y >= floor_y:
				continue
			var hanging := room_id in ["S2", "S2_BRIDGE"]
			for x in [platform.position.x + 12, platform.position.x + platform.size.x - 12]:
				platform_supports.append({
					"platform": String(platform.name), "kind": "chain" if hanging else "column",
					"top": Vector2(roundf(x), 76 if hanging else platform.position.y + 16),
					"bottom": Vector2(roundf(x), platform.position.y if hanging else floor_y),
				})
	match room_id:
		"S1":
			# Wheel track continues from the receiving door into the stock room.
			pipe_routes.append(PackedVector2Array([Vector2(648, 272), Vector2(648, 104)]))
		"S1_PATH":
			_machine("InactiveStockPress", "press_machine", Vector2(room_width - 160, floor_y))
			pipe_routes.append(PackedVector2Array([Vector2(room_width - 160, 160), Vector2(room_width - 160, 104)]))
		"S2":
			_machine("CoolantPump", "drain_pump", Vector2(224, floor_y))
			# Outlet reaches the west trough. The rising return pipe goes to the
			# overhead header, explaining where the corrosive coolant comes from.
			pipe_routes.append(PackedVector2Array([Vector2(224, 292), Vector2(224, 240), Vector2(288, 240), Vector2(288, 336)]))
			pipe_routes.append(PackedVector2Array([Vector2(208, 272), Vector2(208, 104)]))
		"S2_FORK":
			_machine("SealedServiceCabinet", "metal_panel", Vector2(640, floor_y))
		"S2_BRIDGE":
			# Hoist trolley bolts into the same I-beam that carries both chains.
			_machine("HoistTrolley", "beam", Vector2(544, 76))
		"S4":
			_machine("RestBayToolCabinet", "metal_panel", Vector2(552, floor_y))
		"S3":
			_machine("BoilerFeedPump", "drain_pump", Vector2(832, floor_y))
			pipe_routes.append(PackedVector2Array([Vector2(832, 280), Vector2(832, 104)]))
		"S3_KEEPER":
			pipe_routes.append(PackedVector2Array([Vector2(544, 272), Vector2(544, 192), Vector2(672, 192), Vector2(672, 104)]))
		"S4_GATE":
			pipe_routes.append(PackedVector2Array([Vector2(688, 240), Vector2(736, 240), Vector2(736, 104)]))
		"S5":
			_machine("ExecutionBaySmelter", "smelter", Vector2(560, floor_y))
			pipe_routes.append(PackedVector2Array([Vector2(560, 192), Vector2(560, 104)]))
	queue_redraw()


func _machine(node_name: String, key: String, feet: Vector2) -> void:
	var texture := DensityTextures.load_texture(ART + key + ".png")
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = (feet - Vector2(float(texture.get_width()) * 0.5, float(Level01Env.opaque_bottom_px(texture) + 1))).round()
	sprite.modulate = Color(0.52, 0.60, 0.62)
	sprite.set_meta("equipment_function", key)
	sprite.set_meta("inactive", true)
	sprite.set_meta("feet", feet.round())
	add_child(sprite)


func _draw() -> void:
	# Every I-column reaches a bolted foot plate on the solid side bank.
	for end in columns:
		var x := float(end.x)
		draw_rect(Rect2(x - 8, 16, 16, floor_y - 16), INK)
		draw_rect(Rect2(x - 6, 16, 12, floor_y - 16), DARK)
		draw_rect(Rect2(x - 6, 16, 2, floor_y - 16), EDGE)
		draw_rect(Rect2(x + 3, 16, 3, floor_y - 16), RUST)
		draw_rect(Rect2(x - 12, floor_y - 5, 24, 5), INK)
		draw_rect(Rect2(x - 10, floor_y - 5, 20, 2), EDGE)
		for y in range(32, floor_y - 16, 48):
			draw_rect(Rect2(x - 7, y, 14, 6), IRON)
			draw_rect(Rect2(x - 5, y + 2, 1, 1), RIVET)
			draw_rect(Rect2(x + 4, y + 2, 1, 1), RIVET)
	# Top chord and diagonal bracing are connected to the edge columns. The
	# overhead crane rail is a distinct lower chord, leaving a clear playfield.
	for y in [24, 68]:
		draw_rect(Rect2(40, y, room_width - 80, 8), INK)
		draw_rect(Rect2(40, y + 1, room_width - 80, 2), EDGE)
		draw_rect(Rect2(40, y + 5, room_width - 80, 2), RUST)
	for x in range(40, room_width - 40, 64):
		var to := mini(x + 64, room_width - 40)
		draw_line(Vector2(x, 32), Vector2(to, 68), IRON, 4, false)
		draw_line(Vector2(x, 68), Vector2(to, 32), DARK, 3, false)
	for route in pipe_routes:
		for i in route.size() - 1:
			draw_line(route[i], route[i + 1], INK, 7, false)
			draw_line(route[i], route[i + 1], IRON, 5, false)
			draw_line(route[i] - Vector2.ONE, route[i + 1] - Vector2.ONE, EDGE, 1, false)
		for corner in route:
			draw_rect(Rect2(corner - Vector2(4, 4), Vector2(8, 8)), RUST)
			draw_rect(Rect2(corner - Vector2(3, 3), Vector2(6, 2)), EDGE)
	for support in platform_supports:
		var top: Vector2 = support["top"]
		var bottom: Vector2 = support["bottom"]
		if support["kind"] == "chain":
			for y in range(int(top.y), int(bottom.y), 6):
				draw_rect(Rect2(top.x - 2, y, 4, 5), INK)
				draw_rect(Rect2(top.x - 1, y + 1, 2, 3), EDGE, false, 1)
			draw_rect(Rect2(top.x - 3, bottom.y - 3, 6, 3), RUST)
		else:
			draw_rect(Rect2(top.x - 4, top.y, 8, bottom.y - top.y), INK)
			draw_rect(Rect2(top.x - 3, top.y, 2, bottom.y - top.y), EDGE)
			draw_rect(Rect2(bottom.x - 8, bottom.y - 4, 16, 4), RUST)
	if room_id in ["S1", "S1_PATH"]:
		# Recessed stock-cart rails, behind the walkable foreground floor edge.
		for y in [floor_y - 2, floor_y - 9]:
			draw_rect(Rect2(72, y, room_width - 144, 2), EDGE)
		for x in range(80, room_width - 72, 24):
			draw_rect(Rect2(x, floor_y - 10, 2, 12), RUST)
