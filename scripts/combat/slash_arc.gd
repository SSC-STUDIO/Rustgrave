class_name SlashArc
extends Sprite2D
## 播放完整的高清弧光序列，缺帧时使用程序绘制。表现层不参与判定。
const VFX := preload("res://scripts/visuals/vfx_textures.gd")

const FRAME_SIZE := Vector2i(64, 47)
const ATLAS_COLS := 3
const ATLAS_ROWS := 3
const DEFAULT_PLAY_SECONDS := 0.12
const PARRY_MODULATE := Color(2.2, 2.2, 2.2)
const PARRY_SCALE := Vector2(1.4, 1.4)
const PARRY_SECONDS := 0.2
## 程序化回退的几何（相对精灵原点；朝右挥砍，朝左由 flip_h 镜像）。
const PROC_RADIUS := 26.0
const PROC_ARC_START := -1.15
const PROC_ARC_END := 1.15
const PROC_THICKNESS := 3.5
const PROC_STEPS := 20

## 测试/热重载注入：{"hd_frames": Array, "sheet": Texture2D}；空 = 从磁盘解析。
## 生产路径永远走空字典；测试用它验证缺资源时的程序化回退。
var source_override: Dictionary = {}

var _frames: Array[Texture2D] = []
var _source: StringName = &"procedural"
var _elapsed := 0.0
var _play_seconds := DEFAULT_PLAY_SECONDS
var _lifetime := DEFAULT_PLAY_SECONDS
## 毒素满溢：弧光在本色与过曝白之间闪（风险可读）。弹反炸亮后不再闪。
var flicker := false
var _base_modulate := Color.WHITE
var _parried := false
var _light: WorldLight
var _base_light_energy := 1.45
var _light_color := Color(1.0, 0.88, 0.52)
var _light_radius := 112.0


static func texture_source() -> StringName:
	return &"procedural" if VFX.slash_frames().is_empty() else &"hd"


## 有没有可播的贴图帧（不含程序化回退）。旧 API `sheet_available()` 保留原名兼容。
static func frames_available() -> bool:
	return texture_source() != &"procedural"


static func sheet_available() -> bool:
	return frames_available()


static func play_seconds() -> float:
	var manifest: Dictionary = VFX.manifest("slash")
	var seconds := float(manifest.get("play_seconds", DEFAULT_PLAY_SECONDS))
	return seconds if seconds > 0.0 else DEFAULT_PLAY_SECONDS


## 从原始素材解析可播帧：HD 独立帧优先；也可注入 3x3 图集。
## 空输入返回空数组（调用方走程序化回退）。公开给测试直接驱动两条路径。
static func resolve_frames(hd_frames: Array, sheet: Texture2D) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for tex in hd_frames:
		if tex is Texture2D:
			out.append(tex as Texture2D)
	if not out.is_empty():
		return out
	if sheet != null:
		for i in range(ATLAS_COLS * ATLAS_ROWS):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(
				(i % ATLAS_COLS) * FRAME_SIZE.x,
				int(i / float(ATLAS_COLS)) * FRAME_SIZE.y,
				FRAME_SIZE.x,
				FRAME_SIZE.y
			)
			out.append(frame)
	return out


## 程序化弧光采样点（progress 0..1）。测试用它验证回退几何真实存在。
static func procedural_arc_points(progress: float) -> PackedVector2Array:
	var end := lerpf(PROC_ARC_START, PROC_ARC_END, clampf(progress, 0.0, 1.0))
	var points := PackedVector2Array()
	for i in range(PROC_STEPS + 1):
		var angle := lerpf(PROC_ARC_START, end, float(i) / float(PROC_STEPS))
		points.append(Vector2(cos(angle), sin(angle)) * PROC_RADIUS)
	return points


