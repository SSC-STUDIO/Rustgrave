class_name AuthoredSiteArt
extends RefCounted
## Resolves hand-authored site art cleanly ahead of generic themed packs without altering node types or anchors.

const ROOT := "res://assets/env/authored/"
const DRAIN_PUMP := ROOT + "drain_pump.png"
const STAGE01_PLATE := [
	"factory_sky.png",
	"factory_deep_mist.png",
	"factory_far.png",
	"factory_mid_mist.png",
	"factory_mid.png",
	"factory_near_bg.png",
]
const BRANCH01_PLATE := [
	"branch01_sky.png",
	"branch01_deep_mist.png",
	"branch01_far.png",
	"branch01_mid_mist.png",
	"branch01_mid.png",
	"branch01_near_bg.png",
]
const STAGE04_PLATE := STAGE01_PLATE
const STAGE01_FG := "factory_fg.png"
const BRANCH01_FG := "branch01_fg.png"
const FURNACE_TOP_GLOW := Color(0.42, 0.72, 0.96, 0.14)
const FURNACE_PIT_GLOW := Color(1.0, 0.44, 0.14, 0.16)
const FURNACE_LIP := Color(0.84, 0.64, 0.42, 0.11)
const FURNACE_POOL := Color(1.0, 0.62, 0.28, 0.20)
const PIT_TOP_GLOW := Color(0.38, 0.68, 0.88, 0.12)
const PIT_SLAG_GLOW := Color(0.45, 0.76, 0.42, 0.12)
const PIT_LIP := Color(0.68, 0.84, 0.88, 0.11)
const PIT_POOL := Color(0.75, 0.92, 0.68, 0.18)

const WORKSHOP := {
	"beam": ROOT + "beam.png",
	"beam_bolts": ROOT + "metal_panel.png",
	"beam_narrow": ROOT + "pipe_run.png",
	"metal_panel": ROOT + "metal_panel.png",
	"plate": ROOT + "metal_panel.png",
	"slab": ROOT + "rubble.png",
	"rubble_dry": ROOT + "rubble.png",
	"rubble_dry_b": ROOT + "rubble.png",
	"rubble_dry_c": ROOT + "bone_slag.png",
	"rock_pile": ROOT + "rubble.png",
	"bones": ROOT + "bone_slag.png",
	"skull_arch": ROOT + "iron_arch.png",
	"pipe_valve": DRAIN_PUMP,
	"broken_machine": ROOT + "press_machine.png",
	"life_remains": ROOT + "ore_cart.png",
	"fire_vent": ROOT + "smelter.png",
	"girder_l": ROOT + "beam.png",
	"girder_r": ROOT + "beam.png",
	"warning_plate": ROOT + "warning_plate.png",
	"fence": ROOT + "fence.png",
	"chain": ROOT + "chain.png",
	"door_arch": ROOT + "iron_arch.png",
}

const BURIAL := {
	"grave_cross": ROOT + "grave_marker.png",
	"statue": ROOT + "keeper_reliquary.png",
	"stone_1": ROOT + "grave_marker.png",
	"stone_2": ROOT + "grave_marker.png",
	"stone_3": ROOT + "keeper_reliquary.png",
	"stone_4": ROOT + "coffin_rack.png",
	"tree_a": ROOT + "coffin_rack.png",
	"tree_b": ROOT + "coffin_rack.png",
	"bush_s": ROOT + "bone_slag.png",
	"bones": ROOT + "bone_slag.png",
	"balustrade": ROOT + "fence.png",
	"door_arch": ROOT + "iron_arch.png",
	"rubble_dry": ROOT + "rubble.png",
	"rubble_dry_b": ROOT + "rubble.png",
	"rubble_dry_c": ROOT + "bone_slag.png",
}

