extends "res://scripts/ui/title_prop.gd"
## 吊运坩埚：沿屋架下的一条导轨往返；走到熔河上方停住、倾转、倒出一道铁水，落到河面溅火星。
##
## 画在远景（和光柱同一深度），导轨右端藏在右侧烟囱塔后面——坩埚是「从塔里取了铁水出来」的。
## 一轮约 22 秒（炉温 1.0 时）：装料 → 走向熔河 → 倾转 → 倒铁水 → 回正 → 走回去。
## 炉温低整体放慢；冷炉和熄火时停在装料端，不倒铁水、不发光。
##
## 铁水落到河面那一刻发 poured（TitleWorld 在那里溅火星、让炉光闪一下），倒的过程中
## 每 0.55 秒发一次 splashed（小簇火星）。铁水从倾倒后的口沿沿弧落下，不是从吊点
## 直着掉的一根柱子。节点：本体（导轨 / 小车 / 吊链 / 坩埚 / 铁水）
## 光色直接落在铁流和河面。

signal poured(at: Vector2)
signal splashed(at: Vector2)

enum Phase { LOAD, TO_POUR, TILT, POUR, UNTILT, TO_LOAD }

const RAIL_Y := 155.0
const RAIL_X0 := 40.0
const RAIL_X1 := 604.0
## 装料位在右侧塔后面（x>550 被 MassRight 挡住）。
const LOAD_X := 572.0
## 倒铁水的位置：主桁梁下方的中央天窗槽（左火盆 272 与骑士 326 之间的明河缺口）。
const POUR_X := 278.0
const RIVER_Y := 336.0
const PIVOT_Y := 184.5
const STREAM_SECTIONS := 32
const STREAM_SPEED := 420.0
const SPLASH_EVERY := 0.55
## 烘焙的坩埚姿态帧（5 帧、每帧 40px，中央耳轴吊点在帧内的 (20, 19.5)，倾角 0°..56°）。
const CUP_FRAMES := 5
const CUP_FRAME := 40
const CUP_PIVOT := Vector2(20.0, 19.5)
const MAX_TILT_RAD := deg_to_rad(56.0)
const T_LOAD := 2.0
const T_TO_POUR := 7.0
const T_TILT := 1.2
const T_POUR := 3.4
const T_UNTILT := 1.0
const T_TO_LOAD := 8.0
## 开屏就停在倒铁水的位置：铁水柱正在落下，几秒内就能看见落点和火星。
const START_AT := 0.0
var _phase: int = Phase.POUR
var _pt := START_AT
var _x := LOAD_X
var _tilt := 0.0
var _stream_top := 0.0
var _stream_bot := 0.0
var _landed := false
var _splash_t := 0.0
var _pours := 0
var _pouring_enabled := true
## 铁水刚落到河面时的一闪，自己熄掉。
var _impact_flash := 0.0
var _splash_pulse := 0.0
## 烘焙的坩埚姿态帧（缺图时为 null，_draw 不画铁体）。
var _cup_tex: Texture2D
var _stream_vertices := PackedVector2Array()
var _stream_colors := PackedColorArray()
var _stream_indices := PackedInt32Array()


func _init() -> void:
	has_glow = false
	_stream_vertices.resize(STREAM_SECTIONS * 3)
	_stream_colors.resize(STREAM_SECTIONS * 3)
	# Two adjoining strips share the bright ridge down the stream.
	for i in STREAM_SECTIONS - 1:
		var p := i * 3
		_stream_indices.append_array(PackedInt32Array([p, p + 1, p + 3, p + 1, p + 4, p + 3,
				p + 1, p + 2, p + 4, p + 2, p + 5, p + 4]))


func _setup() -> void:
	_cup_tex = DensityTextures.load_texture("res://assets/title/crucible_tilt.png")
	# 第一眼就是倾倒：坩埚已经翻过来，铁水柱从口沿往下长。不在这里发 poured，
	# 落到河面的那一帧才发，世界那边才会溅火星、让炉光闪一下。
	_phase = Phase.POUR
	_pt = 0.0
	_x = POUR_X
	_tilt = 1.0
	_stream_top = 0.0
	_stream_bot = 0.0
	_landed = false


func set_pouring_enabled(enabled: bool) -> void:
	if enabled == _pouring_enabled:
		return
	_pouring_enabled = enabled
	_go(Phase.POUR if enabled else Phase.LOAD)
	_x = POUR_X if enabled else LOAD_X
	_tilt = 1.0 if enabled else 0.0
	_stream_top = 0.0
	_stream_bot = 0.0
	_landed = false
	_splash_t = 0.0
	_impact_flash = 0.0
	_splash_pulse = 0.0
	_redraw()


