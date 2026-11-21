extends RefCounted
## ObjectKit: 运行时实物外壳生成库（挂牌 / 账簿 / 铁板 / 便签 / 手札 / 信笺）。
## 本文件不声明 class_name，外部通过 preload 取用：
##   const ObjectKit := preload("res://scripts/ui/ui_object.gd")
##
## 遵循约束：
##   1. 实物底面优先使用 assets/ui/objects 下的原创烘焙材质；缺失时回退到运行时现画。
##   2. 平滑描边、柔和明暗过渡与带 mipmap 的质感纹理，完全融入游戏工坊场景。
##   3. 非像素字体与平滑亚像素运动，0 硬边像素阶梯。

enum Kind {
	BOARD,    ## 吊挂铁牌：暂停菜单（两根铁链吊放、锈斑铆钉、削角倒角）
	LEDGER,   ## 锻炉账簿：设置页（摊开皮面账本、米黄纸页、中缝深影、书签布条）
	PLATE,    ## 蚀刻铁板：地图界面（工业冲孔、边角锚固重栓、蚀刻冷轧钢）
	NOTES,    ## 钉附手纸：操作说明（四张泛黄旧纸错开滑入、黄铜图钉、毛边）
	JOURNAL,  ## 随身手札：教程回看（紧凑型牛皮手札、左右双联开页、黄铜包角搭扣）
	LETTER,   ## 封蜡信笺：覆盖确认（折痕文书、红封蜡火漆印、确认时白热熔解）
}

const CELL := 1


static func _mip_tex(img: Image) -> ImageTexture:
	if img != null and not img.is_empty() and not img.has_mipmaps():
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## 锈墓实物质感全套调色板（铁 / 皮 / 纸 / 蜡 / 铜）
const PAL := {
	## 铁件与冷阴影
	"void": Color("#09070B"),
	"outline": Color("#120E14"),
	"iron_dark": Color("#1E1822"),
	"iron_bevel": Color("#3A3036"),
	"iron_mid": Color("#5E4A3E"),
	"iron_light": Color("#8B4513"),
	"rust_orange": Color("#A0522D"),
	"rust_bright": Color("#B8703E"),
	"rust_glow": Color("#FFC14A"),

	## 皮革与装订
	"leather_deep": Color("#160E0A"),
	"leather_base": Color("#2A160E"),
	"leather_mid": Color("#3E2014"),
	"leather_rim": Color("#5A301C"),
	"leather_lit": Color("#7C4426"),
	"stitch_gold": Color("#C49A45"),
	"stitch_dim": Color("#6E5422"),

	## 纸页与中缝
	"parchment_dark": Color("#6B5740"),
	"parchment_shadow": Color("#96835F"),
	"parchment_base": Color("#C6B48C"),
	"parchment_light": Color("#D8C8A4"),
	"parchment_pure": Color("#E6D8B8"),
	"gutter_deep": Color("#140E0A"),
	"gutter_shadow": Color("#402E1E"),

	## 封蜡与火漆
	"wax_dark": Color("#3E0B10"),
	"wax_base": Color("#8C1D24"),
	"wax_mid": Color("#B82830"),
	"wax_lit": Color("#E64848"),
	"wax_hot": Color("#FFF0C0"),

	## 黄铜五金
	"brass_shadow": Color("#3A2810"),
	"brass_base": Color("#7A5420"),
	"brass_mid": Color("#B88630"),
	"brass_lit": Color("#FFC14A"),
	"brass_spark": Color("#FFF4D0"),
}

static var _style_cache := {}
static var _wash_cache := {}
static var _tag_cache: StyleBoxTexture = null
static var _ribbon_cache := {}
static var _slider_track_cache: StyleBoxTexture = null
static var _slider_fill_cache := {}
static var _brass_bead_cache := {}
static var _surface_themes := {}
static var _baked_texture_cache := {}

const BAKED_OBJECT_PATHS := {
	Kind.BOARD: "res://assets/ui/objects/board.png",
	Kind.LEDGER: "res://assets/ui/objects/ledger.png",
	Kind.PLATE: "res://assets/ui/objects/plate.png",
	Kind.JOURNAL: "res://assets/ui/objects/journal.png",
	Kind.LETTER: "res://assets/ui/objects/letter.png",
}
const BAKED_PAPER_PATH := "res://assets/ui/objects/paper.png"


## Paper uses ink throughout; keep the existing font sizes and control classes.
static func surface_theme(kind: Kind) -> Theme:
	if kind not in [Kind.LEDGER, Kind.JOURNAL, Kind.LETTER]:
		return UiKit.extras_theme()
	if _surface_themes.has(kind):
		return _surface_themes[kind]
	var theme := (load("res://assets/ui/theme_rust.tres") as Theme).duplicate() as Theme
	theme.merge_with(UiKit.extras_theme())
	for type in theme.get_type_list():
		if "Label" in String(type):
			var color := Color("#302319")
			if "Dim" in String(type) or "Tiny" in String(type) or "Foot" in String(type):
				color = Color("#52402C")
			theme.set_color("font_color", type, color)
			theme.set_color("default_color", type, color)
			theme.set_color("font_outline_color", type, Color.TRANSPARENT)
			theme.set_color("font_shadow_color", type, Color.TRANSPARENT)
			theme.set_constant("outline_size", type, 0)
			theme.set_constant("shadow_offset_x", type, 0)
			theme.set_constant("shadow_offset_y", type, 0)
	for type in [&"Button", &"PlateButton", &"SettingsButton"]:
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			theme.set_stylebox(state, type, ink_row_style(state in ["hover", "focus", "pressed"]))
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			theme.set_color(state, type, Color("#302319"))
		theme.set_color("font_outline_color", type, Color.TRANSPARENT)
		theme.set_constant("outline_size", type, 0)
	for type in [&"SettingsRowNormal", &"SettingsRowFocused"]:
		theme.set_stylebox("panel", type, ink_row_style(type == &"SettingsRowFocused"))
	_surface_themes[kind] = theme
	return theme


static func ink_row_style(focused: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.46, 0.27, 0.10, 0.10 if focused else 0.0)
	style.border_color = Color(0.38, 0.20, 0.10, 0.6 if focused else 0.24)
	style.border_width_bottom = 2 if focused else 1
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style


# ==============================================================================
# 1. 样式盒生成器 style_box
# ==============================================================================

