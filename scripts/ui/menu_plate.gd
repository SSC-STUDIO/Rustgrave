extends RefCounted
## 标题屏的异形菜单板：轮廓由代码画，颜色与"四道环 + 抖动内芯"的结构照抄
## tools/gen_ui_kit.py 里 btn_* 贴图的生成规则，因此这只是把同一套素材换个形状，
## 不新增任何贴图、不改主题、不改配色。
##
## 三类板：PRIMARY 右端收成箭头（主行动"向前"），SECONDARY 右端剪一道燕尾缺口，
## GHOST 只有双层描边（"离开"这类第三层动作用）。状态：normal / selected / disabled
## 与 MenuRow* 用同一套颜色环，所以悬停即亮、禁用即暗，和项目里其他按钮同源。
##
## 本文件不写 class_name：菜单项按 preload 引用它，与 ui_ornament.gd 同一套做法，
## 避免全局类还没注册时的鸡生蛋问题。

## PRIMARY 主行动（右端箭头）/ SECONDARY 次行动（右端燕尾）/ GHOST 第三层（四只角标）/
## TAG 两头都切角的"标牌"，给需要任意宽度的 Button、标签页当 9-slice 底。
enum Shape { PRIMARY, SECONDARY, GHOST, TAG, RAIL_PRIMARY, RAIL_SECONDARY, RAIL_GHOST, DOSSIER }
enum State { NORMAL, SELECTED, DISABLED, GHOST, GHOST_SELECTED, GHOST_DISABLED }

const RING_WIDTH := 2

## gen_ui_kit.PAL 的子集（锈墓 UI 像素画的调色板）。
const PAL := {
	"0": Color("#0E0B0A"), "1": Color("#221A16"), "3": Color("#7A6656"),
	"4": Color("#120E0D"), "5": Color("#1B1513"), "6": Color("#2C211B"),
	"7": Color("#4A2A18"), "8": Color("#8B5A2B"), "9": Color("#B87333"),
	"v": Color("#2E190E"), "c": Color("#FFC14A"),
}

## 每一环的 [上/左色, 下/右色]；环序即 btn_* 贴图的四道环（由外向内）。
const RINGS := {
	State.NORMAL: [["0", "0"], ["3", "1"], ["7", "7"], ["6", "6"]],
	State.SELECTED: [["0", "0"], ["c", "8"], ["9", "9"], ["8", "7"]],
	State.DISABLED: [["0", "0"], ["1", "1"], ["5", "5"], ["4", "4"]],
	State.GHOST: [["0", "0"], ["8", "8"]],
	State.GHOST_SELECTED: [["0", "0"], ["c", "8"]],
	State.GHOST_DISABLED: [["0", "0"], ["5", "5"]],
}
## [底色, 抖动色]；空数组 = 透空内芯（GHOST）。
const FILL := {
	State.NORMAL: ["5", "4"],
	State.SELECTED: ["7", "v"],
	State.DISABLED: ["4", "4"],
	State.GHOST: [],
	State.GHOST_SELECTED: [],
	State.GHOST_DISABLED: [],
}

## 每种板的毛坯：body 宽、高、切角、右端外伸（箭头）/内剪（燕尾）的最大值。
const SPECS := {
	Shape.PRIMARY: {"w": 440, "h": 60, "cham": 6, "grow": 20, "notch": 0},
	Shape.SECONDARY: {"w": 320, "h": 52, "cham": 6, "grow": 0, "notch": 20},
	Shape.GHOST: {"w": 280, "h": 52, "cham": 4, "grow": 0, "notch": 0},
	Shape.TAG: {"w": 240, "h": 52, "cham": 8, "grow": 0, "notch": 0},
	## 标题屏紧凑版：同样的画法/材质，只是更矮更短，七格菜单才收得进右栏的高度。
	Shape.RAIL_PRIMARY: {"w": 384, "h": 48, "cham": 6, "grow": 16, "notch": 0},
	Shape.RAIL_SECONDARY: {"w": 300, "h": 40, "cham": 6, "grow": 0, "notch": 18},
	Shape.RAIL_GHOST: {"w": 260, "h": 40, "cham": 4, "grow": 0, "notch": 0},
	## 右栏档案的大板：右侧箭头凸起，水平翻转后朝向画面中央，和左架主板互相照应。
	## 高 402 与左菜单架同底（菜单含底部横线与"离开"行，实测 402px）。
	Shape.DOSSIER: {"w": 340, "h": 344, "cham": 14, "grow": 44, "notch": 0},
}
## GHOST 不是一整只板，而是四只角标：臂长（像素，2px 的倍数）。
const GHOST_ARM := 18

