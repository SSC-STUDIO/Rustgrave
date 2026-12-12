class_name TitleSignboard
extends Node2D
## 铆接 X 撑铁架、锻铁字标与副题共用 BoardBody，开屏垂降时不会相对滑动。
##
## 世界坐标：牌面基准 (123, 23)-(517, 108)，即设计层 (246, 46)-(1034, 216)。

const SIZE := Vector2(394.0, 85.0)
const CHAIN_X := [27.0, 367.0]
const CHAIN_TOP := -54.0
const EYELET_Y := 2.5

const CHAIN_TEX_PATH := "res://assets/title/title_chain.png"
const FRAME_TEX := preload("res://assets/hd/title/title_signboard_x_braced.png")
const LOGO_TEX := preload("res://assets/hd/title/title_signboard_wordmark.png")
const FORGE_SHADER := preload("res://assets/shaders/title_forge.gdshader")

const LOGO_RECT := Rect2(96.0, 5.0, 202.0, 53.0)
const SUBTITLE_CENTER := Vector2(197.0, 71.5)
const SUBTITLE_BASE_PX := 24.0

const IRON_DARK := Color("#221A1F")
const IRON_LIGHT := Color("#8A7068")
const IRON_HOT := Color("#967D69")

## 铭牌刻字子节点：位于 BoardBody 顶层，与铁架/主字标严格同刚体运动。
class _SubtitlePlate extends Node2D:
	var text := "锈 墓 · 余 烬 骑 士"
	var alpha := 1.0
	var text_scale := 1.0
	var font: Font

	func _draw() -> void:
		if alpha <= 0.005 or text.is_empty() or font == null:
			return
		# 0.5x 缩放配合 2x 字号，确保 SubViewport 中文字体边缘锐利如刻字。
		var fs := clampi(roundi(SUBTITLE_BASE_PX * text_scale), 18, 27)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var ascent := font.get_ascent(fs)
		var descent := font.get_descent(fs)
		var baseline_y := (ascent - descent) * 0.5
		var half_w := text_size.x * 0.5

		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		# 深邃铸铁刻槽投影
		var ink_col := Color(0.03, 0.018, 0.015, 0.94 * alpha)
		for off in [Vector2(1.5, 2.2), Vector2(-0.8, -0.6), Vector2(0.8, 0.8)]:
			draw_string(font, Vector2(-half_w, baseline_y) + off, text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink_col)
		var base_gold := Color(0.95, 0.75, 0.60, alpha)
		draw_string(font, Vector2(-half_w, baseline_y), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, base_gold)

		# 两侧对称余烬菱形浮雕饰钉（随文字宽度自动对齐）
		var flank_x := half_w + 17.0
		var line_col := Color(0.69, 0.45, 0.26, 0.66 * alpha)
		var stud_col := Color(0.98, 0.75, 0.45, alpha)
		for side in [-1.0, 1.0]:
			var stud := Vector2(float(side) * flank_x, 0.0)
			draw_line(stud - Vector2(6.0, 0.0), stud + Vector2(6.0, 0.0), line_col, 1.0, true)
			draw_colored_polygon(PackedVector2Array([
				stud + Vector2(0.0, -2.7), stud + Vector2(2.7, 0.0),
				stud + Vector2(0.0, 2.7), stud + Vector2(-2.7, 0.0),
			]), stud_col)
		draw_set_transform(Vector2.ZERO)


## 0 = 落位，负值 = 还在上面。
var drop := 0.0:
	set(value):
		drop = value
		_sync_assembly()
		if _chain_sprites.is_empty():
			queue_redraw()

## 整块招牌透明度（退场时与场景一起压暗）。
var board_alpha := 1.0:
	set(value):
		board_alpha = clampf(value, 0.0, 1.0)
		if _body != null:
			_body.modulate.a = board_alpha

var _body: Node2D
var _logo_sprite: Sprite2D
var _subtitle_plate: _SubtitlePlate
var _chain_sprites: Array[Sprite2D] = []
var _chain_size := Vector2(8.0, 32.0)

var _logo_mat: ShaderMaterial

static var _tex_cache: Dictionary = {}