static func style_box(kind: Kind, size: Vector2) -> StyleBoxTexture:
	var w := int(ceil(size.x / float(CELL))) * CELL
	var h := int(ceil(size.y / float(CELL))) * CELL
	var key := "%d:%dx%d" % [kind, w, h]
	if _style_cache.has(key):
		return _style_cache[key]
	var baked := _baked_style_box(kind)
	if baked != null:
		_style_cache[key] = baked
		return baked

	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var sb := StyleBoxTexture.new()

	match kind:
		Kind.BOARD:
			_paint_board(img, w, h)
			_setup_board_stylebox(sb, img, w, h)
		Kind.LEDGER:
			_paint_ledger(img, w, h)
			_setup_ledger_stylebox(sb, img, w, h)
		Kind.PLATE:
			_paint_plate(img, w, h)
			_setup_plate_stylebox(sb, img, w, h)
		Kind.NOTES:
			_paint_notes(img, w, h)
			_setup_notes_stylebox(sb, img, w, h)
		Kind.JOURNAL:
			_paint_journal(img, w, h)
			_setup_journal_stylebox(sb, img, w, h)
		Kind.LETTER:
			_paint_letter(img, w, h)
			_setup_letter_stylebox(sb, img, w, h)

	_style_cache[key] = sb
	return sb


