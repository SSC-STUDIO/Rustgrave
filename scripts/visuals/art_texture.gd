class_name ArtTexture
extends RefCounted
## Physical QHD texels with the original logical dimensions. ImageTexture's
## size override keeps sprite frames, offsets, region crops and collision anchors
## in world units while the GPU still samples the detailed physical image.

static var _cache: Dictionary = {}
static var enabled := true


static func load_texture(path: String) -> Texture2D:
	if not enabled:
		return load(path) as Texture2D
	if DensityTextures.hd_enabled and DensityTextures.has_hd(path):
		return DensityTextures.load_texture(path)
	if _cache.has(path):
		var cached: Texture2D = (_cache[path] as WeakRef).get_ref() as Texture2D
		if cached != null:
			return cached
	var original := load(path) as Texture2D
	if original == null:
		return null
	# P4：旧 assets/qhd/ 密度回退已退役；HD 路由是唯一细节来源。
	return original


## Packed scenes may bind PNG ext_resources directly, before _ready() builds
## their procedural dressing. Adapt those sprites without changing transforms.
static func adapt_scene(node: Node) -> void:
	if node is Sprite2D:
		var sprite := node as Sprite2D
		if sprite.texture != null and sprite.texture.resource_path.begins_with("res://assets/"):
			sprite.texture = load_texture(sprite.texture.resource_path)
	for child in node.get_children():
		adapt_scene(child)


## Godot's region UV clipping uses half a logical texel with size overrides,
## stretching the outer physical texels. Nearest sampling at exact UV boundaries
## needs no inset; keep the whole detailed region, including its edge texels.
static func draw_region(canvas: CanvasItem, texture: Texture2D, dest: Rect2,
		source: Rect2, modulate: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(texture, dest, source, modulate, false, false)