## 1.0 = 标称速度；停炉或炉温 < 0.06 时为 0。
func speed() -> float:
	if not _pouring_enabled or heat < 0.06:
		return 0.0
	return clampf(heat, 0.25, 1.3)


func _duration(which: int) -> float:
	match which:
		Phase.LOAD:
			return T_LOAD
		Phase.TO_POUR:
			return T_TO_POUR
		Phase.TILT:
			return T_TILT
		Phase.POUR:
			return T_POUR
		Phase.UNTILT:
			return T_UNTILT
	return T_TO_LOAD


func _step(dt: float) -> void:
	if _impact_flash > 0.0:
		_impact_flash = maxf(0.0, _impact_flash - dt * 2.4)
	if _splash_pulse > 0.0:
		_splash_pulse = maxf(0.0, _splash_pulse - dt * 4.0)
	var sp := speed()
	if sp <= 0.0:
		return
	var d := dt * sp
	_pt += d
	var dur := _duration(_phase)
	var p := clampf(_pt / dur, 0.0, 1.0)
	match _phase:
		Phase.LOAD:
			_x = LOAD_X
		Phase.TO_POUR:
			_x = lerpf(LOAD_X, POUR_X, smooth(p))
		Phase.TILT:
			_x = POUR_X
			_tilt = p
		Phase.POUR:
			_tilt = 1.0
			_stream_bot = minf(_stream_bot + STREAM_SPEED * d, stream_max())
			if not _landed and _stream_bot >= stream_max():
				_landed = true
				_impact_flash = 1.0
				_splash_pulse = 1.0
				_pours += 1
				_splash_t = 0.0
				poured.emit(impact_point())
			elif _landed:
				_splash_t += d
				if _splash_t >= SPLASH_EVERY:
					_splash_t -= SPLASH_EVERY
					_splash_pulse = 1.0
					splashed.emit(impact_point())
		Phase.UNTILT:
			_tilt = 1.0 - p
			# 断流：铁水柱的上端离开坩埚口往下落。
			_stream_top = minf(_stream_top + STREAM_SPEED * d, _stream_bot)
		Phase.TO_LOAD:
			_x = lerpf(POUR_X, LOAD_X, smooth(p))
	if p >= 1.0:
		_go(_next_phase(_phase))


func _next_phase(which: int) -> int:
	return (which + 1) % Phase.size()


func _go(next: int) -> void:
	_phase = next
	_pt = 0.0
	match next:
		Phase.POUR:
			_stream_top = 0.0
			_stream_bot = 0.0
			_landed = false
			_splash_t = 0.0
		Phase.TO_LOAD:
			_tilt = 0.0
			_stream_top = 0.0
			_stream_bot = 0.0
			_landed = false


## 铁水柱的最大长度：从倾转后的坩埚口一直落到熔河面。
func stream_max() -> float:
	return RIVER_Y - lip_point().y


## 铁水落到河面的位置（本节点坐标），也是火星和水面反光的起点。
func impact_point() -> Vector2:
	return Vector2(lip_point().x + 8.0, RIVER_Y)


## 倾嘴朝右；56° 自然倾倒时口沿内侧相对中央耳轴的局部坐标。
const LIP_LOCAL := Vector2(11.15, -7.25)


func lip_point() -> Vector2:
	var pivot := Vector2(POUR_X, PIVOT_Y)
	return LIP_LOCAL.rotated(MAX_TILT_RAD) + pivot


## u = 0 在口沿，u = 1 在河面。先往外送出去，再加速落下，中段鼓出一道弧。
func stream_point(u: float) -> Vector2:
	var k := clampf(u, 0.0, 1.0)
	var lip := lip_point()
	var hit := impact_point()
	return Vector2(lerpf(lip.x, hit.x, k), lerpf(lip.y, hit.y, k * (0.2 + 0.8 * k)))


## 当前看得见的那一段铁水（测试读形状）。没有铁水时是空的。
func stream_polyline(steps: int = -1) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _stream_bot <= _stream_top:
		return out
	var span := stream_max()
	var u0 := _stream_top / span
	var u1 := _stream_bot / span
	var n: int
	if steps > 0:
		n = maxi(steps, 2)
	else:
		n = maxi(int(ceilf((u1 - u0) * 640.0)) + 1, 2)
	for i in n:
		var k := float(i) / float(n - 1)
		out.append(stream_point(lerpf(u0, u1, k)))
	return out


