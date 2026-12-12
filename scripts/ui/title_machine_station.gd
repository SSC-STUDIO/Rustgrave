class_name TitleMachineStation
extends Node2D
## 桥头机务台：系统菜单（设置 / 操作说明 / 离开锈墓）在活景里的实体。
##
## 两根立柱固定在桥面，横梁承托三组机件与铭牌。工作灯固定在铭牌后的立柱上。
## 文字和吊灯光标使用同一组世界锚点。

enum Kind { GEAR, MANUAL, VALVE }

const GLOW := "res://assets/title/glow.png"
const GEAR_SHEET := "res://assets/title/station_gear.png"
const VALVE_SHEET := "res://assets/title/station_valve.png"
const MOUNT_TEX := "res://assets/title/station_mount.png"
const NAMEPLATE_TEX := "res://assets/title/station_nameplate.png"
const GAUGE_TEX := "res://assets/title/station_gauge.png"
const BAY_TEX := "res://assets/title/station_bay.png"

const MANUAL_TEX := "res://assets/hd/title/station_manual.png"
const HOUSING_TEX := "res://assets/hd/env/authored/mega/fac_riveted_bulkhead.png"
const SCONCE_TEX := "res://assets/hd/env/authored/mega/fac_wall_sconce_hood.png"
const MOUNTS := [Vector2(18, 10), Vector2(18, 30), Vector2(18, 50)]
const MOUNT := 18.0
const BAY := 15.5
const NAME_RECT := Rect2(39, 0, 40, 11)
const PIPE_X := 33.0
const GAUGE_RECT := Rect2(PIPE_X - 4.5, 34.5, 10, 10)
const BASE_Y := 63.0
const ARCH := preload("res://assets/hd/title/terminal_arch.webp")
const PORTAL := Rect2(-46, BASE_Y - 82, 45, 82)
const THRESHOLD := Vector2(PORTAL.position.x + PORTAL.size.x * 0.5, BASE_Y)
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const LAMP_RECT := Rect2(32, -19, 27, 28.7)
const LAMP_POS := LAMP_RECT.position + LAMP_RECT.size * Vector2(0.31, 0.54)
const FRAME := 30.0
const CROP := 24.0

const IRON_DARK := Color("#171013")
const IRON := Color("#2E211D")
const IRON_LIGHT := Color("#4C382D")
const INK := Color("#080506")
const BRASS := Color("#6A4A28")
const BRASS_DARK := Color("#33230F")
const MOUNT_FACE := Color("#1C1416")
const MOUNT_RIM := Color("#4A3226")
const MOUNT_CAVITY := Color("#0F0A0C")

const MOUNT_IDLE := Color(0.86, 0.80, 0.74)
const MOUNT_LIT := Color(0.99, 0.90, 0.78)
const PLATE_IDLE := Color(0.76, 0.69, 0.60)
const PLATE_LIT := Color(0.90, 0.80, 0.66)
const PART_IDLE := Color(0.96, 0.88, 0.78)
const PART_LIT := Color(1.0, 0.96, 0.88)
const BAY_IDLE := Color(0.38, 0.34, 0.31)
const BAY_LIT := Color(0.60, 0.52, 0.44)
const GAUGE_TINT := Color(0.86, 0.81, 0.75)

const GEAR_IDLE := 0.0
const GEAR_LIT := 42.0
const VALVE_IDLE := 0.0
const VALVE_LIT := 18.0
const VALVE_SHUT := 150.0

var focus_kind := -1
var heat := 1.0
var lift := Color(1.0, 1.0, 1.0, 1.0)
var engaged := false
var progress := 0
var control_room_open := false
var control_room_mode: StringName = &""
var passage_open := false