static var _cache := {}


## 整块板的贴图尺寸（含右端箭头的外伸部分）。
static func plate_size(shape: int) -> Vector2:
	var spec: Dictionary = SPECS[shape]
	var extra := 0
	if int(spec["grow"]) > 0:
		extra = _max_grow(int(spec["h"]), int(spec["grow"]))
	return Vector2(float(int(spec["w"]) + extra), float(spec["h"]))


## 文字区宽（不算右端箭头外伸的那一截）。
static func body_width(shape: int) -> float:
	return float(SPECS[shape]["w"])


static func frame_height(shape: int) -> float:
	return float(SPECS[shape]["h"])


static func _max_grow(h: int, grow_max: int) -> int:
	return maxi(0, grow_max)


static func _grow(h: int, y: int, grow_max: int) -> float:
	var dist := absf(float(y) + 0.5 - float(h) * 0.5)
	return maxf(0.0, float(grow_max) - dist)


static func _notch(h: int, y: int, notch_max: int) -> float:
	var dist := absf(float(y) + 0.5 - float(h) * 0.5)
	return maxf(0.0, float(notch_max) - dist * 2.0)


## 每一行的平滑 [起点, 终点] 浮点边界（未做环内缩）。
static func _spans(w: int, h: int, shape: int) -> Array:
	var spec: Dictionary = SPECS[shape]
	var cham := float(spec["cham"])
	var grow_max := int(spec["grow"])
	var notch_max := int(spec["notch"])
	var out := []
	for y in h:
		var yf := float(y) + 0.5
		var inset := maxf(0.0, maxf(cham - yf, cham - (float(h) - yf)))
		var x0 := inset
		var x1 := float(w) - inset
		if grow_max > 0:
			x1 += _grow(h, y, grow_max)
		if notch_max > 0:
			x1 -= _notch(h, y, notch_max)
		out.append(Vector2(x0, x1))
	return out


static func texture(shape: int, state: int) -> Texture2D:
	var key := "%d:%d" % [shape, state]
	if _cache.has(key):
		return _cache[key]
	var img := _paint(shape, state)
	if not img.has_mipmaps():
		img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 把整块板包成 9-slice 样式盒：标签页、对话框这类宽度不固定的控件直接吃它。
## 左右/上下只切掉"切角 + 四道环"的宽度，平滑纹理可直接拉伸缩放。
static func style_box(shape: int, state: int) -> StyleBoxTexture:
	var spec: Dictionary = SPECS[shape]
	var ring_w := (RINGS[state] as Array).size() * RING_WIDTH
	var margin := float(int(spec["cham"]) + ring_w)
	var sb := StyleBoxTexture.new()
	sb.texture = texture(shape, state)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = margin + 10.0
	sb.content_margin_right = margin + 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


