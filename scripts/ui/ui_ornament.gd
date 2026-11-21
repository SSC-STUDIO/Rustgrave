extends Control
## 全 UI 共用的平滑矢量铁件：插座剑（标题屏）、墓志短铆钉、铆钉横线、菜单架竖脊。
##
## 使用抗锯齿多边形、倒角线段与高光铆钉绘制，不采用 2px 像素栅格或方块点阵，
## 标题屏 / 暂停菜单 / 设置页共用同一套矢量铁件而不用各存一张 png。
## 不在本文件里写类名：这个脚本第一次被编译时全局类还没注册。

const SWORD_CELL := 4
const SWORD_W := 13
const SWORD_H := 23
const KIND_SWORD := 0
const KIND_RULE := 1
const KIND_STUB := 2
## 菜单架左侧的竖脊：把整列按钮串成一只挂在墙上的铁架。
const KIND_SPINE := 3
const SPINE_W := 20
## 从天花板垂到竖脊的锁链：标题屏两侧各挂一根，和背景垂链同语汇。
const KIND_CHAIN := 4
const CHAIN_W := 8
const PAL := {
	"0": Color("#120E14"),
	"7": Color("#4A2A18"),
	"8": Color("#8B4513"),
	"9": Color("#A0522D"),
	"b": Color("#FF8C00"),
	"c": Color("#FFC14A"),
	"e": Color("#E4DCCC"),
}

var kind := KIND_SWORD
var rivet_on_left := true


static func sword() -> Control:
	return _make(KIND_SWORD)


static func rivet_rule(rule_width: float = 722.0) -> Control:
	var mark = _make(KIND_RULE)
	mark.custom_minimum_size = Vector2(rule_width, 16)
	return mark


static func stub_rule(on_left: bool) -> Control:
	return _make(KIND_STUB, on_left)


## 竖脊：一条 2px 锈线 + 一道压影，两端铆钉、中段一颗菱形铁花。
static func spine(height: float = 300.0) -> Control:
	var mark = _make(KIND_SPINE)
	mark.custom_minimum_size = Vector2(SPINE_W, height)
	return mark


static func chain(chain_height: float = 120.0) -> Control:
	var mark = _make(KIND_CHAIN)
	mark.custom_minimum_size = Vector2(CHAIN_W, chain_height)
	return mark


static func _make(which: int, on_left: bool = true) -> Control:
	var mark = load("res://scripts/ui/ui_ornament.gd").new()
	mark.kind = which
	mark.rivet_on_left = on_left
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark._apply_size()
	return mark


func _apply_size() -> void:
	if kind == KIND_SWORD:
		custom_minimum_size = Vector2((SWORD_W + 2) * SWORD_CELL, (SWORD_H + 2) * SWORD_CELL)
	elif kind == KIND_RULE:
		custom_minimum_size = Vector2(722, 16)
	elif kind == KIND_SPINE:
		custom_minimum_size = Vector2(SPINE_W, 300)
	elif kind == KIND_CHAIN:
		custom_minimum_size = Vector2(CHAIN_W, 120)
	else:
		custom_minimum_size = Vector2(104, 16)


func _draw() -> void:
	if kind == KIND_SWORD:
		_draw_sword()
	elif kind == KIND_RULE:
		_draw_rule()
	elif kind == KIND_SPINE:
		_draw_spine()
	elif kind == KIND_CHAIN:
		_draw_chain()
	else:
		_draw_stub()


