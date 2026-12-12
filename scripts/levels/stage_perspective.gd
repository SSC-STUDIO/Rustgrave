extends Node2D
## Coordinates the shared room dressing and chooses a 3D stage or the layered 2D fallback.

const FLOOR_Y := ChapterLayout.FLOOR_Y
const CAMERA_BOTTOM_LIMIT := 468
const CAMERA_VERTICAL_OFFSET := -32.0

const DECK_TOP_Y := 304.0
const DECK_BOTTOM_Y := 325.0
const ARCH_TOP_Y := 323.0
const WATERLINE_Y := 424.0
const ARCH_BOTTOM_Y := 430.0
const WATER_BOTTOM_Y := 482.0

const DECK_SHADER := preload("res://assets/shaders/perspective_deck_2d.gdshader")
const ARCH_SHADER := preload("res://assets/shaders/perspective_arch_2d.gdshader")
const WATER_SHADER := preload("res://assets/shaders/perspective_water_2d.gdshader")
const RAIN_SHADER := preload("res://assets/shaders/perspective_rain_2d.gdshader")
const SHAFT_SHADER := preload("res://assets/shaders/perspective_light_shaft.gdshader")
const VISTA_SHADER := preload("res://assets/shaders/perspective_vista_2d.gdshader")

const BIOME_VISTAS := {
	"undercroft": "res://assets/env/authored/biome_undercroft_sky.png",
	"ossuary": "res://assets/env/authored/branch01_ossuary_sky.png",
	"industrial": "res://assets/env/authored/biome_factory_sky.png",
	"ramparts": "res://assets/env/authored/biome_ramparts_sky.png",
	"graveyard": "res://assets/env/authored/biome_graveyard_sky.png",
	"cathedral": "res://assets/env/authored/biome_cathedral_sky.png",
	"belltower": "res://assets/env/authored/biome_belltower_sky.png",
	"forge": "res://assets/env/authored/biome_forge_sky.png",
}
## Room-aware sub-biome 2560x1440 panoramas so deeper halls, branches, and boss
## chambers transition across distinct distant vistas instead of reusing one sky.
const SUB_BIOME_VISTAS := {
	"gauntlet/A3": "res://assets/env/authored/vista_factory_pressworks.png",
	"gauntlet/A6": "res://assets/env/authored/vista_factory_pressworks.png",
	"gauntlet/A9": "res://assets/env/authored/vista_undercroft_sluice_basin.png",
	"gauntlet/A11": "res://assets/env/authored/vista_undercroft_drowned_belfry.png",
	"gauntlet/A14": "res://assets/env/authored/vista_cathedral_wax_archive.png",
	"gauntlet/A16": "res://assets/env/authored/vista_cathedral_ruined_nave.png",
	"gauntlet/A21": "res://assets/env/authored/vista_belltower_casting_shaft.png",
	"gauntlet/A25": "res://assets/env/authored/vista_forge_mother_mold.png",
	"stage01/S3": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage01/S3_KEEPER": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage01/S4": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage01/S4_GATE": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage01/S5": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage04/S1": "res://assets/env/authored/vista_factory_pressworks.png",
	"stage04/S3": "res://assets/env/authored/vista_factory_pressworks.png",
	"branch02/B1": "res://assets/env/authored/vista_factory_pressworks.png",
	"branch02/B2": "res://assets/env/authored/vista_factory_pressworks.png",
	"branch02/B3": "res://assets/env/authored/vista_factory_pressworks.png",
	"branch01/B3": "res://assets/env/authored/vista_ossuary_bone_vault.png",
	"branch01/B4": "res://assets/env/authored/vista_ossuary_bone_vault.png",
	"branch01/B5": "res://assets/env/authored/vista_ossuary_bone_vault.png",
	"stage02/S3": "res://assets/env/authored/vista_undercroft_sluice_basin.png",
	"stage02/S4": "res://assets/env/authored/vista_undercroft_sluice_basin.png",
	"stage02/S5": "res://assets/env/authored/vista_undercroft_drowned_belfry.png",
	"stage02/S6": "res://assets/env/authored/vista_undercroft_drowned_belfry.png",
	"stage03/S3": "res://assets/env/authored/vista_cathedral_ruined_nave.png",
	"stage03/S4": "res://assets/env/authored/vista_cathedral_ruined_nave.png",
	"stage03/S5": "res://assets/env/authored/vista_cathedral_ruined_nave.png",
	"branch03/B1": "res://assets/env/authored/vista_cathedral_wax_archive.png",
	"branch03/B2": "res://assets/env/authored/vista_cathedral_wax_archive.png",
	"branch03/B3": "res://assets/env/authored/vista_cathedral_wax_archive.png",
	"stage04b/S3": "res://assets/env/authored/vista_graveyard_storm_ridge.png",
	"stage05/S3": "res://assets/env/authored/vista_belltower_casting_shaft.png",
	"stage05/S4": "res://assets/env/authored/vista_belltower_casting_shaft.png",
	"branch04/B1": "res://assets/env/authored/vista_belltower_casting_shaft.png",
	"branch04/B2": "res://assets/env/authored/vista_belltower_casting_shaft.png",
	"stage06/S4": "res://assets/env/authored/vista_ramparts_cliff_stables.png",
	"stage06/S5": "res://assets/env/authored/vista_ramparts_cliff_stables.png",
	"branch05/B1": "res://assets/env/authored/vista_ramparts_cliff_stables.png",
	"branch05/B2": "res://assets/env/authored/vista_ramparts_cliff_stables.png",
	"stage08_true/T3": "res://assets/env/authored/vista_forge_mother_mold.png",
	"stage08_true/T4": "res://assets/env/authored/vista_forge_mother_mold.png",
}
const AUTHORED_SITE_ART := preload("res://scripts/levels/authored_site_art.gd")
const MEGA_SET_DRESSING := preload("res://scripts/levels/mega_set_dressing.gd")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const SURFACE_DIR := "res://assets/env/authored/"
const STONE_SURFACE := ["mat_stone_weathered.png", 0.60]
const BIOME_SURFACES := {
	"industrial": ["mat_iron_riveted.png", 0.62],
	"undercroft": ["mat_moss_masonry.png", 0.65],
	"ossuary": ["mat_moss_masonry.png", 0.65],
	"forge": ["mat_basalt_forge.png", 0.65],
}
const REAR_PLANE_PROPS := [
	"cathedral_pillar_hd.png", "forge_brazier_pillar_hd.png", "skull_column_hd.png",
	"cathedral_window_hd.png", "rampart_ruin_tower_hd.png", "door_arch_hd.png", "grave_tree_hd.png",
]

