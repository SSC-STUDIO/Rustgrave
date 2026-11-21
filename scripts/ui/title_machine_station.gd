class_name TitleMachineStation
extends Node2D
## 桥头机务台：系统菜单（设置 / 操作说明 / 离开锈墓）在活景里的实体。
##
## 不是一块盖住场景的大板：三枚小卡座直接铆在桥头机务块的立面和墩台上，各自带
## 支架、螺栓、铭牌槽；三条锚臂接到一根竖向蒸汽管上，管顶弯进机务块立面，管上
## 骑一只压力表；一盏工作灯从板左缘伸出。
## 三件机件、灯、遮挡、接触阴影全在 TitleWorld 的 640x360 画布内，和炉厅共享
## 同一套 CanvasModulate / 点光 / 视差；UI 只负责投影在铭牌上的字。
##
## 原点：ServiceBoard 在 MassLeft 内 (176,258)，即世界 (160,250)。
## 三个卡座中心世界 (178,260)/(178,286)/(178,320)。作为 MassLeft 的子节点挂载。

enum Kind { GEAR, MANUAL, VALVE }

const GLOW := "res://assets/title/glow.png"
const GEAR_SHEET := "res://assets/title/station_gear.png"
const VALVE_SHEET := "res://assets/title/station_valve.png"
const MOUNT_TEX := "res://assets/title/station_mount.png"
const NAMEPLATE_TEX := "res://assets/title/station_nameplate.png"
const MANUAL_TEX := "res://assets/title/station_manual.png"
const GAUGE_TEX := "res://assets/title/station_gauge.png"
const BAY_TEX := "res://assets/title/station_bay.png"

## 卡座中心（局部，世界像素）。前两枚在机务块立面上（间距 26 = 菜单行高），
## 阀轮下移一档落在墩台上，避开桥面主梁。
const MOUNTS := [Vector2(18.0, 10.0), Vector2(18.0, 36.0), Vector2(18.0, 70.0)]
const MOUNT := 20.0
const BAY := 16.0
## 铭牌从蒸汽管右侧 2px 起，不再被管子压住左缘；右缘停在桥栏之前。
const NAME_RECT := Rect2(38.0, 0.0, 36.0, 10.0)
## 压力表骑在蒸汽管上，位于「操作说明」与「离开锈墓」两块铭牌之间。
const GAUGE_RECT := Rect2(29.0, 48.0, 11.0, 11.0)
const PIPE_X := 33.0
const FRAME := 30.0
const CROP := 24.0

## 色阶对齐 mass_left 钢板的暗部（暖黑）。整块机务台紧挨工作灯，2D 光是乘性的：
## 底色每亮一档，受光后就会跳成一块浅粉灰贴片，所以这里刻意压得很暗；真正的亮度
## 交给下面那层加法暖斑，而不是把贴图本身提亮。
const IRON_DARK := Color("#171013")
const IRON := Color("#2E211D")
const IRON_LIGHT := Color("#4C382D")
const INK := Color("#080506")
const BRASS := Color("#6A4A28")
const BRASS_DARK := Color("#33230F")
const MOUNT_FACE := Color("#1C1416")
const MOUNT_RIM := Color("#4A3226")
const MOUNT_CAVITY := Color("#0F0A0C")

## 工作灯（第 9 盏 PointLight2D）与它铺在整块机务台上的加法暖斑。
## 老版本里这盏灯把台面铁板、三块铜牌与桥面接触面一起烤暖；只照亮三枚卡座是不对的。
const LAMP_POS := Vector2(-10.0, 42.0)
## 点光池半径：回到老版本量级（120 世界像素），只做「灯附近」的局部池；
## 整块台面的可读性靠点光 + 材质近灯亮边，不靠一张盖住桥面的加法膜。
const LAMP_POOL_RADIUS := 120.0
## 加法暖斑：中心落在灯头与「操作说明」卡座之间（老图最亮处），向右/上衰减。
const WASH_POS := Vector2(4.0, 33.0)
const WASH_RADIUS := Vector2(100.0, 68.0)
const WASH_ALPHA := 0.016
const WASH_COLOR := Color(1.0, 0.68, 0.36)
## 灯窗（老图里那颗小黄方窗）：一小格暖光，靠加法光晕散开；灯头本身压暗。
const LAMP_WINDOW := Color(0.36, 0.26, 0.12)

