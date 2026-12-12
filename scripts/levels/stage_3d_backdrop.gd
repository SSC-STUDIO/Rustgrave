class_name Stage3DBackdrop
extends CanvasLayer
## One room-local 3D world rendered behind the 2D play canvas.
## The off-axis camera sees the depth of the stage while keeping Z=0 attached to
## 2D collision. The level builder owns all collision, actors and interactables.

const UNIT := 0.02 # 100 logical px = 2.0 m (640x360 -> 12.8m x 7.2m at Z = 0)
const CAM_DIST := 9.2
const EYE_LIFT_PX := 34.0
const NEAR_CLIP := 0.45
const FAR_CLIP := 88.0
const FLOOR_Y := ChapterLayout.FLOOR_Y
const WATERLINE_Y := 424.0
const BOTTOM_Y := 490.0

const CAMPAIGN_GLASS := preload("res://assets/textures/pbr3d/gauntlet_glass.webp")
const Paint := preload("res://scripts/visuals/foundry_materials.gd")
const Hall := preload("res://scripts/visuals/campaign_hall.gd")
const PBR_DIR := "res://assets/textures/pbr3d/"

const SHAFT_SHADER := preload("res://assets/shaders/stage3d_volumetric_shaft.gdshader")
const WATER_LAVA_SHADER := preload("res://assets/shaders/stage3d_water_lava.gdshader")
const FURNACE_GLOW_SHADER := preload("res://assets/shaders/stage3d_furnace_glow.gdshader")

const BIOME_CONFIG := {
	"industrial": {
		"wall_mat": "iron",
		"accent_mat": "stone",
		"deck_mat": "iron_deck",
		"wall_tint": Color(1.02, 1.08, 1.16),
		"accent_tint": Color(0.92, 0.90, 0.88),
		"deck_tint": Color(0.84, 0.86, 0.88),
		"curb_tint": Color(0.76, 0.74, 0.72),
		"bg_col": Color(0.036, 0.050, 0.066),
		"ambient_col": Color(0.36, 0.46, 0.58),
		"ambient_energy": 0.74,
		"fog_col": Color(0.062, 0.088, 0.114),
		"fog_density": 0.026,
		"key_col": Color(0.74, 0.86, 1.0),
		"key_energy": 1.50,
		"fill_col": Color(0.48, 0.58, 0.72),
		"fill_energy": 0.64,
		"warm_col": Color(1.0, 0.48, 0.16),
		"warm_energy": 2.4,
		"window_col": Color(0.68, 0.84, 0.98),
		"window_energy": 1.35,
		"shaft_col": Color(0.58, 0.76, 0.92),
		"shaft_intensity": 0.25,
		"pointed_arch": false,
		"has_gears": true,
		"has_catwalk": true,
		"has_rails": true,
		"has_furnaces": true,
		"has_crane": true,
		"has_bells": false,
		"bay_px": 256.0,
	},
	"undercroft": {
		"wall_mat": "moss",
		"accent_mat": "stone",
		"deck_mat": "stone_deck",
		"wall_tint": Color(1.18, 1.36, 1.24),
		"accent_tint": Color(0.94, 1.12, 1.02),
		"deck_tint": Color(0.82, 0.94, 0.82),
		"curb_tint": Color(0.80, 0.90, 0.80),
		"bg_col": Color(0.032, 0.064, 0.058),
		"ambient_col": Color(0.32, 0.56, 0.48),
		"ambient_energy": 0.86,
		"fog_col": Color(0.058, 0.118, 0.105),
		"fog_density": 0.030,
		"key_col": Color(0.62, 0.92, 0.82),
		"key_energy": 1.50,
		"fill_col": Color(0.38, 0.66, 0.58),
		"fill_energy": 0.72,
		"warm_col": Color(0.98, 0.62, 0.28),
		"warm_energy": 2.0,
		"window_col": Color(0.56, 0.88, 0.78),
		"window_energy": 1.25,
		"shaft_col": Color(0.48, 0.80, 0.70),
		"shaft_intensity": 0.22,
		"pointed_arch": false,
		"has_gears": false,
		"has_catwalk": false,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": false,
		"bay_px": 240.0,
	},
	"ossuary": {
		"wall_mat": "moss",
		"accent_mat": "stone",
		"deck_mat": "stone_deck",
		"wall_tint": Color(1.10, 1.24, 1.14),
		"accent_tint": Color(0.88, 0.98, 0.92),
		"deck_tint": Color(0.80, 0.88, 0.80),
		"curb_tint": Color(0.82, 0.86, 0.78),
		"bg_col": Color(0.034, 0.056, 0.054),
		"ambient_col": Color(0.34, 0.50, 0.46),
		"ambient_energy": 0.82,
		"fog_col": Color(0.058, 0.095, 0.088),
		"fog_density": 0.032,
		"key_col": Color(0.64, 0.84, 0.78),
		"key_energy": 1.42,
		"fill_col": Color(0.42, 0.58, 0.54),
		"fill_energy": 0.68,
		"warm_col": Color(0.98, 0.60, 0.28),
		"warm_energy": 2.0,
		"window_col": Color(0.58, 0.80, 0.74),
		"window_energy": 1.05,
		"shaft_col": Color(0.48, 0.72, 0.66),
		"shaft_intensity": 0.19,
		"pointed_arch": true,
		"has_gears": false,
		"has_catwalk": false,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": false,
		"bay_px": 232.0,
	},
	"cathedral": {
		"wall_mat": "stone",
		"accent_mat": "stone",
		"deck_mat": "stone_deck",
		"wall_tint": Color(1.22, 1.28, 1.40),
		"accent_tint": Color(1.06, 1.12, 1.24),
		"deck_tint": Color(0.90, 0.92, 0.98),
		"curb_tint": Color(0.88, 0.90, 0.96),
		"bg_col": Color(0.042, 0.052, 0.078),
		"ambient_col": Color(0.42, 0.48, 0.66),
		"ambient_energy": 0.86,
		"fog_col": Color(0.072, 0.092, 0.135),
		"fog_density": 0.024,
		"key_col": Color(0.76, 0.86, 1.0),
		"key_energy": 1.62,
		"fill_col": Color(0.54, 0.62, 0.82),
		"fill_energy": 0.76,
		"warm_col": Color(1.0, 0.70, 0.34),
		"warm_energy": 2.2,
		"window_col": Color(0.70, 0.84, 1.0),
		"window_energy": 1.40,
		"shaft_col": Color(0.64, 0.78, 1.0),
		"shaft_intensity": 0.25,
		"pointed_arch": true,
		"has_gears": false,
		"has_catwalk": false,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": false,
		"bay_px": 248.0,
	},
	"belltower": {
		"wall_mat": "stone",
		"accent_mat": "iron",
		"deck_mat": "stone_deck",
		"wall_tint": Color(1.26, 1.24, 1.18),
		"accent_tint": Color(1.16, 1.02, 0.82),
		"deck_tint": Color(0.92, 0.90, 0.84),
		"curb_tint": Color(0.90, 0.86, 0.78),
		"bg_col": Color(0.046, 0.048, 0.064),
		"ambient_col": Color(0.46, 0.48, 0.58),
		"ambient_energy": 0.88,
		"fog_col": Color(0.084, 0.090, 0.114),
		"fog_density": 0.023,
		"key_col": Color(0.86, 0.88, 0.98),
		"key_energy": 1.58,
		"fill_col": Color(0.62, 0.60, 0.68),
		"fill_energy": 0.74,
		"warm_col": Color(1.0, 0.68, 0.32),
		"warm_energy": 2.3,
		"window_col": Color(0.80, 0.84, 0.96),
		"window_energy": 1.32,
		"shaft_col": Color(0.76, 0.80, 0.92),
		"shaft_intensity": 0.23,
		"pointed_arch": true,
		"has_gears": false,
		"has_catwalk": true,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": true,
		"bay_px": 252.0,
	},
	"forge": {
		"wall_mat": "basalt",
		"accent_mat": "iron",
		"deck_mat": "iron_deck",
		"wall_tint": Color(1.36, 1.12, 0.96),
		"accent_tint": Color(1.14, 0.92, 0.78),
		"deck_tint": Color(0.94, 0.80, 0.70),
		"curb_tint": Color(0.96, 0.74, 0.54),
		"bg_col": Color(0.072, 0.030, 0.022),
		"ambient_col": Color(0.64, 0.32, 0.20),
		"ambient_energy": 0.86,
		"fog_col": Color(0.14, 0.056, 0.034),
		"fog_density": 0.023,
		"key_col": Color(1.0, 0.78, 0.59),
		"key_energy": 1.62,
		"fill_col": Color(0.66, 0.47, 0.37),
		"fill_energy": 0.62,
		"warm_col": Color(1.0, 0.42, 0.12),
		"warm_energy": 2.7,
		"window_col": Color(0.74, 0.81, 0.92),
		"window_energy": 1.45,
		"shaft_col": Color(1.0, 0.58, 0.26),
		"shaft_intensity": 0.22,
		"pointed_arch": false,
		"has_gears": true,
		"has_catwalk": true,
		"has_rails": true,
		"has_furnaces": true,
		"has_crane": true,
		"has_bells": false,
		"bay_px": 256.0,
	},
	"graveyard": {
		"wall_mat": "moss",
		"accent_mat": "stone",
		"deck_mat": "stone_deck",
		"wall_tint": Color(0.82, 0.90, 0.94),
		"accent_tint": Color(0.68, 0.78, 0.82),
		"deck_tint": Color(0.76, 0.80, 0.78),
		"curb_tint": Color(0.74, 0.78, 0.76),
		"bg_col": Color(0.068, 0.105, 0.132),
		"ambient_col": Color(0.36, 0.48, 0.56),
		"ambient_energy": 0.74,
		"fog_col": Color(0.115, 0.165, 0.195),
		"fog_density": 0.020,
		"key_col": Color(0.76, 0.88, 0.96),
		"key_energy": 1.38,
		"fill_col": Color(0.46, 0.62, 0.70),
		"fill_energy": 0.56,
		"warm_col": Color(1.0, 0.68, 0.34),
		"warm_energy": 2.0,
		"window_col": Color(0.76, 0.90, 0.98),
		"window_energy": 1.20,
		"shaft_col": Color(0.70, 0.84, 0.94),
		"shaft_intensity": 0.24,
		"pointed_arch": true,
		"has_gears": false,
		"has_catwalk": false,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": false,
		"bay_px": 260.0,
	},
	"ramparts": {
		"wall_mat": "stone",
		"accent_mat": "stone",
		"deck_mat": "stone_deck",
		"wall_tint": Color(0.88, 0.86, 0.80),
		"accent_tint": Color(0.78, 0.76, 0.72),
		"deck_tint": Color(0.80, 0.78, 0.72),
		"curb_tint": Color(0.76, 0.74, 0.68),
		"bg_col": Color(0.088, 0.112, 0.128),
		"ambient_col": Color(0.44, 0.48, 0.50),
		"ambient_energy": 0.76,
		"fog_col": Color(0.135, 0.155, 0.172),
		"fog_density": 0.018,
		"key_col": Color(0.90, 0.90, 0.84),
		"key_energy": 1.42,
		"fill_col": Color(0.56, 0.62, 0.64),
		"fill_energy": 0.58,
		"warm_col": Color(1.0, 0.68, 0.34),
		"warm_energy": 2.0,
		"window_col": Color(0.88, 0.92, 0.90),
		"window_energy": 1.15,
		"shaft_col": Color(0.80, 0.88, 0.88),
		"shaft_intensity": 0.22,
		"pointed_arch": false,
		"has_gears": false,
		"has_catwalk": false,
		"has_rails": false,
		"has_furnaces": false,
		"has_crane": false,
		"has_bells": false,
		"bay_px": 260.0,
	},
}

var _host: Node2D
var _theme_id: String = "industrial"
var _ground_mode: int = 1
var _outdoors: bool = false
var _room_w: float = 960.0

var _viewport_3d: SubViewport
var _camera_3d: Camera3D
var _world_root: Node3D
var _image: TextureRect
var _box_batches: Dictionary = {}

var _power := 1.0
var _region_end := 0
var _room := 0
var _moving_decks: Array[Dictionary] = []
var _hall: Hall
var _lift: Node3D
var _canal: MeshInstance3D
var _glass: StandardMaterial3D
var _time: float = 0.0
var _gears: Array[Dictionary] = [] # {node: Node3D, speed: float}
var _swayers: Array[Dictionary] = [] # {node: Node3D, phase: float, amp: float, freq: float}
var _shader_mats: Array[ShaderMaterial] = []
var _dynamic_lights: Array[Dictionary] = []
var _player_light: OmniLight3D
var _furnace_lights: Array[Dictionary] = [] # {light: OmniLight3D, base: float, phase: float}


enum Quality { DETAIL, PERFORMANCE }
var _performance := false


static func quality() -> int:
	var economy := OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	return resolve_quality(Settings.value(&"stage_quality", null), economy)


static func resolve_quality(selected: Variant, economy: bool) -> int:
	# A saved 2 used to disable geometry. Honor the lower budget without
	# changing the player's settings file or losing perspective on GL.
	if selected is int and selected in [Quality.DETAIL, Quality.PERFORMANCE, 2]:
		return mini(selected, Quality.PERFORMANCE)
	return Quality.PERFORMANCE if economy else Quality.DETAIL


static func raster_size(physical: Vector2, aspect: float, performance: bool) -> Vector2i:
	var limit := Vector2(1280, 720) if performance else Vector2(2560, 1440)
	var bounds := physical.min(limit)
	var height := minf(bounds.y, bounds.x / aspect)
	return Vector2i(maxi(2, roundi(height * aspect)), maxi(2, roundi(height)))


static func supported() -> bool:
	return (DisplayServer.get_name() != "headless"
			and RenderingServer.get_current_rendering_method() in ["forward_plus", "mobile", "gl_compatibility"]
			and OS.get_environment("RUSTGRAVE_STAGE_3D") != "0")