## Return a 9-slice style using the authored material image. The source canvases
## are deliberately larger than some cards; preserving their native pixels keeps
## the irregular corners, leather thickness and paper grain intact while the
## margins protect those edges during stretch.
static func _baked_style_box(kind: Kind) -> StyleBoxTexture:
	var path: String = BAKED_OBJECT_PATHS.get(kind, "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex := _baked_texture(kind, path)
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	match kind:
		Kind.BOARD:
			sb.texture_margin_left = 28.0
			sb.texture_margin_top = 28.0
			sb.texture_margin_right = 28.0
			sb.texture_margin_bottom = 28.0
			sb.content_margin_left = 36.0
			sb.content_margin_top = 32.0
			sb.content_margin_right = 36.0
			sb.content_margin_bottom = 32.0
		Kind.LEDGER:
			sb.texture_margin_left = 24.0
			sb.texture_margin_top = 24.0
			sb.texture_margin_right = 24.0
			sb.texture_margin_bottom = 24.0
			sb.content_margin_left = 40.0
			sb.content_margin_top = 36.0
			sb.content_margin_right = 40.0
			sb.content_margin_bottom = 36.0
		Kind.PLATE:
			sb.texture_margin_left = 24.0
			sb.texture_margin_top = 24.0
			sb.texture_margin_right = 24.0
			sb.texture_margin_bottom = 24.0
			sb.content_margin_left = 34.0
			sb.content_margin_top = 38.0
			sb.content_margin_right = 34.0
			sb.content_margin_bottom = 32.0
		Kind.JOURNAL:
			sb.texture_margin_left = 20.0
			sb.texture_margin_top = 20.0
			sb.texture_margin_right = 20.0
			sb.texture_margin_bottom = 20.0
			sb.content_margin_left = 36.0
			sb.content_margin_top = 32.0
			sb.content_margin_right = 36.0
			sb.content_margin_bottom = 32.0
		Kind.LETTER:
			sb.texture_margin_left = 16.0
			sb.texture_margin_top = 16.0
			sb.texture_margin_right = 16.0
			sb.texture_margin_bottom = 16.0
			sb.content_margin_left = 28.0
			sb.content_margin_top = 28.0
			sb.content_margin_right = 28.0
			sb.content_margin_bottom = 28.0
		_:
			return null
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


const RawTexture := preload("res://scripts/visuals/raw_texture.gd")


static func _baked_texture(key: Variant, path: String) -> Texture2D:
	if _baked_texture_cache.has(key):
		return _baked_texture_cache[key]
	# The headless runner may be launched before the editor import pass. Read the
	# source PNG directly in that case, while retaining the source path as metadata
	# for diagnostics and keeping the same ImageTexture in an imported build.
	var tex: Texture2D = null
	# 优先直接读 PNG：编辑器导入在这台机器上不落盘，load() 会拿回旧 .ctex。
	if RawTexture.should_use_raw(path):
		tex = RawTexture.load_png(path)
	if tex == null and DensityTextures.image_exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image == null or image.is_empty():
			return null
		tex = _mip_tex(image)
	tex.set_meta(&"source_path", path)
	_baked_texture_cache[key] = tex
	return tex


# --- BOARD 吊挂铁牌 -----------------------------------------------------------

static func _paint_board(img: Image, w: int, h: int) -> void:
	var cham := 16 # 16px 削角
	img.fill(Color(0, 0, 0, 0))

	# 1. 填充倒角多边形本体（Base iron fill）
	for y in range(0, h, CELL):
		for x in range(0, w, CELL):
			# 检查是否落在 4 个 45 度削角外
			if x + y < cham:
				continue
			if (w - x - CELL) + y < cham:
				continue
			if x + (h - y - CELL) < cham:
				continue
			if (w - x - CELL) + (h - y - CELL) < cham:
				continue

			# 边框检测
			var dist_top := y
			var dist_bottom := h - y - CELL
			var dist_left := x
			var dist_right := w - x - CELL
			var min_edge := mini(mini(dist_top, dist_bottom), mini(dist_left, dist_right))

			# 削角斜边距离
			var diag_tl := x + y
			var diag_tr := (w - x - CELL) + y
			var diag_bl := x + (h - y - CELL)
			var diag_br := (w - x - CELL) + (h - y - CELL)
			var min_diag := mini(mini(diag_tl - cham, diag_tr - cham), mini(diag_bl - cham, diag_br - cham))
			var edge_dist := mini(min_edge, min_diag)

			var col: Color
			if edge_dist < 2:
				col = PAL["outline"]
			elif edge_dist < 4:
				col = PAL["rust_orange"] if (x <= y and x < w - y) or y < h / 3 else PAL["iron_dark"]
			elif edge_dist < 8:
				col = PAL["iron_bevel"]
			elif edge_dist < 10:
				col = PAL["void"]
			else:
				# 铁板表面与确定性锈斑噪点
				col = PAL["iron_dark"]
				var n := int((x * 374761393 + y * 668265263) ^ 0x5bf03635) & 0x7fffffff
				var pct := n % 1000
				if pct < 3:
					col = PAL["iron_mid"]
				elif pct < 5:
					col = PAL["iron_light"]
				elif pct < 7:
					col = PAL["rust_orange"]
				elif pct < 8:
					col = PAL["rust_bright"]

			img.fill_rect(Rect2i(x, y, CELL, CELL), col)

	# 2. 4 角与边缘锻造铆钉 (6x6 px)
	var rivet_pos: Array[Vector2i] = [
		Vector2i(24, 24),
		Vector2i(w - 24, 24),
		Vector2i(24, h - 24),
		Vector2i(w - 24, h - 24),
	]
	# 顶底边缘铆钉
	var steps := maxi(int(w / 120), 2)
	for i in range(1, steps):
		var rx := int(w * float(i) / float(steps))
		rivet_pos.append(Vector2i(rx, 14))
		rivet_pos.append(Vector2i(rx, h - 14))

	for pos in rivet_pos:
		_draw_rivet(img, pos.x, pos.y)


static func _draw_rivet(img: Image, cx: int, cy: int) -> void:
	# 6x6 锻造铆钉
	img.fill_rect(Rect2i(cx - 3, cy - 3, 6, 6), PAL["outline"])
	img.fill_rect(Rect2i(cx - 2, cy - 2, 4, 4), PAL["iron_light"])
	img.fill_rect(Rect2i(cx - 1, cy - 1, 2, 2), PAL["rust_orange"])
	img.fill_rect(Rect2i(cx - 1, cy - 1, 1, 1), PAL["rust_glow"])


static func _setup_board_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 28.0
	sb.texture_margin_top = 28.0
	sb.texture_margin_right = 28.0
	sb.texture_margin_bottom = 28.0
	sb.content_margin_left = 36.0
	sb.content_margin_top = 32.0
	sb.content_margin_right = 36.0
	sb.content_margin_bottom = 32.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH


# --- LEDGER 锻炉账簿 -----------------------------------------------------------

static func _paint_ledger(img: Image, w: int, h: int) -> void:
	img.fill(Color(0, 0, 0, 0))

	# 1. 皮革底板 (12px 外周)
	var leather_margin := 12
	for y in range(0, h, CELL):
		for x in range(0, w, CELL):
			var dist_top := y
			var dist_bottom := h - y - CELL
			var dist_left := x
			var dist_right := w - x - CELL
			var min_edge := mini(mini(dist_top, dist_bottom), mini(dist_left, dist_right))

			var col: Color = PAL["leather_base"]
			if min_edge < 2:
				col = PAL["outline"]
			elif min_edge < 4:
				col = PAL["leather_lit"] if (x <= y and x < w - y) or y < h / 3 else PAL["leather_deep"]
			elif min_edge < 6:
				col = PAL["leather_mid"]
			elif min_edge < 8:
				# 缝线位
				var stitch_pos := (x + y) / 4
				col = PAL["stitch_gold"] if (stitch_pos % 2 == 0) else PAL["leather_base"]
			else:
				col = PAL["leather_base"]

			img.fill_rect(Rect2i(x, y, CELL, CELL), col)

	# 2. 左右对开米黄纸页
	var cx := w / 2
	var gutter_half := 18
	var page_margin_top := 14
	var page_margin_bottom := 14
	var page_margin_side := 14

	var left_rect := Rect2i(page_margin_side, page_margin_top, cx - gutter_half - page_margin_side, h - page_margin_top - page_margin_bottom)
	var right_rect := Rect2i(cx + gutter_half, page_margin_top, w - page_margin_side - (cx + gutter_half), h - page_margin_top - page_margin_bottom)

	for r: Rect2i in [left_rect, right_rect]:
		# 纸页基底
		img.fill_rect(r, PAL["parchment_base"])
		# 纸页叠层阴影（顶光与边缘）
		img.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 2), PAL["parchment_light"])
		img.fill_rect(Rect2i(r.position.x, r.position.y + r.size.y - 2, r.size.x, 2), PAL["parchment_dark"])
		# 细微纸页纹理噪点
		for py in range(r.position.y + 2, r.position.y + r.size.y - 2, CELL * 2):
			for px in range(r.position.x + 2, r.position.x + r.size.x - 2, CELL * 2):
				var n := int((px * 2654435761 + py * 2246822519) ^ 0x9e3779b9) & 0x7fffffff
				if n % 43 < 2:
					img.fill_rect(Rect2i(px, py, CELL, CELL), PAL["parchment_shadow"])

	# 2b. 锈墓里的纸不是干净的：烟熏斑、铁锈水渍、边缘焦痕、从包角往下爬的锈水。
	_stain_pages(img, left_rect, 0x9E3779B9)
	_stain_pages(img, right_rect, 0x85EBCA6B)
	for r: Rect2i in [left_rect, right_rect]:
		for k in 5:
			var sx: int = r.position.x + 8 + int((r.size.x * (k * 37 + 11)) % maxi(r.size.x - 16, 1))
			var top: int = r.position.y + 2
			var run: int = 4 + int((sx * 13 + k * 7) % 9)
			for dy in run:
				img.fill_rect(Rect2i(sx, top + dy, 1, 1), PAL["parchment_dark"] if dy < run / 2 else PAL["parchment_shadow"])
			var by: int = r.position.y + r.size.y - 3
			img.fill_rect(Rect2i(sx, by - run + 1, 1, run), PAL["parchment_shadow"])

	# 3. 中缝装订与阴影过渡（Gutter shadow）
	for y in range(page_margin_top, h - page_margin_bottom, CELL):
		for x in range(cx - gutter_half * 2, cx + gutter_half * 2, CELL):
			var dist := absf(float(x - cx))
			var t := clampf(dist / float(gutter_half * 2), 0.0, 1.0)
			var shadow_val := (1.0 - t)
			if dist < 3.0:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["gutter_deep"])
			elif dist < float(gutter_half):
				var shadow_col: Color = PAL["gutter_shadow"].lerp(PAL["parchment_base"], t)
				img.fill_rect(Rect2i(x, y, CELL, CELL), shadow_col)
			elif dist < float(gutter_half * 2):
				var shadow_col: Color = PAL["parchment_shadow"].lerp(PAL["parchment_base"], t)
				img.fill_rect(Rect2i(x, y, CELL, CELL), shadow_col)

	# 4. 黄铜包角 (Brass corners)
	_draw_corner_plate(img, 0, 0, false, false)
	_draw_corner_plate(img, w, 0, true, false)
	_draw_corner_plate(img, 0, h, false, true)
	_draw_corner_plate(img, w, h, true, true)


static func _draw_corner_plate(img: Image, x: int, y: int, flip_x: bool, flip_y: bool) -> void:
	var sz := 22
	for dy in range(sz):
		for dx in range(sz - dy):
			var px := x - dx - 1 if flip_x else x + dx
			var py := y - dy - 1 if flip_y else y + dy
			if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
				# 包角是锈铁，不是黄铜：底铁 + 受光锈边 + 点蚀。
				var c: Color = PAL["iron_mid"]
				var n := (px * 73856093 ^ py * 19349663) & 0x7FFFFFFF
				if dx + dy < 3:
					c = PAL["rust_bright"]
				elif dx + dy == sz - dy - 1:
					c = PAL["iron_dark"]
				elif n % 11 < 3:
					c = PAL["rust_orange"]
				elif n % 17 < 2:
					c = PAL["iron_light"]
				img.set_pixel(px, py, c)