## 旧铜铁件：暗卡面 + 暖铁边。受光后升起暖棕，而不是白贴片。
const MOUNT_IDLE := Color(0.74, 0.60, 0.50)
const MOUNT_LIT := Color(0.92, 0.75, 0.56)
const PLATE_IDLE := Color(0.68, 0.55, 0.43)
const PLATE_LIT := Color(0.90, 0.73, 0.50)
const PART_IDLE := Color(0.95, 0.64, 0.36)
const PART_LIT := Color(1.0, 0.76, 0.46)
## 检修手册：HD 纸面本身是浅色的，必须压成深棕卡面 + 锈橙刻线，否则读成发光贴纸。
const MANUAL_IDLE := Color(0.49, 0.26, 0.16)
const MANUAL_LIT := Color(0.62, 0.35, 0.21)
const BAY_IDLE := Color(0.38, 0.34, 0.31)
const BAY_LIT := Color(0.60, 0.52, 0.44)
const GAUGE_TINT := Color(0.60, 0.52, 0.45)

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
var control_room_open := false
var control_room_mode: StringName = &""

var _t := 0.0
var _gear_angle := 0.0
var _valve_angle := 0.0
var _gear_tex: Texture2D
var _valve_tex: Texture2D
var _mount_tex: Texture2D
var _nameplate_tex: Texture2D
var _manual_tex: Texture2D
var _gauge_tex: Texture2D
var _bay_tex: Texture2D
var _gear_region := Rect2()
var _valve_region := Rect2()
var _lamp: PointLight2D
var _lamp_glow: Sprite2D
## 落在整块机务台上的加法暖斑（不是点光：预算 9 盏已满）。随炉温/聚焦提亮。
var _lamp_wash: Sprite2D
var _pool_tex: GradientTexture2D
var _occluders: Array[LightOccluder2D] = []


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	_gear_tex = TitleSignboard.load_cached_tex(GEAR_SHEET)
	_valve_tex = TitleSignboard.load_cached_tex(VALVE_SHEET)
	_mount_tex = TitleSignboard.load_cached_tex(MOUNT_TEX)
	_nameplate_tex = TitleSignboard.load_cached_tex(NAMEPLATE_TEX)
	_manual_tex = TitleSignboard.load_cached_tex(MANUAL_TEX)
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
	var gear_speed := GEAR_LIT * (1.35 if control_room_open else 1.0) if lit else GEAR_IDLE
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
	var hot := clampf(heat, 0.0, 1.2)
	if _lamp != null:
		var flick := 1.0 + 0.05 * sin(_t * 7.1) + 0.03 * sin(_t * 13.0)
		var boost := 1.20 if control_room_open else (1.12 if lit else 1.0)
		_lamp.energy = (1.35 + 0.15 * hot) * flick * boost * (0.5 if engaged else 1.0)
	if _lamp_glow != null:
		var glow_base := 0.34 if control_room_open else 0.22
		_lamp_glow.modulate = Color(1.0, 0.68, 0.34, glow_base + 0.06 * sin(_t * 3.0))
	if _lamp_wash != null:
		var wash_boost := 1.20 if control_room_open else (1.10 if lit else 1.0)
		# 不乘 1/环境色：加法层就是灯附近的局部池，不能因为 ambient 变暗而被放大
		# （否则 snuff 态反而最亮）。亮度随炉温一起收：heat=0 时接近熄灭。
		var wash_a := WASH_ALPHA * (0.55 + 0.45 * clampf(heat, 0.0, 1.0)) * wash_boost
		wash_a *= 0.45 if engaged else 1.0
		wash_a *= 1.0 + 0.03 * sin(_t * 2.3)
		_lamp_wash.modulate = Color(WASH_COLOR.r, WASH_COLOR.g, WASH_COLOR.b, wash_a)
	queue_redraw()


func set_control_room(open_state: bool, mode: StringName = &"settings") -> void:
	control_room_open = open_state
	control_room_mode = mode if open_state else &""
	if open_state:
		focus_kind = Kind.MANUAL if mode == &"controls" else Kind.GEAR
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
		shadow.position = c + Vector2(3.0, 9.0)
		shadow.scale = Vector2(0.20, 0.10)
		shadow.modulate = Color(0.01, 0.008, 0.012, 0.55)
		shadow.show_behind_parent = true
		add_child(shadow)


