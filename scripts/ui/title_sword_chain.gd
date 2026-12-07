extends "res://scripts/ui/title_prop.gd"
## 送剑链：屋架下的一条传送链，挂着刻了名字的巨剑，缓缓送向炉口——把「炉约」画出来：
## 人死了，名字刻上剑，剑被一把一把送进炉里烧。
##
## 路线：从左侧沿导轨水平走到炉口上方（RAIL_Y），再顺着竖链垂下去，剑尖朝下，
## 一直垂到被右侧炉房的外墙挡住——就是「送进去了」。每把剑进炉时发 delivered
## （TitleWorld 在那里迸一簇火星、让炉光闪一下）。
##
## 三种模式（TitleWorld.prop_plan 按存档变体给）：
##   RUN    正常运转：三把剑等距挂在链上，速度随炉温（冷炉几乎不动）
##   EMPTY  还火结局：链还挂在那儿，剑一把不剩，也不再动（魂光升起来了，不需要再送）
##   STILL  熄火结局：剑还挂着，链停了，刻字是冷的
## 节点：本体（导轨 / 链 / 剑）+ Glow（进炉时的短促火光）= 2 个。

signal delivered(at: Vector2)

const MODE_RUN := 0
const MODE_EMPTY := 1
const MODE_STILL := 2

const HANGER_XS := [168.0, 354.0, 435.0]
const ANCHOR_Y := 10.0
const RAIL_Y := 109.0
const X_START := 200.0
## 竖链所在的 x：紧贴右侧炉房斜肩入料口（x=428），巨剑顺着轨滑下直入炉口，不压住右侧文案。
const X_END := 428.0
## 竖链垂到这里：降入右侧炉膛深口内被外墙挡住。
const DROP_END := 190.0
const SWORD_COUNT := 3
## 剑从导轨左端挂上链时，前 14 像素路程里淡入。
const FADE_IN := 14.0
## 链速（像素/秒，炉温 1.0）：缓缓地，一把剑走完全程要一分钟出头。
const SPEED := 6.0
const HANG := 52.0
const SWORD_SCALE := 0.72
const STEEL := Color("#8A8F9A")
const STEEL_LIGHT := Color("#B9BEC8")
const STEEL_DARK := Color("#555B68")
const WARM_ENGRAVING := Color("#92796B")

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


## 一圈的长度：水平段 + 竖直段。
static func path_length() -> float:
	return (X_END - X_START) + (DROP_END - RAIL_Y)


## 路程 s（0 = 导轨左端）→ 吊点的位置。
static func point_at(s: float) -> Vector2:
	var horizontal := X_END - X_START
	if s <= horizontal:
		return Vector2(X_START + s, RAIL_Y)
	return Vector2(X_END, RAIL_Y + (s - horizontal))


## 第 i 把剑现在的路程。
func sword_s(i: int) -> float:
	var length := path_length()
	return fposmod(_roll + float(i) * length / float(SWORD_COUNT), length)


func _step(dt: float) -> void:
	_flash = move_toward(_flash, 0.0, dt * 1.6)
	var v := speed()
	if v <= 0.0:
		return
	_roll += v * dt
	var gate := path_length() - 6.0
	for i in SWORD_COUNT:
		var s := sword_s(i)
		# s 从大值绕回小值 = 这把剑刚刚被「收走」；进炉线是 gate：上一帧在线前、这一帧在线后。
		if _prev[i] < gate and s >= gate:
			_deliveries += 1
			_flash = 1.0
			delivered.emit(Vector2(X_END, DROP_END - 8.0))
		_prev[i] = s


## All three sockets lie in opaque roof steel, outside the skylight.
func _draw_hangers(rail_y: float) -> void:
	for hx: float in HANGER_XS:
		draw_rect(Rect2(hx - 1.2, ANCHOR_Y, 2.4, rail_y - ANCHOR_Y), IRON_DARK)
		draw_line(Vector2(hx - 0.3, ANCHOR_Y), Vector2(hx - 0.3, rail_y), IRON, 0.8, true)
		draw_rect(Rect2(hx - 2.4, rail_y - 2.5, 4.8, 3.4), IRON)