func setup(
	host: Node2D,
	theme_id: String,
	ground_mode: int,
	outdoors: bool,
	room_w: float,
	spans: Array[Dictionary],
	pits: Array[Vector2],
	elevated: Array[Rect2],
	pal: Dictionary
) -> void:
	_host = host
	if host is StageLevel and host.stage_id == "gauntlet":
		_room = preload("res://scripts/data/campaign_route.gd").set_number(host.current_room_id)
	_performance = quality() == Quality.PERFORMANCE
	_theme_id = theme_id
	_ground_mode = ground_mode
	_outdoors = outdoors
	_room_w = room_w
	layer = -9
	process_priority = 100

	_viewport_3d = SubViewport.new()
	_viewport_3d.name = "RoomViewport"
	_viewport_3d.own_world_3d = true
	# Thin rails and oblique arch edges need coverage even when the camera is still.
	if not _performance:
		_viewport_3d.msaa_3d = Viewport.MSAA_4X
	elif RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_viewport_3d.msaa_3d = Viewport.MSAA_2X
	else:
		_viewport_3d.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport_3d)

	_world_root = Node3D.new()
	_world_root.name = "StageWorld"
	_viewport_3d.add_child(_world_root)

	_camera_3d = Camera3D.new()
	_camera_3d.name = "StageCamera"
	_world_root.add_child(_camera_3d)
	_camera_3d.make_current()

	_image = TextureRect.new()
	_image.name = "StageImage"
	_image.texture = _viewport_3d.get_texture()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_image)

	var cfg: Dictionary = BIOME_CONFIG.get(_theme_id, BIOME_CONFIG["industrial"])
	var mats := _build_materials(cfg)
	if _room > 0 and _theme_id == "cathedral":
		# The base materials are cached across room changes.
		_glass = mats.glass.duplicate()
		_glass.albedo_texture = CAMPAIGN_GLASS
		_glass.emission_texture = CAMPAIGN_GLASS
		_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# Keep the old frosted panes on the far wall. Only the central bay bears the crest.
	_build_environment_and_lights(cfg, pal)
	_build_walkable_deck_and_foundation(cfg, mats, spans, pits, pal)
	_build_elevated_platforms(cfg, mats, elevated)
	if Hall.SETS.has(_room):
		_build_platform_frames(mats)
		_build_campaign_hall(cfg)
		_build_distant_works(mats)
	elif outdoors:
		_build_outdoor_horizon(cfg, mats)
	else:
		_build_indoor_hall(cfg, mats)
	_flush_box_batches()
	_sync_decks()
	_bind_gameplay_lights()
	sync_camera_now()


