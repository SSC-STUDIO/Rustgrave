extends "res://scripts/ui/title_prop.gd"
## 两端藏在机房墙后的送剑链。小车沿水平轨道行进，短卸扣穿过剑柄的圆环。
## RUN 运剑，EMPTY 留下空吊具，STILL 将剑停在原位。

signal delivered(at: Vector2)

const MODE_RUN := 0
const MODE_EMPTY := 1
const MODE_STILL := 2

const HANGER_XS := [168.0, 354.0, 435.0]
const ANCHOR_Y := 10.0
const RAIL_Y := 134.0
const X_START := 44.0
const X_END := 475.0
const SWORD_COUNT := 3
const SPEED := 6.0
const HANG := 52.0
const SWORD_SCALE := 0.70
const STEEL := Color("#8A8F9A")
const STEEL_LIGHT := Color("#B9BEC8")
const STEEL_DARK := Color("#555B68")
const RAIL_RIM := Color("#62606A")
const RAIL_BODY := Color("#302D31")

var _mode := MODE_RUN
## 链的滚动量（像素）：所有剑与链节一起前进。
var _roll := 0.0
var _deliveries := 0
var _flash := 0.0
## 每把剑上一帧所在的路程，用来判断「刚刚过了进炉线」。
var _prev := PackedFloat32Array()
## 烘焙的剑身（tools/gen_title_props.py）；缺图时退回平涂几何。
var _blade_tex: Texture2D


func _setup() -> void:
	_blade_tex = DensityTextures.load_texture("res://assets/title/sword_blade.png")
	_prev.resize(SWORD_COUNT)
	for i in SWORD_COUNT:
		_prev[i] = sword_s(i)


func set_mode(new_mode: int) -> void:
	_mode = new_mode


func mode() -> int:
	return _mode


func speed() -> float:
	if _mode != MODE_RUN or heat < 0.06:
		return 0.0
	return SPEED * clampf(heat, 0.2, 1.3)


static func path_length() -> float:
	return X_END - X_START


static func point_at(s: float) -> Vector2:
	return Vector2(X_START + s, RAIL_Y)


## 第 i 把剑现在的路程。
func sword_s(i: int) -> float:
	var length := path_length()
	return fposmod(64.0 + _roll + float(i) * length / float(SWORD_COUNT), length)


func _step(dt: float) -> void:
	_flash = move_toward(_flash, 0.0, dt * 1.6)
	var v := speed()
	if v <= 0.0:
		return
	_roll += v * dt
	for i in SWORD_COUNT:
		var s := sword_s(i)
		if s < _prev[i]:
			_deliveries += 1
			_flash = 1.0
			delivered.emit(Vector2(X_END, RAIL_Y))
		_prev[i] = s


## All three sockets lie in opaque roof steel, outside the skylight.
func _draw_hangers(rail_y: float) -> void:
	for hx: float in HANGER_XS:
		draw_rect(Rect2(hx - 1.2, ANCHOR_Y, 2.4, rail_y - ANCHOR_Y), IRON_DARK)
		draw_line(Vector2(hx - 0.3, ANCHOR_Y), Vector2(hx - 0.3, rail_y), IRON, 0.8, true)
		draw_rect(Rect2(hx - 2.4, rail_y - 2.5, 4.8, 3.4), IRON)