func _draw() -> void:
	var horizontal := X_END - X_START
	# Beveled overhead steel rail & drop chute
	var rail_y := RAIL_Y - 3.0
	_draw_hangers(rail_y)
	draw_line(Vector2(HANGER_XS[0] - 4.0, rail_y), Vector2(X_END + 6.0, rail_y), IRON_DARK, 3.0, true)
	draw_line(Vector2(HANGER_XS[0] - 4.0, rail_y - 1.0), Vector2(X_END + 6.0, rail_y - 1.0), IRON_LIGHT, 0.8, true)
	draw_line(Vector2(X_END, RAIL_Y - 2.0), Vector2(X_END, DROP_END), IRON_DARK, 2.4, true)
	# Round machined iron pulley sheave + rim highlight + axle pin
	var sheave := Vector2(X_END, RAIL_Y - 2.5)
	draw_circle(sheave, 5.2, OUTLINE)
	draw_circle(sheave, 4.0, IRON)
	draw_arc(sheave, 3.6, -PI * 0.85, -PI * 0.15, 10, IRON_LIGHT, 0.9, true)
	draw_circle(sheave, 1.5, IRON_LIGHT)
	# Interlocking conveyor chain links along horizontal rail and vertical drop
	var offset := fposmod(_roll, 6.0)
	var s := -offset
	var length := path_length()
	var k := 0
	while s < length:
		if s >= 0.0:
			var at := point_at(s)
			var flat := s <= horizontal
			if flat:
				if k % 2 == 0:
					draw_line(Vector2(at.x - 1.4, at.y), Vector2(at.x + 1.4, at.y), IRON_LIGHT, 1.6, true)
				else:
					draw_line(Vector2(at.x - 1.1, at.y - 0.5), Vector2(at.x + 1.1, at.y - 0.5), IRON, 1.2, true)
			else:
				if k % 2 == 0:
					draw_line(Vector2(at.x, at.y - 1.4), Vector2(at.x, at.y + 1.4), IRON_LIGHT, 1.6, true)
				else:
					draw_line(Vector2(at.x - 0.5, at.y - 1.1), Vector2(at.x - 0.5, at.y + 1.1), IRON, 1.2, true)
		s += 3.0
		k += 1
	# Greatswords (EMPTY mode leaves sculpted hanging iron crane hooks)
	for i in SWORD_COUNT:
		var hook := point_at(sword_s(i))
		if _mode == MODE_EMPTY:
			draw_line(hook, hook + Vector2(0.0, 4.5), IRON_LIGHT, 1.3, true)
			draw_arc(hook + Vector2(0.0, 5.2), 1.8, 0.0, PI * 1.15, 8, IRON_LIGHT, 1.2, true)
			continue
		_draw_sword(hook, clampf(sword_s(i) / FADE_IN, 0.0, 1.0))


## 一把剑：吊环 → 柄 → 护手 → 刻着名字的剑身 → 剑尖（朝下）。
func _draw_sword(hook: Vector2, alpha: float) -> void:
	var engraving := STEEL_DARK.lerp(WARM_ENGRAVING, heat01()) if _mode == MODE_RUN else STEEL_DARK
	draw_set_transform(hook, 0.0, Vector2(SWORD_SCALE, SWORD_SCALE))
	if _blade_tex != null:
		draw_texture(_blade_tex, Vector2(-8.0, 0.0), Color(1.0, 1.0, 1.0, alpha))
	else:
		_draw_sword_flat(0.0, 0.0, alpha)
	var mark_color := _fade(engraving, alpha * 0.8)
	for mark_index in 4:
		var mark_y := 23.0 + 7.2 * float(mark_index)
		draw_line(Vector2(0.0, mark_y), Vector2(0.0, mark_y + 3.2), mark_color, 0.9, true)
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
		_glow_at(Vector2(X_END, DROP_END - 6.0), 42.0, Color(1.0, 0.55, 0.2, 0.38 * _flash))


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