var _t := 0.0
var _gear_angle := 0.0
var _valve_angle := 0.0
var _manual_t := 0.0
var _manual_sway := 0.0
var _gear_tex: Texture2D
var _valve_tex: Texture2D
var _mount_tex: Texture2D
var _nameplate_tex: Texture2D
var _gauge_tex: Texture2D
var _bay_tex: Texture2D
var _gear_region := Rect2()
var _valve_region := Rect2()
var _lamp: PointLight2D
var _manual_tex: Texture2D
var _sconce_tex: Texture2D
var _housing_tex: Texture2D
var _occluders: Array[LightOccluder2D] = []


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	_gear_tex = TitleSignboard.load_cached_tex(GEAR_SHEET)
	_valve_tex = TitleSignboard.load_cached_tex(VALVE_SHEET)
	_mount_tex = TitleSignboard.load_cached_tex(MOUNT_TEX)
	_nameplate_tex = TitleSignboard.load_cached_tex(NAMEPLATE_TEX)
	_manual_tex = TitleSignboard.load_cached_tex(MANUAL_TEX)
	_housing_tex = TitleSignboard.load_cached_tex(HOUSING_TEX)
	_sconce_tex = TitleSignboard.load_cached_tex(SCONCE_TEX)
	_gauge_tex = TitleSignboard.load_cached_tex(GAUGE_TEX)
	_bay_tex = TitleSignboard.load_cached_tex(BAY_TEX)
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
	var lit := focus_kind >= 0 or engaged or control_room_open
	var gear_lit := (focus_kind == Kind.GEAR or (control_room_open and control_room_mode != &"controls")) and not engaged
	var manual_lit := (focus_kind == Kind.MANUAL or (control_room_open and control_room_mode == &"controls")) and not engaged
	var valve_lit := focus_kind == Kind.VALVE and not engaged
	var gear_speed := GEAR_LIT * (1.35 if control_room_open else 1.0) if gear_lit else GEAR_IDLE
	var valve_speed := VALVE_SHUT if engaged else (VALVE_LIT if valve_lit else VALVE_IDLE)
	_gear_angle = fposmod(_gear_angle + gear_speed * step, 90.0)
	_valve_angle = fposmod(_valve_angle + valve_speed * step, 72.0)
	if manual_lit:
		_manual_t += step
		_manual_sway = sin(_manual_t * 2.4) * 0.9
	else:
		_manual_t = 0.0
		_manual_sway = move_toward(_manual_sway, 0.0, step * 4.0)
	_set_regions(int(_gear_angle / 90.0 * 16.0) % 16, int(_valve_angle / 72.0 * 16.0) % 16)
	if _occluders.size() >= 3:
		_occluders[0].rotation = deg_to_rad(_gear_angle)
		_occluders[2].rotation = deg_to_rad(_valve_angle)
	var hot := clampf(heat, 0.0, 1.2)
	if _lamp != null:
		var flick := 1.0 + 0.05 * sin(_t * 7.1) + 0.03 * sin(_t * 13.0)
		var boost := 1.20 if control_room_open else (1.12 if lit else 1.0)
		_lamp.energy = (0.72 + 0.10 * hot) * flick * boost * (0.35 if engaged else 1.0)
	queue_redraw()


func set_control_room(open_state: bool, mode: StringName = &"settings") -> void:
	var was_open := control_room_open
	control_room_open = open_state
	control_room_mode = mode if open_state else &""
	if open_state:
		focus_kind = Kind.MANUAL if mode == &"controls" else Kind.GEAR
	elif was_open:
		focus_kind = -1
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


## 吊灯聚焦卡座时的悬停点：挂在卡座左侧一灯身宽处，从侧面照亮机件，
## 而不是整盏灯压在它要照的那个按钮上。
func lamp_anchor(kind: int) -> Vector2:
	var c: Vector2 = MOUNTS[clampi(kind, 0, 2)]
	return global_position + Vector2(c.x - MOUNT * 0.5 - 8.0, c.y)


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
		shadow.texture = DensityTextures.load_texture(GLOW)
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		shadow.centered = true
		shadow.position = c + Vector2(1.5, 5.5)
		shadow.scale = Vector2(0.14, 0.08)
		shadow.modulate = Color(0.01, 0.008, 0.012, 0.55)
		shadow.show_behind_parent = true
		add_child(shadow)


func _build_lamp() -> void:
	_lamp = PointLight2D.new()
	_lamp.name = "ServiceLight"
	_lamp.texture = DensityTextures.load_texture(GLOW)
	_lamp.texture_scale = 68.0 / _lamp.texture.get_width()
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp.position = LAMP_POS
	_lamp.color = Color(1.0, 0.78, 0.52)
	_lamp.energy = 0.8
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