func _draw_sword() -> void:
	var cx := custom_minimum_size.x * 0.5
	var pommel_c := Vector2(cx, 12.0)
	# Silhouette outline (POMMEL -> GRIP -> GUARD -> BLADE POINT)
	var guard_poly := PackedVector2Array([
		Vector2(cx - 24.0, 62.0), Vector2(cx - 18.0, 56.0),
		Vector2(cx, 54.0), Vector2(cx + 18.0, 56.0),
		Vector2(cx + 24.0, 62.0), Vector2(cx + 22.0, 67.0),
		Vector2(cx + 15.0, 61.0), Vector2(cx - 15.0, 61.0),
		Vector2(cx - 22.0, 67.0),
	])
	var grip_poly := PackedVector2Array([
		Vector2(cx - 4.0, 18.0), Vector2(cx + 4.0, 18.0),
		Vector2(cx + 5.0, 56.0), Vector2(cx - 5.0, 56.0),
	])
	var blade_poly := PackedVector2Array([
		Vector2(cx - 7.0, 62.0), Vector2(cx + 7.0, 62.0),
		Vector2(cx + 5.0, 82.0), Vector2(cx, 96.0), Vector2(cx - 5.0, 82.0),
	])
	# Dark drop/rim silhouette
	draw_circle(pommel_c, 9.5, PAL["0"])
	draw_colored_polygon(grip_poly, PAL["0"])
	draw_polyline(PackedVector2Array([grip_poly[0], grip_poly[1], grip_poly[2], grip_poly[3], grip_poly[0]]), PAL["0"], 4.0, true)
	draw_colored_polygon(blade_poly, PAL["8"])
	var blade_ring := blade_poly.duplicate()
	blade_ring.append(blade_poly[0])
	draw_polyline(blade_ring, PAL["0"], 3.0, true)
	draw_colored_polygon(guard_poly, PAL["9"])
	var guard_ring := guard_poly.duplicate()
	guard_ring.append(guard_poly[0])
	draw_polyline(guard_ring, PAL["0"], 2.5, true)
	# Lit pommel + core gem + fuller ridge
	draw_circle(pommel_c, 7.0, PAL["9"])
	draw_circle(pommel_c, 4.5, PAL["8"])
	draw_circle(pommel_c, 2.2, PAL["c"])
	draw_line(Vector2(cx, 20.0), Vector2(cx, 54.0), PAL["8"], 4.0, true)
	draw_line(Vector2(cx - 2.0, 22.0), Vector2(cx - 2.0, 52.0), PAL["c"], 1.5, true)
	draw_line(Vector2(cx, 58.0), Vector2(cx, 91.0), PAL["7"], 2.2, true)
	draw_line(Vector2(cx - 3.0, 64.0), Vector2(cx - 1.5, 86.0), PAL["e"], 1.4, true)
	draw_circle(Vector2(cx, 58.0), 3.0, PAL["b"])
	draw_circle(Vector2(cx, 58.0), 1.4, PAL["c"])


func _draw_rule() -> void:
	var width := custom_minimum_size.x
	var diamond_w := 14.0
	var diamond_x := (width - diamond_w) * 0.5
	var gap := 8.0
	var left_break := diamond_x - gap
	var right_break := diamond_x + diamond_w + gap
	# 线头伸进铆钉底下，避免钉和线之间裂开一缝。
	# 余烬发丝压在锈底上，暗底里仍看得见，两端再收暗。
	_span(12.0, left_break, 8.0, PAL["c"])
	_span(right_break, width - 12.0, 8.0, PAL["c"])
	_span(64.0, left_break, 10.0, PAL["9"])
	_span(right_break, width - 64.0, 10.0, PAL["9"])
	_span(12.0, 80.0, 8.0, PAL["8"])
	_span(width - 80.0, width - 12.0, 8.0, PAL["8"])
	_rivet(11.0, 9.0)
	_rivet(width - 11.0, 9.0)
	_rivet(left_break - 3.0, 9.0)
	_rivet(right_break + 3.0, 9.0)
	_diamond(Vector2(width * 0.5, 9.0))


## 竖脊：锈线在左、压影在右，两端各一颗铆钉，中段一颗菱形铁花。
## 菜单每一行都从这道脊上"挂"出来，整列才不会散在半空中。
func _draw_spine() -> void:
	var height := custom_minimum_size.y
	var line_x := 8.0
	draw_rect(Rect2(line_x, 4.0, 2.0, height - 8.0), PAL["9"])
	draw_rect(Rect2(line_x + 2.0, 4.0, 2.0, height - 8.0), PAL["0"])
	draw_rect(Rect2(line_x, 4.0, 2.0, height * 0.35), PAL["8"])
	_rivet(line_x + 1.0, 3.0)
	_rivet(line_x + 1.0, height - 3.0)
	_diamond(Vector2(line_x + 1.0, height * 0.5))