const THEME_PALETTES := {
	"ramparts": {
		"metal": 0.0,
		"forge": 0.0,
		"water_top": 380.0,
		"wetness": 0.56,
		"top_stone": Color(0.56, 0.55, 0.47),
		"stone_var": Color(0.42, 0.44, 0.38),
		"bevel_rim": Color(0.74, 0.72, 0.60),
		"grout": Color(0.16, 0.19, 0.19),
		"curb": Color(0.54, 0.52, 0.44),
		"masonry": Color(0.24, 0.27, 0.25),
		"moss": Color(0.18, 0.27, 0.17),
		"soffit": Color(0.08, 0.11, 0.12),
		"water_bounce": Color(0.44, 0.32, 0.27),
		"sky_refl": Color(0.34, 0.28, 0.25),
		"deep_water": Color(0.10, 0.09, 0.10),
		"pier_refl": Color(0.06, 0.06, 0.07),
		"foam": Color(0.78, 0.88, 0.87),
		"grass": Color(0.28, 0.37, 0.24),
		"horizon_glow": Color(0.62, 0.72, 0.80, 0.18),
		"shaft_col": Color(0.78, 0.88, 0.86),
		"shaft_strength": 0.26,
		"frame_shadow": Color(0.065, 0.075, 0.085),
	},
	"graveyard": {
		"metal": 0.0,
		"forge": 0.0,
		"water_top": 294.0,
		"wetness": 0.62,
		"top_stone": Color(0.46, 0.47, 0.45),
		"stone_var": Color(0.35, 0.37, 0.37),
		"bevel_rim": Color(0.64, 0.66, 0.62),
		"grout": Color(0.13, 0.15, 0.17),
		"curb": Color(0.44, 0.45, 0.43),
		"masonry": Color(0.20, 0.22, 0.24),
		"moss": Color(0.15, 0.24, 0.17),
		"soffit": Color(0.07, 0.09, 0.11),
		"water_bounce": Color(0.30, 0.44, 0.46),
		"sky_refl": Color(0.42, 0.54, 0.58),
		"deep_water": Color(0.10, 0.16, 0.20),
		"pier_refl": Color(0.05, 0.08, 0.10),
		"foam": Color(0.74, 0.84, 0.88),
		"grass": Color(0.22, 0.31, 0.22),
		"horizon_glow": Color(0.62, 0.74, 0.78, 0.38),
		"shaft_col": Color(0.72, 0.82, 0.90),
		"shaft_strength": 0.24,
		"frame_shadow": Color(0.07, 0.10, 0.11),
	},
	"undercroft": {
		"metal": 0.0,
		"forge": 0.0,
		"water_top": 388.0,
		"wetness": 0.65,
		"top_stone": Color(0.36, 0.43, 0.34),
		"stone_var": Color(0.28, 0.35, 0.28),
		"bevel_rim": Color(0.54, 0.63, 0.47),
		"grout": Color(0.10, 0.14, 0.12),
		"curb": Color(0.34, 0.41, 0.32),
		"masonry": Color(0.17, 0.23, 0.19),
		"moss": Color(0.14, 0.28, 0.16),
		"soffit": Color(0.05, 0.08, 0.07),
		"water_bounce": Color(0.28, 0.54, 0.40),
		"sky_refl": Color(0.22, 0.44, 0.35),
		"deep_water": Color(0.06, 0.13, 0.11),
		"pier_refl": Color(0.03, 0.06, 0.05),
		"foam": Color(0.54, 0.82, 0.66),
		"grass": Color(0.18, 0.30, 0.18),
		"horizon_glow": Color(0.32, 0.54, 0.44, 0.14),
		"shaft_col": Color(0.56, 0.78, 0.70),
		"shaft_strength": 0.14,
		"frame_shadow": Color(0.06, 0.10, 0.08),
	},
	"cathedral": {
		"metal": 0.0,
		"forge": 0.0,
		"water_top": 404.0,
		"wetness": 0.36,
		"top_stone": Color(0.42, 0.44, 0.49),
		"stone_var": Color(0.33, 0.35, 0.41),
		"bevel_rim": Color(0.62, 0.64, 0.70),
		"grout": Color(0.11, 0.12, 0.16),
		"curb": Color(0.40, 0.42, 0.47),
		"masonry": Color(0.18, 0.20, 0.24),
		"moss": Color(0.14, 0.18, 0.22),
		"soffit": Color(0.06, 0.07, 0.10),
		"water_bounce": Color(0.30, 0.38, 0.50),
		"sky_refl": Color(0.26, 0.34, 0.44),
		"deep_water": Color(0.07, 0.09, 0.13),
		"pier_refl": Color(0.04, 0.05, 0.07),
		"foam": Color(0.68, 0.76, 0.88),
		"grass": Color(0.20, 0.24, 0.26),
		"horizon_glow": Color(0.48, 0.56, 0.70, 0.12),
		"shaft_col": Color(0.68, 0.78, 0.94),
		"shaft_strength": 0.17,
		"frame_shadow": Color(0.07, 0.08, 0.10),
	},
	"belltower": {
		"metal": 0.2,
		"forge": 0.0,
		"water_top": 398.0,
		"wetness": 0.40,
		"top_stone": Color(0.46, 0.44, 0.42),
		"stone_var": Color(0.36, 0.35, 0.35),
		"bevel_rim": Color(0.66, 0.62, 0.56),
		"grout": Color(0.12, 0.13, 0.15),
		"curb": Color(0.44, 0.42, 0.40),
		"masonry": Color(0.20, 0.21, 0.23),
		"moss": Color(0.16, 0.20, 0.18),
		"soffit": Color(0.06, 0.07, 0.09),
		"water_bounce": Color(0.36, 0.42, 0.48),
		"sky_refl": Color(0.32, 0.40, 0.48),
		"deep_water": Color(0.08, 0.11, 0.15),
		"pier_refl": Color(0.04, 0.06, 0.08),
		"foam": Color(0.72, 0.78, 0.84),
		"grass": Color(0.22, 0.26, 0.22),
		"horizon_glow": Color(0.56, 0.62, 0.70, 0.14),
		"shaft_col": Color(0.76, 0.80, 0.88),
		"shaft_strength": 0.18,
		"frame_shadow": Color(0.07, 0.08, 0.09),
	},
	"industrial": {
		"metal": 1.0,
		"forge": 0.0,
		"water_top": 408.0,
		"wetness": 0.44,
		"top_stone": Color(0.33, 0.37, 0.41),
		"stone_var": Color(0.25, 0.28, 0.32),
		"bevel_rim": Color(0.55, 0.60, 0.64),
		"grout": Color(0.08, 0.09, 0.11),
		"curb": Color(0.31, 0.34, 0.38),
		"masonry": Color(0.16, 0.18, 0.21),
		"moss": Color(0.14, 0.18, 0.18),
		"soffit": Color(0.05, 0.06, 0.08),
		"water_bounce": Color(0.40, 0.36, 0.30),
		"sky_refl": Color(0.22, 0.28, 0.33),
		"deep_water": Color(0.06, 0.08, 0.10),
		"pier_refl": Color(0.03, 0.04, 0.05),
		"foam": Color(0.58, 0.66, 0.70),
		"grass": Color(0.18, 0.22, 0.20),
		"horizon_glow": Color(0.42, 0.54, 0.62, 0.08),
		"shaft_col": Color(0.62, 0.76, 0.86),
		"shaft_strength": 0.12,
		"frame_shadow": Color(0.06, 0.07, 0.08),
	},
	"forge": {
		"metal": 1.0,
		"forge": 1.0,
		"water_top": 406.0,
		"wetness": 0.22,
		"top_stone": Color(0.36, 0.31, 0.28),
		"stone_var": Color(0.26, 0.22, 0.21),
		"bevel_rim": Color(0.68, 0.46, 0.32),
		"grout": Color(0.08, 0.06, 0.06),
		"curb": Color(0.34, 0.28, 0.25),
		"masonry": Color(0.17, 0.15, 0.16),
		"moss": Color(0.20, 0.14, 0.10),
		"soffit": Color(0.06, 0.04, 0.05),
		"water_bounce": Color(0.92, 0.44, 0.16),
		"sky_refl": Color(0.48, 0.20, 0.09),
		"deep_water": Color(0.11, 0.05, 0.04),
		"pier_refl": Color(0.05, 0.03, 0.03),
		"foam": Color(1.0, 0.66, 0.30),
		"grass": Color(0.22, 0.18, 0.14),
		"horizon_glow": Color(0.84, 0.42, 0.18, 0.10),
		"shaft_col": Color(0.92, 0.56, 0.32),
		"shaft_strength": 0.13,
		"frame_shadow": Color(0.07, 0.05, 0.05),
	},
}

static var _ruin_island_tex: Texture2D = null

