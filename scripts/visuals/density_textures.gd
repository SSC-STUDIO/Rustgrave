class_name DensityTextures
extends RefCounted
## Companion art has more texels, but the original logical size. Sprite anchors,
## atlas regions and platform geometry therefore do not depend on screen density.
## Weak caching shares live textures without retaining every visited chapter.

static var _cache: Dictionary = {}
## 当前世界栅格密度：4 = QHD 伴生图，6 = 4K。由 configure_world 写入。
static var world_density: int = 4


static func set_world_density(density: int) -> void:
	world_density = clampi(density, 1, 8)
	if world_density != density:
		_cache.clear()
const REDRAWS := preload("res://scripts/visuals/redrawn_texture_catalog.gd")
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
	if original == null:
		return null
	# 直读的 ImageTexture 没有 resource_path，补上 source_path，关卡/测试都靠它认贴图。
	if not original.has_meta("source_path"):
		original.set_meta("source_path", path)
	# 4K：优先 6x 的 uhd 伴生图（从 1x 源整数放大，像素不会被拉成 1.5 倍）。
	if world_density >= 6:
		var uhd := path.replace("res://assets/", "res://assets/uhd/")
		if RawTexture.has_png(uhd) or ResourceLoader.exists(uhd):
			var uhd_detail: Texture2D = null
			if RawTexture.should_use_raw(uhd):
				uhd_detail = RawTexture.load_png(uhd)
			if uhd_detail == null and ResourceLoader.exists(uhd):
				uhd_detail = load(uhd) as Texture2D
			if uhd_detail != null:
				var uhd_image := uhd_detail.get_image()
				if uhd_image != null:
					var tex := ImageTexture.create_from_image(uhd_image)
					tex.set_size_override(Vector2i(original.get_size()))
					tex.set_meta("source_path", path)
					tex.set_meta("physical_bytes", uhd_image.get_data_size())
					tex.resource_name = original.resource_name
					tex.resource_path = "res://uhd-runtime/" + path.trim_prefix("res://assets/")
					_cache[path] = weakref(tex)
					return tex
	var companion: String = REDRAWS.REPLACEMENTS.get(path, path.replace("res://assets/", "res://assets/qhd/"))
	if companion == path or not (RawTexture.has_png(companion) or ResourceLoader.exists(companion)):
		return original
	var detail: Texture2D = null
	if RawTexture.should_use_raw(companion):
		detail = RawTexture.load_png(companion)
	if detail == null and ResourceLoader.exists(companion):
		detail = load(companion) as Texture2D
	if detail == null:
		return original
	var image := detail.get_image()
	if image == null:
		return original
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(Vector2i(original.get_size()))
	texture.set_meta("source_path", path)
	texture.set_meta("physical_bytes", image.get_data_size())
	texture.resource_name = original.resource_name
	# A separate identity avoids replacing the ResourceLoader cache of source art.
	texture.resource_path = "res://qhd-runtime/" + path.trim_prefix("res://assets/")
	_cache[path] = weakref(texture)
	return texture


static func source_path(texture: Texture2D) -> String:
	return str(texture.get_meta("source_path", texture.resource_path)) if texture != null else ""


static func logical_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	if not texture.has_meta("source_path"):
		return texture.get_image()
	var source := load(source_path(texture)) as Texture2D
	return source.get_image() if source != null else texture.get_image()