## 一片烟熏/锈水渍：确定性的圆斑，用 lerp 压进纸色里，不是贴一层半透明色块。
static func _stain(img: Image, cx: int, cy: int, radius: int, col: Color, strength: float) -> void:
	var r2 := radius * radius
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy > r2:
				continue
			var px := cx + dx
			var py := cy + dy
			if px < 1 or py < 1 or px >= img.get_width() - 1 or py >= img.get_height() - 1:
				continue
			var t := 1.0 - sqrt(float(dx * dx + dy * dy)) / float(radius)
			t = t * t * strength
			var base := img.get_pixel(px, py)
			if base.a < 0.5:
				continue
			img.set_pixel(px, py, base.lerp(col, t))


## 一页纸上的锈迹：烟熏、锈水、指印、边缘焦痕。
static func _stain_pages(img: Image, rect: Rect2i, seed: int) -> void:
	var rng := seed
	for i in 10:
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var cx := rect.position.x + 6 + int(rng % maxi(rect.size.x - 12, 1))
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var cy := rect.position.y + 6 + int(rng % maxi(rect.size.y - 12, 1))
		rng = (rng * 1103515245 + 12345) & 0x7FFFFFFF
		var radius := 2 + int(rng % 4)
		var rust := i % 3 == 0
		_stain(img, cx, cy, radius,
				Color(0.30, 0.16, 0.08) if rust else Color(0.16, 0.12, 0.08),
				0.30 if rust else 0.22)


static func _setup_ledger_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 24.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_right = 24.0
	sb.texture_margin_bottom = 24.0
	sb.content_margin_left = 40.0
	sb.content_margin_top = 36.0
	sb.content_margin_right = 40.0
	sb.content_margin_bottom = 36.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH


# --- PLATE 蚀刻铁板 -----------------------------------------------------------

static func _paint_plate(img: Image, w: int, h: int) -> void:
	img.fill(Color("#24272D"))
	# 边缘与冲压槽
	for y in range(0, h, CELL):
		for x in range(0, w, CELL):
			var dist := mini(mini(x, w - x - CELL), mini(y, h - y - CELL))
			if dist < 2:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["outline"])
			elif dist < 6:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["iron_bevel"])
			elif dist == 6 or dist == 8:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["void"])
			elif (x * 31 + y * 17) % 163 < 2:
				img.fill_rect(Rect2i(x, y, CELL, CELL), Color("#2C3036"))
	# Sparse cold-rolled scratches stay away from the route and reading areas.
	for i in 12:
		var x := 28 + (i * 173) % maxi(2, w - 100)
		var y := 18 + (i * 97) % maxi(2, h - 36)
		img.fill_rect(Rect2i(x, y, 12 + (i % 3) * 8, 2), Color("#34373B"))
	# 顶部冲孔 notches (14 个方孔)
	var hole_w := 8
	var hole_h := 8
	var spacing := (w - 120) / 14
	for i in 14:
		var hx := 60 + i * spacing
		img.fill_rect(Rect2i(hx, 10, hole_w, hole_h), PAL["void"])
		img.fill_rect(Rect2i(hx, 10, hole_w, 1), PAL["iron_mid"])


static func _setup_plate_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 24.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_right = 24.0
	sb.texture_margin_bottom = 24.0
	sb.content_margin_left = 34.0
	sb.content_margin_top = 38.0
	sb.content_margin_right = 34.0
	sb.content_margin_bottom = 32.0


# --- NOTES 钉附便签 -----------------------------------------------------------

static func _paint_notes(img: Image, _w: int, _h: int) -> void:
	# Each sheet follows its own layout and animation in ControlsPanel.
	img.fill(Color.TRANSPARENT)


static func _setup_notes_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 24.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_right = 24.0
	sb.texture_margin_bottom = 24.0
	sb.content_margin_left = 32.0
	sb.content_margin_top = 32.0
	sb.content_margin_right = 32.0
	sb.content_margin_bottom = 30.0


# --- JOURNAL 随身手札 ---------------------------------------------------------

static func _paint_journal(img: Image, w: int, h: int) -> void:
	_paint_ledger(img, w, h)
	# A compact travel journal has a stitched spine rather than a dark split.
	var cx := (w / 2 / CELL) * CELL
	for y in range(20, h - 20, 24):
		img.fill_rect(Rect2i(cx - 6, y, 12, 2), PAL["stitch_dim"])
		img.fill_rect(Rect2i(cx - 6, y, 2, 4), PAL["stitch_gold"])


static func _setup_journal_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 20.0
	sb.texture_margin_top = 20.0
	sb.texture_margin_right = 20.0
	sb.texture_margin_bottom = 20.0
	sb.content_margin_left = 36.0
	sb.content_margin_top = 32.0
	sb.content_margin_right = 36.0
	sb.content_margin_bottom = 32.0


# --- LETTER 封蜡信笺 -----------------------------------------------------------

static func _paint_letter(img: Image, w: int, h: int) -> void:
	img.fill(PAL["parchment_base"])
	for y in range(0, h, CELL):
		for x in range(0, w, CELL):
			var edge := mini(mini(x, w - x - CELL), mini(y, h - y - CELL))
			var noise := (x * 17 + y * 71) % 89
			if edge < 2:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["parchment_dark"])
			elif edge < 8 or noise < 2:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["parchment_shadow"])
	img.fill_rect(Rect2i(0, 0, w, 2), PAL["parchment_light"])
	img.fill_rect(Rect2i(0, h - 2, w, 2), PAL["parchment_dark"])
	# 水平折痕 (Fold crease at y = 35%)
	var fold_y := int(h * 0.35)
	img.fill_rect(Rect2i(0, fold_y, w, 2), PAL["parchment_dark"])
	img.fill_rect(Rect2i(0, fold_y + 2, w, 2), PAL["parchment_light"])
	# The seal is drawn by LetterDressing so a press can heat it independently.


static func _setup_letter_stylebox(sb: StyleBoxTexture, img: Image, w: int, h: int) -> void:
	var tex := _mip_tex(img)
	sb.texture = tex
	sb.texture_margin_left = 16.0
	sb.texture_margin_top = 16.0
	sb.texture_margin_right = 16.0
	sb.texture_margin_bottom = 16.0
	sb.content_margin_left = 28.0
	sb.content_margin_top = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_bottom = 28.0


# ==============================================================================
# 2. 专用装饰与附件生成器 dressing
# ==============================================================================