var _host: Node2D
var _theme_id: String = "ramparts"
const Route := preload("res://scripts/data/campaign_route.gd")
var _region_end := 0
var _power := 0.0
var _restoring := false
var _rig: Stage3DBackdrop
var _base_shafts := 0.0
var _stage_id: String = ""
var _room_id: String = ""
var _ground_style: String = "arched_viaduct"
var _ground_mode: int = 0
var _outdoors: bool = false
var _authored_site: bool = false
var _room_w: float = 1280.0
var _time: float = 0.0
var _shader_mats: Array[ShaderMaterial] = []
var _rain_rect: ColorRect
var _rain_mat: ShaderMaterial
var _shaft_mat: ShaderMaterial
var _votive: Polygon2D
var _vista_mat: ShaderMaterial
var _horizon_sprite: Node2D
var _foreground_node: _ForegroundFrameLayer
var _deck_detail: _DeckDetailLayer
var _actor_shadows: _ActorContactShadowLayer
var _use_3d_stage: bool = false
var _elevated_rects: Array[Rect2] = []
var _shadow_surfaces: Array[Rect2] = []


static func apply(host: Node2D, layout: StageRoomBuilder, use_3d: bool) -> Node2D:
	if host == null or not is_instance_valid(host) or layout == null:
		return null
	for old_name in ["PerspectiveStage", "PerspectiveAtmosphere", "PerspectiveForeground"]:
		var stale := host.get_node_or_null(old_name)
		if stale != null:
			host.remove_child(stale)
			stale.queue_free()

	var self_script := load("res://scripts/levels/stage_perspective.gd") as GDScript
	var stage := self_script.new() as Node2D
	stage.name = "PerspectiveStage"
	stage._host = host
	stage._use_3d_stage = use_3d
	var stage_id := layout.level_id()
	var room_id := String(host.get("current_room_id")) if host.get("current_room_id") != null else ""
	stage._stage_id = stage_id
	stage._room_id = room_id
	stage._theme_id = "ossuary" if stage_id == "branch01" else _resolve_theme_id(layout.theme())
	stage._ground_style = _resolve_ground_style(stage_id, room_id, stage._theme_id)
	stage._ground_mode = _ground_style_to_mode(stage._ground_style)
	stage._room_w = float(maxi(640, layout.east_limit()))
	stage._authored_site = stage_id in ["stage01", "stage02", "stage04", "branch01", "branch02"]
	host.add_child(stage)
	# Contact shadows share the rear props' depth and draw behind them.
	host.move_child(stage, 0)
	stage._build(layout)
	return stage


static func _resolve_ground_style(stage_id: String, room_id: String, theme_id: String) -> String:
	# Rule #9: Only genuine aqueduct/chasm/slag-bridge rooms use open arched viaducts.
	if stage_id == "stage02":
		return "arched_viaduct"
	if stage_id == "stage01":
		return "arched_viaduct" if room_id == "S2_BRIDGE" else "factory_subfloor"
	if stage_id in ["stage04", "branch02"]:
		return "factory_subfloor"
	if stage_id in ["stage04b", "branch01"]:
		return "earth_mound"
	if stage_id in ["stage03", "branch03", "stage05", "branch04"]:
		return "cathedral_foundation"
	if stage_id == "stage06":
		return "arched_viaduct" if room_id in ["S2", "S4"] else "battlement_wall"
	if stage_id == "branch05":
		return "battlement_wall"
	if stage_id in ["stage07", "stage08_true"]:
		return "arched_viaduct"
	match theme_id:
		"industrial":
			return "factory_subfloor"
		"graveyard", "ossuary":
			return "earth_mound"
		"cathedral", "belltower":
			return "cathedral_foundation"
		"ramparts":
			return "battlement_wall"
		_:
			return "arched_viaduct"


static func _ground_style_to_mode(style: String) -> int:
	match style:
		"factory_subfloor":
			return 1
		"earth_mound":
			return 2
		"cathedral_foundation":
			return 3
		"battlement_wall":
			return 4
		_:
			return 0


static func _resolve_theme_id(raw: String) -> String:
	if THEME_PALETTES.has(raw):
		return raw
	if raw == "forge_core":
		return "forge"
	if raw == "town" or raw == "rust_town":
		return "ramparts"
	return "ramparts"


func _palette() -> Dictionary:
	# The ossuary shares the undercroft's damp, interior masonry palette.
	return THEME_PALETTES["undercroft" if _theme_id == "ossuary" else _theme_id]


func _build(layout: StageRoomBuilder) -> void:
	if _stage_id == "gauntlet":
		_region_end = Route.SECTIONS[Route.section_index(Route.anchor(_room_id))].to
		_power = 1.0 if not TrialRun.active() and SaveData.has_flag("a%d_boss_dead" % _region_end) else 0.0
		GameEvents.battle_room_cleared.connect(_on_region_clear)
	var pal := _palette()
	_outdoors = not layout.indoors()
	_fix_authored_site_framing()
	var spans := _collect_and_switch_floor_spans()
	if _use_3d_stage and _stage_id == "gauntlet" and Stage3DBackdrop.Hall.SETS.has(Route.set_number(_room_id)):
		preload("res://scripts/visuals/campaign_fittings.gd").install(_host)
		var decor := _host.get_node_or_null("Decor") as Node2D
		if decor != null:
			for prop in decor.get_children():
				if prop is Sprite2D or prop is TorchLight or prop.has_meta("prop_key"):
					prop.hide()
	else:
		_upgrade_legacy_props(pal)
		MEGA_SET_DRESSING.decorate(_host, _stage_id, _room_id, pal, spans, _outdoors, _room_w)
		_add_prop_contact_shadows(pal)
	var specs := _compute_arch_specs(spans)
	var pits := _collect_pit_spans(spans)

	if _use_3d_stage:
		var stage_3d := Stage3DBackdrop.new()
		_rig = stage_3d
		stage_3d.name = "Stage3DBackdrop"
		add_child(stage_3d)
		stage_3d.setup(_host, _theme_id, _ground_mode, _outdoors,
				_room_w, spans, pits, _elevated_rects, pal)
		_build_actor_contact_shadows(pal)
	else:
		if _ground_mode == 0 or not pits.is_empty():
			_build_water_plane(pal, _build_bridge_mask_tex(specs))
		_build_pit_basins(pal, pits)
		_build_bridge_geometry(pal, specs)
		_build_atmosphere_backdrop(pal)

	if _region_end != 0:
		_apply_power()
	_build_deck_details(pal, specs)
	_build_foreground_framing(pal)
	_sync_uniforms(0.0)
	call_deferred("_tame_platform_toplights")


func _on_region_clear(room: String) -> void:
	if room != _room_id or Route.number(room) != _region_end or _power >= 1.0 or _restoring:
		return
	_restoring = true
	var cue := {6: &"gear_creak", 11: &"gate", 16: &"nest_light", 21: &"bell_toll", 25: &"forge_pulse"}
	Sfx.play(cue[_region_end], 0.0, -10.0)


func _apply_power() -> void:
	var amount := smoothstep(0.0, 1.0, _power)
	if _rig != null:
		_rig.set_region_power(_region_end, amount)
	if _votive != null:
		_votive.modulate = Color("#5e6a8b").lerp(Color("#94b4e1"), amount)
	if _shaft_mat != null:
		var gain := 1.8 if _region_end == 16 else (0.6 if _region_end == 25 else 1.25)
		_shaft_mat.set_shader_parameter("strength", _base_shafts * lerpf(0.72, gain, amount))


func _build_actor_contact_shadows(pal: Dictionary) -> void:
	_actor_shadows = _ActorContactShadowLayer.new()
	_actor_shadows.name = "ActorContactShadows"
	_actor_shadows.z_index = -3
	_actor_shadows.host = _host
	_actor_shadows.surfaces = _shadow_surfaces
	var tint: Color = pal["soffit"]
	_actor_shadows.shadow_col = Color(tint.r, tint.g, tint.b, 0.56)
	add_child(_actor_shadows)


func _tame_platform_toplights() -> void:
	if _host == null or not is_instance_valid(_host):
		return
	var plats := _host.get_node_or_null("Platforms")
	if plats == null:
		return
	for child in plats.get_children():
		var tl := child.get_node_or_null("TopLight") as CanvasItem
		if tl != null:
			tl.visible = false


