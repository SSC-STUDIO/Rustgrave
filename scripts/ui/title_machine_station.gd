class_name TitleMachineStation
extends Node2D
## 桥头机务台：系统菜单（设置 / 操作说明 / 离开锈墓）在活景里的实体。
##
## 不是一块盖住场景的大板：三枚小卡座直接铆在桥头机务块的立面和墩台上，各自带
## 支架、螺栓、铭牌槽；一根蒸汽管从阀座爬到既有的蒸汽嘴；一盏工作灯挂在桥栏上。
## 三件机件、灯、遮挡、接触阴影全在 TitleWorld 的 640x360 画布内，和炉厅共享
## 同一套 CanvasModulate / 点光 / 视差；UI 只负责投影在铭牌上的字。
##
## 世界坐标：整体 (160,248)-(240,328)，即设计层 (320,496)-(480,656)。
## 三个卡座中心 (178,270)/(178,294)/(178,318)。作为 MassLeft 的子节点挂载。

enum Kind { GEAR, MANUAL, VALVE }

const GLOW := "res://assets/title/glow.png"
const GEAR_SHEET := "res://assets/title/station_gear.png"
const VALVE_SHEET := "res://assets/title/station_valve.png"

## 卡座中心（局部，世界像素）。间距 24，正好对上标题三行。
const MOUNTS := [Vector2(18.0, 10.0), Vector2(18.0, 36.0), Vector2(18.0, 70.0)]
const MOUNT := 20.0
const BAY := 16.0
const NAME_RECT := Rect2(34.0, 0.0, 40.0, 10.0)
const GAUGE_RECT := Rect2(56.0, 46.0, 14.0, 14.0)
const FRAME := 30.0
const CROP := 24.0

const IRON_DARK := Color("#241C22")
const IRON := Color("#3C343C")
const IRON_LIGHT := Color("#6A5A5E")
const INK := Color("#0B0910")
const BRASS := Color("#6A5A42")
const BRASS_DARK := Color("#4A3A22")

const GEAR_IDLE := 5.0
const GEAR_LIT := 42.0
const VALVE_IDLE := 0.0
const VALVE_LIT := 18.0
const VALVE_SHUT := 150.0

var focus_kind := -1
var heat := 1.0
var lift := Color(1.0, 1.0, 1.0, 1.0)
var engaged := false
var progress := 0

var _t := 0.0
var _gear_angle := 0.0
var _valve_angle := 0.0
var _gear_tex: Texture2D
var _valve_tex: Texture2D
var _gear_region := Rect2()
var _valve_region := Rect2()
var _lamp: PointLight2D
var _lamp_glow: Sprite2D
var _occluders: Array[LightOccluder2D] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gear_tex = DensityTextures.load_texture(GEAR_SHEET)
	_valve_tex = DensityTextures.load_texture(VALVE_SHEET)
	_set_regions(0, 0)
	_build_shadows()
	_build_lamp()
	_build_occluders()
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	var step := maxf(delta, 0.0)
	_t += step
	var lit := focus_kind >= 0 or engaged
	var gear_speed := GEAR_LIT if lit else GEAR_IDLE
	var valve_speed := VALVE_LIT if lit else VALVE_IDLE
	if engaged:
		valve_speed = VALVE_SHUT
		gear_speed = 0.0
	_gear_angle = fposmod(_gear_angle + gear_speed * step, 90.0)
	_valve_angle = fposmod(_valve_angle + valve_speed * step, 72.0)
	_set_regions(int(_gear_angle / 90.0 * 16.0) % 16, int(_valve_angle / 72.0 * 16.0) % 16)
	if _occluders.size() >= 3:
		_occluders[0].rotation = deg_to_rad(_gear_angle)
		_occluders[2].rotation = deg_to_rad(_valve_angle)
	if _lamp != null:
		var flick := 1.0 + 0.06 * sin(_t * 7.1) + 0.03 * sin(_t * 13.0)
		var boost := 1.5 if lit else 1.0
		_lamp.energy = (2.6 + 0.5 * heat) * flick * boost * (0.25 if engaged else 1.0)
	if _lamp_glow != null:
		_lamp_glow.modulate.a = 0.30 + 0.10 * sin(_t * 3.0)
	queue_redraw()


func set_look(new_heat: float, new_lift: Color) -> void:
	heat = new_heat
	lift = new_lift


func set_focus(kind: int) -> void:
	focus_kind = kind


func engage() -> void:
	engaged = true


func apply_state(state: Dictionary) -> void:
	progress = int(state.get("lit", 0))
	queue_redraw()


## 部件中心的世界坐标（给 UI 投影与命中）。
func anchor(kind: int) -> Vector2:
	var c: Vector2 = MOUNTS[clampi(kind, 0, 2)]
	return global_position + c