static func load_cached_tex(path: String) -> Texture2D:
	var tex := DensityTextures.load_texture(path)
	if tex != null:
		_tex_cache[path] = tex
	return tex


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded

	var chain_tex := load_cached_tex(CHAIN_TEX_PATH)
	if chain_tex != null:
		_chain_size = chain_tex.get_size()
		if _chain_size.x <= 0.0 or _chain_size.y <= 0.0:
			_chain_size = Vector2(8.0, 32.0)
		for i in CHAIN_X.size():
			var ch := Sprite2D.new()
			ch.name = "ChainSprite%d" % i
			ch.centered = false
			ch.texture = chain_tex
			ch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			ch.region_enabled = true
			ch.material = unshaded
			ch.z_index = -1
			add_child(ch)
			_chain_sprites.append(ch)

	_body = Node2D.new()
	_body.name = "BoardBody"
	add_child(_body)

	var frame := Sprite2D.new()
	frame.name = "IronFrame"
	frame.texture = FRAME_TEX
	frame.centered = false
	frame.scale = SIZE / FRAME_TEX.get_size()
	frame.material = unshaded
	_body.add_child(frame)

	_logo_sprite = Sprite2D.new()
	_logo_sprite.name = "LogoSprite"
	_logo_sprite.texture = LOGO_TEX
	_logo_sprite.centered = false
	_logo_sprite.position = LOGO_RECT.position
	_logo_sprite.scale = LOGO_RECT.size / LOGO_TEX.get_size()
	_logo_mat = ShaderMaterial.new()
	_logo_mat.shader = FORGE_SHADER
	_logo_sprite.material = _logo_mat
	_body.add_child(_logo_sprite)

	_subtitle_plate = _SubtitlePlate.new()
	_subtitle_plate.name = "SubtitlePlate"
	_subtitle_plate.position = SUBTITLE_CENTER
	_subtitle_plate.material = unshaded
	var theme := load(UiKit.THEME_PATH) as Theme
	if theme != null:
		_subtitle_plate.font = theme.get_font(&"font", &"SubHeadLabel")
		if _subtitle_plate.font == null:
			_subtitle_plate.font = theme.default_font
	_body.add_child(_subtitle_plate)

	_sync_assembly()


func set_forge_progress(progress: float) -> void:
	if _logo_mat != null:
		_logo_mat.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))


func set_logo_alpha(alpha: float) -> void:
	if _logo_sprite != null:
		_logo_sprite.modulate.a = clampf(alpha, 0.0, 1.0)


func set_flash(amount: float) -> void:
	if _logo_mat != null:
		_logo_mat.set_shader_parameter("flash_amount", clampf(amount, 0.0, 1.0))


func set_subtitle(text: String, alpha: float, text_scale: float = 1.0) -> void:
	if _subtitle_plate == null:
		return
	alpha = clampf(alpha, 0.0, 1.0)
	if _subtitle_plate.text == text and _subtitle_plate.alpha == alpha and _subtitle_plate.text_scale == text_scale:
		return
	_subtitle_plate.text = text
	_subtitle_plate.alpha = alpha
	_subtitle_plate.text_scale = text_scale
	_subtitle_plate.queue_redraw()


## 返回主字标在 TitleWorld 坐标系下的外框，供锻入火花精准落点。
func logo_world_rect() -> Rect2:
	return Rect2(to_global(LOGO_RECT.position + Vector2(0.0, drop)), LOGO_RECT.size)


func _sync_assembly() -> void:
	if _body != null:
		_body.position.y = drop
		_body.modulate.a = board_alpha
	var span := drop + EYELET_Y - CHAIN_TOP
	for index in _chain_sprites.size():
		var chain := _chain_sprites[index]
		chain.visible = span > 0.25
		if span <= 0.25:
			continue
		chain.position = Vector2(float(CHAIN_X[index]) - _chain_size.x * 0.5, CHAIN_TOP)
		chain.region_rect = Rect2(0.0, _chain_size.y - span, _chain_size.x, span)


func _draw() -> void:
	var bottom := drop + EYELET_Y
	if _chain_sprites.is_empty() and bottom > CHAIN_TOP:
		for chain_x in CHAIN_X:
			_draw_chain(chain_x, CHAIN_TOP, bottom)


func _draw_chain(x: float, top: float, bottom: float) -> void:
	var y := top
	var i := 0
	while y < bottom:
		var h := minf(8.5, bottom - y)
		if i % 2 == 0:
			draw_line(Vector2(x - 1.6, y + 1.0), Vector2(x - 1.6, y + h - 1.0), IRON_LIGHT, 1.2, true)
			draw_line(Vector2(x + 1.6, y + 1.0), Vector2(x + 1.6, y + h - 1.0), IRON_DARK, 1.2, true)
		else:
			draw_line(Vector2(x, y), Vector2(x, y + h), IRON_HOT, 1.3, true)
		y += h
		i += 1