func _fix_authored_site_framing() -> void:
	if not _authored_site:
		return
	var fg := _host.get_node_or_null("ParallaxForeground/Authored_fg") as Parallax2D
	if fg != null:
		fg.scroll_scale.y = 0.0
	var bd := _host.get_node_or_null("ParallaxBackdrop")
	if bd != null:
		for child in bd.get_children():
			var layer := child as Parallax2D
			if layer != null:
				layer.scroll_scale.y = minf(layer.scroll_scale.y, 0.025)


func _collect_and_switch_floor_spans() -> Array[Dictionary]:
	var platforms := _host.get_node_or_null("Platforms")
	var floor_rects: Array[Rect2] = []
	if platforms != null:
		for child in platforms.get_children():
			var platform := child as SolidPlatform
			if platform == null:
				continue
			var label := String(platform.name)
			if label.begins_with("Ceiling") or label.begins_with("Wall") or label.begins_with("Side"):
				continue
			var rect := Rect2(platform.position, platform.size)
			if rect.position.y >= FLOOR_Y + 12.0:
				# Pit beds are dressed by the water and basin instead of the floor.
				platform.set_bridge_deck_mode(true)
			elif absf(rect.position.y - FLOOR_Y) <= 3.5 and rect.size.y >= 40.0 and rect.size.x >= 16.0:
				platform.set_bridge_deck_mode(true)
				floor_rects.append(rect)
				_shadow_surfaces.append(rect)
			else:
				_shadow_surfaces.append(rect)
				# Moving and temporary surfaces own their visuals. A static mesh
				# would leave a phantom foothold after collapse or extinguishing.
				if platform is CandleBridge or platform is CollapsingPlatform or platform is ConveyorBelt:
					continue
				if _use_3d_stage and rect.size.x >= 12.0 and rect.size.y <= 32.0:
					platform.set_bridge_deck_mode(true)
					_elevated_rects.append(rect)
				else:
					platform.use_painterly_beam()

	if floor_rects.is_empty() and not _use_3d_stage:
		return [{"x0": 0.0, "x1": _room_w, "y": FLOOR_Y}]

	floor_rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var spans: Array[Dictionary] = []
	for rect in floor_rects:
		if spans.is_empty() or rect.position.x > float(spans[-1]["x1"]) or rect.position.y != float(spans[-1]["y"]):
			spans.append({"x0": rect.position.x, "x1": rect.end.x, "y": rect.position.y})
		else:
			spans[-1]["x1"] = maxf(float(spans[-1]["x1"]), rect.end.x)
	return spans


func _collect_pit_spans(spans: Array[Dictionary]) -> Array[Vector2]:
	var pits: Array[Vector2] = []
	if spans.is_empty():
		return pits
	var right := float(spans[0]["x1"])
	for i in range(1, spans.size()):
		var next_left := float(spans[i]["x0"])
		if next_left - right >= 16.0:
			pits.append(Vector2(right, next_left))
		right = maxf(right, float(spans[i]["x1"]))
	return pits


func _build_pit_basins(pal: Dictionary, pits: Array[Vector2]) -> void:
	if pits.is_empty():
		return
	var basin := _PitBasinLayer.new()
	basin.name = "PitSluiceBasins"
	basin.z_index = -5
	basin.pits = pits
	basin.masonry_col = pal["masonry"]
	basin.deep_col = pal["deep_water"]
	basin.grout_col = pal["grout"]
	add_child(basin)


func _compute_arch_specs(spans: Array[Dictionary]) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for seg in spans:
		var x0 := float(seg["x0"])
		var x1 := float(seg["x1"])
		var w := x1 - x0
		var pit_l := x0 > 20.0
		var pit_r := x1 < _room_w - 20.0
		var arch_count := 0.0
		var arch_start := 0.0
		var period := 224.0
		var rx := 74.0
		if w >= 164.0:
			var pad := 34.0
			var inner_w := w - pad * 2.0
			arch_count = float(maxi(1, roundi(inner_w / 224.0)))
			period = inner_w / arch_count
			arch_start = pad
			rx = clampf(period * 0.34, 46.0, 84.0)
		specs.append({
			"x0": x0,
			"x1": x1,
			"w": w,
			"pit_left": 1.0 if pit_l else 0.0,
			"pit_right": 1.0 if pit_r else 0.0,
			"arch_count": arch_count,
			"arch_start": arch_start,
			"period": period,
			"rx": rx,
		})
	return specs


func _build_bridge_mask_tex(specs: Array[Dictionary]) -> ImageTexture:
	var width := 512
	var img := Image.create(width, 1, false, Image.FORMAT_RGB8)
	for i in width:
		var wx := (float(i) + 0.5) / float(width) * _room_w
		var has_bridge := 0.0
		var is_pier := 0.0
		for spec in specs:
			var x0 := float(spec["x0"])
			var x1 := float(spec["x1"])
			if wx < x0 or wx > x1:
				continue
			has_bridge = 1.0
			var count := float(spec["arch_count"])
			if count < 0.5:
				is_pier = 1.0
				break
			var a_start := x0 + float(spec["arch_start"])
			var period := float(spec["period"])
			var rx := float(spec["rx"])
			var rel := wx - a_start
			var idx := clampf(floorf(rel / period), 0.0, count - 1.0)
			var cx := a_start + (idx + 0.5) * period
			var dist_k := absf(wx - cx) / maxf(rx, 1.0)
			if dist_k >= 0.86:
				is_pier = 1.0
			break
		img.set_pixel(i, 0, Color(has_bridge, is_pier, 0.0, 1.0))
	return ImageTexture.create_from_image(img)


func _build_water_plane(pal: Dictionary, mask_tex: ImageTexture) -> void:
	var water_top := float(pal["water_top"])
	var rect := ColorRect.new()
	rect.name = "WaterPlane"
	rect.z_index = -6
	rect.position = Vector2(-64.0, water_top)
	rect.size = Vector2(_room_w + 128.0, WATER_BOTTOM_Y - water_top)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("room_w", _room_w)
	mat.set_shader_parameter("water_top_y", water_top)
	mat.set_shader_parameter("waterline_y", WATERLINE_Y)
	mat.set_shader_parameter("horizon_fade_band", 12.0 if _outdoors else 20.0)
	mat.set_shader_parameter("is_forge", float(pal["forge"]))
	mat.set_shader_parameter("bridge_mask_tex", mask_tex)
	mat.set_shader_parameter("sky_refl_col", pal["sky_refl"])
	mat.set_shader_parameter("deep_water_col", pal["deep_water"])
	mat.set_shader_parameter("pier_refl_col", pal["pier_refl"])
	mat.set_shader_parameter("foam_col", pal["foam"])
	rect.material = mat
	add_child(rect)
	_shader_mats.append(mat)


