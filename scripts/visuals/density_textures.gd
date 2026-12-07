class_name DensityTextures
extends RefCounted
## Companion art has more texels, but the original logical size. Sprite anchors,
## atlas regions and platform geometry therefore do not depend on screen density.
## Weak caching shares live textures without retaining every visited chapter.

static var _cache: Dictionary = {}
## 当前世界栅格密度：4 = QHD 伴生图，6 = 4K。由 configure_world 写入。
static var world_density: int = 4
## 基线 v2：优先从 res://assets/hd/<relpath> 加载 ≥2K/4K HD 贴图；可关闭回退旧像素链路（P4 前保留）。
static var hd_enabled: bool = true
## 4K 伴生图：world_density>=6（3840x2160 窗口）时优先 res://assets/hd4k/<relpath>。
## 角色序列帧不接 4K（CharFrames 256MiB 缓存预算），仍用 assets/hd 的 12x 帧。
static var hd4k_enabled: bool = true
static var generate_mipmaps: bool = true
static var hd_vram_compress: bool = true


static func set_world_density(density: int) -> void:
	var clamped := clampi(density, 1, 8)
	if world_density != clamped:
		world_density = clamped
		_cache.clear()


static func set_hd_enabled(enabled: bool) -> void:
	if hd_enabled != enabled:
		hd_enabled = enabled
		_cache.clear()


static func set_generate_mipmaps(enabled: bool) -> void:
	if generate_mipmaps != enabled:
		generate_mipmaps = enabled
		_cache.clear()


static func preferred_canvas_filter() -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd_enabled else CanvasItem.TEXTURE_FILTER_NEAREST


static func preferred_viewport_filter() -> Viewport.DefaultCanvasItemTextureFilter:
	return Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd_enabled else Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST


## P4: logical sizes of retired base pixel PNGs, keyed by assets/hd relative path.
## Written once before archiving the HD-covered base art (assets/hd/logical_sizes.json).
static var _logical_manifest: Dictionary = {}
static var _logical_loaded := false


static func _logical_entry(path: String) -> Vector2i:
	if not _logical_loaded:
		_logical_loaded = true
		var rel := path.trim_prefix("res://assets/hd/")
		var manifest_path := "res://assets/hd/logical_sizes.json"
		if FileAccess.file_exists(manifest_path):
			var text := FileAccess.get_file_as_string(manifest_path)
			if text != "":
				var parsed = JSON.parse_string(text)
				if parsed is Dictionary and parsed.get("logical") is Dictionary:
					_logical_manifest = parsed["logical"]
		elif path.begins_with("res://assets/hd4k/"):
			pass
	var rel_path := path.trim_prefix("res://assets/hd/")
	var row = _logical_manifest.get(rel_path)
	if row is Dictionary and int(row.get("w", 0)) > 0 and int(row.get("h", 0)) > 0:
		return Vector2i(int(row["w"]), int(row["h"]))
	return Vector2i.ZERO


static func set_hd4k_enabled(enabled: bool) -> void:
	if hd4k_enabled != enabled:
		hd4k_enabled = enabled
		_cache.clear()


## 4K（Real-ESRGAN 超分）伴生图路由：只在 4K 世界栅格下启用，角色帧除外。
static func hd4k_path(path: String) -> String:
	if not hd4k_enabled or world_density < 6:
		return ""
	if not path.begins_with("res://assets/") or path.begins_with("res://assets/hd/"):
		return ""
	if path.begins_with("res://assets/characters/"):
		return ""
	var candidate := path.replace("res://assets/", "res://assets/hd4k/")
	for probe in [candidate, candidate.get_basename() + ".webp"]:
		if RawTexture.has_png(probe) or ResourceLoader.exists(probe) or FileAccess.file_exists(probe):
			return probe
	return ""


static func hd_path(path: String) -> String:
	var four_k := hd4k_path(path)
	if four_k != "":
		return four_k
	if not path.begins_with("res://assets/") or path.begins_with("res://assets/hd/"):
		return ""
	var candidate := path.replace("res://assets/", "res://assets/hd/")
	for probe in [candidate, candidate.get_basename() + ".webp"]:
		if RawTexture.has_png(probe) or ResourceLoader.exists(probe) or FileAccess.file_exists(probe):
			return probe
	return ""


## P4: a base pixel PNG may be retired while its HD counterpart is the live asset.
static func image_exists(path: String) -> bool:
	return ResourceLoader.exists(path) or has_hd(path)


static func has_hd(path: String) -> bool:
	return hd_path(path) != ""
const RawTexture := preload("res://scripts/visuals/raw_texture.gd")


