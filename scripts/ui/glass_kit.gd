class_name GlassKit
extends RefCounted
## 玻璃卡与跨界面共用的小部件：半透明卡片材质、小题头、章节刻度条、结局印记。
##
## 玻璃只改卡片的着色透明度（StyleBoxTexture.modulate_color）：纹理、切角和花边都不动，
## 场景的光从后面透出来，文字靠浅色保证对比。ui_modal.gd 的弹窗外壳默认套用，所以所有弹窗
## 是同一个透明度；标题档案卡用 TitleCard.body_alpha 走同一个数。
##
## 章节刻度条（ChapterRail）与结局印记（SealMark）原本只在回看余烬里，现在暂停菜单、地图、
## 回看页用的是同一套「第几章、走到哪」的语汇。

const CARD_ALPHA := 0.90
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const EMBER := Color("#FFC14A")
const EMBER_HOT := Color("#FFF0C0")
const ROD := Color("#54331D")
const COLD := Color("#3B302A")
const COLD_EDGE := Color("#241C18")
const COLD_IRON := Color("#6E5948")
const INK := Color("#0C0908")
const PARCHMENT_INK := Color("#30251D")
const PARCHMENT_FAINT := Color("#78614B")
const PARCHMENT_LIT := Color("#B8581E")

## Keep strong references to runtime-loaded HD ImageTextures so transient StyleBoxTexture
## draws never release the GPU texture RID mid-frame (DensityTextures only caches WeakRefs).
static var _tex_refs: Dictionary = {}


static func _tex(path: String) -> Texture2D:
	if _tex_refs.has(path):
		var cached := _tex_refs[path] as Texture2D
		if cached != null:
			return cached
	var loaded := UiKit.tex(path)
	if loaded != null:
		_tex_refs[path] = loaded
	return loaded


static func forged_box(path: String, slice: Vector2, padding: Vector2,
		tint: Color = Color.WHITE) -> StyleBox:
	var texture := _tex(path)
	var box: StyleBox
	if texture != null:
		var plate := StyleBoxTexture.new()
		plate.texture = texture
		plate.texture_margin_left = slice.x
		plate.texture_margin_right = slice.x
		plate.texture_margin_top = slice.y
		plate.texture_margin_bottom = slice.y
		plate.modulate_color = tint
		box = plate
	else:
		var iron := StyleBoxFlat.new()
		iron.bg_color = Color("#141216", tint.a)
		iron.border_color = Color("#9B613A" if path == UiKit.TEX_FORGED_TAB_ACTIVE else "#5C3D24")
		iron.set_border_width_all(1)
		box = iron
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box


static func toast_box(padding: Vector2, alpha: float = 1.0) -> StyleBox:
	# Keep the vertical slices short enough for the compact single-line bars.
	return forged_box(UiKit.TEX_FORGED_TOAST, Vector2(24.0, 8.0), padding,
			Color(1.0, 1.0, 1.0, alpha))


## 给弹窗卡片套锻铁浮雕底框：直接取 4x HD 的 panel_ornate，保留透明度调控。
## 卡片已经有自定义 panel 样式时不动，免得透明度叠两次。
static func glass(card: Control, alpha: float = CARD_ALPHA) -> void:
	if card == null or card.has_theme_stylebox_override(&"panel"):
		return
	var sb := StyleBoxTexture.new()
	sb.texture = _tex("res://assets/ui/panel_ornate.png")
	sb.texture_margin_left = 18.0
	sb.texture_margin_top = 18.0
	sb.texture_margin_right = 18.0
	sb.texture_margin_bottom = 18.0
	sb.content_margin_left = 20.0
	sb.content_margin_top = 16.0
	sb.content_margin_right = 20.0
	sb.content_margin_bottom = 16.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = Color(1.0, 1.0, 1.0, alpha)
	card.add_theme_stylebox_override(&"panel", sb)