func _build_bridge_geometry(pal: Dictionary, specs: Array[Dictionary]) -> void:
	var surface: Array = BIOME_SURFACES.get(_theme_id, STONE_SURFACE)
	var surface_tex: Texture2D
	if DensityTextures.hd_enabled:
		surface_tex = DensityTextures.load_texture(SURFACE_DIR + String(surface[0]))
	var tex_blend := float(surface[1])
	for i in specs.size():
		var spec := specs[i]
		var x0 := float(spec["x0"])
		var w := float(spec["w"])

		# 1. Oblique 2.5D top plane behind actors & grounded props (z = -4).
		var deck := ColorRect.new()
		deck.name = "ObliqueDeck_%d" % i
		deck.z_index = -4
		deck.position = Vector2(x0, DECK_TOP_Y)
		deck.size = Vector2(w, DECK_BOTTOM_Y - DECK_TOP_Y)
		deck.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var d_mat := ShaderMaterial.new()
		d_mat.shader = DECK_SHADER
		d_mat.set_shader_parameter("wetness", float(pal["wetness"]))
		d_mat.set_shader_parameter("slab_width", 34.0)
		d_mat.set_shader_parameter("span_x0", x0)
		d_mat.set_shader_parameter("span_x1", float(spec["x1"]))
		d_mat.set_shader_parameter("pit_left", float(spec["pit_left"]))
		d_mat.set_shader_parameter("pit_right", float(spec["pit_right"]))
		d_mat.set_shader_parameter("is_metal", float(pal["metal"]))
		d_mat.set_shader_parameter("is_outdoors", 1.0 if _outdoors and _theme_id == "graveyard" else 0.0)
		d_mat.set_shader_parameter("top_stone_col", pal["top_stone"])
		d_mat.set_shader_parameter("stone_var_col", pal["stone_var"])
		d_mat.set_shader_parameter("bevel_rim_col", pal["bevel_rim"])
		d_mat.set_shader_parameter("grout_col", pal["grout"])
		d_mat.set_shader_parameter("sky_refl_col", pal["sky_refl"])
		d_mat.set_shader_parameter("grass_col", pal["grass"])
		deck.material = d_mat
		add_child(deck)
		_shader_mats.append(d_mat)

		# 2. Front beveled coping curb + biome-authentic foundation (arches ONLY when ground_mode == 0).
		var arch := ColorRect.new()
		arch.name = "BridgeArches_%d" % i
		arch.z_index = -2
		arch.position = Vector2(x0, ARCH_TOP_Y)
		var bottom_y := ARCH_BOTTOM_Y if _ground_mode == 0 else WATER_BOTTOM_Y
		arch.size = Vector2(w, bottom_y - ARCH_TOP_Y)
		arch.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var a_mat := ShaderMaterial.new()
		a_mat.shader = ARCH_SHADER
		a_mat.set_shader_parameter("ground_mode", _ground_mode)
		a_mat.set_shader_parameter("is_ossuary", 1.0 if _theme_id == "ossuary" else 0.0)
		a_mat.set_shader_parameter("span_x0", x0)
		a_mat.set_shader_parameter("span_x1", float(spec["x1"]))
		a_mat.set_shader_parameter("pit_left", float(spec["pit_left"]))
		a_mat.set_shader_parameter("pit_right", float(spec["pit_right"]))
		a_mat.set_shader_parameter("slab_width", 34.0)
		a_mat.set_shader_parameter("arch_start_x", float(spec["arch_start"]))
		a_mat.set_shader_parameter("arch_period", float(spec["period"]))
		a_mat.set_shader_parameter("arch_count", float(spec["arch_count"]))
		a_mat.set_shader_parameter("arch_rx", float(spec["rx"]))
		a_mat.set_shader_parameter("arch_ry", 78.0)
		a_mat.set_shader_parameter("soffit_depth", 11.5)
		a_mat.set_shader_parameter("is_metal", float(pal["metal"]))
		a_mat.set_shader_parameter("is_forge", float(pal["forge"]))
		a_mat.set_shader_parameter("curb_col", pal["curb"])
		a_mat.set_shader_parameter("masonry_col", pal["masonry"])
		a_mat.set_shader_parameter("moss_col", pal["moss"])
		a_mat.set_shader_parameter("soffit_col", pal["soffit"])
		a_mat.set_shader_parameter("water_bounce_col", pal["water_bounce"])
		a_mat.set_shader_parameter("mortar_col", pal["grout"])
		if surface_tex != null:
			for mat in [d_mat, a_mat]:
				mat.set_shader_parameter("surface_tex", surface_tex)
				mat.set_shader_parameter("tex_blend", tex_blend)
		arch.material = a_mat
		add_child(arch)
		_shader_mats.append(a_mat)


func _build_deck_details(pal: Dictionary, specs: Array[Dictionary]) -> void:
	_deck_detail = _DeckDetailLayer.new()
	_deck_detail.name = "DeckSplashesAndGrass"
	_deck_detail.z_index = -3
	_deck_detail.spans = specs
	_deck_detail.draw_grass = _outdoors and _theme_id == "graveyard"
	_deck_detail.grass_col = pal["grass"]
	_deck_detail.foam_col = pal["foam"]
	add_child(_deck_detail)


func _upgrade_legacy_props(pal: Dictionary) -> void:
	if not DensityTextures.hd_enabled:
		return
	var light: Color = pal["shaft_col"]
	var rear_tint := Color(0.80 + light.r * 0.10, 0.80 + light.g * 0.10, 0.80 + light.b * 0.10)
	for folder_name in ["Decor", "CathedralDecor", "Props"]:
		var folder := _host.get_node_or_null(folder_name)
		if folder == null:
			continue
		for node in _descendants_of(folder):
			var spr := node as Sprite2D
			if spr == null or not spr.visible:
				continue
			var parent := spr.get_parent() as Node2D
			if parent == null:
				continue
			var feet: Vector2 = spr.get_meta("feet", Vector2.INF)
			# Foliage stores its feet on the sway pivot, in the pivot's parent space.
			if feet == Vector2.INF and parent.has_meta("prop_key") and parent.has_meta("feet"):
				feet = parent.transform.affine_inverse() * Vector2(parent.get_meta("feet"))
			var source := DensityTextures.source_path(spr.texture)
			var key := String(spr.get_meta("prop_key", source))
			var replacement := PropCatalog.painterly_path(key, _theme_id)
			if replacement != "" and replacement != source and source != AUTHORED_SITE_ART.DRAIN_PUMP:
				var tex := DensityTextures.load_texture(replacement)
				if tex != null:
					_replace_prop_texture(spr, tex, feet)
					source = replacement
			if source.get_file() in REAR_PLANE_PROPS:
				spr.z_as_relative = false
				spr.z_index = -3
				spr.self_modulate = rear_tint


func _add_prop_contact_shadows(pal: Dictionary) -> void:
	if not DensityTextures.hd_enabled:
		return
	var shadows := Node2D.new()
	shadows.name = "PropContactShadows"
	shadows.z_index = -3
	shadows.texture_filter = DensityTextures.preferred_canvas_filter()
	add_child(shadows)
	var shadow_tint: Color = pal["soffit"]
	shadow_tint.a = 0.46
	for folder_name in ["Decor", "CathedralDecor", "Props"]:
		var folder := _host.get_node_or_null(folder_name)
		if folder == null:
			continue
		for node in _descendants_of(folder):
			var spr := node as Sprite2D
			if spr == null or not spr.visible:
				continue
			var parent := spr.get_parent() as Node2D
			if parent == null:
				continue
			var feet: Vector2 = spr.get_meta("feet", Vector2.INF)
			if feet == Vector2.INF and parent.has_meta("prop_key") and parent.has_meta("feet"):
				feet = parent.transform.affine_inverse() * Vector2(parent.get_meta("feet"))
			if spr.texture != null and feet != Vector2.INF and not spr.has_meta("hang_top"):
				_add_prop_shadow(shadows, spr, parent.to_global(feet), shadow_tint)


func _replace_prop_texture(spr: Sprite2D, tex: Texture2D, feet: Vector2) -> void:
	var hanging := spr.has_meta("hang_top")
	var anchor := feet
	if hanging:
		anchor = spr.get_meta("hang_top")
	elif feet == Vector2.INF:
		var old_bottom := Level01Env.opaque_bottom_px(spr.texture)
		anchor = spr.transform * _prop_edge(spr, old_bottom + 1)
	spr.texture = tex
	spr.texture_filter = DensityTextures.preferred_canvas_filter()
	var bottom := -1 if hanging else Level01Env.opaque_bottom_px(tex)
	spr.position = anchor - spr.transform.basis_xform(_prop_edge(spr, bottom + 1))
	if not hanging and feet != Vector2.INF:
		spr.set_meta("opaque_bottom", bottom)


func _prop_edge(spr: Sprite2D, edge_y: int) -> Vector2:
	var rect := spr.get_rect()
	return Vector2(rect.get_center().x, rect.position.y + float(edge_y))


