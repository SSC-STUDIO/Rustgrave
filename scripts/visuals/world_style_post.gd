class_name WorldStylePost
extends Object
## Builds and configures the world-layer painterly post-processing overlay (Part B).
## Applied strictly above the world presentation texture (and below HUD / menus) so
## backgrounds, props, and actors fuse into one cohesive painted medium while fonts remain crisp.

const SHADER := preload("res://assets/shaders/world_style_post.gdshader")
const LUT_PATH := "res://assets/textures/luts/rustgrave_lut.png"

static var _cached_lut: Texture2D


static func is_enabled() -> bool:
	if OS.get_environment("RUSTGRAVE_WORLD_POST") == "0":
		return false
	if OS.get_environment("RUSTGRAVE_WORLD_STYLE") == "0":
		return false
	return bool(Settings.value(&"world_style_post", true))


static func lut_texture() -> Texture2D:
	if _cached_lut == null:
		if ResourceLoader.exists(LUT_PATH):
			_cached_lut = load(LUT_PATH) as Texture2D
		if _cached_lut == null:
			var abs_path := ProjectSettings.globalize_path(LUT_PATH)
			if FileAccess.file_exists(abs_path):
				var img := Image.load_from_file(abs_path)
				if img != null and not img.is_empty():
					_cached_lut = ImageTexture.create_from_image(img)
	return _cached_lut


static func build_overlay(node_name: String = "WorldStylePost") -> ColorRect:
	var rect := ColorRect.new()
	rect.name = node_name
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = is_enabled()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var lut := lut_texture()
	if lut != null:
		mat.set_shader_parameter("lut_tex", lut)
	else:
		mat.set_shader_parameter("lut_amount", 0.0)
	rect.material = mat
	return rect
