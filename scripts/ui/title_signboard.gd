class_name TitleSignboard
extends Node2D
## 旧版镂空锈铁架、锻铁字标与副题共用 BoardBody，开屏垂降时不会相对滑动。
##
## 世界坐标：牌面基准 (123, 23)-(517, 108)，即设计层 (246, 46)-(1034, 216)。

const SIZE := Vector2(394.0, 85.0)
const CHAIN_X := [27.0, 367.0]
const CHAIN_TOP := -56.0

const CHAIN_TEX_PATH := "res://assets/title/title_chain.png"
const LOGO_TEX_PATH := "res://assets/ui/title_logo.png"
const FORGE_SHADER := preload("res://assets/shaders/title_forge.gdshader")

const LOGO_CENTER := Vector2(197.0, 33.6)
const LOGO_TARGET_H := 46.5
const LOGO_WIDTH_SCALE := 1.16

const SUBTITLE_CENTER := Vector2(197.0, 69.8)
const SUBTITLE_BASE_PX := 19.0

const IRON_DARK := Color("#221A1F")
const IRON := Color("#4E3E42")
const IRON_LIGHT := Color("#8A7068")
const IRON_HOT := Color("#967D69")
const RUST := Color("#92542C")
const INK := Color("#080608")
const FRAME := 8.0
const RAIL_Y := 56.0
const POSTS := [96.0, 294.0]
const EYELET_Y := -3.5


