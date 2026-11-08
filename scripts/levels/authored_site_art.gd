extends RefCounted
## Native pixel sources for the two representative sites. Keys retain their
## gameplay meaning; pinning remains ChapterLayout's responsibility.

const ROOT := "res://assets/env/authored/"
const BURIAL := {
	"grave_cross": "grave_marker", "statue": "keeper_reliquary",
	"door_arch": "iron_arch", "skull_arch": "iron_arch",
	"bones": "bone_slag", "life_remains": "bone_slag",
	"tree_1": "tree_dead_a", "tree_1_px": "tree_dead_a",
	"tree_2": "tree_dead_b", "tree_2_px": "tree_dead_b",
	"bush_l": "bush_ash", "bush_s": "bush_ash", "bush_l_px": "bush_ash",
	"stone_1": "rubble", "stone_2": "rubble", "stone_3": "rubble", "stone_4": "rubble",
	"rubble_dry": "rubble", "rubble_dry_b": "rubble", "rubble_dry_c": "rubble",
	"rock_pile": "rubble", "balustrade": "fence", "fence": "fence",
	"pipe_valve": "drain_pump", "broken_machine": "coffin_rack",
	"warning_plate": "warning_plate", "chain": "chain",
}
const WORKSHOP := {
	"broken_machine": "press_machine", "pipe_valve": "drain_pump",
	"fire_vent": "smelter", "warning_plate": "warning_plate",
	"beam": "beam", "beam_bolts": "beam", "beam_narrow": "beam",
	"metal_panel": "metal_panel", "fence": "fence", "chain": "chain",
	"life_remains": "ore_cart", "bones": "bone_slag",
	"rubble_dry": "rubble", "rubble_dry_b": "rubble", "rubble_dry_c": "rubble",
}


static func path_for(stage_id: String, key: String, fallback: String) -> String:
	var table: Dictionary = WORKSHOP if stage_id in ["stage01", "stage04"] else {}
	return ROOT + String(table[key]) + ".png" if table.has(key) else fallback


static func build_backdrop(host: Node2D) -> bool:
	if not host is StageLevel or (host as StageLevel).stage_id not in ["stage01", "stage04"]:
		return false
	var stage := host as StageLevel
	var site := "factory"
	var canvas := CanvasLayer.new()
	canvas.name = "ParallaxBackdrop"
	canvas.layer = -10
	canvas.follow_viewport_enabled = false
	host.add_child(canvas)
	for spec in [["sky", Vector2(0.03, 0.02)], ["far", Vector2(0.18, 0.06)], ["mid", Vector2(0.52, 0.12)]]:
		var layer := Parallax2D.new()
		layer.name = "Authored_" + String(spec[0])
		layer.scroll_scale = spec[1]
		layer.follow_viewport = false
		layer.repeat_size = Vector2(640, 0)
		layer.repeat_times = 5
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture = DensityTextures.load_texture(ROOT + site + "_" + String(spec[0]) + ".png")
		# Keep the silhouettes quieter than the authored gameplay sprites.
		if spec[0] != "sky":
			sprite.modulate = Color(0.58, 0.66, 0.69) if spec[0] == "far" else Color(0.68, 0.75, 0.77)
		canvas.add_child(layer)
		layer.add_child(sprite)
	return true