func _moving() -> bool:
	return _phase == Phase.TO_POUR or _phase == Phase.TO_LOAD


## 行走时吊着的坩埚在链上轻轻晃 ±1px。
func _swing() -> float:
	return sin(_t * 1.3) if _moving() and speed() > 0.0 else 0.0


func _draw() -> void:
	var rail_w := RAIL_X1 - RAIL_X0
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 3.0), IRON_DARK)
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 1.0), IRON)
	# Roof hangers bolt to the top flange, clear of the trolley underneath.
	for hanger_x: float in [168.0, 344.0, 520.0]:
		draw_line(Vector2(hanger_x, -32.0), Vector2(hanger_x, RAIL_Y - 1.0), IRON_DARK, 2.0)
		draw_rect(Rect2(hanger_x - 3.0, RAIL_Y - 3.0, 6.0, 2.0), IRON)
	var x := _x
	# 铸铁吊运小车（带左右滚轮、顶梁高光与承重吊耳）
	draw_rect(Rect2(x - 7.0, RAIL_Y - 4.0, 14.0, 8.0), OUTLINE)
	draw_rect(Rect2(x - 6.0, RAIL_Y - 3.0, 12.0, 6.0), IRON_DARK)
	draw_rect(Rect2(x - 5.5, RAIL_Y - 2.5, 11.0, 4.0), IRON)
	draw_rect(Rect2(x - 5.5, RAIL_Y - 2.5, 11.0, 1.0), IRON_LIGHT)
	for wx: float in [x - 3.8, x + 3.8]:
		draw_circle(Vector2(wx, RAIL_Y - 0.5), 1.9, OUTLINE, true, -1.0, true)
		draw_circle(Vector2(wx, RAIL_Y - 0.5), 1.2, IRON_LIGHT, true, -1.0, true)
		draw_circle(Vector2(wx, RAIL_Y - 0.5), 0.55, Color("#8C643C"), true, -1.0, true)
	# The atlas includes the center-trunnion bail; its top shackle eye sits at y = 4.1 in frame space.
	var pin := Vector2(x, RAIL_Y + 3.5)
	var origin := Vector2(x + _swing(), PIVOT_Y) - CUP_PIVOT
	var yoke := origin + Vector2(CUP_PIVOT.x, 4.1)
	# Forged twin-link suspension hanger connecting trolley clevis to shackle eye
	draw_line(pin, yoke, OUTLINE, 3.2, true)
	draw_line(pin, yoke, IRON_DARK, 2.0, true)
	draw_line(pin + Vector2(-0.4, 0.0), yoke + Vector2(-0.4, 0.0), IRON_LIGHT, 0.75, true)
	var mid_link := pin.lerp(yoke, 0.5)
	draw_circle(mid_link, 1.35, OUTLINE, true, -1.0, true)
	draw_circle(mid_link, 0.75, IRON_LIGHT, true, -1.0, true)
	_draw_stream()
	if _cup_tex != null:
		var frame := clampi(roundi(_tilt * float(CUP_FRAMES - 1)), 0, CUP_FRAMES - 1)
		draw_texture_rect_region(_cup_tex, Rect2(origin, Vector2(CUP_FRAME, CUP_FRAME)),
				Rect2(float(frame * CUP_FRAME), 0.0, CUP_FRAME, CUP_FRAME))
	# Seamless molten meniscus spilling over the tilted spout lip into the pour stream
	if _stream_bot > _stream_top and _stream_top < 3.0 and _tilt > 0.75:
		var lip := lip_point()
		var lip_neck := stream_point(0.03)
		FxParticles.draw_glow(self, lip, 6.5, _em_hot(Color(HOT.r, HOT.g * 0.78, HOT.b * 0.45, 0.42)))
		draw_line(lip + Vector2(-1.4, -1.0), lip_neck, _em_hot(HOT), 2.5, true)
		draw_line(lip + Vector2(-1.1, -0.8), lip_neck, _em_hot(HOT_CORE), 1.3, true)


## The metal is lit from within. Counter the canvas dimming only on its narrow
## gold core. Both bridges already draw over the stream, including during parallax.
func _em_hot(color: Color) -> Color:
	return Color(color.r * minf(lift.r, 1.52), color.g * minf(lift.g, 1.52),
			color.b * minf(lift.b, 1.28), color.a)


