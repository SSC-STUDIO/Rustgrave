class_name TitleCard
extends Control
## The dark, flat card behind the title's expanded dossier: a translucent body with
## stair-stepped corners (2px grid), a rust hairline border and an ember accent on the
## top edge. Pure drawing; the screen puts its labels on top.

const FILL := Color(0.075, 0.06, 0.052, 0.94)
const BORDER := Color("#4A2A18")
const ACCENT := Color("#C8721C")
const RIVET := Color("#FFC14A")

## 卡片本体的透明度倍率（1 = 标题屏档案卡原样；回看页的玻璃卡会调低，与外壳同一透明度）。
var body_alpha := 1.0
## 标题屏的行程档案不再画这张「硬边卡片」：它要和右侧那一列长在一起，只留一层软暗斑。
var framed := true
var _tablet_sb: StyleBoxTexture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not framed:
		return
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return
	# 柔和多层落影，令锻铁铭牌沉稳浮于底板之上。
	draw_rect(Rect2(5.0, 6.0, maxf(w - 2.0, 0.0), maxf(h - 2.0, 0.0)), Color(0.0, 0.0, 0.0, 0.24 * body_alpha))
	draw_rect(Rect2(3.0, 4.0, w, h), Color(0.0, 0.0, 0.0, 0.16 * body_alpha))
	if _tablet_sb == null:
		_tablet_sb = GlassKit.forge_tablet_box(body_alpha, 0.0, 0.0)
	_tablet_sb.modulate_color.a = body_alpha
	draw_style_box(_tablet_sb, Rect2(Vector2.ZERO, Vector2(w, h)))
	# 顶部锻铜冠脊微光，保留余烬温度质感。
	if w > 36.0:
		draw_rect(Rect2(18.0, 2.0, w - 36.0, 1.5), Color(0.95, 0.62, 0.24, 0.68 * body_alpha))
		draw_rect(Rect2(w * 0.5 - 10.0, 1.5, 20.0, 2.5), Color(1.0, 0.80, 0.40, 0.88 * body_alpha))
