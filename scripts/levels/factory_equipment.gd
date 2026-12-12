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
const INK := Color("#161314")
const DARK := Color("#23292d")
const IRON := Color("#363d42")
const EDGE := Color("#5e646a")
const RUST := Color("#4c2c1b")
const RIVET := Color("#8d8b86")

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
	node.z_index = -4
	node.texture_filter = DensityTextures.preferred_canvas_filter()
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
			# Conduit riser drops behind the control console bench straight to a floor flange.
			pipe_routes.append(PackedVector2Array([Vector2(676, 318), Vector2(676, 104)]))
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
			# Hoist trolley bolts into the same I-beam that carries both chains (drawn directly in _draw()).
			pass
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


func _machine(node_name: String, key: String, feet: Vector2, grounded: bool = true) -> void:
	var texture := DensityTextures.load_texture(ART + key + ".png")
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = DensityTextures.preferred_canvas_filter()
	sprite.position = (feet - Vector2(float(texture.get_width()) * 0.5, float(Level01Env.opaque_bottom_px(texture) + 1))).round()
	sprite.modulate = Color(0.66, 0.70, 0.74, 0.96) if DensityTextures.hd_enabled else Color(0.52, 0.60, 0.62)
	sprite.set_meta("equipment_function", key)
	sprite.set_meta("inactive", true)
	if grounded:
		sprite.set_meta("feet", feet.round())
	else:
		sprite.set_meta("overhead_anchor", feet.round())
	add_child(sprite)


func _draw() -> void:
	var hd := DensityTextures.hd_enabled
	var edge := Color(0.20, 0.24, 0.27, 0.65) if hd else EDGE
	if hd:
		var steel := DensityTextures.load_texture(ART + "metal_panel.png")
		_draw_hd_soffit(steel)
		_draw_hd_machine_risers(steel)
	else:
		_draw_legacy_structure()
	_draw_platform_supports(hd, edge)
	if room_id in ["S1", "S1_PATH"]:
		# Recessed stock-cart rails sit behind the walkable foreground floor edge.
		for y in [floor_y - 2, floor_y - 9]:
			draw_rect(Rect2(72, y, room_width - 144, 2), edge)
		for x in range(80, room_width - 72, 24):
			draw_rect(Rect2(x, floor_y - 10, 2, 12), Color("#2a2221") if hd else RUST)


func _draw_hd_soffit(steel: Texture2D) -> void:
	var beam := DensityTextures.load_texture(ART + "beam.png")
	# In HD perspective mode, BiomePanorama + _ForegroundFrameLayer already frame the walls
	# and overhead crane; keep only the subtle shadowed ceiling soffit header (y = 2..14)
	# so no flat procedural column or box floats over the painterly factory windows.
	var end_x := room_width - 40
	draw_rect(Rect2(40, 2, end_x - 40, 12), Color(0.035, 0.042, 0.052, 0.72))
	if beam != null:
		for x in range(40, end_x, 96):
			draw_texture_rect(beam, Rect2(x, 2, mini(96, end_x - x), 12), false,
					Color(0.22, 0.25, 0.28, 0.72))


func _draw_hd_machine_risers(steel: Texture2D) -> void:
	const RISER_TOP := 204.0
	# Preserve the utility routes. Show the portions that emerge near the machinery.
	for route_index in range(1, pipe_routes.size()):
		var route := pipe_routes[route_index]
		for i in route.size() - 1:
			var a := route[i]
			var b := route[i + 1]
			if maxf(a.y, b.y) <= RISER_TOP:
				continue
			a.y = maxf(a.y, RISER_TOP)
			b.y = maxf(b.y, RISER_TOP)
			var rim := Vector2.LEFT if is_equal_approx(a.x, b.x) else Vector2.UP
			draw_line(a, b, Color(0.045, 0.055, 0.065, 0.90), 5.5, true)
			draw_line(a, b, Color(0.10, 0.12, 0.14, 0.85), 3.8, true)
			draw_line(a + rim, b + rim, Color(0.24, 0.25, 0.25, 0.44), 0.8, true)
		if steel != null:
			for joint in route:
				if joint.y > RISER_TOP:
					draw_texture_rect(steel, Rect2(joint - Vector2(4, 4), Vector2(8, 8)), false,
							Color(0.58, 0.56, 0.53, 0.94))