func _add_prop_shadow(layer: Node2D, spr: Sprite2D, feet: Vector2, tint: Color) -> void:
	var width := clampf(spr.get_rect().size.x * absf(spr.global_scale.x) * 0.78, 12.0, 96.0)
	var height := clampf(width * 0.13, 4.0, 10.0)
	var shadow := Sprite2D.new()
	shadow.texture = FxParticles.soft_glow()
	shadow.position = layer.to_local(feet)
	shadow.scale = Vector2(width, height) / shadow.texture.get_size()
	shadow.modulate = tint
	layer.add_child(shadow)


static func _descendants_of(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in root.get_children():
		out.append(child)
		out.append_array(_descendants_of(child))
	return out


static func _resolve_vista_path(stage_id: String, room_id: String, theme_id: String) -> String:
	var key := "%s/%s" % [stage_id, room_id]
	if SUB_BIOME_VISTAS.has(key):
		var sub_path := String(SUB_BIOME_VISTAS[key])
		if DensityTextures.image_exists(sub_path):
			return sub_path
	return String(BIOME_VISTAS[theme_id])


func _build_vista(atmo: CanvasLayer) -> bool:
	if not DensityTextures.hd_enabled:
		return false
	var path := _resolve_vista_path(_stage_id, _room_id, _theme_id)
	var vista_tex := DensityTextures.load_texture(path)
	if vista_tex == null:
		return false

	# Keep the authored parallax nodes available for the legacy backdrop fallback.
	var backdrop := _host.get_node_or_null("ParallaxBackdrop")
	if backdrop != null:
		for child in backdrop.get_children():
			if child is Parallax2D:
				child.hide()
	var foreground := _host.get_node_or_null("ParallaxForeground/Authored_fg") as Parallax2D
	if foreground != null:
		foreground.hide()

	var vista := TextureRect.new()
	vista.name = "BiomePanorama"
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.size = Vector2(PresentationMetrics.WORLD_SIZE)
	vista.texture = vista_tex
	vista.stretch_mode = TextureRect.STRETCH_SCALE
	vista.texture_filter = DensityTextures.preferred_canvas_filter()
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista_mat = ShaderMaterial.new()
	_vista_mat.shader = VISTA_SHADER
	_vista_mat.set_shader_parameter("room_w", _room_w)
	var tint := Vector3(0.90, 0.94, 0.96) if _outdoors else Vector3(0.84, 0.88, 0.94)
	_vista_mat.set_shader_parameter("vista_tint", tint)
	vista.material = _vista_mat
	atmo.add_child(vista)
	return true


## Use the same weathered stone surround as the freestanding lancets. Clip the
## glass to the inner arch, leaving the masonry and sill dark when power returns.
func _build_votive_window(atmo: CanvasLayer) -> void:
	var surround := Sprite2D.new()
	surround.name = "WindowRecess"
	surround.texture = preload("res://assets/hd/env/authored/cathedral_window_hd.png")
	surround.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	surround.centered = false
	var extent := Vector2(152, 216)
	surround.position = Vector2((PresentationMetrics.WORLD_SIZE.x - extent.x) * 0.5, 2)
	surround.scale = extent / surround.texture.get_size()
	surround.self_modulate = Color("#7983a0")
	atmo.add_child(surround)

	_votive = Polygon2D.new()
	_votive.name = "VotiveWindow"
	_votive.texture = Stage3DBackdrop.CAMPAIGN_GLASS
	_votive.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_votive.antialiased = true
	# Coordinates in the opening, measured from the crown to the sill.
	var outline := PackedVector2Array([
		Vector2(0, 1), Vector2(0, 0.31), Vector2(0.035, 0.23), Vector2(0.12, 0.15),
		Vector2(0.27, 0.08), Vector2(0.5, 0), Vector2(0.73, 0.08), Vector2(0.88, 0.15),
		Vector2(0.965, 0.23), Vector2(1, 0.31), Vector2(1, 1),
	])
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in outline:
		points.append((Vector2(0.26, 0.145) + p * Vector2(0.48, 0.615)) * surround.texture.get_size())
		uv.append(p * _votive.texture.get_size())
	_votive.polygon = points
	_votive.uv = uv
	surround.add_child(_votive)


func _build_atmosphere_backdrop(pal: Dictionary) -> void:
	var atmo := CanvasLayer.new()
	atmo.name = "PerspectiveAtmosphere"
	atmo.layer = -9
	atmo.follow_viewport_enabled = false
	_host.add_child(atmo)

	var used_hd_vista := _build_vista(atmo)
	if _region_end == 16:
		_build_votive_window(atmo)

	# 1. Soft misty horizon band unifying upper clouds and lower lake/canal reflections.
	var glow_col: Color = pal["horizon_glow"]
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(glow_col.r, glow_col.g, glow_col.b, 0.0),
		glow_col,
		Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.45),
		Color(glow_col.r, glow_col.g, glow_col.b, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.56, 0.78, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(0.0, 1.0)
	gtex.width = 4
	gtex.height = 140
	var haze := TextureRect.new()
	haze.name = "HorizonMistBand"
	haze.position = Vector2(0.0, 96.0 if _outdoors else 220.0)
	haze.size = Vector2(640.0, 128.0)
	haze.texture = gtex
	haze.stretch_mode = TextureRect.STRETCH_SCALE
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmo.add_child(haze)

	# 2. Fallback coastal ruin silhouette when an outdoor biome has no full HD vista plate.
	if _outdoors and not used_hd_vista:
		var island := Sprite2D.new()
		island.name = "DistantRuinIsland"
		island.texture = _get_ruin_island_tex()
		island.centered = false
		island.position = Vector2(0.0, 58.0)
		island.modulate = Color(0.76, 0.86, 0.85, 0.86) if _theme_id == "ramparts" else Color(0.62, 0.72, 0.78, 0.82)
		island.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		atmo.add_child(island)
		_horizon_sprite = island

	# 3. Diagonal crepuscular light shafts (very subtle on authored factory so plates breathe).
	var shaft := ColorRect.new()
	shaft.name = "VolumetricLightShafts"
	shaft.position = Vector2(0.0, 0.0)
	shaft.size = Vector2(640.0, 290.0)
	shaft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = SHAFT_SHADER
	_shaft_mat.set_shader_parameter("ray_col", pal["shaft_col"])
	var base_strength := float(pal["shaft_strength"]) * (0.45 if _authored_site else 0.85)
	_base_shafts = base_strength
	_shaft_mat.set_shader_parameter("strength", base_strength)
	shaft.material = _shaft_mat
	atmo.add_child(shaft)


func _build_foreground_framing(pal: Dictionary) -> void:
	var fg := CanvasLayer.new()
	fg.name = "PerspectiveForeground"
	fg.layer = 3
	fg.follow_viewport_enabled = false
	_host.add_child(fg)

	# Multi-plane atmospheric slanted rain overlay (visible outdoors when raining).
	_rain_rect = ColorRect.new()
	_rain_rect.name = "PerspectiveRain"
	_rain_rect.position = Vector2.ZERO
	_rain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = RAIN_SHADER
	_rain_mat.set_shader_parameter("streak_col", pal["foam"])
	_rain_rect.material = _rain_mat
	fg.add_child(_rain_rect)

	if not _use_3d_stage or (_outdoors and _theme_id == "graveyard"):
		# Screen corners support the biome silhouette without crossing the playfield.
		_foreground_node = _ForegroundFrameLayer.new()
		_foreground_node.name = "ForegroundCornerFrame"
		_foreground_node.outdoors = _outdoors
		_foreground_node.theme_id = _theme_id
		_foreground_node.frame_shadow = pal["frame_shadow"]
		fg.add_child(_foreground_node)


func _process(delta: float) -> void:
	if not WorldClock.is_frozen():
		_time += delta
		if _restoring:
			_power = move_toward(_power, 1.0, delta / 2.6)
			_apply_power()
			_restoring = _power < 1.0
	_sync_uniforms(delta)


func _sync_uniforms(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d() if get_viewport() != null else null
	var cam_pos := cam.get_screen_center_position() if cam != null else Vector2(320.0, 288.0)
	var rain := clampf(WorldClock.rain_opacity() if _outdoors else 0.0, 0.0, 1.0)
	if WorldClock.weather == WorldClock.Weather.RAIN and _outdoors:
		rain = maxf(rain, 0.85)
	var wind_x := -24.0 * WorldClock.wind_heading

	for mat in _shader_mats:
		mat.set_shader_parameter("time_sec", _time)
		mat.set_shader_parameter("cam_x", cam_pos.x)
		mat.set_shader_parameter("rain_level", rain)
		mat.set_shader_parameter("wind_x", wind_x)

	if _shaft_mat != null:
		_shaft_mat.set_shader_parameter("time_sec", _time)
		_shaft_mat.set_shader_parameter("cam_x", cam_pos.x)

	if _vista_mat != null:
		_vista_mat.set_shader_parameter("cam_x", cam_pos.x)

	if _rain_rect != null:
		_rain_rect.size = get_viewport_rect().size
		_rain_rect.visible = rain > 0.01
		_rain_mat.set_shader_parameter("time_sec", _time)
		_rain_mat.set_shader_parameter("rain_alpha", rain)
		_rain_mat.set_shader_parameter("wind_x", wind_x)
		_rain_mat.set_shader_parameter("cam_pos", cam_pos)

	if _horizon_sprite != null and is_instance_valid(_horizon_sprite):
		var px := fposmod(-cam_pos.x * 0.14, 1280.0)
		_horizon_sprite.position.x = px - 1280.0

	if is_instance_valid(_foreground_node):
		_foreground_node.cam_x = cam_pos.x
		_foreground_node.time_sec = _time
		_foreground_node.wind_heading = WorldClock.wind_heading
		_foreground_node.queue_redraw()

	if _deck_detail != null and is_instance_valid(_deck_detail):
		_deck_detail.time_sec = _time
		_deck_detail.rain_level = rain
		_deck_detail.wind_heading = WorldClock.wind_heading
		_deck_detail.queue_redraw()

	if _actor_shadows != null and is_instance_valid(_actor_shadows):
		_actor_shadows.queue_redraw()


static func _get_ruin_island_tex() -> Texture2D:
	if _ruin_island_tex != null:
		return _ruin_island_tex
	var w := 2560
	var h := 148
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Draw repeating twin 1280px coastal island silhouettes with jagged ruined abbey towers & aqueduct arches.
	for tile_idx in 2:
		var ox := tile_idx * 1280
		# Soft sloping distant mountain + coastal peninsula ridge.
		for lx in 1280:
			var gx := ox + lx
			var u := float(lx) / 1280.0
			var ridge_h := 22.0 + 18.0 * sin(u * TAU * 1.0 + 0.6) + 12.0 * sin(u * TAU * 3.0 + 2.1)
			var island_bump := maxf(0.0, 1.0 - absf(u - 0.56) * 4.4) * 38.0 + maxf(0.0, 1.0 - absf(u - 0.16) * 5.0) * 18.0
			var top_y := int(h - clampf(ridge_h + island_bump, 8.0, 92.0))
			for y in range(top_y, h - 10):
				var t := float(y - top_y) / float(maxi(1, h - 10 - top_y))
				var col := Color(0.24, 0.34, 0.34, lerpf(0.74, 0.22, t))
				img.set_pixel(gx, y, col)

		# Ruined coastal citadel / cathedral spires + arched aqueduct (at u ~ 0.56 and 0.18).
		_paint_ruin_cluster(img, ox + 710, h - 46)
		_paint_ruin_cluster(img, ox + 215, h - 32)

	# Feather shoreline gently into horizon water mist at y = h - 16 .. h.
	for y in range(h - 16, h):
		var fade := clampf(float(h - 1 - y) / 15.0, 0.0, 1.0)
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.001:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * fade))

	_ruin_island_tex = ImageTexture.create_from_image(img)
	return _ruin_island_tex