class _IronFrame extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(FRAME, FRAME, SIZE.x - FRAME * 2.0, RAIL_Y - FRAME), Color(0.02, 0.015, 0.02, 0.44))
		draw_rect(Rect2(FRAME, RAIL_Y + 5.0, SIZE.x - FRAME * 2.0, SIZE.y - FRAME - RAIL_Y - 5.0), Color(0.0, 0.0, 0.0, 0.16))
		_brace(Vector2(FRAME + 2.0, FRAME + 2.0), Vector2(POSTS[0] - 2.0, RAIL_Y - 1.0))
		_brace(Vector2(SIZE.x - FRAME - 2.0, FRAME + 2.0), Vector2(POSTS[1] + 8.0, RAIL_Y - 1.0))
		var bars: Array[Rect2] = [
			Rect2(0, 0, SIZE.x, FRAME),
			Rect2(0, SIZE.y - FRAME, SIZE.x, FRAME),
			Rect2(0, 0, FRAME, SIZE.y),
			Rect2(SIZE.x - FRAME, 0, FRAME, SIZE.y),
			Rect2(FRAME, RAIL_Y, SIZE.x - FRAME * 2.0, 5.0),
		]
		for post_x in POSTS:
			bars.append(Rect2(post_x, FRAME, 6.0, RAIL_Y - FRAME))
			bars.append(Rect2(post_x, RAIL_Y + 5.0, 6.0, SIZE.y - FRAME - RAIL_Y - 5.0))
		for bar in bars:
			_rust_bar(bar)
		for chain_x in CHAIN_X:
			var eyelet := Vector2(chain_x, EYELET_Y)
			draw_rect(Rect2(eyelet + Vector2(-2.7, 2.0), Vector2(5.4, 5.0)), IRON)
			draw_arc(eyelet, 2.5, 0.0, TAU, 16, INK, 2.6, true)
			draw_arc(eyelet, 2.5, PI * 0.75, TAU, 16, IRON_LIGHT, 1.0, true)

	func _rust_bar(rect: Rect2) -> void:
		draw_rect(rect.grow(0.8), INK)
		draw_rect(rect, IRON_DARK)
		draw_line(rect.position + Vector2(0.5, 0.8), Vector2(rect.end.x - 0.5, rect.position.y + 0.8), IRON_HOT, 0.9, true)
		draw_line(Vector2(rect.position.x + 0.5, rect.end.y - 0.7), rect.end - Vector2(0.5, 0.7), INK, 0.9, true)
		if rect.size.x <= 40.0 or rect.size.y > 10.0:
			return
		var mid_y := rect.get_center().y
		draw_line(Vector2(rect.position.x + 10.0, mid_y), Vector2(rect.end.x - 10.0, mid_y), Color(RUST, 0.45), 1.0, true)
		for index in int(rect.size.x / 42.0):
			var bolt := Vector2(rect.position.x + 12.0 + float(index) * 42.0, mid_y)
			draw_circle(bolt, 1.5, INK, true, -1.0, true)
			draw_circle(bolt - Vector2(0.2, 0.2), 1.0, IRON_HOT, true, -1.0, true)

	func _brace(start: Vector2, end: Vector2) -> void:
		draw_line(start, end, INK, 4.5, true)
		draw_line(start, end, IRON, 3.0, true)
		draw_line(start - Vector2(0.0, 0.5), end - Vector2(0.0, 0.5), RUST, 1.0, true)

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
		var fs := clampi(roundi(SUBTITLE_BASE_PX * text_scale), 15, 23)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var ascent := font.get_ascent(fs)
		var descent := font.get_descent(fs)
		var baseline_y := (ascent - descent) * 0.5
		var half_w := text_size.x * 0.5

		draw_set_transform(SUBTITLE_CENTER, 0.0, Vector2(0.5, 0.5))
		# 深邃铸铁刻槽投影
		var ink_col := Color(0.03, 0.018, 0.015, 0.94 * alpha)
		for off in [Vector2(1.5, 2.2), Vector2(-0.8, -0.6), Vector2(0.8, 0.8)]:
			draw_string(font, Vector2(-half_w, baseline_y) + off, text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink_col)
		var base_gold := Color(0.95, 0.80, 0.56, alpha)
		draw_string(font, Vector2(-half_w, baseline_y), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, base_gold)

		# 两侧对称余烬菱形浮雕饰钉（随文字宽度自动对齐）
		var flank_x := half_w + 20.0
		var line_col := Color(0.68, 0.44, 0.22, 0.72 * alpha)
		var outer_col := Color(0.58, 0.28, 0.10, 0.92 * alpha)
		var core_col := Color(1.0, 0.84, 0.46, 0.96 * alpha)
		for sgn in [-1.0, 1.0]:
			var s_f := float(sgn)
			var cx := s_f * flank_x
			draw_line(Vector2(cx + s_f * 7.0, 0.0), Vector2(cx + s_f * 18.0, 0.0), line_col, 1.6, true)
			var c := Vector2(cx, 0.0)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -5.2), c + Vector2(5.2, 0.0),
				c + Vector2(0.0, 5.2), c + Vector2(-5.2, 0.0),
			]), outer_col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -2.8), c + Vector2(2.8, 0.0),
				c + Vector2(0.0, 2.8), c + Vector2(-2.8, 0.0),
			]), core_col)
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

	var frame := _IronFrame.new()
	frame.name = "IronFrame"
	frame.material = unshaded
	_body.add_child(frame)

	var logo_tex := load_cached_tex(LOGO_TEX_PATH)
	if logo_tex != null:
		var logo_scale := LOGO_TARGET_H / maxf(logo_tex.get_height(), 1.0)
		_logo_sprite = Sprite2D.new()
		_logo_sprite.name = "LogoSprite"
		_logo_sprite.texture = logo_tex
		_logo_sprite.position = LOGO_CENTER
		_logo_sprite.scale = Vector2(logo_scale * LOGO_WIDTH_SCALE, logo_scale)
		_logo_mat = ShaderMaterial.new()
		_logo_mat.shader = FORGE_SHADER
		_logo_sprite.material = _logo_mat
		_body.add_child(_logo_sprite)

	_subtitle_plate = _SubtitlePlate.new()
	_subtitle_plate.name = "SubtitlePlate"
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
	var half := Vector2(100.0, LOGO_TARGET_H * 0.5)
	var center := to_global(LOGO_CENTER + Vector2(0.0, drop))
	return Rect2(center - half, half * 2.0)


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