## 磁盘素材快照。source_override 为测试/热重载注入点。
func _resolve_sources() -> Dictionary:
	if not source_override.is_empty():
		return source_override
	return {"hd_frames": VFX.slash_frames()}


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	material = Fx.additive_mat()
	z_index = 10
	var sources := _resolve_sources()
	var hd_frames: Array = sources.get("hd_frames", []) if sources.get("hd_frames") is Array else []
	var sheet: Texture2D = sources.get("sheet") as Texture2D
	_frames = resolve_frames(hd_frames, sheet)
	if not _frames.is_empty():
		texture = _frames[0]
		_source = &"hd" if not hd_frames.is_empty() else &"sheet"
		if _source == &"hd":
			_play_seconds = play_seconds()
	else:
		# 缺任何贴图：程序化弧光照着同一生命周期绘制，仍然给玩家挥砍读招。
		_source = &"procedural"
		texture = null
	_lifetime = _play_seconds
	_base_modulate = modulate
	_setup_light()
	GameEvents.parried.connect(_on_parried)


func _setup_light() -> void:
	_light = WorldLight.new()
	_light.name = "SlashGlow"
	_light.follow = &"authored"
	_light.authored_radius = _light_radius
	_light.radius_cap = _light_radius
	_light.color = _light_color
	_light.lit = true
	_light.shadow_enabled = false
	_light.set_base_energy(_base_light_energy)
	_light.set_as_top_level(true)
	_light.global_position = global_position
	add_child(_light)


func set_light_properties(tint: Color, energy: float, radius: float = 112.0) -> void:
	_light_color = tint
	_base_light_energy = energy
	_light_radius = radius
	if _light != null and is_instance_valid(_light):
		_light.color = tint
		_light.authored_radius = radius
		_light.radius_cap = radius
		_light.set_base_energy(energy)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		queue_free()
		return
	if _frames.is_empty():
		queue_redraw()
	else:
		var count := _frames.size()
		var idx := clampi(int(_elapsed / _lifetime * float(count)), 0, count - 1)
		texture = _frames[idx]
	if _light != null and is_instance_valid(_light):
		_light.global_position = global_position
		var fade := clampf(1.0 - (_elapsed / _lifetime), 0.0, 1.0)
		var cur_energy := (2.4 if _parried else _base_light_energy) * fade
		_light.set_base_energy(cur_energy)
	if flicker and not _parried:
		# 每帧交替本色 / 过曝白：肉眼一闪一闪，比单纯调色更像「烫手」。
		modulate = _base_modulate if int(_elapsed * 60.0) % 2 == 0 else Color(2.0, 2.0, 2.0, _base_modulate.a)


## 程序化回退的绘制：白色内芯 + 琥珀外焰，弧线随进度扫出，透明度随生命周期衰减。
func _draw() -> void:
	if _source != &"procedural":
		return
	var progress := clampf(_elapsed / maxf(_lifetime, 0.001), 0.0, 1.0)
	var points := procedural_arc_points(progress)
	if points.size() < 2:
		return
	var alpha := (1.0 - progress) * _base_modulate.a
	draw_polyline(points, Color(1.0, 0.62, 0.28, 0.55 * alpha),
			PROC_THICKNESS * 2.2, true)
	draw_polyline(points, Color(1.0, 0.92, 0.78, 0.9 * alpha),
			PROC_THICKNESS, true)


func _on_parried(_projectile: Node, _by_actor: Node) -> void:
	# 招架瞬间：同屏活跃弧光炸亮为近白、放大 1.4 倍并延长存活。
	_parried = true
	modulate = PARRY_MODULATE
	scale = PARRY_SCALE
	_lifetime = PARRY_SECONDS
	if _source == &"procedural":
		queue_redraw()
	if _light != null and is_instance_valid(_light):
		_light.color = Color(1.2, 1.15, 0.95)
		_light.set_base_energy(2.4)


# ---------------------------------------------------------------------------
# 诊断 / 测试读
# ---------------------------------------------------------------------------
func source() -> StringName:
	return _source


func is_procedural() -> bool:
	return _source == &"procedural"


func frame_count() -> int:
	return _frames.size()


func current_frame_index() -> int:
	if _frames.is_empty():
		return -1
	return clampi(int(_elapsed / _lifetime * float(_frames.size())), 0, _frames.size() - 1)


func play_seconds_used() -> float:
	return _play_seconds