## 加法暖斑（ServiceWash）用的径向渐变：中心亮、到边缘很快收掉。
## 只做灯头附近的小池，不拿一层大膜盖住整条桥面；点光仍用原版 glow.png。
func _make_pool_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.52, 0.72, 0.88, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.70),
		Color(1.0, 1.0, 1.0, 0.38),
		Color(1.0, 1.0, 1.0, 0.16),
		Color(1.0, 1.0, 1.0, 0.05),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _build_lamp() -> void:
	_pool_tex = _make_pool_texture()
	# 灯头周围一圈扩散光（加法）：小、柔；不是一颗悬在板上的亮球。
	_lamp_glow = Sprite2D.new()
	_lamp_glow.name = "LampGlow"
	_lamp_glow.texture = DensityTextures.load_texture(GLOW)
	_lamp_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp_glow.position = LAMP_POS
	_lamp_glow.scale = Vector2(0.30, 0.30)
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamp_glow.material = glow_mat
	_lamp_glow.modulate = Color(1.0, 0.70, 0.38, 0.22)
	add_child(_lamp_glow)
	# 灯头附近的局部暖斑：只补一点点「灯附近的受光面」，不是盖住桥面的常亮暖雾。
	# ADD 混合、很低 α；不乘 1/ambient，亮度随炉温一起收（snuff 不能反而最亮）。
	_lamp_wash = Sprite2D.new()
	_lamp_wash.name = "ServiceWash"
	_lamp_wash.texture = _pool_tex
	_lamp_wash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp_wash.position = WASH_POS
	_lamp_wash.scale = Vector2(WASH_RADIUS.x * 2.0 / 256.0, WASH_RADIUS.y * 2.0 / 256.0)
	var wash_mat := CanvasItemMaterial.new()
	wash_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamp_wash.material = wash_mat
	_lamp_wash.modulate = Color(WASH_COLOR.r, WASH_COLOR.g, WASH_COLOR.b, WASH_ALPHA)
	add_child(_lamp_wash)
	# 第 9 盏点光：回到老版本量级的局部光池（120 世界像素、glow.png 陡峭衰减）；
	# 能量 1.35+0.15*heat，只把灯附近铁板/铜牌烤暖，不再把整块台面冲亮。
	_lamp = PointLight2D.new()
	_lamp.name = "ServiceLight"
	_lamp.texture = DensityTextures.load_texture(GLOW)
	_lamp.texture_scale = LAMP_POOL_RADIUS * 2.0 / 128.0
	_lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_lamp.position = LAMP_POS
	_lamp.color = Color(1.0, 0.78, 0.52)
	_lamp.energy = 1.4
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
	var warm := clampf(heat, 0.0, 1.2)
	# 蒸汽管（先画，卡座与铭牌压在它上面）：顶端弯头钻进机务块立面，下端接到阀轮锚臂
	_draw_pipe()
	# 三枚卡座：直接铆在机务块立面 / 墩台上，各自一枚折边小法兰。
	# 老版本是"暗铜/锈铁厚边框 + 深棕卡面"；工作灯照过来才升起暖棕，不是自己发亮的贴纸。
	for i in 3:
		var c: Vector2 = MOUNTS[i]
		var r := Rect2(c - Vector2(MOUNT, MOUNT) * 0.5, Vector2(MOUNT, MOUNT))
		var mount_lit := focus_kind == i and not engaged
		# 与蒸汽管相连的锚臂：卡座不是浮在墙上的贴片
		draw_rect(Rect2(r.end.x, c.y - 1.2, PIPE_X - r.end.x + 1.0, 2.4), IRON_DARK)
		draw_rect(Rect2(r.end.x, c.y - 1.0, PIPE_X - r.end.x + 1.0, 0.8), BRASS_DARK)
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
		draw_rect(Rect2(PIPE_X + 2.0, c.y - 1.0, plate.position.x - PIPE_X - 2.0, 2.0), IRON_DARK)
		if _nameplate_tex != null:
			var plate_tint := PLATE_LIT if mount_lit else PLATE_IDLE
			draw_texture_rect(_nameplate_tex, plate, false, plate_tint)
			draw_rect(Rect2(plate.position.x + 1.0, plate.position.y + 0.6,
					plate.size.x - 2.0, 0.7), Color(0.92, 0.72, 0.42, 0.20 + 0.14 * warm))
			draw_rect(Rect2(plate.position.x + 1.0, plate.end.y - 1.1,
					plate.size.x - 2.0, 0.7), Color(0.05, 0.03, 0.02, 0.42))
			for corner in [Vector2(plate.position.x + 1.2, plate.position.y + 1.2),
					Vector2(plate.end.x - 2.2, plate.position.y + 1.2),
					Vector2(plate.position.x + 1.2, plate.end.y - 2.2),
					Vector2(plate.end.x - 2.2, plate.end.y - 2.2)]:
				draw_rect(Rect2(corner, Vector2(1.0, 1.0)), Color(0.90, 0.70, 0.42, 0.38))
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
	# 工作灯：从板左缘伸出的鹅颈灯，灯头在 LAMP_POS。点光就在灯头上，受光倍率最高：
	# 灯罩/外壳用暗铁色，只有一小格灯窗是暖的——它是"照着台面"的灯，不是悬在板上的亮球。
	draw_rect(Rect2(-6, 40, 14, 2), IRON)
	draw_rect(Rect2(-6, 40, 14, 1), IRON_LIGHT)
	draw_rect(Rect2(-12, 36, 6, 12), INK)
	draw_rect(Rect2(-13, 36, 8, 1), IRON)
	draw_rect(Rect2(-13, 47, 8, 1), IRON)
	draw_rect(Rect2(-11, 38, 4, 8), Color(0.20, 0.12, 0.05))
	draw_rect(Rect2(-11, 41, 4, 1), INK)
	draw_rect(Rect2(-10, 39, 2, 5), Color(0.34, 0.23, 0.10))
	draw_rect(Rect2(-10, 41, 2, 2), LAMP_WINDOW)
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
	var top := -14.0
	# 承重立柱与蒸汽管贯通向下直到画面底缘桥台基座，彻底消除机务台下端悬空在熔岩深渊上空的问题。
	var bottom := 118.0
	# 左侧铆接墙面承重背梁（紧贴 MassLeft 机房立面）与下方斜撑角铁
	draw_rect(Rect2(-2.0, -10.0, 6.0, bottom + 10.0), INK)
	draw_rect(Rect2(-1.0, -10.0, 4.0, bottom + 10.0), IRON_DARK)
	draw_rect(Rect2(0.0, -10.0, 1.5, bottom + 10.0), IRON_LIGHT)
	# 斜向角撑把三个卡座与右侧蒸汽管稳固锚进左侧墩台
	draw_line(Vector2(2.0, MOUNTS[2].y + 22.0), Vector2(PIPE_X + 1.5, MOUNTS[2].y + 4.0), INK, 4.2, true)
	draw_line(Vector2(2.0, MOUNTS[2].y + 22.0), Vector2(PIPE_X + 1.5, MOUNTS[2].y + 4.0), IRON, 2.4, true)
	draw_line(Vector2(2.0, MOUNTS[2].y + 21.2), Vector2(PIPE_X + 1.5, MOUNTS[2].y + 3.2), IRON_LIGHT, 0.8, true)
	# 竖向蒸汽主干管（上弯入机务块立面，下贯通落入桥头墩座）
	draw_rect(Rect2(PIPE_X - 0.5, top, 4.0, bottom - top), INK)
	draw_rect(Rect2(PIPE_X, top, 3.0, bottom - top), IRON_DARK)
	draw_rect(Rect2(PIPE_X + 0.5, top, 1.1, bottom - top), IRON_LIGHT)
	# 顶部弯头 → 向左钻进机务块立面，带一枚法兰
	draw_rect(Rect2(PIPE_X - 35.0, top - 3.0, 38.0, 3.5), IRON_DARK)
	draw_rect(Rect2(PIPE_X - 35.0, top - 3.0, 38.0, 1.0), IRON_LIGHT)
	draw_rect(Rect2(PIPE_X - 37.0, top - 6.0, 3.0, 9.0), IRON)
	draw_rect(Rect2(PIPE_X - 37.0, top - 6.0, 1.0, 9.0), IRON_LIGHT)
	# 底部与每个卡座对应的高压管箍法兰
	for c in MOUNTS:
		draw_rect(Rect2(PIPE_X - 1.5, c.y - 2.5, 6.0, 5.0), IRON_DARK)
		draw_rect(Rect2(PIPE_X - 1.5, c.y - 2.5, 6.0, 1.2), IRON_LIGHT)
		draw_circle(Vector2(PIPE_X + 1.5, c.y), 0.9, BRASS)
	draw_rect(Rect2(PIPE_X - 3.0, MOUNTS[2].y + 16.0, 9.0, 3.0), IRON)
	draw_rect(Rect2(PIPE_X - 3.0, MOUNTS[2].y + 16.0, 9.0, 1.0), IRON_LIGHT)