static func dressing(kind: Kind, card: Control) -> Node2D:
	match kind:
		Kind.BOARD:
			var d := BoardDressing.new()
			d.bind_card(card)
			return d
		Kind.LEDGER:
			var d := LedgerDressing.new()
			d.bind_card(card)
			return d
		Kind.PLATE:
			var d := PlateDressing.new()
			d.bind_card(card)
			return d
		Kind.NOTES:
			var d := NotesDressing.new()
			d.bind_card(card)
			return d
		Kind.JOURNAL:
			var d := JournalDressing.new()
			d.bind_card(card)
			return d
		Kind.LETTER:
			var d := LetterDressing.new()
			d.bind_card(card)
			return d
	return null


# --- BoardDressing: 吊挂铁链与吊环 --------------------------------------------

class BoardDressing extends Node2D:
	var _card: Control = null
	var sway_angle := 0.0
	var drop_bounce := 0.0
	var _time := 0.0
	var _swaying := false
	var _settle_delay := 0.0
	var _swing_offset := 0.0
	var _rest_x := 0.0

	func _init() -> void:
		name = "BoardDressing"
		# Stay above SceneCopy/SceneBlur and the veil: the hanging chains are part
		# of the foreground object, otherwise the backdrop blur erases their links.
		z_index = 0

	func bind_card(card: Control) -> void:
		_card = card
		if _card != null:
			_card.item_rect_changed.connect(queue_redraw)

	func _process(delta: float) -> void:
		if _swaying:
			_time += delta
			var phase := maxf(_time - _settle_delay, 0.0)
			sway_angle = 0.008 * sin(phase * 7.0) * exp(-phase * 2.5)
			# Move the iron board with its chain ends smoothly; screen-side anchors stay put.
			_swing_offset = sway_angle * 360.0
			if is_instance_valid(_card):
				_card.position.x = _rest_x + _swing_offset
			if phase > 1.2:
				_swaying = false
				sway_angle = 0.0
				_swing_offset = 0.0
				if is_instance_valid(_card):
					_card.position.x = _rest_x
			queue_redraw()
		elif not is_zero_approx(drop_bounce):
			queue_redraw()

	func play_spring_settle(force: bool = false, settle_delay: float = 0.0) -> void:
		if DisplayServer.get_name() == "headless" and not force:
			snap()
			return
		_swaying = true
		_time = 0.0
		_settle_delay = maxf(settle_delay, 0.0)
		_swing_offset = 0.0
		if is_instance_valid(_card):
			_rest_x = (_card.get_meta("_modal_home", _card.position) as Vector2).x
		queue_redraw()

	func snap() -> void:
		if is_instance_valid(_card) and not is_zero_approx(_swing_offset):
			_card.position.x = _rest_x
		_swaying = false
		sway_angle = 0.0
		drop_bounce = 0.0
		_swing_offset = 0.0
		queue_redraw()

	func get_anchor_point(index: int) -> Vector2:
		if _card == null or not is_instance_valid(_card):
			return Vector2.ZERO
		var cp := _card.position
		var cs := _card.size
		var chain_x := cp.x + cs.x * (0.22 if index == 0 else 0.78)
		var anchor_y := cp.y + 6.0
		return Vector2(chain_x, anchor_y)

	func _draw() -> void:
		if _card == null or not is_instance_valid(_card):
			return
		var cp := _card.position
		var cs := _card.size
		if cs.x <= 0 or cs.y <= 0:
			return

		var chain_x1 := cp.x - _swing_offset + cs.x * 0.22
		var chain_x2 := cp.x - _swing_offset + cs.x * 0.78
		var top_y := 0.0 # 屏幕顶部
		var anchor_y := cp.y + 6.0

		# 绘制左/右悬挂铁链 (应用 sway_angle 动态摆动)
		_draw_swaying_chain(chain_x1, top_y, get_anchor_point(0))
		_draw_swaying_chain(chain_x2, top_y, get_anchor_point(1))

	func _draw_swaying_chain(chain_x: float, top_y: float, end: Vector2) -> void:
		var span := end - Vector2(chain_x, top_y)
		var angle := Vector2.DOWN.angle_to(span)
		draw_set_transform(Vector2(chain_x, top_y), angle, Vector2.ONE)
		_draw_chain_column(0.0, 0.0, span.length())
		_draw_shackle(Vector2(0.0, span.length()))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_chain_column(x: float, y_start: float, y_end: float) -> void:
		var link_h := 12.0
		var cur_y := y_start
		var i := 0
		while cur_y < y_end:
			var link_rect := Rect2(x - 4.0, cur_y, 8.0, link_h)
			if i % 2 == 0:
				# 正面扁环
				draw_rect(link_rect, PAL["outline"])
				draw_rect(Rect2(x - 2.0, cur_y + 2.0, 4.0, link_h - 4.0), PAL["iron_dark"])
				draw_rect(Rect2(x - 1.0, cur_y + 3.0, 2.0, 2.0), PAL["rust_bright"])
			else:
				# 侧向细环
				draw_rect(Rect2(x - 2.0, cur_y, 4.0, link_h), PAL["iron_light"])
				draw_rect(Rect2(x - 1.0, cur_y + 2.0, 2.0, link_h - 4.0), PAL["rust_orange"])
			cur_y += link_h - 2.0
			i += 1

	func _draw_shackle(pos: Vector2) -> void:
		# U-shackle bracket (16x14 px)
		draw_rect(Rect2(pos.x - 7.0, pos.y - 4.0, 14.0, 12.0), PAL["outline"])
		draw_rect(Rect2(pos.x - 5.0, pos.y - 2.0, 10.0, 8.0), PAL["iron_bevel"])
		draw_rect(Rect2(pos.x - 3.0, pos.y, 6.0, 4.0), PAL["void"])
		# 横穿重销钉与琥珀火光
		draw_rect(Rect2(pos.x - 8.0, pos.y + 4.0, 16.0, 3.0), PAL["iron_light"])
		draw_rect(Rect2(pos.x - 2.0, pos.y + 4.0, 4.0, 3.0), PAL["rust_glow"])


# --- LedgerDressing: 书签布条与角板 --------------------------------------------