## 脚座跨在桥面的实心上缘。三根横梁托住机件背板和整块铭牌。
func _draw_mounting_frame() -> void:
	for x: float in [18.0, 56.0]:
		var top := -6.0 if x > PIPE_X else 1.0
		var width := 5.0
		draw_rect(Rect2(x - width * 0.5, top, width, BASE_Y - top), IRON_DARK)
		draw_rect(Rect2(x - width * 0.5, top, 0.9, BASE_Y - top), IRON_LIGHT)
		var foot := Rect2(x - 6, BASE_Y - 2, 12, 3)
		draw_rect(foot, IRON)
		draw_line(foot.position, Vector2(foot.end.x, foot.position.y), IRON_LIGHT, 1.0)
		for dx: float in [-4, 4]:
			draw_circle(Vector2(x + dx, BASE_Y - 2), 0.9, BRASS)
	if _housing_tex != null:
		draw_texture_rect(_housing_tex, Rect2(7, -1, 73, 60), false, Color(0.73, 0.74, 0.75))
	for c: Vector2 in MOUNTS:
		var bar := Rect2(c.x, c.y - 2.0, NAME_RECT.end.x - c.x - 2.0, 4.0)
		draw_rect(bar, IRON_DARK)
		draw_line(bar.position, Vector2(bar.end.x, bar.position.y), IRON_LIGHT, 0.75)
	# 信号灯嵌在上两块铭牌之间的立柱上。
	draw_rect(Rect2(50, 14, 12, 12), IRON_DARK)


func _draw() -> void:
	# The reverse of the control room arch. Its sill is part of the bridge deck.
	draw_texture_rect(ARCH, PORTAL, false, Color(1.5, 1.6, 1.65) if passage_open else Color.WHITE)
	if passage_open:
		var glow := FxParticles.soft_glow()
		draw_texture_rect(glow, Rect2(THRESHOLD - Vector2(15, 66), Vector2(30, 78)), false, Color(0.38, 0.75, 0.75, 0.56))
		draw_texture_rect(glow, Rect2(THRESHOLD - Vector2(27, 6), Vector2(54, 12)), false, Color(0.36, 0.65, 0.67, 0.5))
	_draw_mounting_frame()
	var warm := clampf(heat, 0.0, 1.2)
	if _sconce_tex != null:
		draw_texture_rect(_sconce_tex, LAMP_RECT, false, Color(0.62, 0.56, 0.48) if engaged else Color.WHITE)
	_draw_pipe()
	for i in 3:
		var c: Vector2 = MOUNTS[i]
		var r := Rect2(c - Vector2(MOUNT, MOUNT) * 0.5, Vector2(MOUNT, MOUNT))
		var mount_lit := focus_kind == i and not engaged
		if _mount_tex != null:
			var mount_tint := MOUNT_LIT if mount_lit else MOUNT_IDLE
			draw_texture_rect(_mount_tex, r, false, mount_tint)
			# 厚铜框的受光内沿（光从左上打来）：上/左一线暖铜，下沿压回阴影。
			draw_rect(Rect2(r.position.x + 2.0, r.position.y + 1.2, r.size.x - 4.0, 0.8),
					Color(0.86, 0.62, 0.32, 0.16 + 0.10 * warm))
			draw_rect(Rect2(r.position.x + 1.2, r.position.y + 2.0, 0.8, r.size.y - 4.0),
					Color(0.78, 0.54, 0.28, 0.10 + 0.08 * warm))
			draw_rect(Rect2(r.position.x + 2.0, r.end.y - 2.2, r.size.x - 4.0, 0.8),
					Color(0.02, 0.01, 0.01, 0.30))
		else:
			draw_rect(r, INK)
			draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), MOUNT_FACE)
			var rim := Color("#9A5A2C") if mount_lit else MOUNT_RIM
			draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), rim)
			draw_rect(Rect2(r.end.x - 2, r.position.y + 2, 1, r.size.y - 4), rim.darkened(0.3))
			draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 1), Color("#0A0608"))
			draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), MOUNT_CAVITY)
			draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 1)), INK)
			draw_rect(Rect2(r.position.x + 2, r.position.y + 2, r.size.x - 4, 1),
					Color(0.76, 0.52, 0.26, 0.12 + 0.10 * warm))
			for bolt in [Vector2(r.position.x + 1, r.position.y + 1),
					Vector2(r.end.x - 3, r.position.y + 1),
					Vector2(r.position.x + 1, r.end.y - 3),
					Vector2(r.end.x - 3, r.end.y - 3)]:
				draw_rect(Rect2(bolt, Vector2(2, 2)), IRON_DARK)
				draw_rect(Rect2(bolt, Vector2(1, 1)), Color("#7A5638") if mount_lit else IRON_LIGHT)
		# 铭牌槽：高精铸铜铭牌卡座，UI 刻字与铜牌同一实体（老版本：深棕面 + 上下亮边 + 四角铆钉）
		var name_y := c.y - NAME_RECT.size.y * 0.5
		var plate := Rect2(NAME_RECT.position.x, name_y, NAME_RECT.size.x, NAME_RECT.size.y)
		if _nameplate_tex != null:
			var plate_tint := PLATE_LIT if mount_lit else PLATE_IDLE
			draw_texture_rect(_nameplate_tex, plate, false, plate_tint)
		else:
			draw_rect(plate.grow(1.0), INK)
			draw_rect(plate, Color("#5A3A1E") if mount_lit else Color("#33230F"))
			draw_rect(Rect2(plate.position.x, name_y, plate.size.x, 1),
					Color("#C08A48") if mount_lit else BRASS)
			draw_rect(Rect2(plate.position.x, plate.end.y - 1, plate.size.x, 1), Color("#0E0A0C"))
			draw_rect(Rect2(plate.position.x + 1, name_y + 2, 1, 1), Color("#6E5236"))
			draw_rect(Rect2(plate.end.x - 2, name_y + 2, 1, 1), Color("#6E5236"))
			draw_rect(Rect2(plate.position.x + 1, plate.end.y - 3, 1, 1), Color("#6E5236"))
			draw_rect(Rect2(plate.end.x - 2, plate.end.y - 3, 1, 1), Color("#6E5236"))
	# 三件机件：常态压进暗卡面（旧铜/锈铁色），聚焦才被灯烤亮。
	var idle_tint := PART_IDLE
	var lit_tint := PART_LIT
	_draw_part(_gear_tex, _gear_region, 0, lit_tint if focus_kind == 0 else idle_tint)
	_draw_part(_valve_tex, _valve_region, 2, lit_tint if focus_kind == 2 else idle_tint)
	_draw_manual(MOUNTS[1])
	# 压力表：骑在蒸汽管上（操作说明与离开之间），读的就是这根管的压
	_draw_gauge(GAUGE_RECT)
	# 控制室信号排：卡座之间的墙面小面板，只在控制室/聚焦设置时克制地呼吸
	_draw_control_bay()