static func _paint(shape: int, state: int) -> Image:
	var spec: Dictionary = SPECS[shape]
	var body_w := int(spec["w"])
	var h := int(spec["h"])
	var spans := _spans(body_w, h, shape)
	var width := body_w
	for sp in spans:
		width = maxi(width, int(ceilf((sp as Vector2).y)))
	var img := Image.create(width, h, false, Image.FORMAT_RGBA8)

	var rings: Array = RINGS[state]
	var ring_count := rings.size()
	var colors := []
	for ring in rings:
		colors.append([PAL[ring[0]], PAL[ring[1]]])
	if shape == Shape.GHOST:
		_paint_brackets(img, body_w, h, colors)
		return img
	var fill: Array = FILL[state]
	var has_fill := fill.size() == 2
	var base: Color = PAL[fill[0]] if has_fill else Color(0, 0, 0, 0)
	var alt: Color = PAL[fill[1]] if has_fill else Color(0, 0, 0, 0)
	var ring_px := float(ring_count * RING_WIDTH)
	var diag_factor := 0.70710678 # cos(45 deg) normal factor for chamfer/arrow diagonals
	var cham := float(spec["cham"])
	var grow_max := float(spec["grow"])
	var notch_max := float(spec["notch"])
	var slope_right := 1.0 if grow_max == 0.0 and notch_max == 0.0 else (
			diag_factor if grow_max > 0.0 else 0.4472136)

	for y in h:
		var sp: Vector2 = spans[y]
		var x0 := sp.x
		var x1 := sp.y
		var y_frac := clampf(float(y) / maxf(float(h - 1), 1.0), 0.0, 1.0)
		var fill_row := base.lerp(alt, y_frac * 0.45) if has_fill else Color(0, 0, 0, 0)
		var xs := maxi(0, int(floorf(x0)))
		var xe := mini(width, int(ceilf(x1)))
		var inner_xs := int(ceilf(x0 + ring_px + 2.0))
		var inner_xe := int(floorf(x1 - ring_px - 2.0))
		if has_fill and float(y) >= ring_px + 1.0 and float(h - 1 - y) >= ring_px + 1.0 and inner_xe > inner_xs:
			_fill(img, inner_xs, y, inner_xe - inner_xs, 1, fill_row)
		for x in range(xs, xe):
			if has_fill and x >= inner_xs and x < inner_xe and float(y) >= ring_px + 1.0 and float(h - 1 - y) >= ring_px + 1.0:
				continue
			var px := float(x) + 0.5
			var dl := px - x0
			var dr := x1 - px
			var dt := float(y) + 0.5
			var db := float(h) - dt
			var in_cham_left := dt < cham or db < cham
			var dl_perp := dl * diag_factor if in_cham_left else dl
			var dr_perp := dr * diag_factor if in_cham_left else dr * slope_right
			var nearest_dist := minf(minf(dt, db), minf(dl_perp, dr_perp))
			var cov := clampf(nearest_dist + 0.5, 0.0, 1.0)
			if cov <= 0.0:
				continue
			var lit := dt <= nearest_dist + 0.05 or dl_perp <= nearest_dist + 0.05
			var col := fill_row
			if nearest_dist < ring_px:
				var ring_idx := mini(ring_count - 1, int(nearest_dist / float(RING_WIDTH)))
				var pair: Array = colors[ring_idx]
				col = pair[0] if lit else pair[1]
			elif not has_fill:
				continue
			col.a *= cov
			img.set_pixel(x, y, col)
	return img


static func _paint_brackets(img: Image, body_w: int, h: int, colors: Array) -> void:
	for k in colors.size():
		var pair: Array = colors[k]
		var inset := k * RING_WIDTH
		var arm := GHOST_ARM - inset
		if arm <= 0:
			continue
		var x0 := inset
		var x1 := body_w - inset - RING_WIDTH
		var y0 := inset
		var y1 := h - inset - RING_WIDTH
		_fill(img, x0, y0, arm, RING_WIDTH, pair[0])
		_fill(img, x1 - arm + RING_WIDTH, y0, arm, RING_WIDTH, pair[0])
		_fill(img, x0, y1, arm, RING_WIDTH, pair[1])
		_fill(img, x1 - arm + RING_WIDTH, y1, arm, RING_WIDTH, pair[1])
		_fill(img, x0, y0, RING_WIDTH, arm, pair[0])
		_fill(img, x0, y1 - arm + RING_WIDTH, RING_WIDTH, arm, pair[1])
		_fill(img, x1, y0, RING_WIDTH, arm, pair[1])
		_fill(img, x1, y1 - arm + RING_WIDTH, RING_WIDTH, arm, pair[1])


static func _fill(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	if w <= 0 or h <= 0:
		return
	if x < 0:
		w += x
		x = 0
	var max_x := img.get_width()
	if x + w > max_x:
		w = max_x - x
	if w <= 0:
		return
	img.fill_rect(Rect2i(x, y, w, h), color)