## Dark forged cast-iron & hammered bronze inner tablet StyleBoxTexture (HD-aware).
static func forge_tablet_box(alpha: float = 0.94, pad_h: float = 16.0, pad_v: float = 12.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _tex("res://assets/ui/forge_tablet.png")
	sb.texture_margin_left = 14.0
	sb.texture_margin_top = 14.0
	sb.texture_margin_right = 14.0
	sb.texture_margin_bottom = 14.0
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = Color(1.0, 1.0, 1.0, alpha)
	return sb


## 卡片里的小题头：12px 余烬色，不接收鼠标。
static func kicker(text: String, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := UiKit.label(text, &"TinyStrongLabel", align)
	label.modulate = UiKit.EMBER
	label.custom_minimum_size = Vector2(0.0, 22.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## 撑满剩余高度的空白：把内容推向中间或两端。
static func spacer() -> Control:
	var gap := Control.new()
	gap.name = "Spacer"
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## 1px 的余烬短线，标题与正文之间用。
static func rule(width: float = 120.0) -> Control:
	var line := ColorRect.new()
	line.name = "Rule"
	line.color = Color(UiKit.EMBER.r, UiKit.EMBER.g, UiKit.EMBER.b, 0.35)
	line.custom_minimum_size = Vector2(width, 1.0)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## 菱形（刻度与印记共用）：画在 canvas 上，中心 c，半径 r。
static func diamond(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(c.x, c.y - r), Vector2(c.x + r, c.y),
			Vector2(c.x, c.y + r), Vector2(c.x - r, c.y)]), col)


## 从存档 flags 取每章是否已通关（战役顺序，口径与 StoryFlow.DONE_FLAGS 一致）。
static func done_from_flags(flags: Variant) -> Array[bool]:
	var out: Array[bool] = []
	for id in ChapterText.order():
		var flag := StoryFlow.done_flag(id)
		out.append(flag != "" and flags.has(flag))
	return out


## 结局印记：一枚多层锻铜菱形章，颜色随兼容状态变化，支持暗底或羊皮纸。
class SealMark extends Control:
	var tint: Color = GlassKit.EMBER:
		set(value):
			tint = value
			queue_redraw()
	var on_parchment := false:
		set(value):
			on_parchment = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0.0, 44.0)

	func _draw() -> void:
		var c := Vector2(floorf(size.x * 0.5), floorf(size.y * 0.5))
		var line := Color(tint.r, tint.g, tint.b, 0.50 if on_parchment else 0.45)
		draw_rect(Rect2(c.x - 68.0, c.y - 0.5, 42.0, 1.2), line)
		draw_rect(Rect2(c.x + 26.0, c.y - 0.5, 42.0, 1.2), line)
		draw_circle(c - Vector2(72.0, 0.0), 2.2, line)
		draw_circle(c + Vector2(72.0, 0.0), 2.2, line)
		if not on_parchment:
			FxParticles.draw_glow(self, c, 24.0, Color(tint.r, tint.g, tint.b, 0.34))
		var inner_well := Color(0.18, 0.13, 0.10, 0.96) if on_parchment else GlassKit.INK
		var core := Color(tint.r, tint.g, tint.b, 1.0).lerp(GlassKit.EMBER_HOT, 0.45)
		GlassKit.diamond(self, c, 17.5, Color(tint.r, tint.g, tint.b, 0.20))
		GlassKit.diamond(self, c, 14.0, tint)
		GlassKit.diamond(self, c, 10.5, inner_well)
		GlassKit.diamond(self, c, 6.5, tint)
		GlassKit.diamond(self, c, 2.5, core)


## 章节刻度条：每章一粒菱形，已通关的烧成余烬，正在进行的那一章外圈一道光晕，其余是冷铁；
## 幕与幕之间立一道竖线（幕的起点取自标题标尺 TitleGauge.ACT_STARTS，同一口径）。
class ChapterRail extends Control:
	const PITCH := 20.0
	var _done: Array[bool] = []
	var _current := -1
	var on_parchment := false:
		set(value):
			on_parchment = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0.0, 16.0)

	## done = 每章是否通关（战役顺序）；current = 正在进行的章下标（-1 = 不标）。
	func set_journey(done: Array[bool], current: int = -1) -> void:
		_done = done.duplicate()
		_current = current
		queue_redraw()

	func _draw() -> void:
		var n := _done.size()
		if n == 0:
			return
		var x0 := floorf((size.x - float(n - 1) * PITCH) * 0.5)
		var cy := floorf(size.y * 0.5)
		var rod_col := Color(0.50, 0.38, 0.26, 0.55) if on_parchment else GlassKit.ROD
		var lit_rod := Color(0.68, 0.32, 0.12, 0.85) if on_parchment else GlassKit.EMBER
		var done_outer := Color(0.70, 0.30, 0.10, 1.0) if on_parchment else GlassKit.EMBER
		var done_inner := Color(0.95, 0.68, 0.28, 1.0) if on_parchment else GlassKit.EMBER_HOT
		var cold_edge := Color(0.36, 0.28, 0.22, 0.82) if on_parchment else GlassKit.COLD_EDGE
		var cold_fill := Color(0.58, 0.48, 0.38, 0.72) if on_parchment else GlassKit.COLD
		for i in n - 1:
			var lit := _done[i] and _done[i + 1]
			draw_rect(Rect2(x0 + float(i) * PITCH + 6.0, cy - 0.5, PITCH - 12.0, 1.4),
					lit_rod if lit else rod_col)
		for i in n:
			var c := Vector2(floorf(x0 + float(i) * PITCH), cy)
			if i > 0 and TitleGauge.ACT_STARTS.has(i):
				draw_rect(Rect2(c.x - 0.5, cy - 6.0, 1.2, 13.0), rod_col)
			if i == _current:
				GlassKit.diamond(self, c, 8.5, Color(done_outer.r, done_outer.g, done_outer.b, 0.32))
			if _done[i]:
				GlassKit.diamond(self, c, 5.2, done_outer)
				GlassKit.diamond(self, c, 2.2, done_inner)
			else:
				GlassKit.diamond(self, c, 4.2, cold_edge)
				GlassKit.diamond(self, c, 2.0, cold_fill)