## 铭牌中心的世界坐标（UI 文字投影到这块铜牌上）。
func name_anchor(kind: int) -> Vector2:
	var c: Vector2 = MOUNTS[clampi(kind, 0, 2)]
	return global_position + Vector2(NAME_RECT.position.x + NAME_RECT.size.x * 0.5, c.y)


## 三个卡座 + 铭牌槽的世界命中矩形。
func hit_rects() -> Array:
	var out: Array = []
	for i in 3:
		var c: Vector2 = MOUNTS[i]
		var name_rect := NAME_RECT
		name_rect.position.y = c.y - NAME_RECT.size.y * 0.5
		out.append({
			"kind": i,
			"part": Rect2(global_position + c - Vector2(MOUNT, MOUNT) * 0.5, Vector2(MOUNT, MOUNT)),
			"name": Rect2(global_position + name_rect.position, name_rect.size),
		})
	return out


func gear_frame() -> int:
	return int(_gear_angle / 90.0 * 16.0) % 16


func valve_frame() -> int:
	return int(_valve_angle / 72.0 * 16.0) % 16


func _set_regions(gear_frame: int, valve_frame: int) -> void:
	_gear_region = _region(gear_frame)
	_valve_region = _region(valve_frame)


func _region(frame: int) -> Rect2:
	var cols := 8
	var cx := frame % cols
	var cy := frame / cols
	var inset := (FRAME - CROP) * 0.5
	return Rect2(cx * FRAME + inset, cy * FRAME + inset, CROP, CROP)


func _build_shadows() -> void:
	for c in MOUNTS:
		var shadow := Sprite2D.new()
		shadow.name = "ContactShadow"
		shadow.texture = load(GLOW) as Texture2D
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		shadow.centered = true
		shadow.position = c + Vector2(3.0, 9.0)
		shadow.scale = Vector2(0.20, 0.10)
		shadow.modulate = Color(0.01, 0.008, 0.012, 0.55)
		shadow.show_behind_parent = true
		add_child(shadow)


func _build_lamp() -> void:
	var bracket := Polygon2D.new()
	bracket.name = "LampBracket"
	bracket.color = IRON_DARK
	bracket.polygon = PackedVector2Array([
		Vector2(6.0, -8.0), Vector2(14.0, -8.0), Vector2(14.0, 6.0), Vector2(6.0, 6.0),
	])
	add_child(bracket)
	_lamp_glow = Sprite2D.new()
	_lamp_glow.name = "LampGlow"
	_lamp_glow.texture = load(GLOW) as Texture2D
	_lamp_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp_glow.position = Vector2(-10.0, 42.0)
	_lamp_glow.scale = Vector2(0.34, 0.34)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamp_glow.material = mat
	_lamp_glow.modulate = Color(1.0, 0.66, 0.30, 0.30)
	add_child(_lamp_glow)
	_lamp = PointLight2D.new()
	_lamp.name = "ServiceLight"
	_lamp.texture = load(GLOW) as Texture2D
	_lamp.texture_scale = 120.0 * 2.0 / 128.0
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp.position = Vector2(-10.0, 42.0)
	_lamp.color = Color(1.0, 0.74, 0.48)
	_lamp.energy = 2.6
	_lamp.shadow_enabled = false
	_lamp.shadow_filter = PointLight2D.SHADOW_FILTER_NONE
	add_child(_lamp)


func _build_occluders() -> void:
	return
	for c in MOUNTS:
		var node := LightOccluder2D.new()
		node.name = "MountOccluder"
		node.position = c
		var poly := OccluderPolygon2D.new()
		var points := PackedVector2Array()
		for i in 12:
			var a := TAU * float(i) / 12.0
			points.append(Vector2(cos(a), sin(a)) * 8.0)
		poly.polygon = points
		node.occluder = poly
		add_child(node)
		_occluders.append(node)