class LedgerDressing extends Node2D:
	var _card: Control = null
	var _active_tab := 0
	var _cover_time := 1.0

	func play_open() -> void:
		_cover_time = 0.0
		queue_redraw()

	func snap() -> void:
		_cover_time = 1.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _cover_time < 0.21:
			_cover_time += delta
			queue_redraw()

	func cover_pose() -> int:
		return mini(3, int(_cover_time / 0.07))

	func cover_polygon() -> PackedVector2Array:
		if not is_instance_valid(_card) or cover_pose() == 3:
			return PackedVector2Array()
		var cp := _card.position
		var cs := _card.size
		var spine := cp.x + cs.x * 0.5
		var top := cp.y + 12.0
		var bottom := cp.y + cs.y - 14.0
		match cover_pose():
			0: # Closed front cover lies over the right folio.
				return PackedVector2Array([Vector2(spine, top), Vector2(cp.x + cs.x - 12.0, top + 6.0),
					Vector2(cp.x + cs.x - 12.0, bottom), Vector2(spine, bottom - 6.0)])
			1: # The same rigid cover stands almost upright on its stitched hinge.
				var edge := spine - cs.x * 0.10
				return PackedVector2Array([Vector2(spine, top), Vector2(edge, top - 8.0),
					Vector2(edge, bottom + 8.0), Vector2(spine, bottom)])
			_: # It lands to the left before the open pages are revealed.
				return PackedVector2Array([Vector2(spine, top), Vector2(cp.x + 12.0, top + 8.0),
					Vector2(cp.x + 12.0, bottom - 8.0), Vector2(spine, bottom)])

	func _draw_cover() -> void:
		var polygon := cover_polygon()
		if polygon.is_empty():
			return
		draw_colored_polygon(polygon, PAL["leather_deep"] if cover_pose() == 1 else PAL["leather_mid"])
		var outline := polygon.duplicate()
		outline.append(polygon[0])
		draw_polyline(outline, PAL["outline"], 4.0, true)
		draw_line(polygon[0], polygon[3], PAL["stitch_gold"], 2.0, true)
		for edge in [0, 1, 2]:
			var a := polygon[edge]
			var b := polygon[edge + 1]
			var count := maxi(1, int(a.distance_to(b) / 14.0))
			for i in count:
				var p := a.lerp(b, (float(i) + 0.25) / float(count))
				var q := a.lerp(b, (float(i) + 0.65) / float(count))
				draw_line(p, q, PAL["stitch_gold"], 2.0, true)

	const RIBBON_COLORS := [
		Color("#8C1D24"), # Tab 0: 音频 Crimson
		Color("#D4881E"), # Tab 1: 画面 Amber
		Color("#4A3E44"), # Tab 2: 键位 Cold Iron
		Color("#2E5E52"), # Tab 3: 辅助 Weathered Teal
	]

	func _init() -> void:
		name = "LedgerDressing"
		z_index = 1

	func bind_card(card: Control) -> void:
		_card = card
		if _card != null:
			_card.item_rect_changed.connect(queue_redraw)

	func set_active_tab(idx: int) -> void:
		_active_tab = clampi(idx, 0, 3)
		queue_redraw()

	func _draw() -> void:
		if _card == null or not is_instance_valid(_card):
			return
		var cp := _card.position
		var cs := _card.size
		if cs.x <= 0 or cs.y <= 0:
			return

		# Settings owns the four real bookmark buttons. No duplicate decorative tabs.
		_draw_cover()

# --- PlateDressing / NotesDressing / JournalDressing / LetterDressing ---------

class PlateDressing extends Node2D:
	var _card: Control
	var _time := 1.0
	var _settle_delay := 0.20
	const NAIL_STAGGER := 0.08
	const NAIL_DRIVE := 0.06
	const SPARK_TIME := 0.12
	func bind_card(card: Control) -> void:
		_card = card
		card.item_rect_changed.connect(queue_redraw)
	func play_open(settle_delay: float = 0.20) -> void:
		_time = 0.0
		_settle_delay = maxf(settle_delay, 0.0)
		queue_redraw()
	func snap() -> void:
		_time = 1.0
		queue_redraw()
	func _process(delta: float) -> void:
		if _time < _settle_delay + NAIL_STAGGER * 3.0 + SPARK_TIME:
			_time += delta
			queue_redraw()
	func installed_nail_count() -> int:
		var phase := _time - _settle_delay
		if phase < 0.0:
			return 0
		return clampi(int(floor(phase / NAIL_STAGGER)) + 1, 0, 4)
	func nail_points() -> PackedVector2Array:
		if not is_instance_valid(_card):
			return PackedVector2Array()
		# Match the four empty seats baked into plate.png, including its thicker
		# lower return. No already-installed heads hide underneath this sequence.
		var p := _card.position
		var s := _card.size
		return PackedVector2Array([p + Vector2(26, 30), p + Vector2(s.x - 32, 30),
			p + Vector2(s.x - 32, s.y - 46), p + Vector2(26, s.y - 46)])
	func _draw() -> void:
		if not is_instance_valid(_card):
			return
		var corners := nail_points()
		for i in corners.size():
			var phase := _time - _settle_delay - float(i) * NAIL_STAGGER
			if phase < 0.0:
				continue
			var seat: Vector2 = corners[i]
			var drive := 10.0 * (1.0 - clampf(phase / NAIL_DRIVE, 0.0, 1.0))
			var p := seat + Vector2(0.0, -drive)
			draw_circle(seat + Vector2(0.0, 2.5), 8.0, PAL["outline"])
			draw_circle(p, 7.0, Color("#4D5558"))
			draw_arc(p, 6.2, -PI * 0.85, -PI * 0.15, 10, Color("#B4B8A4"), 1.6, true)
			draw_circle(p + Vector2(-1.5, -1.5), 2.5, Color("#8B9794"))
			draw_line(p + Vector2(-3.5, 2.0), p + Vector2(3.5, -2.0), Color("#18222C"), 1.6, true)
			if phase < SPARK_TIME:
				var fade := (1.0 - phase / SPARK_TIME) * Settings.flash_scale
				var color := Color(1.0, 0.72, 0.24, fade)
				draw_circle(seat, 11.0, Color(1.0, 0.62, 0.2, fade * 0.25))
				for ray in 5:
					var direction := Vector2.from_angle(float(ray) * TAU / 5.0 + 0.3 * float(i))
					var reach := 14.0 + phase * 100.0
					draw_line(seat + direction * 9.0,
						seat + direction * reach, color, 1.8, true)

class NotesDressing extends Node2D:
	func bind_card(_card: Control) -> void:
		pass

class JournalDressing extends LedgerDressing:
	func _draw() -> void:
		# Travel-book clasp at the edge, away from either page's text.
		if not is_instance_valid(_card):
			return
		var p := _card.position + Vector2(_card.size.x - 6.0, _card.size.y * 0.5)
		draw_rect(Rect2(p - Vector2(12, 12), Vector2(22, 24)), PAL["leather_mid"])
		draw_circle(p, 6.5, PAL["brass_base"])
		draw_circle(p - Vector2(1.5, 1.5), 2.5, PAL["brass_lit"])
		_draw_cover()