func _draw_legacy_structure() -> void:
	for end in columns:
		var x := float(end.x)
		draw_rect(Rect2(x - 8, 0, 16, floor_y), INK)
		draw_rect(Rect2(x - 6, 0, 12, floor_y), DARK)
		draw_rect(Rect2(x - 6, 0, 2.2, floor_y), EDGE)
		draw_rect(Rect2(x + 3, 0, 3, floor_y), RUST)
		draw_rect(Rect2(x - 12, 0, 24, 5), INK)
		draw_rect(Rect2(x - 12, floor_y - 5, 24, 5), INK)
		draw_rect(Rect2(x - 10, floor_y - 5, 20, 2), EDGE)
		for y in range(28, floor_y - 16, 48):
			draw_rect(Rect2(x - 7, y, 14, 6), IRON)
			draw_rect(Rect2(x - 5, y + 2, 1, 1), RIVET)
			draw_rect(Rect2(x + 4, y + 2, 1, 1), RIVET)
	for x in range(136, room_width - 100, 192):
		draw_rect(Rect2(x - 4, 0, 8, 26), INK)
		draw_rect(Rect2(x - 2.5, 0, 5, 25), IRON)
		draw_rect(Rect2(x - 7, 0, 14, 4), DARK)
		draw_rect(Rect2(x - 3, 74, 6, 32), INK)
		draw_rect(Rect2(x - 1.8, 75, 3.6, 30), DARK)
		draw_rect(Rect2(x - 5, 99, 10, 8), RUST)
	for y in [24, 68]:
		draw_rect(Rect2(40, y, room_width - 80, 8), INK)
		draw_rect(Rect2(40, y + 1, room_width - 80, 2), EDGE)
		draw_rect(Rect2(40, y + 5, room_width - 80, 2), RUST)
	for x in range(40, room_width - 40, 64):
		var to := mini(x + 64, room_width - 40)
		draw_line(Vector2(x, 32), Vector2(to, 68), IRON, 4.0)
		draw_line(Vector2(x, 68), Vector2(to, 32), DARK, 3.0)
	if room_id == "S2_BRIDGE":
		var tx := 544.0
		draw_rect(Rect2(tx - 26, 30, 52, 42), INK)
		draw_rect(Rect2(tx - 24, 32, 48, 38), IRON)
		draw_rect(Rect2(tx - 28, 66, 56, 11), DARK)
		draw_line(Vector2(tx - 27, 67), Vector2(tx + 27, 67), EDGE, 1.0)
		for wx in [tx - 16.0, tx + 16.0]:
			draw_circle(Vector2(wx, 67.0), 4.5, RUST)
			draw_circle(Vector2(wx, 67.0), 2.0, RIVET)
		draw_circle(Vector2(tx, 50.0), 9.0, Color(0.14, 0.16, 0.19, 0.95))
		draw_circle(Vector2(tx, 50.0), 6.0, Color(0.32, 0.24, 0.16, 0.95))
		draw_circle(Vector2(tx, 50.0), 2.2, RIVET)
		draw_rect(Rect2(tx - 4, 75, 8, 7), RUST)
	for route in pipe_routes:
		for i in route.size() - 1:
			var a := route[i]
			var b := route[i + 1]
			draw_line(a, b, INK, 7.0)
			draw_line(a, b, IRON, 5.0)
			var dir := (b - a).normalized()
			var offset := Vector2(-dir.y, dir.x) * 1.1 if dir.length_squared() > 0.0 else -Vector2.ONE
			draw_line(a - offset, b - offset, EDGE, 1.0)
		for corner in route:
			draw_rect(Rect2(corner - Vector2(4, 4), Vector2(8, 8)), RUST)
			draw_rect(Rect2(corner - Vector2(3, 3), Vector2(6, 2)), EDGE)


func _draw_platform_supports(hd: bool, edge: Color) -> void:
	var bracket := Color("#312922") if hd else RUST
	for support in platform_supports:
		var top: Vector2 = support["top"]
		var bottom: Vector2 = support["bottom"]
		if support["kind"] == "chain":
			if hd:
				# Carry each original chain anchor up to the ceiling with a slim hanger.
				draw_line(Vector2(top.x, 32), top, DARK, 1.8, true)
				draw_rect(Rect2(top.x - 3, top.y - 2, 6, 4), bracket)
				var cur := top.y + 1.0
				var link_idx := 0
				while cur < bottom.y - 3.0:
					var lh := minf(6.5, bottom.y - cur)
					if link_idx % 2 == 0:
						draw_rect(Rect2(top.x - 2, cur, 4, lh), INK)
						draw_rect(Rect2(top.x - 1.5, cur + 0.8, 3, maxf(1.0, lh - 1.6)), edge, false, 0.85, true)
					else:
						draw_line(Vector2(top.x, cur), Vector2(top.x, cur + lh), INK, 2.3, true)
						draw_line(Vector2(top.x - 0.5, cur), Vector2(top.x - 0.5, cur + lh), edge, 0.8, true)
					cur += 5.5
					link_idx += 1
			else:
				for y in range(int(top.y), int(bottom.y), 6):
					draw_rect(Rect2(top.x - 2, y, 4, 5), INK)
					draw_rect(Rect2(top.x - 1, y + 1, 2, 3), EDGE, false, 1)
			draw_rect(Rect2(bottom.x - 3, bottom.y - 3, 6, 3), bracket)
		else:
			draw_rect(Rect2(top.x - 4, top.y, 8, bottom.y - top.y), INK)
			draw_rect(Rect2(top.x - 3, top.y, 2, bottom.y - top.y), edge)
			draw_rect(Rect2(bottom.x - 8, bottom.y - 4, 16, 4), bracket)