func _draw_pipe() -> void:
	var valve: Vector2 = MOUNTS[Kind.VALVE]
	var gauge_stem := GAUGE_RECT.get_center()
	# 从桥面套管经阀体供给压力表。阀杆的轴线穿过手轮轮毂。
	draw_line(Vector2(PIPE_X, BASE_Y), gauge_stem, IRON_DARK, 3.8)
	draw_line(Vector2(PIPE_X - 0.6, BASE_Y), gauge_stem - Vector2(0.6, 0), IRON_LIGHT, 1.0)
	draw_line(valve, Vector2(PIPE_X, valve.y), IRON, 3.4)
	draw_rect(Rect2(PIPE_X - 2.5, valve.y - 3, 5, 6), BRASS_DARK)
	for y: float in [valve.y - 3, valve.y + 3, BASE_Y - 1]:
		draw_rect(Rect2(PIPE_X - 3, y - 0.7, 6, 1.4), IRON_LIGHT)


func _draw_control_bay() -> void:
	# 嵌在两枚卡座之间墙面上的古董微光示波狭缝与三粒联动信号灯。
	# 常态几乎看不见（只留暗红余温），只有进控制室 / 聚焦设置时才克制地呼吸——
	# 老版本里这块面板一直很暗，不会先于铜牌字抢眼。
	var active := control_room_open or ((focus_kind == Kind.GEAR or focus_kind == Kind.MANUAL) and not engaged)
	var breath := 0.5 + 0.5 * sin(_t * 2.1)
	if _bay_tex != null:
		var bay := Rect2(47.0, 17.0, 18.0, 6.0)
		draw_texture_rect(_bay_tex, bay, false, BAY_LIT if active else BAY_IDLE)
		for idx in 3:
			var lx := bay.position.x + 4.0 + float(idx) * 5.0
			var ly := bay.position.y + 3.0
			var col := Color(0.28, 0.11, 0.07, 0.55)
			if active:
				var pulse := int(floor(_t * 2.2)) % 3 == idx
				if pulse:
					col = Color(0.80, 0.44, 0.16, 0.30 + 0.22 * breath)
				else:
					col = Color(0.52, 0.28, 0.12, 0.26)
			draw_circle(Vector2(lx, ly), 0.70, col)
		return
	var bay := Rect2(48.0, 16.5, 16.0, 7.0)
	draw_rect(bay, INK)
	draw_rect(Rect2(bay.position + Vector2(1, 1), bay.size - Vector2(2, 2)), MOUNT_CAVITY)
	draw_rect(Rect2(bay.position.x + 1, bay.position.y, bay.size.x - 2, 1), IRON)
	var slit := Rect2(bay.position.x + 2.0, bay.position.y + 2.0, 14.0, 1.0)
	draw_rect(slit, Color(0.16, 0.24, 0.17, 0.50) if active else Color(0.05, 0.05, 0.05, 0.90))
	for idx in 3:
		var lx := bay.position.x + 3.0 + float(idx) * 4.0
		var ly := bay.position.y + 4.0
		var col := Color(0.26, 0.10, 0.07, 0.50)
		if active:
			var pulse := int(floor(_t * 2.2)) % 3 == idx
			if pulse:
				col = Color(0.78, 0.42, 0.15, 0.30 + 0.20 * breath)
			else:
				col = Color(0.48, 0.26, 0.12, 0.24)
		draw_rect(Rect2(lx, ly, 2.0, 1.0), col)
	if active:
		var scan_x := slit.position.x + fmod(_t * 9.0, maxf(slit.size.x - 2.0, 1.0))
		draw_rect(Rect2(scan_x, slit.position.y, 2.0, 1.0), Color(0.30, 0.56, 0.32, 0.34))