class LetterDressing extends Node2D:
	const FOLD_TIME := 0.24
	const WITHDRAW_TIME := 0.14
	var _card: Control
	var folding := false
	var fold_progress := 0.0:
		set(value):
			fold_progress = clampf(value, 0.0, 1.0)
			queue_redraw()
	var withdraw := 0.0:
		set(value):
			withdraw = clampf(value, 0.0, 1.0)
			queue_redraw()
	var press := 0.0:
		set(value):
			press = clampf(value, 0.0, 1.0)
			queue_redraw()
	var heat := 0.0:
		set(value):
			heat = clampf(value, 0.0, 1.0)
			queue_redraw()
	func bind_card(card: Control) -> void:
		_card = card
		card.item_rect_changed.connect(queue_redraw)
	func snap() -> void:
		folding = false
		fold_progress = 0.0
		withdraw = 0.0
		press = 0.0
		heat = 0.0
	func play_open() -> void:
		snap()
	func play_close() -> void:
		snap()
		folding = true
		queue_redraw()
	func fold_duration() -> float:
		return FOLD_TIME
	func withdraw_duration() -> float:
		return WITHDRAW_TIME
	func seal_center() -> Vector2:
		# Keep the wax at least 12px inside the panel's bottom border: the old
		# `size.y - 32` put the 22px stamp almost on the edge and made it read
		# as a decoration instead of an action target.
		return _card.position + Vector2(_card.size.x * 0.5, _card.size.y - 52.0)
	func seal_point(point: Vector2) -> Vector2:
		# Compress only the wax geometry; the card and its lettering never scale.
		return seal_center() + Vector2(point.x, point.y * (1.0 - press * 0.24) + press * 4.0)
	func seal_rect() -> Rect2:
		return Rect2(seal_point(Vector2(-18, -18)), seal_point(Vector2(18, 18)) - seal_point(Vector2(-18, -18)))
	func fold_pose() -> Dictionary:
		var rect := _card.get_rect().grow(-4.0)
		rect.position += Vector2(0.0, withdraw * 36.0)
		var stage := mini(2, int(fold_progress * 3.0))
		var third := rect.size.y / 3.0
		var body := rect
		if stage == 0:
			body.size.y = third * 2.0
		elif stage == 1:
			body.position.y += third
			body.size.y = third
		else:
			body.position += Vector2(8.0, third)
			body.size = Vector2(rect.size.x - 16.0, third)
		return {"stage": stage, "body": body, "closed": stage == 2}
	func _draw_folded_letter() -> void:
		var pose := fold_pose()
		var body: Rect2 = pose["body"]
		var stage: int = pose["stage"]
		# The open card is hidden during this replacement drawing. Its silhouette
		# becomes a folded band, then a closed envelope, before it is withdrawn.
		draw_rect(body.grow(2.0), PAL["parchment_dark"])
		draw_rect(body, PAL["parchment_base"])
		var tip_y := body.position.y + body.size.y * (0.42 if stage == 0 else 0.70)
		var flap := PackedVector2Array([
			body.position, Vector2(body.end.x, body.position.y),
			Vector2(body.position.x + body.size.x * 0.5, tip_y),
		])
		draw_colored_polygon(flap, PAL["parchment_light"])
		draw_polyline(flap, PAL["parchment_shadow"], 2.0, true)
		if stage == 0:
			var crease_y := body.position.y + body.size.y * 0.5
			draw_line(Vector2(body.position.x, crease_y), Vector2(body.end.x, crease_y), PAL["parchment_dark"], 2.0, true)
		elif stage == 2:
			var center := Vector2(body.get_center().x, tip_y)
			draw_circle(center, 11.0, PAL["wax_dark"])
			draw_circle(center, 8.0, PAL["wax_base"])
			draw_line(center + Vector2(-4, 2), center + Vector2(4, -2), PAL["wax_lit"], 2.0, true)
	func _draw() -> void:
		if not is_instance_valid(_card):
			return
		if folding:
			_draw_folded_letter()
			return
		# Smooth organically contoured wax rim and stamped furnace rune.
		var outer_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		var hi_pts := PackedVector2Array()
		var steps := 28
		for s in steps:
			var ang := TAU * float(s) / float(steps)
			var dir := Vector2.from_angle(ang)
			var wobble := 1.0 + 0.08 * sin(ang * 5.0 + 0.7) + 0.05 * cos(ang * 3.0 - 0.4)
			outer_pts.append(seal_point(dir * 18.0 * wobble))
			inner_pts.append(seal_point(dir * 13.5))
			hi_pts.append(seal_point(Vector2(-2.5, -3.5) + dir * 8.0))
		draw_colored_polygon(outer_pts, PAL["wax_dark"].lerp(PAL["wax_hot"], heat))
		draw_colored_polygon(inner_pts, PAL["wax_base"].lerp(PAL["wax_hot"], heat))
		draw_colored_polygon(hi_pts, PAL["wax_mid"].lerp(PAL["wax_hot"], heat))
		var ink: Color = PAL["wax_lit"].lerp(PAL["wax_hot"], heat)
		draw_rect(Rect2(seal_point(Vector2(-8, -8)), seal_point(Vector2(8, 8)) - seal_point(Vector2(-8, -8))), ink, false, 1.8)
		draw_line(seal_point(Vector2(-6, 4)), seal_point(Vector2(0, -5)), ink, 2.0, true)
		draw_line(seal_point(Vector2(0, -5)), seal_point(Vector2(6, 4)), ink, 2.0, true)


# ==============================================================================
# 3. 顶光与暗角光晕 light_wash
# ==============================================================================

static func light_wash(kind: Kind, size: Vector2) -> TextureRect:
	var gw := clampi(int(ceilf(size.x / 4.0)), 32, 240)
	var gh := clampi(int(ceilf(size.y / 4.0)), 32, 180)
	var key := "%d:%dx%d" % [kind, gw, gh]

	var tex: ImageTexture
	if _wash_cache.has(key):
		tex = _wash_cache[key]
	else:
		var img := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
		var cx := size.x * 0.5
		var cy := size.y * 0.08
		var max_r := maxf(size.x, size.y) * 0.72

		for gy in gh:
			var y := (float(gy) + 0.5) / float(gh) * size.y
			for gx in gw:
				var x := (float(gx) + 0.5) / float(gw) * size.x
				var d := sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy) * 1.4)
				var norm := clampf(d / max_r, 0.0, 1.0)

				# 顶光暖晕 (Warm amber falloff)
				var warm := clampf(1.0 - norm * 1.3, 0.0, 1.0)
				# Baked materials already carry their own thickness and shadow. Keep this
				# as a restrained top-light instead of washing the paper/skin flat.
				var warm_a := warm * 0.06

				# 边缘暗角 (Edge vignette)
				var edge_x := absf(x - cx) / maxf(size.x * 0.5, 1.0)
				var edge_y := absf(y - size.y * 0.5) / maxf(size.y * 0.5, 1.0)
				var vig := clampf(maxf(edge_x, edge_y) - 0.70, 0.0, 1.0) * 3.3
				var vig_a := clampf(vig * 0.08, 0.0, 0.08)

				var c := Color(1.0, 0.76, 0.38, warm_a)
				if vig_a > 0.01:
					c = c.blend(Color(0.04, 0.02, 0.06, vig_a))

				img.set_pixel(gx, gy, c)

		tex = _mip_tex(img)
		_wash_cache[key] = tex

	var r := TextureRect.new()
	r.name = "LightWash"
	r.texture = tex
	r.texture_filter = DensityTextures.preferred_canvas_filter()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = Vector2.ZERO
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ==============================================================================
# 4. 辅助样式生成：行程签 / 书签 / 滑条轨 / 铜珠 / 印章
# ==============================================================================

