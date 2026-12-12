class_name VfxTextures
extends RefCounted
## 特效和角色共用导入资源读取路径，绘制时按原逻辑尺寸摆放。
## 缺失整表或任意一帧时，调用方改用程序绘制。

const HD_ROOT := "res://assets/hd/vfx/"
const SLASH_DIR := HD_ROOT + "slash/"
const SLASH_MANIFEST := SLASH_DIR + "slash_manifest.json"
const SLASH_FRAME_LOGICAL := Vector2i(64, 47)
const SLASH_FRAME_COUNT := 8
const WEAPONHIT_PATH := HD_ROOT + "weaponhit/weaponhit_sheet.png"
const WEAPONHIT_LOGICAL := Vector2i(600, 600)
const BRIGHTFIRE_PATH := HD_ROOT + "brightfire/brightfire_sheet.png"
const BRIGHTFIRE_LOGICAL := Vector2i(800, 800)

static var _cache: Dictionary = {}
static var _slash_frames: Array[Texture2D] = []
static var _manifests: Dictionary = {}


## 单个 PNG → 运行时 HD 贴图；path 缺失 / 解码失败返回 null，调用方自行回退。
static func load_hd(path: String, logical_size: Vector2i) -> Texture2D:
	var key := "%s#%dx%d" % [path, logical_size.x, logical_size.y]
	if _cache.has(key):
		return _cache[key] as Texture2D
	var image := DensityTextures.load_image_from_path(path)
	if image == null or image.is_empty():
		return null
	if image.is_compressed() and image.decompress() != OK:
		return null
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var tex := ImageTexture.create_from_image(image)
	# 逻辑画布尺寸：摆放 / hframes / scale 与退役像素表逐像素一致。
	if logical_size.x > 0 and logical_size.y > 0:
		tex.set_size_override(logical_size)
	tex.set_meta("source_path", path)
	tex.set_meta("hd_active", true)
	tex.set_meta("vfx_kind", path.get_base_dir().get_file())
	_cache[key] = tex
	return tex


## 读 manifest（缺文件时用内置契约常量）。
static func manifest(kind: String) -> Dictionary:
	if _manifests.has(kind):
		return _manifests[kind]
	var path := ""
	match kind:
		"slash":
			path = SLASH_MANIFEST
		"weaponhit":
			path = HD_ROOT + "weaponhit/weaponhit_manifest.json"
		"brightfire":
			path = HD_ROOT + "brightfire/brightfire_manifest.json"
	if path != "" and FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_manifests[kind] = parsed
			return parsed
	_manifests[kind] = {}
	return {}


## 8 张独立 slash 帧（每张逻辑 64x47）。缺素材返回空数组。
static func slash_frames() -> Array[Texture2D]:
	if not _slash_frames.is_empty():
		return _slash_frames
	for i in SLASH_FRAME_COUNT:
		var tex := load_hd(SLASH_DIR + "slash_%d.png" % i, SLASH_FRAME_LOGICAL)
		if tex == null:
			_slash_frames.clear()
			break
		_slash_frames.append(tex)
	return _slash_frames


static func slash_frame_count() -> int:
	return slash_frames().size()


## 6x6 命中火花表（逻辑 600x600，物理 1200x1200）。HitSpark hframes=6/vframes=6 直接可用。
static func weaponhit_sheet() -> Texture2D:
	return load_hd(WEAPONHIT_PATH, WEAPONHIT_LOGICAL)


## 8x8 余烬火舌表（逻辑 800x800，物理 1600x1600，61 帧有效）。EmberBit hframes=8 直接用。
static func brightfire_sheet() -> Texture2D:
	return load_hd(BRIGHTFIRE_PATH, BRIGHTFIRE_LOGICAL)


static func weaponhit_available() -> bool:
	return ResourceLoader.exists(WEAPONHIT_PATH) or FileAccess.file_exists(WEAPONHIT_PATH)


static func brightfire_available() -> bool:
	return ResourceLoader.exists(BRIGHTFIRE_PATH) or FileAccess.file_exists(BRIGHTFIRE_PATH)


## 三类 HD VFX 是否都就绪（测试 / 诊断用）。
static func is_available() -> bool:
	return weaponhit_available() and brightfire_available() \
			and slash_frame_count() == SLASH_FRAME_COUNT


static func clear_cache() -> void:
	_cache.clear()
	_manifests.clear()
	_slash_frames.clear()