func _draw_part(tex: Texture2D, region: Rect2, kind: int, tint: Color) -> void:
	if tex == null:
		return
	var c: Vector2 = MOUNTS[kind]
	draw_texture_rect_region(tex, Rect2(c - Vector2(BAY, BAY) * 0.5, Vector2(BAY, BAY)), region, tint)


func _draw_manual(center: Vector2) -> void:
	if _manual_tex == null:
		return
	var lit := (focus_kind == Kind.MANUAL or (control_room_open and control_room_mode == &"controls")) and not engaged
	var pin := center - Vector2(0, BAY * 0.46)
	draw_set_transform(pin, _manual_sway * 0.034)
	draw_texture_rect(_manual_tex, Rect2(-BAY * 0.5, -BAY * 0.04, BAY, BAY), false,
			Color.WHITE if lit else Color(0.86, 0.82, 0.75))
	draw_set_transform(Vector2.ZERO)


func _draw_gauge(rect: Rect2) -> void:
	var c := rect.position + rect.size * 0.5
	var t := 0.0 if engaged else clampf(float(progress) / 14.0, 0.0, 1.0)
	var jitter := 0.0 if engaged else sin(_t * 3.7) * 0.06 * clampf(heat, 0.0, 1.2)
	var a := lerpf(-2.2, -0.9, t) + jitter
	if _gauge_tex != null:
		draw_texture_rect(_gauge_tex, rect, false, GAUGE_TINT)
		var end := c + Vector2(cos(a), sin(a)) * 3.1
		draw_line(c, end, Color(0.96, 0.76, 0.38, 0.90), 0.75, true)
		draw_circle(c, 0.75, Color("#6A5038"))
		var pip_lit := not engaged and heat > 0.18
		var pip_col := Color(0.86, 0.44, 0.14, 0.72) if pip_lit else Color(0.22, 0.16, 0.14, 0.70)
		draw_circle(c + Vector2(0.0, 2.4), 0.65, pip_col)
		return
	# 圆角表壳（切掉四角像素），表座焊在管上
	draw_rect(Rect2(rect.position.x + 2, rect.position.y, rect.size.x - 4, rect.size.y), INK)
	draw_rect(Rect2(rect.position.x, rect.position.y + 2, rect.size.x, rect.size.y - 4), INK)
	draw_rect(Rect2(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, rect.size.y - 2), INK)
	var face := rect.grow(-2.0)
	draw_rect(face, Color("#15120F"))
	draw_rect(Rect2(face.position.x + 1, rect.position.y + 1, face.size.x - 2, 1), IRON_LIGHT)
	draw_rect(Rect2(face.position.x + 1, rect.end.y - 2, face.size.x - 2, 1), Color(0.62, 0.30, 0.10, 0.20))
	var end := c + Vector2(cos(a), sin(a)) * 3.5
	draw_line(c, end, Color(0.86, 0.62, 0.30, 0.85), 1.0, false)
	draw_rect(Rect2(c - Vector2(0.5, 0.5), Vector2(1, 1)), Color("#6A5440"))
	# 炉压指示灯：常态随炉温微亮，确认离开（engaged）或熄火时熄灭
	var pip_lit := not engaged and heat > 0.18
	var pip_col := Color(0.86, 0.42, 0.14, 0.72) if pip_lit else Color(0.22, 0.16, 0.16, 0.70)
	draw_rect(Rect2(face.end.x - 2.0, face.end.y - 2.0, 1.0, 1.0), pip_col)