func _draw() -> void:
	# 三枚卡座：直接铆在机务块立面 / 墩台上，各自一枚折边小法兰
	for i in 3:
		var c: Vector2 = MOUNTS[i]
		var r := Rect2(c - Vector2(MOUNT, MOUNT) * 0.5, Vector2(MOUNT, MOUNT))
		draw_rect(r, Color("#4A3E44"))
		draw_rect(r, Color("#8A7068"), false, 1.0)
		draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color("#2A2028"))
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 1)), INK)
		draw_rect(Rect2(r.position + Vector2(2, r.size.y - 3), Vector2(r.size.x - 4, 1)), Color("#3C343C"))
		for bolt in [Vector2(r.position.x + 1, r.position.y + 1),
				Vector2(r.end.x - 3, r.position.y + 1),
				Vector2(r.position.x + 1, r.end.y - 3),
				Vector2(r.end.x - 3, r.end.y - 3)]:
			draw_rect(Rect2(bolt, Vector2(2, 2)), IRON_LIGHT)
		# 铭牌槽：黄铜小条，UI 的字投影在上面
		var name_y := c.y - NAME_RECT.size.y * 0.5
		draw_rect(Rect2(NAME_RECT.position.x, name_y, NAME_RECT.size.x, NAME_RECT.size.y), BRASS_DARK)
		draw_rect(Rect2(NAME_RECT.position.x, name_y, NAME_RECT.size.x, 1), BRASS)
		draw_rect(Rect2(NAME_RECT.position.x, name_y + NAME_RECT.size.y - 1, NAME_RECT.size.x, 1), Color("#120C10"))
		draw_rect(Rect2(NAME_RECT.position.x + 2, name_y + 2, 1, 1), Color("#8A7050"))
		draw_rect(Rect2(NAME_RECT.end.x - 3, name_y + 2, 1, 1), Color("#8A7050"))
	# 蒸汽管：从阀座爬到既有蒸汽嘴（世界 189..199 / 248..259）
	draw_rect(Rect2(33, -10, 3, 76), IRON_DARK)
	draw_rect(Rect2(33, -10, 1, 76), IRON)
	draw_rect(Rect2(35, -10, 1, 76), Color("#120C12"))
	draw_rect(Rect2(31, -11, 7, 2), IRON)
	draw_rect(Rect2(31, -11, 7, 1), IRON_LIGHT)
	draw_rect(Rect2(31, 64, 7, 2), IRON)
	# 工作灯：从板左缘伸出的鹅颈灯，灯头在 (-10,42)
	draw_rect(Rect2(0, 40, 12, 2), IRON)
	draw_rect(Rect2(0, 40, 12, 1), IRON_LIGHT)
	draw_rect(Rect2(-12, 36, 6, 12), IRON_DARK)
	draw_rect(Rect2(-12, 36, 6, 1), IRON_LIGHT)
	draw_rect(Rect2(-11, 39, 4, 6), Color(1.0, 0.74, 0.38, 0.9))
	draw_rect(Rect2(-10, 41, 2, 3), Color(1.0, 0.94, 0.76, 0.95))
	# 三件机件
	_draw_part(_gear_tex, _gear_region, 0, Color(1.0, 0.80, 0.55) if focus_kind == 0 else Color.WHITE)
	_draw_part(_valve_tex, _valve_region, 2, Color(1.0, 0.80, 0.55) if focus_kind == 2 else Color.WHITE)
	_draw_manual(MOUNTS[1])
	# 压力表（板右下，避开三块铭牌）
	_draw_gauge(GAUGE_RECT)



func _draw_part(tex: Texture2D, region: Rect2, kind: int, tint: Color) -> void:
	if tex == null:
		return
	var c: Vector2 = MOUNTS[kind]
	draw_texture_rect_region(tex, Rect2(c - Vector2(BAY, BAY) * 0.5, Vector2(BAY, BAY)), region, tint)


func _draw_manual(center: Vector2) -> void:
	var sway := roundf(sin(_t * 1.3) * 0.8)
	var x := center.x - 7.0 + sway
	var y := center.y - 7.0
	draw_rect(Rect2(x + 5, y - 2, 4, 2), IRON)
	draw_rect(Rect2(x + 6, y, 2, 2), IRON_DARK)
	draw_rect(Rect2(x, y + 2, 14, 12), INK)
	draw_rect(Rect2(x + 1, y + 3, 12, 10), Color("#2A201B"))
	draw_rect(Rect2(x + 1, y + 3, 12, 1), Color("#4A3A2E"))
	draw_rect(Rect2(x + 3, y + 5, 8, 1), Color("#6A5A42"))
	draw_rect(Rect2(x + 3, y + 7, 8, 1), Color("#6A5A42"))
	draw_rect(Rect2(x + 3, y + 9, 5, 1), Color("#6A5A42"))
	draw_rect(Rect2(x + 11, y + 10, 2, 2), Color("#8B4513"))


func _draw_gauge(rect: Rect2) -> void:
	var c := rect.position + rect.size * 0.5
	draw_rect(rect, INK)
	draw_rect(Rect2(rect.position + Vector2(1, 1), rect.size - Vector2(2, 2)), Color("#171821"))
	draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), IRON_LIGHT)
	var t := clampf(float(progress) / 14.0, 0.0, 1.0)
	var a := lerpf(-2.2, -0.9, t)
	var end := c + Vector2(cos(a), sin(a)) * 4.5
	draw_line(c, end.round(), Color(0.86, 0.62, 0.30, 0.95), 1.0)
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color("#8A7050"))