## 行程签样式盒：用于暂停菜单右列 Dossier（羊皮纸条 + 4 角铁铆钉）
static func journey_tag_style_box() -> StyleBoxTexture:
	if _tag_cache != null:
		return _tag_cache

	var w := 460
	var h := 480
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# 羊皮纸底色
	img.fill(PAL["parchment_base"])
	# 边缘与磨损
	for y in range(0, h, CELL):
		for x in range(0, w, CELL):
			var dist := mini(mini(x, w - x - CELL), mini(y, h - y - CELL))
			if dist < 2:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["outline"])
			elif dist < 4:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["parchment_shadow"])
			elif dist < 6:
				img.fill_rect(Rect2i(x, y, CELL, CELL), PAL["parchment_light"] if (y < h / 2) else PAL["parchment_dark"])

	# 4 角固定铁铆钉
	var corners := [Vector2i(14, 14), Vector2i(w - 14, 14), Vector2i(14, h - 14), Vector2i(w - 14, h - 14)]
	for c in corners:
		_draw_rivet(img, c.x, c.y)

	var tex := _baked_texture(&"journey_tag", BAKED_PAPER_PATH)
	if tex == null:
		tex = _mip_tex(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 18.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_right = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 24.0
	sb.content_margin_top = 20.0
	sb.content_margin_right = 24.0
	sb.content_margin_bottom = 20.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_tag_cache = sb
	return sb


## 书签布条样式盒：用于设置页 Tab0..Tab3
static func ribbon_style_box(tab_index: int, active: bool) -> StyleBoxTexture:
	var key := "%d:%s" % [tab_index, "1" if active else "0"]
	if _ribbon_cache.has(key):
		return _ribbon_cache[key]

	var w := 112
	var h := 84 if active else 72
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var colors := [
		Color("#8C1D24"), # Audio
		Color("#D4881E"), # Display
		Color("#4A3E44"), # Keys
		Color("#2E5E52"), # Assist
	]
	var base_col: Color = colors[tab_index % colors.size()]
	if active:
		base_col = base_col.lightened(0.18)

	img.fill(Color.TRANSPARENT)
	# 织物边缘暗影与平滑燕尾斜切
	for y in h:
		for x in w:
			var notch := (1.0 - absf(float(x) + 0.5 - float(w) * 0.5) / (float(w) * 0.5)) * 14.0
			var edge_aa := clampf((float(h) - notch) - (float(y) + 0.5), 0.0, 1.0)
			if edge_aa <= 0.0:
				continue
			var sheen := sin(float(x) * 0.35 + float(y) * 0.18) * 0.015
			var cloth := base_col.lightened(maxf(sheen, 0.0)) if sheen > 0.0 else base_col.darkened(-sheen)
			var dist := mini(mini(x, w - x - 1), mini(y, h - y - 1))
			if dist < 2:
				cloth = PAL["outline"]
			elif dist < 4:
				cloth = PAL["stitch_gold"] if active else base_col.darkened(0.25)
			cloth.a *= edge_aa
			img.set_pixel(x, y, cloth)

	var tex := _mip_tex(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 12.0
	sb.texture_margin_top = 12.0
	sb.texture_margin_right = 12.0
	sb.texture_margin_bottom = 12.0
	sb.content_margin_left = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_right = 16.0
	sb.content_margin_bottom = 22.0
	_ribbon_cache[key] = sb
	return sb


## 墨线滑条轨道样式盒
static func ink_track_style_box() -> StyleBoxTexture:
	if _slider_track_cache != null:
		return _slider_track_cache

	var w := 64
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 2px 墨线槽
	img.fill_rect(Rect2i(0, 7, w, 2), Color("#2C1D11"))
	img.fill_rect(Rect2i(0, 6, w, 1), Color("#120E14", 0.5))
	img.fill_rect(Rect2i(0, 9, w, 1), Color("#5E4A3E", 0.5))

	var tex := _mip_tex(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8.0
	sb.texture_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_slider_track_cache = sb
	return sb


## 墨线滑条填充样式盒
static func ink_fill_style_box(highlight: bool = false) -> StyleBoxTexture:
	var key := "hi" if highlight else "norm"
	if _slider_fill_cache.has(key):
		return _slider_fill_cache[key]

	var w := 32
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fill_col := Color("#C6691A") if highlight else Color("#8B4513")
	img.fill_rect(Rect2i(0, 7, w, 2), fill_col)

	var tex := _mip_tex(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 4.0
	sb.texture_margin_right = 4.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_slider_fill_cache[key] = sb
	return sb


## 黄铜珠滑块图标 (平滑抗锯齿球体)
static func create_brass_bead_icon(highlight: bool = false) -> ImageTexture:
	var key := "hi" if highlight else "norm"
	if _brass_bead_cache.has(key):
		return _brass_bead_cache[key]

	var sz := 14
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(7.0, 7.0)
	var r := 5.5

	for y in sz:
		for x in sz:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			var aa := clampf(r + 0.5 - d, 0.0, 1.0)
			if aa > 0.0:
				var col: Color = PAL["brass_lit"].lerp(PAL["brass_base"], clampf(d / r, 0.0, 1.0))
				if d > r - 1.2:
					col = col.lerp(PAL["brass_shadow"], clampf((d - (r - 1.2)) / 1.2, 0.0, 1.0))
				var spec := clampf(1.0 - p.distance_to(Vector2(5.0, 5.0)) / 2.2, 0.0, 1.0)
				col = col.lerp(PAL["brass_spark"], spec * spec)
				if highlight:
					col = col.lightened(0.22)
				col.a = aa
				img.set_pixel(x, y, col)
			elif d <= r + 1.4 and y >= 7:
				var shadow_a := clampf((r + 1.4 - d) / 1.4, 0.0, 1.0) * 0.35
				img.set_pixel(x, y, Color(0.1, 0.08, 0.06, shadow_a))

	var tex := _mip_tex(img)
	_brass_bead_cache[key] = tex
	return tex