const BRANCH_PIT := {
	"grave_cross": ROOT + "grave_marker.png",
	"statue": ROOT + "keeper_reliquary.png",
	"stone_1": ROOT + "grave_marker.png",
	"stone_2": ROOT + "grave_marker.png",
	"stone_3": ROOT + "keeper_reliquary.png",
	"stone_4": ROOT + "coffin_rack.png",
	"bush_s": ROOT + "bone_slag.png",
	"bones": ROOT + "bone_slag.png",
	"balustrade": ROOT + "fence.png",
	"door_arch": ROOT + "iron_arch.png",
	"rubble_dry": ROOT + "rubble.png",
	"rubble_dry_b": ROOT + "rubble.png",
	"rubble_dry_c": ROOT + "bone_slag.png",
}


static func path_for(site_id: String, prop_key: String, fallback_path: String) -> String:
	var table: Dictionary = {}
	if site_id == "stage01":
		table = BURIAL if BURIAL.has(prop_key) else WORKSHOP
	elif site_id == "branch01":
		table = BRANCH_PIT
	elif site_id == "stage04":
		table = WORKSHOP
	else:
		return fallback_path
	if not table.has(prop_key):
		return fallback_path
	var candidate := String(table[prop_key])
	return candidate if DensityTextures.image_exists(candidate) else fallback_path


static func build_backdrop(host: Node2D) -> bool:
	var site := _site_id(host)
	if site != "stage01" and site != "stage04" and site != "branch01" and site != "stage02" and site != "branch02":
		return false
	var is_pit_vault := site == "branch01" or site == "stage02"
	var plates := BRANCH01_PLATE if is_pit_vault else STAGE01_PLATE
	for name in plates:
		if not DensityTextures.image_exists(ROOT + String(name)):
			return false
	var void_layer := CanvasLayer.new()
	void_layer.name = "ParallaxVoid"
	void_layer.layer = -11
	void_layer.follow_viewport_enabled = false
	host.add_child(void_layer)
	var void_rect := ColorRect.new()
	void_rect.name = "Void"
	void_rect.color = Color(0.025, 0.04, 0.05) if is_pit_vault else Color(0.03, 0.038, 0.048)
	void_rect.size = Vector2(640, 360)
	void_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	void_layer.add_child(void_rect)
	var layer := CanvasLayer.new()
	layer.name = "ParallaxBackdrop"
	layer.layer = -10
	layer.follow_viewport_enabled = false
	host.add_child(layer)
	var scrolls := [
		Vector2(0.03, 0.015),
		Vector2(0.09, 0.025),
		Vector2(0.18, 0.05),
		Vector2(0.30, 0.075),
		Vector2(0.45, 0.11),
		Vector2(0.68, 0.16),
	]
	var tints := [
		Color(0.82, 0.92, 0.96),
		Color(0.88, 0.96, 0.98, 0.85),
		Color(0.84, 0.94, 0.96),
		Color(0.86, 0.96, 0.92, 0.88),
		Color.WHITE,
		Color(0.88, 0.94, 0.96),
	] if is_pit_vault else [
		Color(0.84, 0.90, 0.96),
		Color(0.92, 0.96, 1.0, 0.85),
		Color(0.90, 0.93, 0.98),
		Color(0.96, 0.94, 0.94, 0.88),
		Color.WHITE,
		Color(0.92, 0.94, 0.98),
	]
	var suffixes := ["sky", "deep_mist", "far", "mid_mist", "mid", "near_bg"]
	for i in plates.size():
		_add_site_plate(layer, "Authored_" + suffixes[i], ROOT + String(plates[i]), scrolls[i], tints[i])
	var fg_name := BRANCH01_FG if is_pit_vault else STAGE01_FG
	if site != "stage02" and DensityTextures.image_exists(ROOT + fg_name):
		var fg_layer := CanvasLayer.new()
		fg_layer.name = "ParallaxForeground"
		fg_layer.layer = 4
		fg_layer.follow_viewport_enabled = false
		host.add_child(fg_layer)
		_add_site_plate(fg_layer, "Authored_fg", ROOT + fg_name, Vector2(1.24, 0.24), Color.WHITE)
	var atmo := CanvasLayer.new()
	atmo.name = "SiteAtmosphereLayer"
	atmo.layer = -9
	atmo.follow_viewport_enabled = false
	host.add_child(atmo)
	var mood := CanvasModulate.new()
	mood.name = "MoodTint"
	if is_pit_vault:
		mood.color = Color(0.78, 0.88, 0.90)
	else:
		mood.color = Color(0.80, 0.86, 0.90) if (site == "stage01" or site == "branch02") else Color(0.76, 0.84, 0.92)
	host.add_child(mood)
	if is_pit_vault:
		_grade_pit_vault(host, atmo)
	else:
		_grade_cemetery_factory(host, atmo, site == "stage01" or site == "branch02")
	return true