func _draw_stream() -> void:
	if _stream_bot <= _stream_top:
		return
	var strength := heat01()
	var span := stream_max()
	var highlight := _em_hot(HOT_CORE)
	var head := stream_point(_stream_top / span)
	var tail := stream_point(_stream_bot / span)
	# The haze shortens with the falling tail. Never leave light hanging at the spout.
	var height := tail.y - head.y
	var middle := head.lerp(tail, 0.5)
	draw_set_transform(middle, (tail - head).angle() - PI * 0.5)
	draw_texture_rect(FxParticles.soft_glow(), Rect2(-11, -height * 0.75, 22, height * 1.5),
			false, Color(1.0, 0.45, 0.12, 0.18 + 0.15 * strength))
	draw_set_transform(Vector2.ZERO)
	for i in STREAM_SECTIONS:
		var u := lerpf(_stream_top, _stream_bot, float(i) / float(STREAM_SECTIONS - 1)) / span
		var center := stream_point(u)
		var eddy := sin(center.y * 0.18 - _t * 7.5)
		center.x += 0.28 * sin(PI * u) * eddy
		var radius := lerpf(2.05, 1.15, sqrt(u)) + 0.10 * eddy
		var edge := _em_hot(HOT.lerp(HOT_DEEP, 0.35 + u * 0.55))
		var core := highlight.lerp(edge, 0.09 + u * 0.22 - 0.08 * strength + eddy * 0.06)
		var p := i * 3
		_stream_vertices[p] = center - Vector2.RIGHT * radius
		_stream_vertices[p + 1] = center - Vector2.RIGHT * radius * 0.22
		_stream_vertices[p + 2] = center + Vector2.RIGHT * radius
		_stream_colors[p] = edge
		_stream_colors[p + 1] = core
		_stream_colors[p + 2] = edge
	RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _stream_indices, _stream_vertices, _stream_colors)
	if _landed:
		_draw_splash(impact_point())


func _draw_splash(at: Vector2) -> void:
	var strength := heat01()
	var spread := 17.0 + 8.0 * strength + 3.0 * _splash_pulse
	var flare := 0.32 + 0.19 * strength + 0.24 * _impact_flash
	var glow := FxParticles.soft_glow()
	# A foreshortened reflection on the river and a much smaller, hot point of contact.
	var reach := spread * 2.7
	draw_texture_rect(glow, Rect2(at - Vector2(reach, 10.0), Vector2(reach * 2.0, 20.0)),
			false, _em_hot(Color(1.0, 0.42, 0.10, flare)))
	draw_texture_rect(glow, Rect2(at - Vector2(10, 3), Vector2(20, 6)), false, _em_hot(HOT_CORE))
	FxParticles.draw_glow(self, at, 14.0, _em_hot(Color(1.0, 0.72, 0.32, flare)))
	# Parabolic droplets elongate along their instantaneous velocity and cool in flight.
	for i in 18:
		var phase := fposmod(_t * (1.45 + 0.18 * (i % 3)) + 0.618 * i, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var dx := side * spread * (0.58 + 0.16 * (i % 7))
		var apex := (3.0 + 2.5 * (i % 6)) * (0.92 + strength * 0.32)
		var drop := at + Vector2(dx * phase, -4.0 * apex * phase * (1.0 - phase))
		var tangent := Vector2(dx, 4.0 * apex * (2.0 * phase - 1.0))
		var color := _em_hot(HOT_CORE.lerp(HOT, phase))
		color.a = 1.0 - smoothstep(0.5, 1.0, phase)
		draw_circle(drop, 0.32 + 0.26 * (1.0 - phase), color, true, -1.0, true)
		FxParticles.draw_glow(self, drop, 4.8, Color(color.r, color.g, color.b, color.a * 0.75))
		FxParticles.draw_spark(self, drop, tangent, 5.0 + 0.18 * tangent.length(), 3.4, color)


# --- 测试 / 工具用 ------------------------------------------------------------

func phase() -> int:
	return _phase


func is_pouring() -> bool:
	return _phase == Phase.POUR and _stream_bot > _stream_top


## 铁水已经落到河面了吗（POUR 阶段里）。
func has_landed() -> bool:
	return _landed


func pour_count() -> int:
	return _pours


func trolley_x() -> float:
	return _x


func tilt() -> float:
	return _tilt


func stream_length() -> float:
	return maxf(_stream_bot - _stream_top, 0.0)


## 立刻开始倾倒（跳到倒铁水的位置）；已经在倒就不动。
func force_pour() -> void:
	if not _pouring_enabled:
		return
	if _phase == Phase.LOAD or _phase == Phase.TO_POUR or _phase == Phase.TO_LOAD:
		_x = POUR_X
		_go(Phase.TILT)