func _draw_stub() -> void:
	var width := custom_minimum_size.x
	var line_x := 8.0 if rivet_on_left else 0.0
	var line_w := width - 8.0
	draw_rect(Rect2(line_x, 8.0, line_w, 2.0), PAL["9"])
	draw_rect(Rect2(line_x, 10.0, line_w, 2.0), PAL["7"])
	if rivet_on_left:
		draw_rect(Rect2(width - 28.0, 8.0, 28.0, 2.0), PAL["7"])
	else:
		draw_rect(Rect2(0.0, 8.0, 28.0, 2.0), PAL["7"])
	var rivet_x := 7.0 if rivet_on_left else width - 7.0
	_rivet(rivet_x, 9.0)


## 平滑锁链：椭圆形与竖向链环交替，顶部/底部带吊扣，颜色压暗到近背景的锈色。
func _draw_chain() -> void:
	var h: float = custom_minimum_size.y
	var w: float = custom_minimum_size.x
	var cx := w * 0.5
	var dark := PAL["7"]
	var lit := PAL["9"]
	var y := 4.0
	var i := 0
	while y < h - 8.0:
		if i % 2 == 0:
			var ring := PackedVector2Array([
				Vector2(cx - 2.6, y), Vector2(cx + 2.6, y),
				Vector2(cx + 2.6, y + 6.0), Vector2(cx - 2.6, y + 6.0),
				Vector2(cx - 2.6, y),
			])
			draw_polyline(ring, dark, 1.6, true)
			draw_line(Vector2(cx - 2.6, y + 5.5), Vector2(cx + 2.6, y + 5.5), lit, 1.4, true)
		else:
			draw_line(Vector2(cx, y - 1.5), Vector2(cx, y + 6.5), lit, 2.0, true)
			draw_line(Vector2(cx - 1.5, y + 2.5), Vector2(cx + 1.5, y + 2.5), dark, 1.4, true)
		y += 6.0
		i += 1
	# 吊扣：上端小铁板，下端收进竖脊铆钉的位置。
	draw_line(Vector2(-2.0, 1.0), Vector2(w + 2.0, 1.0), lit, 2.0, true)
	draw_circle(Vector2(cx, 4.0), 2.2, dark)
	draw_line(Vector2(-2.0, h - 5.0), Vector2(w + 2.0, h - 5.0), lit, 2.0, true)
	draw_circle(Vector2(cx, h - 8.0), 2.2, dark)


func _rivet(cx: float, cy: float) -> void:
	draw_circle(Vector2(cx, cy), 3.3, PAL["7"])
	draw_arc(Vector2(cx, cy), 2.5, -PI * 0.9, -PI * 0.1, 8, PAL["9"], 1.3, true)
	draw_circle(Vector2(cx - 0.6, cy - 0.6), 1.2, PAL["c"])


func _span(x0: float, x1: float, y: float, color: Color) -> void:
	if x1 <= x0:
		return
	draw_line(Vector2(x0, y + 1.0), Vector2(x1, y + 1.0), color, 2.0, true)


func _diamond(center: Vector2) -> void:
	var outer := PackedVector2Array([
		Vector2(center.x, center.y - 7.0), Vector2(center.x + 7.0, center.y),
		Vector2(center.x, center.y + 7.0), Vector2(center.x - 7.0, center.y),
	])
	var inner := PackedVector2Array([
		Vector2(center.x, center.y - 4.0), Vector2(center.x + 4.0, center.y),
		Vector2(center.x, center.y + 4.0), Vector2(center.x - 4.0, center.y),
	])
	draw_colored_polygon(outer, PAL["c"])
	draw_colored_polygon(inner, PAL["8"])
	draw_circle(center, 1.8, PAL["b"])