static func _site_id(host: Node2D) -> String:
	var raw_val: Variant = host.get("stage_id")
	var raw := String(raw_val) if raw_val != null else ""
	if raw != "":
		return raw
	var scene := String(host.scene_file_path).to_lower()
	if "stage04b" in scene:
		return "stage04b"
	if "stage04" in scene or "level07b" in scene:
		return "stage04"
	if "stage02" in scene:
		return "stage02"
	if "branch02" in scene:
		return "branch02"
	if "branch01" in scene:
		return "branch01"
	if "stage01" in scene or "level01" in scene:
		return "stage01"
	return ""


static func _add_site_plate(parent: Node, node_name: String, path: String, scroll: Vector2,
		tint: Color = Color.WHITE) -> void:
	var tex := DensityTextures.load_texture(path)
	if tex == null:
		return
	var p := Parallax2D.new()
	p.name = node_name
	p.scroll_scale = scroll
	p.follow_viewport = false
	p.repeat_size = Vector2(float(tex.get_width()), 0.0)
	p.repeat_times = Level01Parallax.copies_for_view(float(tex.get_width()))
	parent.add_child(p)
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = tex
	spr.centered = false
	spr.texture_filter = DensityTextures.preferred_canvas_filter()
	spr.modulate = tint
	p.add_child(spr)


static func _grade_cemetery_factory(host: Node2D, backdrop: CanvasLayer, warm_pit: bool) -> void:
	var veil := Node2D.new()
	veil.name = "SiteAtmosphere"
	backdrop.add_child(veil)
	_wash(veil, "WindowCyan", Vector2.ZERO, Vector2(640, 176), FURNACE_TOP_GLOW)
	if warm_pit:
		_wash(veil, "HearthAmber", Vector2(0, 268), Vector2(640, 92), FURNACE_PIT_GLOW)
	Level01Parallax.light_tops(host, FURNACE_LIP, ["Platforms"])
	Level01Parallax.add_light_pools(host, {"light_pool": FURNACE_POOL})


static func _grade_pit_vault(host: Node2D, backdrop: CanvasLayer) -> void:
	var veil := Node2D.new()
	veil.name = "SiteAtmosphere"
	backdrop.add_child(veil)
	_wash(veil, "ShaftCyan", Vector2.ZERO, Vector2(640, 184), PIT_TOP_GLOW)
	_wash(veil, "SlagHaze", Vector2(0, 272), Vector2(640, 88), PIT_SLAG_GLOW)
	Level01Parallax.light_tops(host, PIT_LIP, ["Platforms"])
	Level01Parallax.add_light_pools(host, {"light_pool": PIT_POOL})


static func _wash(parent: Node, node_name: String, pos: Vector2, size: Vector2, color: Color) -> void:
	var grad := Gradient.new()
	var fade := Color(color.r, color.g, color.b, 0.0)
	if pos.y <= 0.5:
		grad.colors = PackedColorArray([color, fade])
	else:
		grad.colors = PackedColorArray([fade, color])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(0.0, 1.0)
	gtex.width = 4
	gtex.height = maxi(16, int(size.y))
	var rect := TextureRect.new()
	rect.name = node_name
	rect.position = pos
	rect.size = size
	rect.texture = gtex
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