# The hall model ends at the rear machinery. Beyond it, the window recesses,
# aerial walks and the skyline occupy distinct depths in the same camera.
func _build_distant_works(mats: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "DistantWorks"
	_world_root.add_child(root)
	var furnace := _theme_id == "forge"
	var cathedral := _theme_id == "cathedral"
	var tower := _theme_id == "belltower"
	var drain := _theme_id == "undercroft"
	var steel := _theme_id == "industrial" or furnace
	var wall: Material = mats.far_wall
	var frame: Material = mats.wall_dark
	var center := _room_w * 0.5
	var offset := float((_room * 37) % 115) - 56.0
	var glass_color := Color("#83abc6")
	if drain:
		glass_color = Color("#699da6")
	elif furnace:
		glass_color = Color("#df7850")
	elif tower:
		glass_color = Color("#c8a677")
	var glow := Paint.light(glass_color, 0.38 if furnace else 0.30)
	var slit := Paint.light(Color("#ed9859"), 0.79)
	# Work in the projected units of the play plane. Every opening is empty
	# geometry, with its own recessed light and tracery behind the arch.
	var bay := 498.0 if steel else (525.0 if drain else (222.0 if cathedral else 315.0))
	var spring := 306.0 if drain else (258.0 if steel else 194.0)
	var height := 495.0 if cathedral or tower else (301.0 if drain else 456.0)
	var arch_height := height * 0.22 if steel else height
	var arch := _make_arch_spandrel_mesh(bay * UNIT, arch_height * UNIT, bay * 0.385 * UNIT,
			(arch_height - (12.0 if steel else 57.0)) * UNIT, 1.24, cathedral or tower)
	var z := -19.0 - float(_room % 4) * 0.9
	var span := ceili((center + 1700.0) / bay)
	var beam := _make_volumetric_beam_mesh(2.8, 8.8, 13.5, -5.4 if _room % 2 else 5.4)
	for i in range(-span, span + 1):
		var x := center + offset + bay * i
		var left := x - bay * 0.5
		var right := left + bay
		var keystone := MeshInstance3D.new()
		keystone.mesh = arch
		keystone.material_override = wall
		keystone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		keystone.position = _point(Vector2(x, spring - height + arch_height), z)
		root.add_child(keystone)
		if steel:
			_add_box(root, left - 32, left + 32, spring - height + arch_height, spring, z, z - 1.22, wall)
		_add_box(root, left, right, -760, spring - height, z, z - 1.22, wall)
		_add_box(root, left, right, spring, 1120, z, z - 1.22, wall)
		_add_box(root, left, right, spring - 4, spring + 12, z + 0.32, z - 0.1, mats.accent)
		_add_box(root, left - 15, left + 15, -540, 720, z + 0.65, z, frame)
		for y in [spring - height + 28, spring - 68, spring + 28]:
			_add_box(root, left - 25, left + 25, y - 6, y + 6, z + 0.79, z, mats.accent)
		var lit := posmod(i + _room, 5) != 2
		if lit and not steel and not drain:
			_add_box(root, left + 12, right - 12, spring - height, spring + 4, z - 1.38, z - 1.55, glow)
		if cathedral or tower:
			for j in range(-2, 3):
				var cx := x + j * 0.135 * bay
				var radius := 3.5 if j == 0 else 1.6
				_add_box(root, cx - radius, cx + radius, spring - height + 38, spring, z - 0.62, z - 1.24, frame)
			for j in range(1, 5 if cathedral else 4):
				var y := spring - j * 0.177 * height
				_add_box(root, left + 22, right - 22, y - 1.4, y + 1.4, z - 0.56, z - 0.76, frame)
		else:
			# Open bays look past a second row of chimneys into distant haze.
			var deep_z := z - 9.5
			for j in 3:
				var stack_x := left + 75 + j * 147
				var top := spring - 82.0 - posmod(i * 317 + j * 97 + 43 * _room, 327)
				var w := 18.0 if j == 1 else 31.0
				_add_box(root, stack_x - w, stack_x + w, top, 770, deep_z, deep_z - 1.4, frame)
				_add_box(root, stack_x - w - 7, stack_x + w + 7, top, top + 9, deep_z + 0.12, deep_z - 1.5, mats.accent)
				if j == 1 or furnace:
					_add_box(root, stack_x - 8, stack_x + 8, top + 15, top + 28, deep_z + 0.05, deep_z, slit)
			_add_box(root, left, right, spring - 68, spring - 50, deep_z + 0.34, deep_z, mats.iron)
		if not _performance and lit and posmod(i, 3) == 0:
			var light := ShaderMaterial.new()
			light.shader = SHAFT_SHADER
			light.set_shader_parameter("beam_color", glass_color)
			light.set_shader_parameter("intensity", 0.50)
			light.set_shader_parameter("phase", i * 1.74)
			_shader_mats.append(light)
			var shaft := MeshInstance3D.new()
			shaft.mesh = beam
			shaft.material_override = light
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft.position = _point(Vector2(x, spring - height + 90), z + 0.6)
			root.add_child(shaft)
	# Independent bays at the back of the service gallery. Their asymmetric
	# offsets keep the illuminated openings visible between foreground machines.
	var walk := Node3D.new()
	walk.name = "ServiceGallery"
	_world_root.add_child(walk)
	var walk_y := 188.0 + 18.0 * (_room % 5)
	var near_z := -12.6 - 0.55 * (_room % 3)
	var pitch := 398.0 if steel else 456.0
	var bays := ceili((center + 1300.0) / pitch)
	for i in range(-bays - 1, bays + 1):
		var x := center - offset + (i + 0.5) * pitch
		var h := walk_y - 225.0 - posmod(i * 79 + _room * 47, 212)
		var w := 24.0 if steel else 38.0
		_add_box(walk, x - w, x + w, h, 860, near_z, near_z - 1.45, frame)
		_add_box(walk, x - w - 8, x + w + 8, h, h + 15, near_z + 0.12, near_z - 1.6, mats.accent)
		_add_box(walk, x - w - 9, x + w + 9, walk_y - 16, 820, near_z + 0.14, near_z - 1.6, wall)
		if steel:
			for j in 2:
				var px := x + (j * 2 - 1) * 13
				_add_box(walk, px - 8, px + 8, h - 67, walk_y, near_z + 0.24, near_z, mats.iron)
				_add_box(walk, px - 11, px + 11, h - 68, h - 58, near_z + 0.32, near_z, mats.accent)
			if furnace:
				_add_box(walk, x - w, x + w, walk_y - 10, walk_y - 5, near_z + 0.2, near_z, slit)
		elif tower or cathedral:
			var crown := CylinderMesh.new()
			crown.radial_segments = 8
			crown.top_radius = 0.018
			crown.bottom_radius = (w + 10) * UNIT
			crown.height = 3.3 if tower else 2.25
			var cap := MeshInstance3D.new()
			cap.mesh = crown
			cap.material_override = mats.accent
			cap.position = _point(Vector2(x, h), near_z - 0.72) + Vector3.UP * crown.height * 0.5
			walk.add_child(cap)
		if i == bays:
			continue
		_add_box(walk, x, x + pitch, walk_y, walk_y + 13, near_z + 0.24, near_z - 0.85, frame)
		_add_box(walk, x, x + pitch, walk_y - 43, walk_y - 39, near_z + 0.26, near_z, mats.iron)
		for j in 8:
			var post := x + j * pitch / 8
			_add_box(walk, post - 1.8, post + 1.8, walk_y - 42, walk_y, near_z + 0.23, near_z + 0.09, mats.iron)
		if drain or steel:
			for j in 2:
				var py := walk_y + 25 + j * 18
				_add_box(walk, x, x + pitch, py, py + 12, near_z + 0.08, near_z - 0.45, mats.iron)
		if not _performance:
			_hang_service_line(walk, x, pitch, walk_y - 146.0, near_z + 0.38, mats.iron, slit)


func _hang_service_line(parent: Node3D, x: float, span: float, y: float, z: float, iron: Material, lamp: Material) -> void:
	var sag := span * 0.134
	var prev := _point(Vector2(x, y), z)
	for n in range(1, 17):
		var u := n / 16.0
		var pos := _point(Vector2(x + u * span, y + 4.0 * sag * u * (1.0 - u)), z)
		var delta := pos - prev
		var basis := Basis(Vector3.BACK, atan2(delta.y, delta.x))
		var transform := Transform3D(basis.scaled_local(Vector3(delta.length() + 0.01, 0.042, 0.042)), (prev + pos) * 0.5)
		_batch_box(parent, iron, transform)
		prev = pos
	var cx := x + span * 0.5
	_add_box(parent, cx - 1, cx + 1, y + sag, y + sag + 14, z + 0.02, z - 0.02, iron)
	_add_box(parent, cx - 9, cx + 9, y + sag + 13, y + sag + 17, z + 0.15, z - 0.15, iron)
	_add_box(parent, cx - 5, cx + 5, y + sag + 17, y + sag + 26, z + 0.1, z - 0.1, lamp)


func _build_campaign_hall(cfg: Dictionary) -> void:
	_hall = Hall.new()
	_hall.name = "VaultedHall3D"
	_hall.position = _point(Vector2(_room_w * 0.5, FLOOR_Y), 0)
	_world_root.add_child(_hall)
	_hall.install(_room, cfg, _performance)
	var environment := (_world_root.get_node("Stage3DEnvironment") as WorldEnvironment).environment
	var mist := Color("#61859a")
	if _theme_id == "forge":
		mist = Color("#9d5038")
	elif _theme_id == "undercroft":
		mist = Color("#507e80")
	elif _theme_id == "belltower":
		mist = Color("#6e7383")
	environment.background_color = mist.lightened(0.14)
	environment.tonemap_exposure = 0.95
	environment.ambient_light_energy = 0.46
	environment.ambient_light_color = Color("#8997b3")
	environment.ssao_enabled = not _performance and RenderingServer.get_current_rendering_method() == "forward_plus"
	environment.ssao_radius = 0.65
	environment.ssao_intensity = 2.25
	environment.ssao_power = 1.35
	environment.glow_bloom = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var key := _world_root.get_node("KeyLight3D") as DirectionalLight3D
	key.light_color = Color("#d2daed")
	key.light_energy = 0.63
	key.rotation_degrees = Vector3(-41, -36, 0)
	var rim := _world_root.get_node("ArchFillLight3D") as DirectionalLight3D
	rim.rotation_degrees = Vector3(-28, 143, 0)
	rim.light_color = Color("#819eba")
	rim.light_energy = 0.46
	rim.light_specular = 0.035
	key.light_specular = 0.36
	_world_root.get_node("BounceLight3D").light_energy = 0.10
	if _ground_mode == 1:
		_hall.river()
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = CAM_DIST + 3.8
	environment.fog_depth_end = CAM_DIST + 35.0
	environment.fog_depth_curve = 1.3
	environment.fog_density = 0.84
	environment.fog_light_color = mist
	environment.fog_sky_affect = 0.22

	# Pools of light on the walking surface give the actors a readable silhouette.
	# They belong to the building and stay fixed as the player walks past them.
	var cool := Color("#adcfe7") if _theme_id != "forge" else Color("#ffb47b")
	var spacing := 390.0
	var x := 96.0 + posmod(_room * 83, 180)
	while x < _room_w:
		var downlight := SpotLight3D.new()
		downlight.position = _point(Vector2(x - 64, FLOOR_Y - 228), -1.9)
		downlight.rotation_degrees = Vector3(-69, -134, 0)
		downlight.light_color = cool
		downlight.light_energy = 5.8
		downlight.light_specular = 0.62
		downlight.spot_angle = 31.0
		downlight.spot_angle_attenuation = 1.6
		downlight.spot_range = 7.8
		downlight.spot_attenuation = 0.62
		_world_root.add_child(downlight)
		x += spacing
	if _room == 16 or _room == 14:
		_hall.panel("VotiveWindow", Vector3(0, 201, -501), Vector2(227, 341), _glass)


func _exit_tree() -> void:
	if is_instance_valid(_image):
		_image.texture = null


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _static_materials(cfg: Dictionary) -> Dictionary:
	var masonry := String(cfg.wall_mat)
	var path := String(cfg.deck_mat)
	var wall_tint: Color = cfg.wall_tint * Color(0.52, 0.54, 0.58)
	var wall := Paint.surface(masonry, wall_tint, 0.37, true)
	var wall_dark := Paint.surface(masonry, wall_tint * Color(0.67, 0.70, 0.74), 0.37, true)
	var far_wall := Paint.surface(masonry, wall_tint * Color(0.48, 0.52, 0.60), 0.29, true)
	var accent := Paint.surface(cfg.accent_mat, cfg.accent_tint * Color(0.56, 0.56, 0.57), 0.41, true)
	var deck := Paint.surface(path, cfg.deck_tint * Color(0.79, 0.78, 0.74), 0.45, true)
	var curb := Paint.surface("iron" if path == "iron_deck" or _room > 0 else "bone", cfg.curb_tint * Color(0.72, 0.68, 0.64), 0.75, true)
	var iron_steel := Paint.surface("iron", Color(0.54, 0.56, 0.59), 0.54, true)
	var gear_mat := Paint.surface("iron", Color(0.88, 0.84, 0.81))
	var bronze_mat := Paint.surface("brass")
	var rail_bright := Paint.surface("iron", Color(0.68, 0.65, 0.62), 0.69, true)
	var fg_sil := Paint.surface("iron", Color(0.23, 0.27, 0.32), 0.40, true)

	if _room > 0:
		bronze_mat.albedo_color = Color("#8f7970")
		iron_steel.albedo_color = Color("#666373")
		gear_mat.albedo_color = Color("#716f78")
		gear_mat.uv1_scale = Vector3.ONE * 0.86
	if _room > 0 and _theme_id in ["undercroft", "cathedral", "belltower"]:
		deck.albedo_color = Color("#515361")
		curb.albedo_color = Color("#88868a")
		wall.albedo_color = Color("#484956")
		accent.albedo_color = Color("#595966")
		wall_dark.albedo_color = Color("#32313d")
	var lantern_bulb := StandardMaterial3D.new()
	lantern_bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lantern_bulb.albedo_color = Color(1.0, 0.58, 0.22)
	lantern_bulb.emission_enabled = true
	lantern_bulb.emission = Color(1.0, 0.52, 0.16)
	lantern_bulb.emission_energy_multiplier = 1.75

	var glass_mat := StandardMaterial3D.new()
	var gtex := _load_tex(PBR_DIR + "clerestory_glass.png")
	if gtex != null:
		glass_mat.albedo_texture = gtex
		glass_mat.emission_texture = gtex
	var wcol: Color = cfg["window_col"]
	glass_mat.albedo_color = wcol * 0.78
	glass_mat.emission_enabled = true
	glass_mat.emission = wcol
	glass_mat.emission_energy_multiplier = float(cfg["window_energy"])
	glass_mat.roughness = 0.45
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	return {
		"wall": wall,
		"wall_dark": wall_dark,
		"far_wall": far_wall,
		"accent": accent,
		"deck": deck,
		"curb": curb,
		"iron": iron_steel,
		"gear": gear_mat,
		"bronze": bronze_mat,
		"rail": rail_bright,
		"fg": fg_sil,
		"lantern": lantern_bulb,
		"glass": glass_mat,
	}


func _build_materials(cfg: Dictionary) -> Dictionary:
	# The level outlives each room. Keep only its most recent set of static materials.
	if _host.get_meta(&"stage_material_theme", "") != _theme_id:
		_host.set_meta(&"stage_material_theme", _theme_id)
		_host.set_meta(&"stage_materials", _static_materials(cfg))
	var mats: Dictionary = _host.get_meta(&"stage_materials").duplicate()
	var furnace_mat := ShaderMaterial.new()
	furnace_mat.shader = FURNACE_GLOW_SHADER
	furnace_mat.set_shader_parameter("core_col", cfg["warm_col"])
	furnace_mat.set_shader_parameter("bars", 5.0)
	furnace_mat.set_shader_parameter("arched", 1.0)
	furnace_mat.set_shader_parameter("subfloor", 0.0)
	furnace_mat.set_shader_parameter("glow_energy", 1.45 if _theme_id == "forge" else 1.25)
	_shader_mats.append(furnace_mat)

	var sub_glow_mat := ShaderMaterial.new()
	sub_glow_mat.shader = FURNACE_GLOW_SHADER
	sub_glow_mat.set_shader_parameter("core_col", cfg["warm_col"])
	sub_glow_mat.set_shader_parameter("bars", 0.0)
	sub_glow_mat.set_shader_parameter("arched", 0.0)
	sub_glow_mat.set_shader_parameter("subfloor", 1.0)
	sub_glow_mat.set_shader_parameter("glow_energy", 0.95 if _theme_id == "industrial" else 1.45)
	_shader_mats.append(sub_glow_mat)

	mats["furnace"] = furnace_mat
	mats["sub_glow"] = sub_glow_mat
	return mats


func _build_environment_and_lights(cfg: Dictionary, pal: Dictionary) -> void:
	var env := Environment.new()
	if _outdoors:
		var sky_mat := ProceduralSkyMaterial.new()
		var bg: Color = cfg["bg_col"]
		var fog_c: Color = cfg["fog_col"]
		sky_mat.sky_top_color = bg.darkened(0.32)
		sky_mat.sky_horizon_color = fog_c.lightened(0.28)
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = bg.darkened(0.55)
		sky_mat.ground_horizon_color = fog_c
		sky_mat.sun_angle_max = 0.0
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = cfg["bg_col"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = cfg["ambient_col"]
	env.ambient_light_energy = float(cfg["ambient_energy"])
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = cfg["fog_col"]
	env.fog_density = float(cfg["fog_density"])
	env.fog_aerial_perspective = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.glow_enabled = not _performance and RenderingServer.get_current_rendering_method() == "forward_plus"
	env.glow_intensity = 0.32
	env.glow_strength = 0.68
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.96
	env.ssao_enabled = false

	var we := WorldEnvironment.new()
	we.name = "Stage3DEnvironment"
	we.environment = env
	_world_root.add_child(we)

	# Primary diagonal clerestory / moonlight key light angled gently across front faces
	var key := DirectionalLight3D.new()
	key.name = "KeyLight3D"
	key.light_color = cfg["key_col"]
	key.light_energy = float(cfg["key_energy"]) * 0.85
	key.rotation_degrees = Vector3(-26.0, -24.0, 0.0)
	key.shadow_enabled = not _performance
	key.shadow_bias = 0.08
	key.shadow_blur = 2.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 40.0
	_world_root.add_child(key)

	# Soft opposing architectural rim/fill light so upper arches, gears, & catwalks read crisply in 3D
	var fill := DirectionalLight3D.new()
	fill.name = "ArchFillLight3D"
	fill.light_color = cfg.get("fill_col", cfg["ambient_col"])
	fill.light_energy = float(cfg.get("fill_energy", 0.72))
	fill.rotation_degrees = Vector3(-16.0, 36.0, 0.0)
	fill.shadow_enabled = false
	_world_root.add_child(fill)

	# Underside bounce fill (canal water sheen or warm furnace-pit updraft)
	var bounce := DirectionalLight3D.new()
	bounce.name = "BounceLight3D"
	bounce.light_color = pal.get("water_bounce", cfg["warm_col"])
	bounce.light_energy = 0.62 if _theme_id == "forge" else 0.36
	bounce.rotation_degrees = Vector3(54.0, -18.0, 0.0)
	bounce.shadow_enabled = false
	_world_root.add_child(bounce)


func _water_material(palette: Dictionary, toxin: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WATER_LAVA_SHADER
	material.set_shader_parameter("deep_col", Color(0.035, 0.085, 0.055) if toxin else palette["deep_water"])
	material.set_shader_parameter("sky_refl_col", Color(0.14, 0.22, 0.13) if toxin else palette["sky_refl"])
	material.set_shader_parameter("foam_col", Color(0.28, 0.38, 0.20) if toxin else palette["foam"])
	material.set_shader_parameter("is_forge", 0.0 if toxin else float(palette["forge"]))
	_shader_mats.append(material)
	return material


func _add_water(parent: Node3D, material: ShaderMaterial, center: Vector2, depth: float, size: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = _point(center, depth)
	parent.add_child(water)
	if _room > 0 and _theme_id == "undercroft" and center.y == WATERLINE_Y:
		_canal = water


func _build_walkable_deck_and_foundation(
	cfg: Dictionary,
	mats: Dictionary,
	spans: Array[Dictionary],
	pits: Array[Vector2],
	pal: Dictionary
) -> void:
	var deck_root := Node3D.new()
	deck_root.name = "WalkableStage3D"
	_world_root.add_child(deck_root)

	var z_front := 0.0
	var z_curb_back := -0.30
	var z_back := -1.46 if Hall.SETS.has(_room) else -4.30

	if _ground_mode == 0 or not pits.is_empty():
		var deep_water := _water_material(pal)
		_add_water(deck_root, deep_water, Vector2(_room_w * 0.5, WATERLINE_Y), -10.5,
				Vector2((_room_w + 640.0) * UNIT, 34.0))

	var toxin_water: ShaderMaterial
	for area in _host.find_children("*", "Area2D", true, false):
		var pool := area as ToxinPool
		if pool == null:
			continue
		if toxin_water == null:
			toxin_water = _water_material(pal, true)
		var rect := pool.surface_rect()
		var front := _host.to_local(Vector2(rect.get_center().x, rect.position.y))
		_add_water(deck_root, toxin_water, front, z_back * 0.5,
				Vector2(rect.size.x * UNIT, -z_back))

		# The 2D sludge face covers the collision bed. Tie its bottom edge into
		# the abutments with a recessed basin and a continuous stone footing.
		var left := front.x - rect.size.x * 0.5
		var right := front.x + rect.size.x * 0.5
		var base := front.y + rect.size.y
		if base < BOTTOM_Y - 10.0:
			_add_box(deck_root, left, right, base - 2.0, BOTTOM_Y, -0.09, z_back, mats["wall_dark"])
			_add_box(deck_root, left - 3, right + 3, base - 1, base + 6, 0.02, -0.55, mats["curb"])
			for edge in [left, right]:
				_add_box(deck_root, edge - 4, edge + 4, base + 6, BOTTOM_Y, 0.0, -0.54, mats["accent"])

	# Build each solid floor span with real 3D walkway depth + biome foundation
	for seg in spans:
		var x0 := float(seg["x0"])
		var x1 := float(seg["x1"])
		var w := x1 - x0
		if w < 8.0:
			continue

		var deck := Node3D.new()
		deck.position.y = (FLOOR_Y - float(seg["y"])) * UNIT
		deck_root.add_child(deck)
		# The near edge lies on the same plane as the actors' feet.
		_add_box(deck, x0, x1, FLOOR_Y, FLOOR_Y + 9.0, z_front, z_curb_back, mats["curb"])
		_add_box(deck, x0, x1, FLOOR_Y, FLOOR_Y + 16.0, z_curb_back, z_back, mats["deck"])

		if Hall.SETS.has(_room) and _ground_mode == 1:
			_iron_bridge(deck, mats, x0, x1)
			continue

		if Hall.SETS.has(_room):
			_add_box(deck, x0, x1, FLOOR_Y - 4.0, FLOOR_Y + 2.0, -1.35, -1.53, mats.iron)
			_build_rear_parapet(deck, cfg, mats, x0, x1, -1.43)
			_add_box(deck, x0, x1, FLOOR_Y + 8, FLOOR_Y + 11, 0.012, -0.42, mats.iron)
			var joints := maxi(1, roundi(w / 46.0))
			for j in joints:
				var x := x0 + j * w / joints
				_add_box(deck, x, x + 0.9, FLOOR_Y, FLOOR_Y + 8, 0.015, -0.015, mats.wall_dark)
				_add_box(deck, x + 3, x + 5, FLOOR_Y + 3, FLOOR_Y + 5, 0.018, -0.012, mats.bronze)
			if _ground_mode == 3:
				_build_cathedral_foundation_3d(deck, mats, x0, x1, z_front - 0.06)
			else:
				_build_viaduct_foundation(deck, cfg, mats, x0, x1, z_front - 0.06)
			continue

		# 3. Biome-specific 3D walkable deck surface features
		if bool(cfg["has_rails"]):
			# Industrial narrow-gauge ore cart steel tracks receding in true 3D perspective
			for rail_z in [-0.75, -2.05]:
				_add_box(deck, x0 + 4.0, x1 - 4.0, FLOOR_Y - 1.6, FLOOR_Y + 0.2, rail_z + 0.06, rail_z - 0.06, mats["rail"])
			# Cross steel sleepers every 36px
			var sx := x0 + 18.0
			while sx < x1 - 16.0:
				_add_box(deck, sx - 3.5, sx + 3.5, FLOOR_Y - 0.8, FLOOR_Y + 0.4, -0.52, -2.28, mats["wall_dark"])
				sx += 36.0

		# 4. Rear walkway curb + low iron balustrade / stone parapet along Z = -3.95..-4.35
		_add_box(deck, x0, x1, FLOOR_Y - 6.0, FLOOR_Y + 2.0, -3.92, -4.36, mats["accent"])
		_build_rear_parapet(deck, cfg, mats, x0, x1, -4.12)

		# 5. Biome-authentic 3D foundation below FLOOR_Y (y = 328..BOTTOM_Y)
		match _ground_mode:
			0:
				_build_viaduct_foundation(deck, cfg, mats, x0, x1, z_front - 0.06)
			1:
				_build_factory_subfloor_3d(deck, cfg, mats, x0, x1, z_front - 0.06)
			2:
				_build_earth_mound_3d(deck, mats, x0, x1, z_front - 0.08)
			3:
				_build_cathedral_foundation_3d(deck, mats, x0, x1, z_front - 0.06)
			_:
				_build_battlement_foundation_3d(deck, mats, x0, x1, z_front - 0.06)

	# 6. Recessed 3D pit sluice back walls & side abutments for open gaps
	for pit in pits:
		var px0 := pit.x
		var px1 := pit.y
		if px1 - px0 < 12.0:
			continue
		# Dark recessed sluice back wall behind the pit
		_add_box(deck_root, px0 - 6.0, px1 + 6.0, FLOOR_Y + 8.0, BOTTOM_Y, -3.70, -4.35, mats["wall_dark"])
		# Inner left/right masonry abutment cheeks showing real 3D bridge thickness
		_add_box(deck_root, px0 - 4.0, px0 + 4.0, FLOOR_Y + 8.0, WATERLINE_Y + 12.0, z_front - 0.10, -3.70, mats["accent"])
		_add_box(deck_root, px1 - 4.0, px1 + 4.0, FLOOR_Y + 8.0, WATERLINE_Y + 12.0, z_front - 0.10, -3.70, mats["accent"])


func _iron_bridge(deck: Node3D, mats: Dictionary, x0: float, x1: float) -> void:
	var y := FLOOR_Y
	_add_box(deck, x0, x1, y + 8, y + 16, 0, -0.32, mats.wall_dark)
	for h in [2, 14, 42]:
		_add_box(deck, x0, x1, y + h, y + h + 2, 0.03, -0.55, mats.iron)
	for h in [9, 19]:
		_add_box(deck, x0, x1, y - h, y - h + 1.25, -1.36, -1.4, mats.iron)
	var bays := maxi(1, roundi((x1 - x0) / 82.0))
	var span := (x1 - x0) / bays
	for i in bays + 1:
		var x := x0 + span * i
		_add_box(deck, x - 2, x + 2, y - 22, y, -1.33, -1.42, mats.iron)
		_add_box(deck, x - 4, x + 4, y + 14, y + 44, -0.12, -1.25, mats.wall_dark)
		if i == bays:
			break
		for j in 4:
			var rx := x + (j + 0.5) * span / 4
			_add_box(deck, rx - 0.85, rx + 0.85, y - 19, y, -1.35, -1.39, mats.wall_dark)
			_add_box(deck, rx - 1, rx + 1, y + 9, y + 11, 0.04, -0.05, mats.bronze)
		for side in [-1, 1]:
			var center := _point(Vector2(x + span * (0.5 + side * 0.25), y + 29), -0.21)
			var scale := Vector3(Vector2(span / 2, 26).length() * UNIT, 0.08, 0.22)
			var basis := Basis(Vector3.BACK, side * atan2(26, span / 2)).scaled_local(scale)
			_box_batches[deck][mats.iron].append(Transform3D(basis, center))


func _build_rear_parapet(parent: Node3D, cfg: Dictionary, mats: Dictionary, x0: float, x1: float, z_pos: float) -> void:
	if _theme_id == "ramparts":
		# Crenellated stone merlons overlooking the misty valley
		var mx := x0 + 18.0
		while mx < x1 - 24.0:
			_add_box(parent, mx, minf(mx + 34.0, x1 - 8.0), FLOOR_Y - 28.0, FLOOR_Y - 5.0, z_pos + 0.24, z_pos - 0.24, mats["wall"])
			_add_box(parent, mx - 2.0, minf(mx + 36.0, x1 - 6.0), FLOOR_Y - 31.0, FLOOR_Y - 27.0, z_pos + 0.28, z_pos - 0.28, mats["curb"])
			mx += 62.0
		return
	if _theme_id in ["industrial", "forge"]:
		# Heavy cast-iron industrial safety handrail along rear of bridge/walkway
		_add_box(parent, x0 + 4.0, x1 - 4.0, FLOOR_Y - 32.0, FLOOR_Y - 28.5, z_pos + 0.06, z_pos - 0.06, mats["iron"])
		_add_box(parent, x0 + 4.0, x1 - 4.0, FLOOR_Y - 19.0, FLOOR_Y - 16.5, z_pos + 0.05, z_pos - 0.05, mats["iron"])
		var px := x0 + 16.0
		while px < x1 - 12.0:
			_add_box(parent, px - 2.5, px + 2.5, FLOOR_Y - 33.0, FLOOR_Y - 5.0, z_pos + 0.08, z_pos - 0.08, mats["iron"])
			px += 52.0
		return
	if _theme_id == "graveyard":
		# Wrought-iron cemetery fence with spaced stone gate piers
		_add_box(parent, x0 + 4.0, x1 - 4.0, FLOOR_Y - 34.0, FLOOR_Y - 31.5, z_pos + 0.05, z_pos - 0.05, mats["iron"])
		_add_box(parent, x0 + 4.0, x1 - 4.0, FLOOR_Y - 14.0, FLOOR_Y - 11.5, z_pos + 0.05, z_pos - 0.05, mats["iron"])
		var fx := x0 + 14.0
		var idx := 0
		while fx < x1 - 12.0:
			if idx % 7 == 0:
				_add_box(parent, fx - 7.0, fx + 7.0, FLOOR_Y - 46.0, FLOOR_Y - 4.0, z_pos + 0.16, z_pos - 0.16, mats["accent"])
				_add_box(parent, fx - 9.0, fx + 9.0, FLOOR_Y - 50.0, FLOOR_Y - 45.0, z_pos + 0.20, z_pos - 0.20, mats["curb"])
			else:
				_add_box(parent, fx - 1.3, fx + 1.3, FLOOR_Y - 38.0, FLOOR_Y - 5.0, z_pos + 0.04, z_pos - 0.04, mats["iron"])
			fx += 16.0
			idx += 1
		return
	# Undercroft / cathedral / belltower: low carved stone balustrade curb & piers
	var bx := x0 + 24.0
	while bx < x1 - 24.0:
		_add_box(parent, bx - 6.0, bx + 6.0, FLOOR_Y - 26.0, FLOOR_Y - 5.0, z_pos + 0.16, z_pos - 0.16, mats["accent"])
		bx += 76.0
	_add_box(parent, x0 + 8.0, x1 - 8.0, FLOOR_Y - 28.0, FLOOR_Y - 23.0, z_pos + 0.19, z_pos - 0.19, mats["curb"])


func _build_viaduct_foundation(parent: Node3D, cfg: Dictionary, mats: Dictionary, x0: float, x1: float, z_front: float) -> void:
	var w := x1 - x0
	var depth := 5.2
	var h_px := WATERLINE_Y + 10.0 - (FLOOR_Y + 8.0)
	var pointed := bool(cfg["pointed_arch"])

	if w < 164.0:
		_add_box(parent, x0, x1, FLOOR_Y + 8.0, WATERLINE_Y + 12.0, z_front, z_front - depth, mats["wall"])
		return

	var pad := 26.0
	var inner_w := w - pad * 2.0
	var count := maxi(1, roundi(inner_w / 220.0))
	var period := inner_w / float(count)
	var arch_rx := clampf(period * 0.35, 44.0, 82.0)
	var arch_ry := clampf(h_px * 0.72, 54.0, 78.0)

	# Solid end abutments
	_add_box(parent, x0, x0 + pad, FLOOR_Y + 8.0, WATERLINE_Y + 14.0, z_front, z_front - depth, mats["wall"])
	_add_box(parent, x1 - pad, x1, FLOOR_Y + 8.0, WATERLINE_Y + 14.0, z_front, z_front - depth, mats["wall"])

	var arch_mesh := _make_arch_spandrel_mesh(period * UNIT, h_px * UNIT, arch_rx * UNIT, arch_ry * UNIT, depth, pointed)
	for i in count:
		var bx := x0 + pad + (float(i) + 0.5) * period
		var inst := MeshInstance3D.new()
		inst.mesh = arch_mesh
		inst.material_override = mats["wall"]
		inst.position = Vector3(bx * UNIT, -(WATERLINE_Y + 10.0) * UNIT, z_front)
		parent.add_child(inst)

		# Projecting stone/iron pier buttress between arches
		var pier_x := x0 + pad + float(i) * period
		_add_box(parent, pier_x - 10.0, pier_x + 10.0, FLOOR_Y + 12.0, WATERLINE_Y + 16.0, z_front + 0.14, z_front - 0.40, mats["accent"])
		_add_box(parent, pier_x - 13.0, pier_x + 13.0, WATERLINE_Y - 12.0, WATERLINE_Y + 16.0, z_front + 0.24, z_front - 0.55, mats["wall_dark"])


func _build_factory_subfloor_3d(parent: Node3D, cfg: Dictionary, mats: Dictionary, x0: float, x1: float, z_front: float) -> void:
	# Replaces the flat grey wall with deep 3D riveted I-beam bays, recessed steam pipes, X-braces, and warm sub-pit glow!
	var top_y := FLOOR_Y + 8.0
	var bot_y := BOTTOM_Y

	# Heavy projecting upper & lower horizontal box-girder flanges
	_add_box(parent, x0, x1, top_y, top_y + 14.0, z_front + 0.08, z_front - 0.65, mats["iron"])
	_add_box(parent, x0, x1, top_y + 112.0, bot_y, z_front + 0.05, z_front - 2.2, mats["wall_dark"])

	# Deep recessed mechanical back bulkhead behind the steel bays (Z = -1.65m)
	_add_box(parent, x0, x1, top_y + 10.0, bot_y, -1.35, -2.35, mats["wall_dark"])

	var bay_w := 172.0
	var count := maxi(1, roundi((x1 - x0) / bay_w))
	var step := (x1 - x0) / float(count)

	for i in count + 1:
		var px := x0 + float(i) * step
		# Projecting 3D H-beam pier flange + recessed web receding into -Z
		_add_box(parent, px - 13.0, px + 13.0, top_y + 10.0, bot_y, z_front + 0.06, z_front - 0.20, mats["iron"])
		_add_box(parent, px - 7.0, px + 7.0, top_y + 10.0, bot_y, z_front - 0.20, -1.45, mats["wall"])
		# Riveted base shoe gusset
		_add_box(parent, px - 16.0, px + 16.0, top_y + 100.0, top_y + 116.0, z_front + 0.14, z_front - 0.45, mats["accent"])

	for i in count:
		var bx0 := x0 + float(i) * step + 13.0
		var bx1 := x0 + float(i + 1) * step - 13.0
		var bw := bx1 - bx0
		if bw < 32.0:
			continue
		var mid_x := (bx0 + bx1) * 0.5

		# Upper angled steel knee-braces + diagonal X-truss cross-struts inside each recessed bay
		_add_box(parent, bx0, bx0 + 18.0, top_y + 14.0, top_y + 34.0, z_front - 0.12, -0.45, mats["accent"])
		_add_box(parent, bx1 - 18.0, bx1, top_y + 14.0, top_y + 34.0, z_front - 0.12, -0.45, mats["accent"])
		var bay_h := 94.0
		var diag_len := sqrt(bw * bw + bay_h * bay_h) * UNIT
		var diag_ang := atan2(bay_h, bw)
		for dir_s in [-1.0, 1.0]:
			var strut := BoxMesh.new()
			strut.size = Vector3(diag_len * 0.94, 0.16, 0.24)
			var st_inst := MeshInstance3D.new()
			st_inst.mesh = strut
			st_inst.material_override = mats["iron"]
			st_inst.position = Vector3(mid_x * UNIT, -(top_y + 62.0) * UNIT, 0.34)
			st_inst.rotation = Vector3(0.0, 0.0, diag_ang * dir_s)
			parent.add_child(st_inst)

		# Recessed horizontal 3D steam pipes with bolted flange collars inside the bay
		for pipe_y in [top_y + 38.0, top_y + 72.0]:
			var pipe := CylinderMesh.new()
			pipe.top_radius = 0.16
			pipe.bottom_radius = 0.16
			pipe.height = bw * UNIT
			pipe.radial_segments = 10
			var p_inst := MeshInstance3D.new()
			p_inst.mesh = pipe
			p_inst.material_override = mats["iron"]
			p_inst.position = Vector3(mid_x * UNIT, -pipe_y * UNIT, -0.35)
			p_inst.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			parent.add_child(p_inst)

			# Flange ring collars
			for c_off in [-0.28, 0.28]:
				var collar := CylinderMesh.new()
				collar.top_radius = 0.23
				collar.bottom_radius = 0.23
				collar.height = 0.14
				collar.radial_segments = 10
				var c_inst := MeshInstance3D.new()
				c_inst.mesh = collar
				c_inst.material_override = mats["accent"]
				c_inst.position = Vector3((mid_x + bw * c_off) * UNIT, -pipe_y * UNIT, -0.35)
				c_inst.rotation_degrees = Vector3(0.0, 0.0, 90.0)
				parent.add_child(c_inst)

		# Soft low-rising slag-pit radiance behind the pipes & X-bracing (NO checkerboard grid!)
		if i % 2 == 0 or _theme_id == "forge":
			var glow_q := QuadMesh.new()
			glow_q.size = Vector2((bw - 6.0) * UNIT, 84.0 * UNIT)
			var g_inst := MeshInstance3D.new()
			g_inst.mesh = glow_q
			g_inst.material_override = mats["sub_glow"]
			g_inst.position = Vector3(mid_x * UNIT, -(top_y + 68.0) * UNIT, -1.28)
			parent.add_child(g_inst)

			if i % 2 == 0:
				var gl := OmniLight3D.new()
				gl.light_color = cfg["warm_col"]
				gl.light_energy = 1.65 if _theme_id == "forge" else 1.15
				gl.omni_range = 4.4
				gl.omni_attenuation = 1.5
				gl.position = Vector3(mid_x * UNIT, -(top_y + 72.0) * UNIT, -0.35)
				parent.add_child(gl)
				_furnace_lights.append({"light": gl, "base": gl.light_energy, "phase": float(i) * 1.7})


func _build_earth_mound_3d(parent: Node3D, mats: Dictionary, x0: float, x1: float, z_front: float) -> void:
	var top_y := FLOOR_Y + 8.0
	_add_box(parent, x0, x1, top_y, top_y + 24.0, z_front, z_front - 3.6, mats["wall"])
	_add_box(parent, x0, x1, top_y + 22.0, BOTTOM_Y, z_front + 0.10, z_front - 3.8, mats["wall_dark"])
	var sx := x0 + 54.0
	var idx := 0
	while sx < x1 - 44.0:
		var bw := 38.0 + float((idx * 17) % 24)
		var bh := 26.0 + float((idx * 23) % 34)
		_add_box(parent, sx - bw * 0.5, sx + bw * 0.5, top_y + 26.0, top_y + 26.0 + bh, z_front + 0.24, z_front - 0.35, mats["accent"])
		sx += 116.0
		idx += 1


func _build_cathedral_foundation_3d(parent: Node3D, mats: Dictionary, x0: float, x1: float, z_front: float) -> void:
	var top_y := FLOOR_Y + 8.0
	_add_box(parent, x0, x1, top_y, top_y + 12.0, z_front + 0.08, z_front - 0.5, mats["curb"])
	_add_box(parent, x0, x1, top_y + 12.0, BOTTOM_Y, z_front - 0.72, z_front - 3.5, mats["wall_dark"])

	var bay_w := 148.0
	var count := maxi(1, roundi((x1 - x0) / bay_w))
	var step := (x1 - x0) / float(count)
	var arch_mesh := _make_arch_spandrel_mesh(step * UNIT, 98.0 * UNIT, step * 0.33 * UNIT, 68.0 * UNIT, 0.72, true)
	for i in count:
		var cx := x0 + (float(i) + 0.5) * step
		var inst := MeshInstance3D.new()
		inst.mesh = arch_mesh
		inst.material_override = mats["wall"]
		inst.position = Vector3(cx * UNIT, -(top_y + 110.0) * UNIT, z_front)
		parent.add_child(inst)
	for i in count + 1:
		var px := x0 + float(i) * step
		_add_box(parent, px - 11.0, px + 11.0, top_y + 10.0, BOTTOM_Y, z_front + 0.14, z_front - 0.72, mats["accent"])


func _build_battlement_foundation_3d(parent: Node3D, mats: Dictionary, x0: float, x1: float, z_front: float) -> void:
	var top_y := FLOOR_Y + 8.0
	_add_box(parent, x0, x1, top_y, top_y + 16.0, z_front + 0.12, z_front - 0.65, mats["curb"])
	_add_box(parent, x0, x1, top_y + 16.0, BOTTOM_Y, z_front - 0.10, z_front - 4.0, mats["wall"])
	var px := x0 + 60.0
	while px < x1 - 40.0:
		_add_box(parent, px - 16.0, px + 16.0, top_y + 16.0, BOTTOM_Y, z_front + 0.32, z_front - 0.20, mats["accent"])
		_add_box(parent, px - 19.0, px + 19.0, top_y + 14.0, top_y + 28.0, z_front + 0.38, z_front - 0.25, mats["curb"])
		px += 168.0


func _build_elevated_platforms(cfg: Dictionary, mats: Dictionary, elevated: Array[Rect2]) -> void:
	if elevated.is_empty():
		return
	var root := Node3D.new()
	root.name = "ElevatedPlatforms3D"
	_world_root.add_child(root)
	var mat_top: Material = mats["curb"]
	var mat_body: Material = mats["iron"] if bool(cfg["has_rails"]) else mats["accent"]

	for r in elevated:
		var x0 := r.position.x
		var x1 := r.position.x + r.size.x
		var y0 := r.position.y
		var y1 := r.end.y
		var lip := minf(r.size.y, 4.0)
		_add_box(root, x0, x1, y0, y0 + lip, 0.0, -1.55, mat_top)
		_add_box(root, x0, x1, y0 + lip, y1, 0.0, -1.45, mat_body)
		# Recess the spine so the platform remains legible above the walkable lane.
		if _room == 0:
			_add_box(root, x0 + 5, x1 - 5, y0 + lip, y1, -1.44, -4.35, mats["wall_dark"])
		else:
			_add_box(root, x0 + 2, x1 - 2, y0 + lip, y0 + lip + 1.5, 0.01, -0.05, mats.bronze)
		if Hall.SETS.has(_room):
			continue
		# Underside structural corbels / steel knee brackets every ~80px
		var bx := x0 + 18.0
		while bx < x1 - 14.0:
			_add_box(root, bx - 5.0, bx + 5.0, y1, y1 + 9.0, -0.2, -1.35, mats["wall_dark"])
			bx += 72.0


# The structural solver also lays out the fallback. Read its actual bearings,
# including stacked platforms, before the first render instead of guessing a floor.
func _build_platform_frames(mats: Dictionary) -> void:
	var platforms := _host.get_node_or_null("Platforms")
	if platforms == null:
		return
	preload("res://scripts/world/terrain_structures.gd").build(_host)
	var frames := Node3D.new()
	frames.name = "BearingFrames"
	_world_root.add_child(frames)
	for body in platforms.get_children():
		if body is SolidPlatform and body.has_node("MasonryPlinth"):
			var plinth := body.get_node("MasonryPlinth") as SolidPlatform
			plinth.set_bridge_deck_mode(true)
			var p := _host.to_local(plinth.global_position)
			_add_box(frames, p.x, p.x + plinth.size.x, p.y - 1, p.y + plinth.size.y, -0.03, -1.35, mats.wall)
			_add_box(frames, p.x, p.x + plinth.size.x, p.y, p.y + 1.3, -0.01, -0.04, mats.iron)
		if body.has_meta(&"structure_piers"):
			_frame(frames, body, mats)
		if body is GearPlatform:
			_stepping_gear(frames, body, mats)
		elif body is CollapsingPlatform or body is CandleBridge or body is ConveyorBelt:
			_mechanical_deck(frames, body, mats)
	# Collapsing platforms leave their permanent supports on the parent.
	for support in platforms.find_children("*", "Node2D", true, false):
		if support.get_script() == preload("res://scripts/world/structure_sketch.gd") and support.has_meta(&"terrain_structure_generated"):
			support.hide()


func _frame(root: Node3D, body: Node2D, mats: Dictionary) -> void:
	var steel: bool = body.get_meta(&"structure_system") == "steel_frame"
	var stone_arch: bool = body.get_meta(&"structure_arch") in ["round", "pointed", "segmental"]
	var previous := Rect2()
	for bearing: Rect2 in body.get_meta(&"structure_piers"):
		var r := Rect2(_host.to_local(bearing.position), bearing.size)
		var p := r.position
		var q := r.end
		if r.size.y < 1:
			continue
		var upright: Material = mats.iron if steel else mats.wall_dark
		_add_box(root, p.x, q.x, p.y - 2, q.y, -0.41, -1.17, upright)
		_add_box(root, p.x - 2, q.x + 2, p.y - 1, minf(q.y, p.y + 4), -0.35, -1.23, mats.accent)
		_add_box(root, p.x - 2, q.x + 2, maxf(p.y, q.y - 4), q.y, -0.35, -1.23, mats.wall)
		if r.size.y > 14:
			_add_box(root, p.x + 1, q.x - 1, p.y + 4, q.y - 4, -0.39, -0.45, mats.iron if steel else mats.wall)
		if previous.has_area():
			var a := previous.end.x
			var span := p.x - a
			var drop := minf(previous.size.y, r.size.y)
			if stone_arch and span > 10 and drop > 15:
				var h := minf(drop - 3, span * 0.63 + 6)
				var arch := MeshInstance3D.new()
				arch.mesh = _make_arch_spandrel_mesh((span + 8) * UNIT, h * UNIT,
						span * 0.5 * UNIT, (h - 2) * UNIT, 0.72, _theme_id == "cathedral")
				arch.material_override = mats.wall
				arch.position = _point(Vector2(a + span * 0.5, p.y + h - 1), -0.40)
				root.add_child(arch)
			elif steel and drop > 30:
				var center := _point(Vector2(a + span * 0.5, p.y + drop * 0.5), -0.74)
				var size := Vector3(Vector2(span, drop - 8).length() * UNIT, 0.049, 0.11)
				for side in [-1, 1]:
					var basis := Basis(Vector3.BACK, side * atan2(drop - 8, span)).scaled_local(size)
					_box_batches[root][mats.iron].append(Transform3D(basis, center))
			else:
				_add_box(root, a, p.x, p.y - 1, p.y + minf(4, drop), -0.5, -1.1, upright)
		previous = r


func _stepping_gear(root: Node3D, gear: GearPlatform, mats: Dictionary) -> void:
	for child in gear.get_children():
		if child is Sprite2D or child is Polygon2D:
			child.hide()
	var rim := MeshInstance3D.new()
	var radius := gear.radius * UNIT
	rim.mesh = _make_spoked_gear_mesh(radius * 0.91, radius * 0.64, radius * 0.23, 16, 6, 0.38)
	rim.material_override = mats.gear
	rim.position = _point(gear.position, -0.22)
	root.add_child(rim)
	var half := sin(PI / 8) * gear.radius
	var top := gear.position.y - cos(PI / 8) * gear.radius
	_add_box(root, gear.position.x - half, gear.position.x + half, top, top + 3, 0, -0.49, mats.bronze)
	_add_box(root, gear.position.x - 3, gear.position.x + 3, gear.position.y - 3, gear.position.y + 3, 0, -0.92, mats.bronze)


func _mechanical_deck(frames: Node3D, platform: SolidPlatform, mats: Dictionary) -> void:
	var deck := Node3D.new()
	deck.name = "Deck_" + String(platform.name)
	frames.add_child(deck)
	var p := platform.position
	var w := platform.size.x
	var h := platform.size.y
	var candle := platform is CandleBridge
	var fragile := platform is CollapsingPlatform
	if platform is ConveyorBelt:
		platform.set_bridge_deck_mode(true)
	else:
		var skin := platform.get_node("Skin") as Node2D
		for piece in skin.get_children():
			if piece is CanvasItem:
				piece.hide()
		_moving_decks.append({"deck": deck, "skin": skin, "body": platform})
	var segments := maxi(1, roundi(w / (18.0 if fragile else 32.0)))
	_add_box(deck, p.x, p.x + w, p.y, p.y + 2, 0, -1.14, mats.curb)
	_add_box(deck, p.x, p.x + w, p.y + 2, p.y + h, -0.04, -1.08, mats.iron)
	for i in segments:
		var x := p.x + i * w / segments
		var end := p.x + (i + 1) * w / segments
		_add_box(deck, x + 0.6, end - 0.6, p.y + 3, p.y + h - 1, -0.005, -0.06,
				mats.wall if candle else mats.accent)
		_add_box(deck, x + 2, x + 4, p.y + 5, p.y + 7, 0.014, -0.04, mats.lantern if candle else mats.bronze)


func _sync_decks() -> void:
	for link in _moving_decks:
		var deck := link.deck as Node3D
		if not is_instance_valid(link.skin):
			deck.hide()
			continue
		var skin := link.skin as Node2D
		deck.position = _point(skin.position, 0)
		deck.visible = skin.visible and (not link.body is CandleBridge or link.body.is_lit())
		if deck.visible:
			# GL has no per-instance transparency. Keep the candle warning overlay
			# and use a short vertical reveal on returning slabs on that renderer.
			var alpha := skin.modulate.a
			if RenderingServer.get_current_rendering_method() == "forward_plus":
				for part: GeometryInstance3D in deck.get_children():
					part.transparency = 1.0 - alpha
			elif link.body is CollapsingPlatform:
				deck.visible = alpha > 0.04
				deck.position.y -= (1.0 - alpha) * 0.10


func _build_indoor_hall(cfg: Dictionary, mats: Dictionary) -> void:
	var hall := Node3D.new()
	hall.name = "VaultedHall3D"
	_world_root.add_child(hall)

	var bay_px := float(cfg["bay_px"])
	var pad_px := 480.0
	# Offset repeated bays without moving the collision plane or the deck.
	var x_start := -pad_px + float((_room * 73) % 160)
	var x_end := _room_w + pad_px
	var count := maxi(4, ceili((x_end - x_start) / bay_px))
	var pointed := bool(cfg["pointed_arch"])

	var z_near := -4.60
	var z_mid := -10.80
	var z_far := -18.20

	# --- 1. Overhead receding 3D ceiling deck + transverse vaulted ribs ---
	_add_box(hall, x_start, x_end, -86.0, -42.0, 2.2, z_far - 1.5, mats["wall_dark"])
	# Longitudinal overhead gantry/nave main beams at three depths
	_add_box(hall, x_start, x_end, -42.0, -16.0, z_near + 0.55, z_near - 0.55, mats["iron"] if bool(cfg["has_catwalk"]) else mats["accent"])
	_add_box(hall, x_start, x_end, -48.0, -18.0, z_mid + 0.65, z_mid - 0.65, mats["wall_dark"])

	# --- 2. Deep rear floor extending across the cavernous aisle behind the walkway ---
	_add_box(hall, x_start, x_end, FLOOR_Y + 46.0, FLOOR_Y + 78.0, z_near - 0.2, z_far - 1.2, mats["wall_dark"])

	# --- 3. Zone 2: Near-Rear Colonnade Bays (Z = -4.60m, 1.35m thick real 3D arches & compound piers) ---
	var near_arch_h := 240.0
	var near_arch_mesh := _make_arch_spandrel_mesh(
		bay_px * UNIT,
		near_arch_h * UNIT,
		bay_px * 0.38 * UNIT,
		118.0 * UNIT,
		1.35,
		pointed
	)

	for i in count:
		var bx0 := x_start + float(i) * bay_px
		var bcx := bx0 + bay_px * 0.5

		if _room > 0 and _lift == null and bcx > 200.0 + float(_room % 4) * 62.0 and _theme_id in ["industrial", "undercroft"]:
			_build_lift(hall, mats, bcx, z_near - 2.8)
		# Compound 3D structural pier between bays
		_build_compound_pier(hall, cfg, mats, bx0, z_near, 1.35, FLOOR_Y + 46.0, -44.0)

		# Wall-sconce iron cage lantern mounted on alternate colonnade piers — illuminates arches, capitals & vaults!
		if i % 2 == 0 and bx0 > -140.0 and bx0 < _room_w + 140.0:
			_build_pier_sconce_lantern(hall, cfg, mats, bx0, 152.0, z_near + 0.92, float(i) * 1.9)

		# Transverse ceiling rib spanning forward from pier toward the play plane (dramatic 1-pt perspective!)
		_add_box(hall, bx0 - 11.0, bx0 + 11.0, -46.0, -14.0, 1.4, z_far + 0.4, mats["accent"])

		# Spanning bay arch at top of colonnade
		var arch_inst := MeshInstance3D.new()
		arch_inst.mesh = near_arch_mesh
		arch_inst.material_override = mats["wall"]
		arch_inst.position = Vector3(bcx * UNIT, -(FLOOR_Y - 120.0) * UNIT, z_near + 0.65)
		hall.add_child(arch_inst)

		if _glass != null and i == roundi((_room_w * 0.5 - x_start) / bay_px - 0.5):
			_build_votive_window(hall, mats, bcx, z_near - 1.75)

		# Industrial / Forge elevated steel catwalk gallery behind the colonnade
		if bool(cfg["has_catwalk"]):
			var cat_y := 188.0
			_add_box(hall, bx0 + 14.0, bx0 + bay_px - 14.0, cat_y, cat_y + 11.0, z_near - 0.85, z_near - 2.35, mats["iron"])
			_add_box(hall, bx0 + 14.0, bx0 + bay_px - 14.0, cat_y - 26.0, cat_y - 22.5, z_near - 0.90, z_near - 1.00, mats["iron"])
			_add_box(hall, bx0 + 14.0, bx0 + bay_px - 14.0, cat_y - 14.0, cat_y - 11.5, z_near - 0.90, z_near - 0.98, mats["iron"])
			for r_idx in 5:
				var rx := bx0 + 28.0 + float(r_idx) * ((bay_px - 56.0) / 4.0)
				_add_box(hall, rx - 2.2, rx + 2.2, cat_y - 27.0, cat_y, z_near - 0.90, z_near - 1.02, mats["iron"])
			# Underside triangular corbel braces supporting catwalk from piers
			_add_box(hall, bx0 + 14.0, bx0 + 34.0, cat_y + 10.0, cat_y + 32.0, z_near - 0.95, z_near - 2.20, mats["accent"])
			_add_box(hall, bx0 + bay_px - 34.0, bx0 + bay_px - 14.0, cat_y + 10.0, cat_y + 32.0, z_near - 0.95, z_near - 2.20, mats["accent"])

		# Industrial vertical boiler pipe stacks flanking alternate piers
		if _theme_id in ["industrial", "forge"] and i % 2 == 0:
			for p_off in [-28.0, -18.0]:
				var vpipe := CylinderMesh.new()
				vpipe.top_radius = 0.14
				vpipe.bottom_radius = 0.14
				vpipe.height = 410.0 * UNIT
				vpipe.radial_segments = 10
				var vp_inst := MeshInstance3D.new()
				vp_inst.mesh = vpipe
				vp_inst.material_override = mats["iron"]
				vp_inst.position = Vector3((bx0 + p_off) * UNIT, -145.0 * UNIT, z_near - 0.45)
				hall.add_child(vp_inst)

		# Grounded 3D Arched Smelter / Furnace Hearths resting firmly on the rear foundry floor + tall exhaust flue!
		if bool(cfg["has_furnaces"]) and i % 2 == 1:
			var f_bot := FLOOR_Y + 46.0
			var f_top := FLOOR_Y - 102.0
			var fz_front := z_mid + 2.65
			var fz_back := z_mid + 1.05
			# Heavy stepped furnace masonry casing + side pilasters + top hood cornice
			_add_box(hall, bcx - 62.0, bcx + 62.0, f_top, f_bot, fz_front - 0.12, fz_back, mats["wall"])
			_add_box(hall, bcx - 66.0, bcx - 42.0, f_top - 4.0, f_bot, fz_front + 0.18, fz_front - 0.18, mats["iron"])
			_add_box(hall, bcx + 42.0, bcx + 66.0, f_top - 4.0, f_bot, fz_front + 0.18, fz_front - 0.18, mats["iron"])
			_add_box(hall, bcx - 70.0, bcx + 70.0, f_top - 16.0, f_top + 4.0, fz_front + 0.30, fz_back, mats["accent"])
			# Tall riveted vertical iron exhaust chimney flue rising from furnace hood into the vaulted ceiling
			_add_box(hall, bcx - 32.0, bcx + 32.0, -52.0, f_top - 14.0, fz_front - 0.25, fz_back, mats["iron"])
			# Arched glowing coal-bed firebox opening (organic ember glow + vertical firebars only)
			var fq := QuadMesh.new()
			fq.size = Vector2(82.0 * UNIT, 98.0 * UNIT)
			var f_inst := MeshInstance3D.new()
			f_inst.mesh = fq
			f_inst.material_override = mats["furnace"]
			f_inst.position = Vector3(bcx * UNIT, -(FLOOR_Y - 40.0) * UNIT, fz_front - 0.08)
			hall.add_child(f_inst)
			if bcx > -140.0 and bcx < _room_w + 140.0:
				var fl := OmniLight3D.new()
				fl.light_color = cfg["warm_col"]
				fl.light_energy = float(cfg["warm_energy"])
				fl.omni_range = 9.0
				fl.omni_attenuation = 1.4
				fl.position = Vector3(bcx * UNIT, -(FLOOR_Y - 46.0) * UNIT, fz_front + 1.15)
				hall.add_child(fl)
				_furnace_lights.append({"light": fl, "base": fl.light_energy, "phase": float(i) * 2.3})

		# Hanging 3D chain & hook / counterweight swinging gently at Z = -2.8m
		if i % 2 == 0 and bcx > 40.0 and bcx < _room_w - 40.0:
			_build_hanging_chain_3d(hall, mats, bcx + 36.0, -2.75, 118.0 + float((i * 29) % 52), float(i) * 1.4)

	# --- 3b. True 3D Overhead Traveling Gantry Bridge Crane (Industrial / Forge signature!) ---
	if bool(cfg.get("has_crane", false)):
		_build_overhead_gantry_crane_3d(hall, mats, x_start, x_end)

	# --- 4. Zone 3: Mid-Depth Hall Machinery, Rotating 3D Gears, or Giant Bells (Z = -8.8m..-13.5m) ---
	if bool(cfg["has_gears"]):
		_build_rotating_gears_3d(hall, mats, x_start, x_end)
	if bool(cfg["has_bells"]):
		_build_hanging_bells_3d(hall, mats, x_start, x_end)

	# Mid-depth secondary vaulted nave piers creating multi-aisle depth
	var mid_bay := bay_px * 1.25
	var mid_count := maxi(3, ceili((x_end - x_start) / mid_bay))
	var mid_arch_mesh := _make_arch_spandrel_mesh(
		mid_bay * UNIT,
		290.0 * UNIT,
		mid_bay * 0.36 * UNIT,
		134.0 * UNIT,
		1.55,
		pointed
	)
	for i in mid_count:
		var mx0 := x_start + float(i) * mid_bay + 90.0
		var mcx := mx0 + mid_bay * 0.5
		_add_box(hall, mx0 - 20.0, mx0 + 20.0, -52.0, FLOOR_Y + 60.0, z_mid + 0.75, z_mid - 0.80, mats["wall_dark"])
		var m_inst := MeshInstance3D.new()
		m_inst.mesh = mid_arch_mesh
		m_inst.material_override = mats["wall_dark"]
		m_inst.position = Vector3(mcx * UNIT, -(FLOOR_Y - 125.0) * UNIT, z_mid + 0.75)
		hall.add_child(m_inst)

	# --- 5. Zone 4: Far Clerestory Wall with Recessed 3D Arched Windows & Volumetric God Rays (Z = -18.2m) ---
	var win_bay := 296.0
	var win_count := maxi(4, ceili((x_end - x_start) / win_bay))
	var win_h := 240.0
	var win_arch_mesh := _make_arch_spandrel_mesh(
		win_bay * UNIT,
		win_h * UNIT,
		win_bay * 0.25 * UNIT,
		142.0 * UNIT,
		1.35,
		pointed or _theme_id in ["cathedral", "belltower"]
	)

	# Solid lower dado far wall below the tall clerestory sill
	_add_box(hall, x_start, x_end, 168.0, BOTTOM_Y, z_far + 0.65, z_far - 0.90, mats["far_wall"])
	# Upper cornice frieze above clerestory windows
	_add_box(hall, x_start, x_end, -110.0, -68.0, z_far + 0.70, z_far - 0.90, mats["far_wall"])

	var beam_mesh := _make_volumetric_beam_mesh(2.6, 5.4, 15.5, 4.4)
	for i in win_count:
		var wx0 := x_start + float(i) * win_bay
		var wcx := wx0 + win_bay * 0.5

		# 3D arched stone/iron window embrasure (1.35m deep reveal!)
		var w_inst := MeshInstance3D.new()
		w_inst.mesh = win_arch_mesh
		w_inst.material_override = mats["far_wall"]
		w_inst.position = Vector3(wcx * UNIT, -170.0 * UNIT, z_far + 0.65)
		hall.add_child(w_inst)

		# Frosted glowing leaded-glass plane recessed at back of the 3D window embrasure!
		var gq := QuadMesh.new()
		gq.size = Vector2(win_bay * 0.56 * UNIT, 200.0 * UNIT)
		var g_inst := MeshInstance3D.new()
		g_inst.mesh = gq
		g_inst.material_override = mats["glass"]
		g_inst.position = Vector3(wcx * UNIT, -72.0 * UNIT, z_far - 0.62)
		hall.add_child(g_inst)

		# 3D central window mullion protruding in front of the glass for genuine window parallax
		_add_box(hall, wcx - 4.5, wcx + 4.5, -24.0, 170.0, z_far - 0.12, z_far - 0.52, mats["wall_dark"])

		# Volumetric diagonal light shaft pouring down from every clerestory window into the hall
		if float(cfg["shaft_intensity"]) > 0.01:
			var smat := ShaderMaterial.new()
			smat.shader = SHAFT_SHADER
			smat.set_shader_parameter("beam_color", cfg["shaft_col"])
			smat.set_shader_parameter("intensity", float(cfg["shaft_intensity"]))
			smat.set_shader_parameter("phase", float(i) * 1.37)
			_shader_mats.append(smat)

			var b_inst := MeshInstance3D.new()
			b_inst.mesh = beam_mesh
			b_inst.material_override = smat
			b_inst.position = Vector3(wcx * UNIT, -18.0 * UNIT, z_far + 1.2)
			hall.add_child(b_inst)


## Recess the glass behind the near arch. Jambs run down to the rear floor,
## a stone apron closes the gap beneath the sill and carries its weight.
func _build_votive_window(hall: Node3D, mats: Dictionary, x: float, z: float) -> void:
	var pane := MeshInstance3D.new()
	pane.name = "VotiveWindow"
	var panel := QuadMesh.new()
	panel.size = Vector2(148, 222) * UNIT
	pane.mesh = panel
	pane.material_override = _glass
	pane.position = _point(Vector2(x, 163), z)
	hall.add_child(pane)
	for side in [-1.0, 1.0]:
		var jamb: float = x + side * 81.0
		_add_box(hall, jamb - 9, jamb + 9, -42, FLOOR_Y + 46, z + 0.38, z - 0.34, mats.wall_dark)
		var trim: float = x + side * 73.0
		_add_box(hall, trim - 2, trim + 2, 50, 275, z + 0.10, z - 0.08, mats.bronze)
	_add_box(hall, x - 73, x + 73, -42, 53, z + 0.12, z - 0.32, mats.wall_dark)
	_add_box(hall, x - 73, x + 73, 274, FLOOR_Y + 46, z + 0.12, z - 0.32, mats.wall_dark)
	_add_box(hall, x - 84, x + 84, 272, 280, z + 0.46, z - 0.35, mats.accent)


## Shafts slide inside the fixed lintel. All moving parts are behind the colonnade.
func _build_lift(hall: Node3D, mats: Dictionary, x: float, z: float) -> void:
	var press := _theme_id == "industrial"
	var w := 56.0 if press else 81.0
	for sign_x in [-1, 1]:
		var rail: float = x + sign_x * (w + 5)
		_add_box(hall, rail - 6, rail + 6, -36, FLOOR_Y + 46, z + 0.38, z - 0.38, mats.iron)
	_add_box(hall, x - w - 12, x + w + 12, 75, 103, z + 0.52, z - 0.52, mats.accent)
	_lift = Node3D.new()
	_lift.name = "DropPress" if press else "Sluice"
	hall.add_child(_lift)
	for sign_x in [-1, 1]:
		var shaft: float = x + sign_x * w * 0.55
		_add_box(_lift, shaft - 5, shaft + 5, 14, 199, z + 0.24, z - 0.24, mats.rail)
	_add_box(_lift, x - w, x + w, 192, 220, z + 0.42, z - 0.42, mats.iron)
	if press:
		_add_box(_lift, x - 39, x + 39, 220, 254, z + 0.32, z - 0.32, mats.gear)
		_add_box(hall, x - w, x + w, 319, FLOOR_Y + 46, z + 0.42, z - 0.42, mats.iron)
	else:
		for i in 10:
			var bar := x - w + 8.0 + i * 16.0
			_add_box(_lift, bar - 3, bar + 3, 220, FLOOR_Y + 44, z + 0.20, z - 0.20, mats.gear)
		_add_box(_lift, x - w, x + w, 311, 320, z + 0.29, z - 0.29, mats.iron)


func set_region_power(region_end: int, amount: float) -> void:
	_region_end = region_end
	_power = amount
	if _hall != null:
		_hall.power(amount)
	if _canal != null:
		_canal.position.y = -(WATERLINE_Y + amount * 42.0) * UNIT
	if region_end == 11 and _lift != null:
		_lift.position.y = amount * 116.0 * UNIT
	if _glass != null:
		_glass.albedo_color = Color("#6874a0").lerp(Color("#adbfe4"), amount)
		_glass.emission_energy_multiplier = lerpf(0.18, 0.65, amount)
		_glass.emission = Color("#7c8aba").lerp(Color("#aadaff"), amount)
	for sm in _shader_mats:
		if sm.shader == SHAFT_SHADER and region_end == 16:
			sm.set_shader_parameter("intensity", lerpf(0.12, 0.46, amount))
		elif sm.shader == FURNACE_GLOW_SHADER:
			if region_end == 6:
				sm.set_shader_parameter("glow_energy", lerpf(0.5, 1.32, amount))
			elif region_end == 25:
				sm.set_shader_parameter("glow_energy", lerpf(1.44, 0.82, amount))
				sm.set_shader_parameter("stability", amount)


func _build_compound_pier(
	parent: Node3D,
	cfg: Dictionary,
	mats: Dictionary,
	cx_px: float,
	z_center: float,
	depth: float,
	y_bot: float,
	y_top: float
) -> void:
	var zf := z_center + depth * 0.5
	var zb := z_center - depth * 0.5
	# Main shaft
	_add_box(parent, cx_px - 18.0, cx_px + 18.0, y_top, y_bot, zf, zb, mats["wall"])
	# Projecting front & side pilasters / steel flanges
	_add_box(parent, cx_px - 11.0, cx_px + 11.0, y_top + 14.0, y_bot, zf + 0.22, zb - 0.14, mats["accent"])
	# Stepped heavy base plinth
	_add_box(parent, cx_px - 26.0, cx_px + 26.0, FLOOR_Y - 26.0, y_bot, zf + 0.34, zb - 0.24, mats["wall_dark"])
	# Corbel capital near springing line
	var cap_y := 136.0 if not bool(cfg["pointed_arch"]) else 124.0
	_add_box(parent, cx_px - 25.0, cx_px + 25.0, cap_y - 12.0, cap_y + 8.0, zf + 0.30, zb - 0.20, mats["curb"])


func _build_pier_sconce_lantern(
	parent: Node3D,
	cfg: Dictionary,
	mats: Dictionary,
	x_px: float,
	y_px: float,
	z_front: float,
	phase: float
) -> void:
	# Wrought-iron gothic wall-sconce cage with dark peaked cap, finial cup, 4 vertical cage bars & warm amber flame core
	var lx := x_px * UNIT
	var ly := -(y_px - 8.0) * UNIT
	var lz := z_front + 0.22
	# Wall mount arm & iron backplate
	_add_box(parent, x_px - 4.0, x_px + 4.0, y_px - 22.0, y_px + 6.0, z_front + 0.04, z_front - 0.16, mats["wall_dark"])
	_add_box(parent, x_px - 2.2, x_px + 2.2, y_px - 21.0, y_px - 17.5, lz + 0.04, z_front - 0.06, mats["wall_dark"])
	# Stepped gothic lantern hood cap & bottom iron cup
	_add_box(parent, x_px - 8.5, x_px + 8.5, y_px - 18.0, y_px - 14.0, lz + 0.17, lz - 0.17, mats["wall_dark"])
	_add_box(parent, x_px - 5.0, x_px + 5.0, y_px - 22.0, y_px - 18.0, lz + 0.10, lz - 0.10, mats["wall_dark"])
	_add_box(parent, x_px - 7.0, x_px + 7.0, y_px - 1.5, y_px + 2.5, lz + 0.14, lz - 0.14, mats["wall_dark"])
	_add_box(parent, x_px - 2.6, x_px + 2.6, y_px + 2.5, y_px + 7.0, lz + 0.05, lz - 0.05, mats["wall_dark"])
	# 4 slender wrought-iron cage ribs framing the warm glowing glass
	for sx in [-6.5, 6.5]:
		for sz in [-0.13, 0.13]:
			_add_box(parent, x_px + sx - 1.1, x_px + sx + 1.1, y_px - 14.5, y_px - 1.0, lz + sz + 0.02, lz + sz - 0.02, mats["fg"])

	# Small warm amber lantern glass core inside the iron cage
	var bulb := CylinderMesh.new()
	bulb.top_radius = 0.095
	bulb.bottom_radius = 0.075
	bulb.height = 0.25
	bulb.radial_segments = 8
	var b_inst := MeshInstance3D.new()
	b_inst.mesh = bulb
	b_inst.material_override = mats["lantern"]
	b_inst.position = Vector3(lx, ly, lz)
	parent.add_child(b_inst)

	var light := OmniLight3D.new()
	light.light_color = cfg["warm_col"]
	light.light_energy = 1.65 if _theme_id != "forge" else 2.10
	light.omni_range = 7.4
	light.omni_attenuation = 1.4
	light.position = Vector3(lx, ly, lz + 0.55)
	parent.add_child(light)
	_furnace_lights.append({"light": light, "base": light.light_energy, "phase": phase})


func _build_overhead_gantry_crane_3d(parent: Node3D, mats: Dictionary, x_start: float, x_end: float) -> void:
	# Longitudinal overhead crane runway rail beams running along the upper foundry nave (y = 66..80)
	var runway_y := 68.0
	_add_box(parent, x_start, x_end, runway_y, runway_y + 13.0, -3.55, -4.15, mats["iron"])
	_add_box(parent, x_start, x_end, runway_y, runway_y + 13.0, -8.35, -8.95, mats["iron"])

	# One heroic 3D traveling overhead bridge crane spanning across Z from front rail (-3.5m) to mid rail (-8.8m)
	var crane_x := clampf(_room_w * 0.48, 280.0, _room_w - 220.0)
	_add_box(parent, crane_x - 24.0, crane_x + 24.0, runway_y - 18.0, runway_y + 4.0, -3.40, -9.10, mats["accent"])
	_add_box(parent, crane_x - 32.0, crane_x + 32.0, runway_y - 22.0, runway_y - 16.0, -3.35, -9.15, mats["iron"])
	# Central hoist drum carriage hanging beneath the crane bridge
	_add_box(parent, crane_x - 20.0, crane_x + 20.0, runway_y + 4.0, runway_y + 26.0, -5.20, -6.90, mats["iron"])
	_build_hanging_chain_3d(parent, mats, crane_x - 9.0, -6.05, 86.0, 0.7)
	_build_hanging_chain_3d(parent, mats, crane_x + 9.0, -6.05, 92.0, 2.1)


func _build_hanging_chain_3d(parent: Node3D, mats: Dictionary, x_px: float, z_pos: float, len_px: float, phase: float) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(x_px * UNIT, 26.0 * UNIT, z_pos)
	parent.add_child(pivot)

	var link_h := 0.24
	var links := maxi(3, int((len_px * UNIT) / link_h))
	for k in links:
		var link := BoxMesh.new()
		link.size = Vector3(0.065 if k % 2 == 0 else 0.115, link_h * 0.92, 0.115 if k % 2 == 0 else 0.065)
		var l_inst := MeshInstance3D.new()
		l_inst.mesh = link
		l_inst.material_override = mats["wall_dark"]
		l_inst.position = Vector3(0.0, -(float(k) + 0.5) * link_h, 0.0)
		pivot.add_child(l_inst)

	var end_y := -float(links) * link_h
	if _theme_id == "cathedral":
		# Hanging gothic wrought-iron censer ring with faint ember glow
		var cap := CylinderMesh.new()
		cap.top_radius = 0.06
		cap.bottom_radius = 0.22
		cap.height = 0.24
		cap.radial_segments = 8
		var c_inst := MeshInstance3D.new()
		c_inst.mesh = cap
		c_inst.material_override = mats["wall_dark"]
		c_inst.position = Vector3(0.0, end_y - 0.12, 0.0)
		pivot.add_child(c_inst)
		var bowl := CylinderMesh.new()
		bowl.top_radius = 0.24
		bowl.bottom_radius = 0.10
		bowl.height = 0.22
		bowl.radial_segments = 8
		var bw_inst := MeshInstance3D.new()
		bw_inst.mesh = bowl
		bw_inst.material_override = mats["wall_dark"]
		bw_inst.position = Vector3(0.0, end_y - 0.34, 0.0)
		pivot.add_child(bw_inst)
	else:
		# Sculpted cast-iron pulley sheave & forged hook prong (no boxy cube!)
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.16
		wheel.bottom_radius = 0.16
		wheel.height = 0.10
		wheel.radial_segments = 12
		var w_inst := MeshInstance3D.new()
		w_inst.mesh = wheel
		w_inst.material_override = mats["wall_dark"]
		w_inst.position = Vector3(0.0, end_y - 0.14, 0.0)
		w_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		pivot.add_child(w_inst)
		var hook_stem := CylinderMesh.new()
		hook_stem.top_radius = 0.045
		hook_stem.bottom_radius = 0.045
		hook_stem.height = 0.24
		hook_stem.radial_segments = 8
		var hs_inst := MeshInstance3D.new()
		hs_inst.mesh = hook_stem
		hs_inst.material_override = mats["iron"]
		hs_inst.position = Vector3(0.0, end_y - 0.34, 0.0)
		pivot.add_child(hs_inst)
		var hook_tip := BoxMesh.new()
		hook_tip.size = Vector3(0.18, 0.07, 0.07)
		var ht_inst := MeshInstance3D.new()
		ht_inst.mesh = hook_tip
		ht_inst.material_override = mats["iron"]
		ht_inst.position = Vector3(0.06, end_y - 0.45, 0.0)
		ht_inst.rotation_degrees = Vector3(0.0, 0.0, 22.0)
		pivot.add_child(ht_inst)

	_swayers.append({"node": pivot, "phase": phase, "amp": 0.032, "freq": 0.65})


func _build_rotating_gears_3d(parent: Node3D, mats: Dictionary, x_start: float, x_end: float) -> void:
	var gear_big := _make_spoked_gear_mesh(2.55, 2.02, 0.54, 24, 6, 0.42)
	var gear_mid := _make_spoked_gear_mesh(1.62, 1.24, 0.38, 16, 5, 0.36)
	var mat: Material = mats["bronze"] if _theme_id == "belltower" else mats["gear"]

	var gx := x_start + 210.0
	var idx := 0
	while gx < x_end - 120.0:
		var big_y := 184.0 if idx % 2 == 0 else 156.0
		var big_z := -9.2 if idx % 2 == 0 else -13.2
		var g1 := MeshInstance3D.new()
		g1.mesh = gear_big
		g1.material_override = mat
		g1.position = Vector3(gx * UNIT, -big_y * UNIT, big_z)
		parent.add_child(g1)
		_gears.append({"node": g1, "speed": 0.18 if idx % 2 == 0 else -0.15})

		# Interlocking companion pinion gear
		var g2 := MeshInstance3D.new()
		g2.mesh = gear_mid
		g2.material_override = mat
		g2.position = Vector3((gx + 176.0) * UNIT, -(big_y + 74.0) * UNIT, big_z)
		parent.add_child(g2)
		_gears.append({"node": g2, "speed": -0.27 if idx % 2 == 0 else 0.225})
		# Return both axles to vertical bearings tied into the roof and floor.
		for wheel in [g1, g2]:
			var x: float = wheel.position.x / UNIT
			var y: float = -wheel.position.y / UNIT
			var z: float = wheel.position.z
			_add_box(parent, x - 8, x + 8, -38, FLOOR_Y + 46, z - 0.72, z - 1.05, mats.iron)
			_add_box(parent, x - 6, x + 6, y - 6, y + 6, z + 0.20, z - 0.82, mats.rail)

		gx += 410.0
		idx += 1


func _build_hanging_bells_3d(parent: Node3D, mats: Dictionary, x_start: float, x_end: float) -> void:
	var bell_mesh := _make_bell_mesh(1.14, 1.90)
	var bay_px := 252.0
	var count := maxi(4, ceili((x_end - x_start) / bay_px))
	for i in range(1, count, 2):
		var bx := x_start + (float(i) + 0.5) * bay_px
		var depth := -4.0
		_add_box(parent, bx - 70.0, bx + 70.0, 40.0, 52.0, depth + 0.45, depth - 3.2, mats["iron"])
		for hanger_x in [bx - 36.0, bx + 36.0]:
			_add_box(parent, hanger_x - 4.0, hanger_x + 4.0, -36, 45, depth + 0.17, depth - 0.28, mats.iron)
			_add_box(parent, hanger_x - 2.0, hanger_x + 2.0, 48.0, 77.0, depth + 0.12, depth - 0.12, mats["rail"])
		var pivot := Node3D.new()
		pivot.position = _point(Vector2(bx, 69.0), depth)
		parent.add_child(pivot)

		# Heavy timber/iron headstock beam + twin suspension hangers
		var beam := BoxMesh.new()
		beam.size = Vector3(2.4, 0.36, 0.50)
		var b_inst := MeshInstance3D.new()
		b_inst.mesh = beam
		b_inst.material_override = mats["iron"]
		b_inst.position = Vector3(0.0, -0.30, 0.0)
		pivot.add_child(b_inst)

		var bell := MeshInstance3D.new()
		bell.mesh = bell_mesh
		bell.material_override = mats["bronze"]
		bell.position = Vector3(0.0, -2.24, 0.0)
		pivot.add_child(bell)

		_swayers.append({"node": pivot, "bell": true, "phase": float(i) * 1.7, "amp": 0.055, "freq": 0.48})


func _build_outdoor_horizon(cfg: Dictionary, mats: Dictionary) -> void:
	var out := Node3D.new()
	out.name = "OutdoorHorizon3D"
	_world_root.add_child(out)

	var x_start := -720.0
	var x_end := _room_w + 720.0

	# Connected multi-bay ruined 3D gothic aqueduct & fortress silhouettes emerging from depth fog
	var bay_w := 240.0
	var arch_mesh := _make_arch_spandrel_mesh(bay_w * UNIT, 200.0 * UNIT, 78.0 * UNIT, 118.0 * UNIT, 1.45, true)
	var rx := x_start + 80.0
	var idx := 0
	while rx < x_end - 80.0:
		if idx % 3 == 0:
			# Stepped gothic ruined spire tower with pitched pointed roof (never a flat rectangle!)
			var z_t := -16.5 if (idx / 3) % 2 == 0 else -23.0
			var tw := 72.0 + float((idx * 19) % 24)
			var th := 195.0 + float((idx * 37) % 85)
			_add_box(out, rx - tw * 0.5, rx + tw * 0.5, FLOOR_Y - th, FLOOR_Y + 130.0, z_t + 0.85, z_t - 0.85, mats["far_wall"])
			# Stepped lower buttress skirt
			_add_box(out, rx - tw * 0.66, rx + tw * 0.66, FLOOR_Y - th * 0.45, FLOOR_Y + 130.0, z_t + 1.0, z_t - 1.0, mats["far_wall"])
			# Pointed octagonal gothic roof spire cap
			var roof := CylinderMesh.new()
			roof.top_radius = 0.04
			roof.bottom_radius = tw * 0.58 * UNIT
			roof.height = 96.0 * UNIT
			roof.radial_segments = 6
			var r_inst := MeshInstance3D.new()
			r_inst.mesh = roof
			r_inst.material_override = mats["wall_dark"]
			r_inst.position = Vector3(rx * UNIT, -(FLOOR_Y - th - 48.0) * UNIT, z_t)
			out.add_child(r_inst)
		else:
			# Connected twin ruined aqueduct arch bays at mid-depth Z = -12.5m
			var z_a := -12.8
			var a_inst := MeshInstance3D.new()
			a_inst.mesh = arch_mesh
			a_inst.material_override = mats["wall_dark"]
			a_inst.position = Vector3(rx * UNIT, -(FLOOR_Y + 70.0) * UNIT, z_a)
			out.add_child(a_inst)
			# Coping cornice along top of ruined aqueduct span
			_add_box(out, rx - bay_w * 0.5, rx + bay_w * 0.5, FLOOR_Y - 134.0, FLOOR_Y - 122.0, z_a + 0.14, z_a - 1.55, mats["accent"])
		rx += bay_w
		idx += 1

	# Diagonal volumetric moonlight shafts cutting across the misty outdoor horizon
	if float(cfg["shaft_intensity"]) > 0.01:
		var beam_mesh := _make_volumetric_beam_mesh(3.2, 6.2, 17.0, 5.2)
		var sx := x_start + 220.0
		var bi := 0
		while sx < x_end - 120.0:
			var smat := ShaderMaterial.new()
			smat.shader = SHAFT_SHADER
			smat.set_shader_parameter("beam_color", cfg["shaft_col"])
			smat.set_shader_parameter("intensity", float(cfg["shaft_intensity"]) * 0.78)
			smat.set_shader_parameter("phase", float(bi) * 1.9)
			_shader_mats.append(smat)
			var b_inst := MeshInstance3D.new()
			b_inst.mesh = beam_mesh
			b_inst.material_override = smat
			b_inst.position = Vector3(sx * UNIT, 16.0 * UNIT, -10.5)
			out.add_child(b_inst)
			sx += 380.0
			bi += 1


func _bind_gameplay_lights() -> void:
	_player_light = OmniLight3D.new()
	_player_light.name = "PlayerLight"
	_player_light.light_color = Color(1.0, 0.74, 0.48)
	_player_light.omni_range = 5.4
	_player_light.omni_attenuation = 1.65
	_player_light.hide()
	_world_root.add_child(_player_light)

	for node in _host.find_children("*", "Node2D", true, false):
		if node is EmberNest or node is TorchLight:
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.54, 0.18) if node is EmberNest else (node as TorchLight).light_color
			light.omni_range = 6.4
			light.omni_attenuation = 1.45
			_world_root.add_child(light)
			_dynamic_lights.append({"source": weakref(node), "light": light})


func _process(delta: float) -> void:
	_sync_decks()
	if WorldClock.is_frozen():
		sync_camera_now()
		return
	_time += delta
	if _hall != null:
		_hall.advance(delta)

	if _lift != null and _region_end == 6:
		var stroke := pow(0.5 - 0.5 * cos(_time * 1.82), 2.0)
		_lift.position.y = -65.0 * UNIT * stroke * _power
	# Animate 3D rotating gears
	for g in _gears:
		var n := g["node"] as Node3D
		if n != null:
			n.rotation.z += float(g["speed"]) * delta * _power

	# Animate hanging chains & tolling bells
	for s in _swayers:
		var n := s["node"] as Node3D
		if n != null:
			if _region_end == 21 and s.has("bell"):
				n.rotation.z = sin(_time * 1.55 + float(s.phase)) * 0.16 * _power
			else:
				n.rotation.z = sin(_time * float(s["freq"]) + float(s["phase"])) * float(s["amp"])

	# Sync shader time uniforms
	for sm in _shader_mats:
		sm.set_shader_parameter("time_sec", _time)

	# Flicker ambient furnace lights
	for fl in _furnace_lights:
		if _performance:
			break
		var l := fl["light"] as OmniLight3D
		if l != null:
			var ph := float(fl["phase"])
			var flicker := 0.88 + 0.12 * sin(_time * 4.7 + ph) + 0.06 * sin(_time * 11.3 + ph * 2.1)
			if _region_end == 25:
				flicker = lerpf(flicker, 0.66, _power)
			elif _region_end == 6:
				flicker *= lerpf(0.58, 1.0, _power)
			l.light_energy = float(fl["base"]) * flicker

	_sync_dynamic_lights()
	sync_camera_now()


func _sync_dynamic_lights() -> void:
	var player := _host.get_node_or_null("Player") as Node2D
	_player_light.visible = player != null
	if player != null:
		var feet := _host.to_local(player.global_position)
		_player_light.position = _point(feet - Vector2(0, 38), 0.72)
		_player_light.light_energy = 0.70 + 0.06 * sin(_time * 5.2)

	for binding in _dynamic_lights:
		var source := (binding["source"] as WeakRef).get_ref() as Node2D
		var light: OmniLight3D = binding["light"]
		light.visible = source != null and source.is_visible_in_tree()
		if light.visible:
			var feet := _host.to_local(source.global_position)
			light.position = _point(feet - Vector2(0, 20), 0.25)
			var energy := 1.65 if source is TorchLight else (2.30 if (source as EmberNest).is_lit() else 0.0)
			light.light_energy = energy * (0.91 + 0.09 * sin(_time * 6.4 + feet.x * 0.05))


func sync_camera_now() -> void:
	var viewport := _host.get_viewport()
	var view := viewport.get_visible_rect()
	var to_world := _host.get_global_transform_with_canvas().affine_inverse()
	var height := view.size.y * to_world.y.length()
	var width := view.size.x * to_world.x.length()
	# Use the visible 2D rectangle, including expanded aspect ratios. The color
	# buffer only controls sampling density and can be smaller than that viewport.
	var target := raster_size(Vector2(viewport.size), width / height, _performance)
	if _viewport_3d.size != target:
		_viewport_3d.size = target
	if _image.size != view.size:
		_image.size = view.size
		_image.position = view.position

	# The inverse canvas transform includes camera limits, zoom, shake offsets
	# and roll. Raise the eye along camera up and cancel the lift at Z=0.
	var lift := -to_world.y * EYE_LIFT_PX
	var center := to_world * view.get_center()
	var near_ratio := NEAR_CLIP / CAM_DIST
	_camera_3d.position = _point(center + lift, CAM_DIST)
	_camera_3d.rotation.z = -to_world.get_rotation()
	_camera_3d.set_frustum(height * UNIT * near_ratio,
			Vector2(0.0, -lift.length() * UNIT * near_ratio), NEAR_CLIP, FAR_CLIP)


static func _point(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x * UNIT, -p.y * UNIT, z)


func _add_box(
	parent: Node3D,
	x0: float,
	x1: float,
	y0: float,
	y1: float,
	z_front: float,
	z_back: float,
	mat: Material
) -> void:
	var size := Vector3((x1 - x0) * UNIT, (y1 - y0) * UNIT, z_front - z_back).abs()
	if size.x < 0.002 or size.y < 0.002 or size.z < 0.002:
		return
	var center := _point(Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5), (z_front + z_back) * 0.5)
	_batch_box(parent, mat, Transform3D(Basis.from_scale(size), center))


func _batch_box(parent: Node3D, mat: Material, transform: Transform3D) -> void:
	if not _box_batches.has(parent):
		_box_batches[parent] = {}
	var materials: Dictionary = _box_batches[parent]
	if not materials.has(mat):
		materials[mat] = []
	materials[mat].append(transform)


func _flush_box_batches() -> void:
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	for parent: Node3D in _box_batches:
		var materials: Dictionary = _box_batches[parent]
		for mat: Material in materials:
			var transforms: Array = materials[mat]
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = unit_box
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i, transforms[i])
			var boxes := MultiMeshInstance3D.new()
			boxes.multimesh = batch
			boxes.material_override = mat
			parent.add_child(boxes)
	_box_batches.clear()


# Godot culls counterclockwise faces. Use the face normal to keep the
# visible side consistent through jambs, arches, gear teeth and caps.
static func _add_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	surface.set_normal(normal)
	if (c - a).cross(b - a).dot(normal) < 0.0:
		surface.add_vertex(a)
		surface.add_vertex(c)
		surface.add_vertex(b)
		surface.add_vertex(a)
		surface.add_vertex(d)
		surface.add_vertex(c)
	else:
		surface.add_vertex(a)
		surface.add_vertex(b)
		surface.add_vertex(c)
		surface.add_vertex(a)
		surface.add_vertex(c)
		surface.add_vertex(d)


static func _make_arch_spandrel_mesh(
	w: float,
	h: float,
	rx: float,
	ry: float,
	depth: float,
	pointed: bool
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := w * 0.5
	var clamped_rx := minf(rx, hw * 0.88)
	var clamped_ry := minf(ry, h * 0.84)
	var spring_y := maxf(0.0, clamped_ry * 0.28)
	var crown_h := maxf(0.15, clamped_ry - spring_y)

	var segs := 14
	var curve: Array[Vector2] = []
	# Left vertical jamb from bottom to spring_y
	curve.append(Vector2(-clamped_rx, 0.0))
	for i in segs + 1:
		var t := float(i) / float(segs) # 0 (left) -> 1 (right)
		var ang := PI * (1.0 - t)
		var px := cos(ang) * clamped_rx
		var py: float
		if pointed:
			# Pointed Gothic lancet arch profile
			var u := absf(px) / maxf(clamped_rx, 0.001)
			py = spring_y + crown_h * pow(maxf(0.0, 1.0 - pow(u, 1.45)), 0.72)
		else:
			py = spring_y + sin(ang) * crown_h
		curve.append(Vector2(px, py))
	curve.append(Vector2(clamped_rx, 0.0))

	# 1. Left & right vertical pier solid blocks from y = 0..h
	var z0 := 0.0
	var z1 := -depth
	# Left pier front & back
	_add_face(st, Vector3(-hw, 0.0, z0), Vector3(-clamped_rx, 0.0, z0), Vector3(-clamped_rx, h, z0), Vector3(-hw, h, z0), Vector3(0, 0, 1))
	_add_face(st, Vector3(-clamped_rx, 0.0, z1), Vector3(-hw, 0.0, z1), Vector3(-hw, h, z1), Vector3(-clamped_rx, h, z1), Vector3(0, 0, -1))
	# Right pier front & back
	_add_face(st, Vector3(clamped_rx, 0.0, z0), Vector3(hw, 0.0, z0), Vector3(hw, h, z0), Vector3(clamped_rx, h, z0), Vector3(0, 0, 1))
	_add_face(st, Vector3(hw, 0.0, z1), Vector3(clamped_rx, 0.0, z1), Vector3(clamped_rx, h, z1), Vector3(hw, h, z1), Vector3(0, 0, -1))

	# Outer left, right, and top caps
	_add_face(st, Vector3(-hw, 0.0, z1), Vector3(-hw, 0.0, z0), Vector3(-hw, h, z0), Vector3(-hw, h, z1), Vector3(-1, 0, 0))
	_add_face(st, Vector3(hw, 0.0, z0), Vector3(hw, 0.0, z1), Vector3(hw, h, z1), Vector3(hw, h, z0), Vector3(1, 0, 0))
	_add_face(st, Vector3(-hw, h, z0), Vector3(hw, h, z0), Vector3(hw, h, z1), Vector3(-hw, h, z1), Vector3(0, 1, 0))

	# 2. Spandrel strips above the arch curve (front & back) + true 3D recessed barrel-vault soffit
	for i in curve.size() - 1:
		var p0 := curve[i]
		var p1 := curve[i + 1]
		# Skip vertical jambs for spandrel top strip (x0 == x1), still build soffit wall!
		if absf(p1.x - p0.x) > 0.001:
			# Front spandrel quad (from arch curve up to y = h)
			_add_face(st,
				Vector3(p0.x, p0.y, z0),
				Vector3(p1.x, p1.y, z0),
				Vector3(p1.x, h, z0),
				Vector3(p0.x, h, z0),
				Vector3(0, 0, 1)
			)
			# Back spandrel quad
			_add_face(st,
				Vector3(p1.x, p1.y, z1),
				Vector3(p0.x, p0.y, z1),
				Vector3(p0.x, h, z1),
				Vector3(p1.x, h, z1),
				Vector3(0, 0, -1)
			)

		# Inner barrel-vault soffit / jamb reveal facing INTO the arch opening
		var seg_dir := (p1 - p0).normalized()
		# As curve runs left-bottom -> crown -> right-bottom, inward normal points right/down/left: (seg_dir.y, -seg_dir.x, 0)
		var n_in := Vector3(seg_dir.y, -seg_dir.x, 0.0).normalized()
		_add_face(st,
			Vector3(p0.x, p0.y, z1),
			Vector3(p1.x, p1.y, z1),
			Vector3(p1.x, p1.y, z0),
			Vector3(p0.x, p0.y, z0),
			n_in
		)

	return st.commit()


## True 3D spoked cast-iron toothed gear wheel in the XY plane (thickness along Z).
static func _make_spoked_gear_mesh(
	outer_r: float,
	inner_r: float,
	hub_r: float,
	teeth: int,
	spokes: int,
	thickness: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := thickness * 0.5

	# Helper: solid annular ring segment between r_in..r_out across angles a0..a1
	var add_ring_seg := func(r_in: float, r_out: float, a0: float, a1: float, zf: float, zb: float) -> void:
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var p0i := Vector2(c0 * r_in, s0 * r_in)
		var p1i := Vector2(c1 * r_in, s1 * r_in)
		var p0o := Vector2(c0 * r_out, s0 * r_out)
		var p1o := Vector2(c1 * r_out, s1 * r_out)
		# Front & back
		_add_face(st, Vector3(p0i.x, p0i.y, zf), Vector3(p0o.x, p0o.y, zf), Vector3(p1o.x, p1o.y, zf), Vector3(p1i.x, p1i.y, zf), Vector3(0, 0, 1))
		_add_face(st, Vector3(p1i.x, p1i.y, zb), Vector3(p1o.x, p1o.y, zb), Vector3(p0o.x, p0o.y, zb), Vector3(p0i.x, p0i.y, zb), Vector3(0, 0, -1))
		# Outer & inner rim edges
		var n_out := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0.0)
		_add_face(st, Vector3(p0o.x, p0o.y, zb), Vector3(p0o.x, p0o.y, zf), Vector3(p1o.x, p1o.y, zf), Vector3(p1o.x, p1o.y, zb), n_out)
		if r_in > 0.01:
			_add_face(st, Vector3(p1i.x, p1i.y, zb), Vector3(p1i.x, p1i.y, zf), Vector3(p0i.x, p0i.y, zf), Vector3(p0i.x, p0i.y, zb), -n_out)

	# 1. Outer rim ring & extruded gear teeth
	var rim_r := outer_r * 0.88
	var step := TAU / float(teeth)
	for i in teeth:
		var a0 := float(i) * step
		var a1 := a0 + step
		add_ring_seg.call(inner_r, rim_r, a0, a1, hz, -hz)
		# Tooth covering 46% of tooth pitch
		var ta0 := a0 + step * 0.18
		var ta1 := a0 + step * 0.64
		add_ring_seg.call(rim_r * 0.99, outer_r, ta0, ta1, hz * 0.92, -hz * 0.92)
		# Tooth radial flank walls
		for edge_ang in [ta0, ta1]:
			var ce := cos(edge_ang)
			var se := sin(edge_ang)
			var sign_n := -1.0 if edge_ang == ta0 else 1.0
			var nf := Vector3(-se * sign_n, ce * sign_n, 0.0)
			var r_a := Vector2(ce * rim_r, se * rim_r)
			var r_b := Vector2(ce * outer_r, se * outer_r)
			if sign_n > 0.0:
				_add_face(st, Vector3(r_a.x, r_a.y, -hz * 0.92), Vector3(r_b.x, r_b.y, -hz * 0.92), Vector3(r_b.x, r_b.y, hz * 0.92), Vector3(r_a.x, r_a.y, hz * 0.92), nf)
			else:
				_add_face(st, Vector3(r_b.x, r_b.y, -hz * 0.92), Vector3(r_a.x, r_a.y, -hz * 0.92), Vector3(r_a.x, r_a.y, hz * 0.92), Vector3(r_b.x, r_b.y, hz * 0.92), nf)

	# 2. Central flanged hub (12 segments)
	var hub_segs := 12
	for i in hub_segs:
		var a0 := float(i) * TAU / float(hub_segs)
		var a1 := float(i + 1) * TAU / float(hub_segs)
		add_ring_seg.call(0.0, hub_r, a0, a1, hz * 1.25, -hz * 1.25)

	# 3. Structural radial spokes connecting hub to rim
	var sp_hw := maxf(0.10, hub_r * 0.28)
	var sp_hz := hz * 0.72
	for s in spokes:
		var ang := float(s) * TAU / float(spokes)
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x) * sp_hw
		var p_in := dir * (hub_r * 0.85)
		var p_out := dir * (inner_r * 1.03)
		var a := p_in - perp
		var b := p_out - perp
		var c := p_out + perp
		var d := p_in + perp
		_add_face(st, Vector3(a.x, a.y, sp_hz), Vector3(b.x, b.y, sp_hz), Vector3(c.x, c.y, sp_hz), Vector3(d.x, d.y, sp_hz), Vector3(0, 0, 1))
		_add_face(st, Vector3(d.x, d.y, -sp_hz), Vector3(c.x, c.y, -sp_hz), Vector3(b.x, b.y, -sp_hz), Vector3(a.x, a.y, -sp_hz), Vector3(0, 0, -1))
		var n_side := Vector3(perp.x, perp.y, 0.0).normalized()
		_add_face(st, Vector3(d.x, d.y, sp_hz), Vector3(c.x, c.y, sp_hz), Vector3(c.x, c.y, -sp_hz), Vector3(d.x, d.y, -sp_hz), n_side)
		_add_face(st, Vector3(b.x, b.y, sp_hz), Vector3(a.x, a.y, sp_hz), Vector3(a.x, a.y, -sp_hz), Vector3(b.x, b.y, -sp_hz), -n_side)

	return st.commit()


## Revolved 3D gothic church bell silhouette (origin at bottom lip, height upwards).
static func _make_bell_mesh(radius: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array[Vector2] = [
		Vector2(radius * 1.00, 0.00),
		Vector2(radius * 0.94, height * 0.10),
		Vector2(radius * 0.72, height * 0.28),
		Vector2(radius * 0.56, height * 0.56),
		Vector2(radius * 0.48, height * 0.80),
		Vector2(radius * 0.34, height * 0.94),
		Vector2(radius * 0.14, height * 1.00),
	]
	var segs := 16
	for r_i in profile.size() - 1:
		var p0 := profile[r_i]
		var p1 := profile[r_i + 1]
		var tang := (p1 - p0).normalized()
		var nr := Vector2(tang.y, -tang.x) # outward normal in (r, y)
		for s in segs:
			var a0 := float(s) * TAU / float(segs)
			var a1 := float(s + 1) * TAU / float(segs)
			var c0 := cos(a0)
			var s0 := sin(a0)
			var c1 := cos(a1)
			var s1 := sin(a1)
			var v00 := Vector3(c0 * p0.x, p0.y, s0 * p0.x)
			var v10 := Vector3(c1 * p0.x, p0.y, s1 * p0.x)
			var v11 := Vector3(c1 * p1.x, p1.y, s1 * p1.x)
			var v01 := Vector3(c0 * p1.x, p1.y, s0 * p1.x)
			var n0 := Vector3(c0 * nr.x, nr.y, s0 * nr.x).normalized()
			var n1 := Vector3(c1 * nr.x, nr.y, s1 * nr.x).normalized()
			st.set_normal(n0)
			st.add_vertex(v00)
			st.set_normal(n1)
			st.add_vertex(v10)
			st.set_normal(n1)
			st.add_vertex(v11)
			st.set_normal(n0)
			st.add_vertex(v00)
			st.set_normal(n1)
			st.add_vertex(v11)
			st.set_normal(n0)
			st.add_vertex(v01)
	return st.commit()


## Crossed volumetric god-ray shaft slanted diagonally from clerestory window into hall.
static func _make_volumetric_beam_mesh(top_w: float, bot_w: float, length: float, skew_x: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ht := top_w * 0.5
	var hb := bot_w * 0.5
	var dz := 7.2 # sweeps forward from clerestory wall into the hall!
	# Primary front-facing slanted plane
	var tl := Vector3(-ht, 0.0, 0.0)
	var tr := Vector3(ht, 0.0, 0.0)
	var bl := Vector3(-hb + skew_x, -length, dz)
	var br := Vector3(hb + skew_x, -length, dz)
	var n := (tr - tl).cross(bl - tl).normalized()
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(tl)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(tr)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(br)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(tl)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(br)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
	return st.commit()