static func _paint_ruin_cluster(img: Image, cx: int, base_y: int) -> void:
	# Main twin jagged keep towers + slender flanking watchtower.
	_paint_tower(img, cx - 22, base_y, 18, 62, 0.72)
	_paint_tower(img, cx - 4, base_y, 15, 48, 0.66)
	_paint_tower(img, cx - 96, base_y + 10, 12, 28, 0.52)
	# Ruined multi-arch aqueduct wing extending east of main keep.
	for i in 4:
		var ax := cx + 22 + i * 24
		_paint_arch_wall(img, ax, base_y + 4, 24, 34, 7)
	# Faint windblown smoke plume drifting diagonally up-left from ruins behind hills.
	for s in 64:
		var t := float(s) / 64.0
		var sx := cx - 36 - int(t * 78.0)
		var sy := base_y - 26 - int(t * 36.0 + sin(t * 6.0) * 2.5)
		var r := int(2 + t * 5.0)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r * r:
					var px := clampi(sx + dx, 0, img.get_width() - 1)
					var py := clampi(sy + dy, 0, img.get_height() - 1)
					var cur := img.get_pixel(px, py)
					var a := (1.0 - t) * 0.16 * (1.0 - sqrt(float(dx * dx + dy * dy)) / float(r + 1))
					if a > cur.a:
						img.set_pixel(px, py, Color(0.18, 0.25, 0.26, a))


static func _paint_tower(img: Image, x0: int, base_y: int, width: int, height: int, alpha: float) -> void:
	for dx in width:
		var notch := int(sin(float(dx) * 1.4) * 5.0 + cos(float(dx) * 2.3) * 4.0)
		var y_top := clampi(base_y - height + notch, 4, base_y)
		var px := clampi(x0 + dx, 0, img.get_width() - 1)
		for y in range(y_top, base_y):
			var v := float(y - y_top) / float(maxi(1, base_y - y_top))
			var shade := lerpf(0.20, 0.30, v)
			var cur := img.get_pixel(px, y)
			var a := alpha * lerpf(1.0, 0.45, v)
			if a > cur.a:
				img.set_pixel(px, y, Color(shade, shade + 0.08, shade + 0.09, a))


static func _paint_arch_wall(img: Image, x0: int, base_y: int, w: int, h: int, arch_r: int) -> void:
	var half := w / 2
	for dx in w:
		var px := clampi(x0 + dx, 0, img.get_width() - 1)
		var crag := int(sin(float(dx) * 0.9) * 3.0)
		var y_top := clampi(base_y - h + crag, 6, base_y)
		for y in range(y_top, base_y):
			var rx := dx - half
			var ry := y - (base_y - h + 16)
			if ry >= 0 and rx * rx + ry * ry < arch_r * arch_r:
				continue
			if ry > arch_r and abs(rx) < arch_r:
				continue
			var v := float(y - y_top) / float(maxi(1, base_y - y_top))
			var cur := img.get_pixel(px, y)
			var a := 0.56 * lerpf(1.0, 0.40, v)
			if a > cur.a:
				img.set_pixel(px, y, Color(0.22, 0.31, 0.31, a))


class _PitBasinLayer:
	extends Node2D
	var pits: Array[Vector2] = []
	var masonry_col: Color = Color(0.20, 0.22, 0.21)
	var deep_col: Color = Color(0.10, 0.16, 0.20)
	var grout_col: Color = Color(0.08, 0.09, 0.11)

	func _draw() -> void:
		for pit in pits:
			var x0 := pit.x
			var x1 := pit.y
			if x1 - x0 < 8.0:
				continue
			# Recessed stone sluice back wall dropping smoothly from y=329 into waterline y=434.
			var sluice_dark := deep_col.darkened(0.32)
			draw_rect(Rect2(x0, 329.0, x1 - x0, 96.0), Color(sluice_dark.r, sluice_dark.g, sluice_dark.b, 0.92))
			for step in 5:
				var sy := 424.0 + float(step) * 2.5
				var fa := 0.72 * (1.0 - float(step) / 5.0)
				draw_rect(Rect2(x0, sy, x1 - x0, 2.5), Color(sluice_dark.r, sluice_dark.g, sluice_dark.b, fa))
			var row_y := 334.0
			while row_y < 424.0:
				draw_line(Vector2(x0, row_y), Vector2(x1, row_y), grout_col * Color(1, 1, 1, 0.40), 1.0)
				row_y += 14.0
			# Vertical inner aqueduct abutment cheeks framing left/right of the toxin pit.
			draw_rect(Rect2(x0, 329.0, 10.0, 98.0), masonry_col.darkened(0.22))
			draw_rect(Rect2(x1 - 10.0, 329.0, 10.0, 98.0), masonry_col.darkened(0.22))
			# Top inner shadow band under water surface where toxin pool meets sluice depth.
			draw_rect(Rect2(x0, 362.0, x1 - x0, 18.0), Color(grout_col.r, grout_col.g, grout_col.b, 0.58))