func _draw() -> void:
	var rail_y := RAIL_Y - 3.0
	_draw_hangers(rail_y)
	draw_rect(Rect2(X_START - 6.0, rail_y - 1.6, path_length() + 12.0, 3.2), RAIL_BODY)
	draw_line(Vector2(X_START - 6.0, rail_y - 1.4), Vector2(X_END + 6.0, rail_y - 1.4), RAIL_RIM, 0.8, true)
	var link_x := X_START + fposmod(_roll, 6.0) - 6.0
	while link_x < X_END + 6.0:
		draw_line(Vector2(link_x, rail_y), Vector2(link_x + 2.4, rail_y), IRON, 0.8, true)
		link_x += 6.0
	for i in SWORD_COUNT:
		var hanger := point_at(sword_s(i))
		for dx: float in [-2.5, 2.5]:
			var axle := Vector2(hanger.x + dx, rail_y - 2.8)
			draw_circle(axle, 1.5, OUTLINE, true, -1.0, true)
			draw_circle(axle, 0.85, RAIL_RIM, true, -1.0, true)
		draw_line(hanger + Vector2(-2.5, -5.8), hanger, IRON_LIGHT, 1.1, true)
		draw_line(hanger + Vector2(2.5, -5.8), hanger, IRON, 1.1, true)
		var swing := 0.018 * sin(_roll * 0.32 + float(i)) * minf(speed() / SPEED, 1.0) * Settings.shake_scale
		draw_set_transform(hanger, swing)
		var pin := Vector2(0.0, 4.5)
		if _mode != MODE_EMPTY:
			if _blade_tex != null:
				var blade := Rect2(pin - Vector2(8.0, 1.7) * SWORD_SCALE, _blade_tex.get_size() * SWORD_SCALE)
				draw_texture_rect(_blade_tex, blade, false)
			else:
				draw_set_transform(hanger + pin.rotated(swing), swing, Vector2.ONE * SWORD_SCALE)
				_draw_sword_flat(0.0, 0.0, 1.0)
				draw_set_transform(hanger, swing)
		# The narrow U hangs from the carriage. Its lower pin passes through the pommel eye.
		draw_line(Vector2(-1.0, 0.0), pin + Vector2(-0.75, 0.0), IRON, 0.9, true)
		draw_line(Vector2(1.0, 0.0), pin + Vector2(0.75, 0.0), RAIL_RIM, 0.9, true)
		draw_line(pin + Vector2(-0.95, 0.0), pin + Vector2(0.95, 0.0), IRON_LIGHT, 0.9, true)
		draw_set_transform(Vector2.ZERO)


## 贴图缺失时的兜底：原来的平涂几何，保证素材丢失时剑仍然可见。
func _draw_sword_flat(x: float, y: float, alpha: float) -> void:
	draw_rect(Rect2(x - 1.0, y, 2.0, 5.0), _fade(IRON_LIGHT, alpha))
	draw_rect(Rect2(x - 5.0, y + 6.0, 10.0, HANG - 6.0), _fade(OUTLINE, alpha))
	draw_rect(Rect2(x - 2.0, y + 5.0, 4.0, 3.0), _fade(IRON_LIGHT, alpha))
	draw_rect(Rect2(x - 1.0, y + 8.0, 2.0, 8.0), _fade(IRON, alpha))
	draw_rect(Rect2(x - 8.0, y + 16.0, 16.0, 3.0), _fade(IRON_LIGHT, alpha))
	draw_rect(Rect2(x - 4.0, y + 19.0, 8.0, 36.0), _fade(STEEL, alpha))
	draw_rect(Rect2(x - 4.0, y + 19.0, 1.0, 36.0), _fade(STEEL_LIGHT, alpha))
	draw_rect(Rect2(x + 3.0, y + 19.0, 1.0, 36.0), _fade(STEEL_DARK, alpha))
	draw_rect(Rect2(x - 2.0, y + 55.0, 4.0, 3.0), _fade(STEEL, alpha))
	draw_rect(Rect2(x - 1.0, y + 58.0, 2.0, 2.0), _fade(STEEL_DARK, alpha))


static func _fade(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


func _draw_overlay() -> void:
	if _flash > 0.0:
		_glow_at(Vector2(X_END, RAIL_Y), 42.0, Color(1.0, 0.55, 0.2, 0.38 * _flash))


# --- 测试 / 工具用 ------------------------------------------------------------

func deliveries() -> int:
	return _deliveries


func roll() -> float:
	return _roll


func is_moving() -> bool:
	return speed() > 0.0


## 画出来的剑的数量（EMPTY = 0）。
func visible_swords() -> int:
	return 0 if _mode == MODE_EMPTY else SWORD_COUNT