func _draw_control_bay() -> void:
	# 嵌在两枚卡座之间墙面上的古董微光示波狭缝与三粒联动信号灯。
	# 常态几乎看不见（只留暗红余温），只有进控制室 / 聚焦设置时才克制地呼吸——
	# 老版本里这块面板一直很暗，不会先于铜牌字抢眼。
	var active := control_room_open or ((focus_kind == Kind.GEAR or focus_kind == Kind.MANUAL) and not engaged)
	var breath := 0.5 + 0.5 * sin(_t * 2.1)
	if _bay_tex != null:
		var bay := Rect2(9.0, 49.0, 18.0, 6.0)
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
	var bay := Rect2(10.0, 49.0, 16.0, 7.0)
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
	var lit := focus_kind == 1 and not engaged
	var sway := sin(_t * (2.4 if lit else 1.3)) * (0.9 if lit else 0.55)
	if _manual_tex != null:
		var rect := Rect2(center - Vector2(BAY, BAY) * 0.5 + Vector2(sway, 0.0), Vector2(BAY, BAY))
		# HD 纸面本身是浅色的：压成深棕卡面，再刻三道锈橙刻线 + 一粒指示灯。
		# 老版本这里读的是"挂在机器上的旧检修手册"，不是一张发亮的白纸。
		draw_texture_rect(_manual_tex, rect, false, MANUAL_LIT if lit else MANUAL_IDLE)
		var line_col := Color(0.88, 0.46, 0.18, 0.50 if lit else 0.34)
		var line_x := rect.position.x + 3.2
		var line_y := rect.position.y + 7.6
		draw_rect(Rect2(line_x, line_y, 7.4, 0.8), line_col)
		draw_rect(Rect2(line_x, line_y + 2.2, 7.4, 0.8), line_col)
		draw_rect(Rect2(line_x, line_y + 4.4, 4.4, 0.8), line_col)
		draw_rect(Rect2(rect.end.x - 4.4, rect.end.y - 4.4, 1.6, 1.6),
				Color(0.92, 0.44, 0.12, 0.58 if lit else 0.40))
		return
	var x := center.x - 7.0 + sway
	var y := center.y - 7.0
	draw_rect(Rect2(x + 5, y - 2, 4, 2), IRON)
	draw_rect(Rect2(x + 6, y, 2, 2), IRON_DARK)
	draw_rect(Rect2(x, y + 2, 14, 12), INK)
	draw_rect(Rect2(x + 1, y + 3, 12, 10), Color("#3D261A") if lit else Color("#1E1612"))
	draw_rect(Rect2(x + 1, y + 3, 12, 1), Color("#7A4E32") if lit else Color("#34261E"))
	var line_col := Color("#D08A3C") if lit else Color("#6A4A2A")
	draw_rect(Rect2(x + 3, y + 5, 8, 1), line_col)
	draw_rect(Rect2(x + 3, y + 7, 8, 1), line_col)
	draw_rect(Rect2(x + 3, y + 9, 5, 1), line_col)
	draw_rect(Rect2(x + 11, y + 10, 2, 2), Color("#C86A1C") if lit else Color("#4A2810"))


func _draw_gauge(rect: Rect2) -> void:
	var c := rect.position + rect.size * 0.5
	var t := 0.0 if engaged else clampf(float(progress) / 14.0, 0.0, 1.0)
	var jitter := 0.0 if engaged else sin(_t * 3.7) * 0.06 * clampf(heat, 0.0, 1.2)
	var a := lerpf(-2.2, -0.9, t) + jitter
	if _gauge_tex != null:
		draw_texture_rect(_gauge_tex, rect, false, GAUGE_TINT)
		var end := c + Vector2(cos(a), sin(a)) * 3.1
		draw_line(c, end, Color(0.92, 0.66, 0.30, 0.82), 0.75, true)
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