## Authored scene sprites are instantiated before their _ready hooks. Replacing
## their backing texels here keeps logical sizes, atlas regions and all physics.
static func apply_to_scene(node: Node) -> void:
	if node is Sprite2D:
		var sprite := node as Sprite2D
		if sprite.texture != null:
			var path := source_path(sprite.texture)
			if path.begins_with("res://assets/") and path.ends_with(".png"):
				var detailed := load_texture(path)
				if detailed != null:
					sprite.texture = detailed
	for child in node.get_children():
		apply_to_scene(child)


static func _load_image_from_path(path: String) -> Image:
	if RawTexture.should_use_raw(path):
		var raw_tex := RawTexture.load_png(path)
		if raw_tex != null:
			return raw_tex.get_image()
	if ResourceLoader.exists(path):
		var res_tex := load(path) as Texture2D
		if res_tex != null:
			return res_tex.get_image()
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			var img := Image.new()
			var ext := path.get_extension().to_lower()
			var err := ERR_FILE_UNRECOGNIZED
			if ext == "png":
				err = img.load_png_from_buffer(bytes)
			elif ext == "webp":
				err = img.load_webp_from_buffer(bytes)
			elif ext in ["jpg", "jpeg"]:
				err = img.load_jpg_from_buffer(bytes)
			elif not path.begins_with("res://"):
				return Image.load_from_file(ProjectSettings.globalize_path(path))
			if err == OK and not img.is_empty():
				return img
	return null


static func _make_runtime_texture(image: Image, logical_size: Vector2i, source: String,
		runtime_path: String, res_name: String = "", compress_large: bool = false) -> ImageTexture:
	if generate_mipmaps and not image.has_mipmaps():
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
	if compress_large and hd_vram_compress and image.get_width() >= 512 and image.get_height() >= 512 and not image.is_compressed():
		image.compress(Image.COMPRESS_S3TC)
	var tex := ImageTexture.create_from_image(image)
	tex.set_size_override(logical_size if logical_size.x > 0 and logical_size.y > 0 else image.get_size())
	tex.set_meta("source_path", source)
	tex.set_meta("physical_bytes", image.get_data_size())
	tex.resource_name = res_name
	tex.take_over_path(runtime_path)
	return tex


static func load_texture(path: String) -> Texture2D:
	if _cache.has(path):
		var existing := (_cache[path] as WeakRef).get_ref() as Texture2D
		if existing != null:
			return existing
	# 这台机器的编辑器导入不落盘：源 PNG 优先直读，避免 load() 拿回旧 .ctex。
	var original: Texture2D = null
	if RawTexture.should_use_raw(path):
		original = RawTexture.load_png(path)
	if original == null and ResourceLoader.exists(path):
		original = load(path) as Texture2D
	if original == null and FileAccess.file_exists(path):
		var raw_img := _load_image_from_path(path)
		if raw_img != null:
			original = ImageTexture.create_from_image(raw_img)
	if original != null and not original.has_meta("source_path"):
		# 直读的 ImageTexture 没有 resource_path，补上 source_path，关卡/测试都靠它认贴图。
		original.set_meta("source_path", path)
	if hd_enabled:
		var resolved_hd := hd_path(path)
		if resolved_hd != "":
			var hd_image := _load_image_from_path(resolved_hd)
			if hd_image != null:
				var logical := Vector2i(original.get_size()) if original != null else _logical_entry(resolved_hd)
				if logical.x <= 0:
					logical = hd_image.get_size()
				var res_name := original.resource_name if original != null else ""
				var hd_tex := _make_runtime_texture(
					hd_image, logical, path,
					"res://hd-runtime/" + path.trim_prefix("res://assets/"),
					res_name, true)
				hd_tex.set_meta("hd_path", resolved_hd)
				hd_tex.set_meta("hd_active", true)
				_cache[path] = weakref(hd_tex)
				return hd_tex
	# P4：旧 qhd/uhd 密度伴生图与 redrawn 替换表已退役；HD 路由是唯一细节来源。
	if original == null:
		return null
	return original


static func source_path(texture: Texture2D) -> String:
	return str(texture.get_meta("source_path", texture.resource_path)) if texture != null else ""


static func logical_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if not texture.has_meta("source_path"):
		return texture.get_image()
	# P4: the base pixel PNG may be archived; never load() a retired path (engine error).
	# Prefer the base image when it still exists, else derive a logical-resolution copy
	# from the HD texels via the size override / manifest logical size.
	var source := _load_image_from_path(source_path(texture))
	if source != null:
		return source
	var image := texture.get_image()
	if image == null:
		return null
	var logical := Vector2i(texture.get_size())
	if logical.x <= 0 or logical.y <= 0:
		return image
	if image.get_size() != logical:
		var scaled := image.duplicate()
		if scaled.is_compressed():
			scaled.decompress()
		scaled.resize(logical.x, logical.y, Image.INTERPOLATE_LANCZOS)
		return scaled
	return image