class _DeckDetailLayer:
	extends Node2D
	var spans: Array[Dictionary] = []
	var draw_grass: bool = false
	var grass_col: Color = Color(0.28, 0.37, 0.24)
	var foam_col: Color = Color(0.78, 0.88, 0.87)
	var time_sec: float = 0.0
	var rain_level: float = 0.0
	var wind_heading: float = 1.0

	func _draw() -> void:
		for spec in spans:
			var x0 := float(spec["x0"])
			var x1 := float(spec["x1"])
			if draw_grass:
				var gx := x0 + 18.0
				var idx := 0
				while gx < x1 - 16.0:
					var h := 4.5 + float((idx * 17) % 5)
					var sway := sin(time_sec * 2.1 + gx * 0.04) * 1.4 - wind_heading * 1.1
					draw_line(Vector2(gx, 307.0), Vector2(gx + sway, 307.0 - h), grass_col, 1.2)
					draw_line(Vector2(gx + 3.0, 307.5), Vector2(gx + 3.0 + sway * 0.8, 307.5 - h * 0.72), grass_col.lightened(0.14), 1.0)
					gx += 26.0 + float((idx * 13) % 28)
					idx += 1

			if rain_level > 0.04:
				var tick_step := 38.0
				var count := int((x1 - x0) / tick_step)
				var phase_bucket := int(floorf(time_sec * 14.0))
				for k in count:
					var seed_val := float((k * 97 + phase_bucket * 31) % 100) / 100.0
					if seed_val > 0.42 * rain_level:
						continue
					var sx := x0 + 12.0 + float(k) * tick_step + sin(float(phase_bucket + k) * 3.7) * 11.0
					var sy := 309.0 + fposmod(float(k * 7 + phase_bucket * 5), 11.0)
					var sh := 3.0 + seed_val * 3.5
					var c := Color(foam_col.r, foam_col.g, foam_col.b, clampf(0.45 * rain_level, 0.0, 0.55))
					draw_line(Vector2(sx, sy), Vector2(sx - wind_heading * 0.8, sy - sh), c, 1.0)
					draw_line(Vector2(sx - 2.0, sy), Vector2(sx - 3.5, sy - sh * 0.65), c * Color(1, 1, 1, 0.6), 1.0)

				# Occasional hanging drip thread under coping curb.
				var dx := x0 + 64.0
				var di := 0
				while dx < x1 - 48.0:
					var drop_p := fposmod(time_sec * 1.3 + float(di) * 0.37, 1.0)
					var drop_len := 10.0 + float((di * 19) % 14)
					var c2 := Color(foam_col.r, foam_col.g, foam_col.b, 0.24 * rain_level * (1.0 - drop_p * 0.5))
					draw_line(Vector2(dx, 330.0 + drop_p * 12.0), Vector2(dx, 330.0 + drop_p * 12.0 + drop_len), c2, 1.0)
					dx += 118.0 + float((di * 23) % 44)
					di += 1


class _ForegroundFrameLayer:
	extends Node2D
	var outdoors: bool = false
	var theme_id: String
	var frame_shadow: Color
	var cam_x: float = 320.0
	var time_sec: float = 0.0
	var wind_heading: float = 1.0

	func _draw() -> void:
		# Use the expanded viewport edges rather than the nominal 640x360 center.
		var view := get_viewport_rect().size
		draw_set_transform(Vector2.ZERO, 0.0, view / Vector2(PresentationMetrics.WORLD_SIZE))
		if not outdoors:
			# Subtle out-of-frame dark lower corner iron truss gussets (bottom 26px only).
			var c_iron := Color(frame_shadow, 0.72)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, 342), Vector2(54, 360), Vector2(0, 360),
			]), c_iron)
			draw_colored_polygon(PackedVector2Array([
				Vector2(640, 342), Vector2(586, 360), Vector2(640, 360),
			]), c_iron)
		elif theme_id == "ramparts":
			_draw_battlement_corners()
		elif theme_id == "graveyard":
			_draw_cemetery_tufts()

	func _draw_battlement_corners() -> void:
		var edge := PackedVector2Array([
			Vector2(0, 321), Vector2(14, 321), Vector2(14, 332),
			Vector2(24, 332), Vector2(24, 338), Vector2(38, 338),
			Vector2(45, 349), Vector2(69, 360),
		])
		var plate := edge.duplicate()
		plate.append(Vector2(0, 360))
		for side in [Vector2(0, 1), Vector2(PresentationMetrics.WORLD_SIZE.x, -1)]:
			var scale_to_view := get_viewport_rect().size / Vector2(PresentationMetrics.WORLD_SIZE)
			draw_set_transform(Vector2(side.x * scale_to_view.x, 0), 0.0, Vector2(side.y, 1) * scale_to_view)
			draw_colored_polygon(plate, Color(frame_shadow, 0.88))
			draw_polyline(edge, Color(frame_shadow.lightened(0.11), 0.60), 1.0, true)
			for rivet in [Vector2(7, 331), Vector2(8, 350), Vector2(31, 347)]:
				draw_circle(rivet, 2.0, frame_shadow.darkened(0.38), true, -1.0, true)
				draw_circle(rivet + Vector2(-0.4, -0.4), 1.1, frame_shadow.lightened(0.19), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	func _draw_cemetery_tufts() -> void:
		var scroll := clampf((320.0 - cam_x) * 0.032, -18.0, 0.0)
		for base_x in [12.0, 51.0, 605.0, 641.0]:
			for blade in 5:
				var bx := float(base_x) + scroll + float(blade - 2) * 3.1
				var height := 12.0 + fposmod(bx * 3.7, 22.0)
				var lean := float(blade - 2) * 3.4 + sin(time_sec * 1.8 + bx) * 2.0 - wind_heading
				var base := Vector2(bx, 360.0)
				var middle := base + Vector2(lean * 0.4, -height * 0.6)
				draw_line(base, middle, frame_shadow, 1.9, true)
				draw_line(middle, base + Vector2(lean, -height), frame_shadow, 0.9, true)


class _ActorContactShadowLayer:
	extends Node2D
	var host: Node2D
	var surfaces: Array[Rect2] = []
	var shadow_col: Color

	func _draw() -> void:
		var texture := FxParticles.soft_glow()
		if texture == null:
			return
		var player := host.get_node_or_null("Player") as Node2D
		if player != null:
			_draw_shadow(player, texture)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy is Node2D and host.is_ancestor_of(enemy):
				_draw_shadow(enemy, texture)

	func _draw_shadow(actor: Node2D, texture: Texture2D) -> void:
		if not actor.is_visible_in_tree():
			return
		var feet := to_local(actor.global_position)
		var ground := INF
		for surface in surfaces:
			if feet.x >= surface.position.x and feet.x <= surface.end.x and feet.y <= surface.position.y + 1.0:
				ground = minf(ground, surface.position.y)
		var strength := clampf(1.0 - (ground - feet.y) / 96.0, 0.0, 1.0)
		if strength > 0.0:
			var size := Vector2(lerpf(12.0, 29.0, strength), lerpf(3.0, 7.0, strength))
			var center := Vector2(feet.x, ground + 1.0)
			var tint := Color(shadow_col, shadow_col.a * strength * strength)
			draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, tint)
