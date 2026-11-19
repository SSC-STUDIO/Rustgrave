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
## + Glow（坩埚口的光晕、弧上的亮边、落点的光团）= 2 个。

signal poured(at: Vector2)
signal splashed(at: Vector2)

enum Phase { LOAD, TO_POUR, TILT, POUR, UNTILT, TO_LOAD }

const RAIL_Y := 60.0
const RAIL_X0 := 96.0
const RAIL_X1 := 604.0
## 装料位在右侧塔后面（x>550 被 MassRight 挡住）。
const LOAD_X := 572.0
## 倒铁水的位置：骑士右侧（x≈326）、两盏吊灯之间，铁水柱从屋架一直落到熔河。
const POUR_X := 352.0
const RIVER_Y := 336.0
const PIVOT_Y := 77.0
const STREAM_Y0 := PIVOT_Y + 7.0
const STREAM_SPEED := 420.0
const SPLASH_EVERY := 0.55
## 烘焙的坩埚姿态帧（tools/gen_title_props.py）：5 帧、每帧 40px，吊点在帧内的 (20, 16)。
const CUP_FRAMES := 5
const CUP_FRAME := 40
const CUP_PIVOT := Vector2(20.0, 16.0)
const T_LOAD := 2.0
const T_TO_POUR := 7.0
const T_TILT := 1.2
const T_POUR := 3.4
const T_UNTILT := 1.0
const T_TO_LOAD := 8.0
## 开屏就停在倒铁水的位置：铁水柱正在落下，几秒内就能看见落点和火星。
const START_AT := 0.0
## 坩埚口朝上时的四个角（相对吊点）与铁水面；倾转时绕吊点转（整数化后画多边形）。
const CUP: Array[Vector2] = [Vector2(-11.0, -2.0), Vector2(11.0, -2.0), Vector2(8.0, 16.0), Vector2(-8.0, 16.0)]
const SURFACE: Array[Vector2] = [Vector2(-9.0, 0.0), Vector2(9.0, 0.0), Vector2(7.0, 5.0), Vector2(-7.0, 5.0)]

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


func _setup() -> void:
	_cup_tex = load("res://assets/title/crucible_tilt.png") as Texture2D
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
	return RIVER_Y - STREAM_Y0


## 铁水落到河面的位置（本节点坐标）。火星和落点光团都用它。
## 落点在吊点左侧的熔河上；弧身往右鼓，从口沿送出去再落回来。
const IMPACT_X := POUR_X - 6.0


func impact_point() -> Vector2:
	return Vector2(IMPACT_X, RIVER_Y)


## 倾倒时的口沿：坩埚绕吊点转了 90°，铁水从口沿出去，不是从吊点笔直掉下来。
const LIP_LOCAL := Vector2(5.0, 15.0)
## 中段只轻轻鼓一点：上一版弧太鼓，整根铁水读成一条斜着飘的亮线（用户反馈）。
const ARC_BULGE := 6.0


func lip_point() -> Vector2:
	var pivot := Vector2(POUR_X, PIVOT_Y)
	return (LIP_LOCAL.rotated(-PI * 0.5) + pivot).round()


## u = 0 在口沿，u = 1 在河面。先往外送出去，再加速落下，中段鼓出一道弧。
func stream_point(u: float) -> Vector2:
	var k := clampf(u, 0.0, 1.0)
	var lip := lip_point()
	var hit := impact_point()
	var bulge := sin(k * PI) * ARC_BULGE
	return Vector2(roundf(lerpf(lip.x, hit.x, k) + bulge), roundf(lerpf(lip.y, hit.y, k * k)))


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
	return roundf(sin(_t * 1.3)) if _moving() and speed() > 0.0 else 0.0


func _cup_points(pad: float, source: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pivot := Vector2(roundf(_x) + _swing(), PIVOT_Y)
	var angle := -_tilt * (PI * 0.5)
	for p in source:
		var q := Vector2(p.x + signf(p.x) * pad, p.y + (pad if p.y > 1.0 else -pad))
		out.append((q.rotated(angle) + pivot).round())
	return out


func _draw() -> void:
	var rail_w := RAIL_X1 - RAIL_X0
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 3.0), IRON_DARK)
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 1.0), IRON)
	var tie := RAIL_X0 + 12.0
	while tie < RAIL_X1:
		draw_rect(Rect2(tie, RAIL_Y - 4.0, 2.0, 3.0), IRON_DARK)
		tie += 44.0
	var x := roundf(_x)
	# 小车
	draw_rect(Rect2(x - 6.0, RAIL_Y - 3.0, 12.0, 7.0), OUTLINE)
	draw_rect(Rect2(x - 5.0, RAIL_Y - 2.0, 10.0, 5.0), IRON)
	draw_rect(Rect2(x - 5.0, RAIL_Y - 2.0, 10.0, 1.0), IRON_LIGHT)
	# 吊链：一环一环往下（整数像素，错开半格）
	var cx := x + _swing()
	for i in 4:
		draw_rect(Rect2(cx - 1.0 + float(i % 2), RAIL_Y + 4.0 + 3.0 * float(i), 2.0, 2.0), IRON_LIGHT)
	# 坩埚铁体：烘焙的五帧倾转姿态（tools/gen_title_props.py），按倾角取最近一帧，不旋转贴图。
	if _cup_tex != null:
		var frame := clampi(roundi(_tilt * float(CUP_FRAMES - 1)), 0, CUP_FRAMES - 1)
		var origin := Vector2(roundf(_x) + _swing(), PIVOT_Y) - CUP_PIVOT
		draw_texture_rect_region(_cup_tex, Rect2(origin, Vector2(CUP_FRAME, CUP_FRAME)),
				Rect2(float(frame * CUP_FRAME), 0.0, CUP_FRAME, CUP_FRAME))
	var hot := _pouring_enabled and heat01() > 0.1
	draw_colored_polygon(_cup_points(0.0, SURFACE), em(HOT) if hot else Color(0.30, 0.11, 0.09))
	_draw_stream()


## 白热 → 余烬 → 暗红，越靠近河面越冷、越细。
func _metal(u: float) -> Color:
	var k := clampf(u, 0.0, 1.0)
	var col := HOT_CORE
	if k < 0.22:
		col = HOT_CORE.lerp(HOT, k / 0.22)
	elif k < 0.62:
		col = HOT.lerp(HOT_DEEP, (k - 0.22) / 0.40)
	else:
		col = HOT_DEEP.lerp(Color(0.42, 0.08, 0.04), (k - 0.62) / 0.38)
	# 穿过近景桥带时压暗，铁水留在厅的深处，不切断骑士。
	return em(col)


func _stream_depth(y: float) -> float:
	if y > 228.0 and y < 286.0:
		return 0.32
	return 1.0


## 铁水是一道**粘稠的铁柱**，不是一根亮线：
##   暗红结壳外缘 → 橙红铁体（宽 3px 左右、随流缓慢起伏）→ 白热芯；
##   每隔十几像素鼓出一颗「铁珠」（结壳 + 亮芯），远看是一串往下坠的稠液；
##   柱身有很慢的横向摆动，越靠近河面越细、越冷。
func _draw_stream() -> void:
	if _stream_bot <= _stream_top:
		return
	var pts := stream_polyline(-1)
	if pts.size() < 2:
		return
	var n_segs := pts.size() - 1
	for i in n_segs:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var mid_y := (p0.y + p1.y) * 0.5
		var depth := _stream_depth(mid_y)
		var k := clampf(float(i) / float(n_segs), 0.0, 1.0)
		# 粘稠：柱身缓慢左右摆，粗细随高度起伏，越往河面越细。
		var wob := roundf(sin(p0.y * 0.045 + _t * 1.4) * 0.9)
		var width := (3.4 - 1.0 * k) + 0.8 * sin(p0.y * 0.11 - _t * 2.2)
		width = clampf(width, 2.0, 4.6)
		var a := Vector2(p0.x + wob, p0.y)
		var b := Vector2(p1.x + wob, p1.y)
		var crust := em(Color(HOT_DEEP.r * 0.7, HOT_DEEP.g * 0.7, HOT_DEEP.b * 0.7, 0.55 * depth))
		var body := em(HOT)
		body.a *= depth
		var core := em(HOT_CORE)
		core.a *= depth
		draw_line(a, b, crust, width + 2.0)
		draw_line(a, b, body, width)
		draw_line(a, b, core, 1.0)
		# 铁珠：粘稠液体往下坠时鼓出的节，结壳外沿 + 亮芯。
		if i % 14 == 7:
			var bx := roundf(p0.x + wob) - 2.0
			var by := roundf(p0.y) - 1.0
			var bead := em(Color(HOT_DEEP.r * 0.6, HOT_DEEP.g * 0.55, HOT_DEEP.b * 0.5, 0.7 * depth))
			draw_rect(Rect2(bx - 1.0, by - 1.0, 6.0, 4.0), bead)
			draw_rect(Rect2(bx, by, 4.0, 3.0), em(HOT) if depth >= 1.0 else bead)
			draw_rect(Rect2(bx + 1.0, by + 1.0, 2.0, 1.0), core)
	if _landed:
		_draw_splash(pts[pts.size() - 1])


func _draw_splash(at: Vector2) -> void:
	var step := int(_t * 12.0)
	var hit := impact_point()
	# 落点处的亮斑（核心白热 + 外圈橙色，短促脉冲）
	var spot_w := 4.0 + (2.0 if _splash_pulse > 0.3 else 0.0)
	var spot_h := 3.0 + (1.0 if _splash_pulse > 0.3 else 0.0)
	draw_rect(Rect2(at.x - spot_w * 0.5, at.y - spot_h * 0.5, spot_w, spot_h), em(HOT))
	draw_rect(Rect2(at.x - 1.0, at.y - 1.0, 2.0, 2.0), em(HOT_CORE))
	# 溅起的冠：朝上的半圈，根部白热、外沿转红。冠跟在铁水末端，涟漪留在河面。
	for k in 9:
		var ang := float(k) / 8.0 * PI
		var reach := 4.0 + float(step % 5) + float(k % 3)
		var px := roundf(at.x + cos(ang) * reach)
		var py := roundf(at.y - sin(ang) * reach * 0.85)
		var spark := HOT_CORE.lerp(HOT_DEEP, float(k) / 8.0)
		draw_rect(Rect2(px, py, 2.0, 2.0), em(spark))
	var ripple := 8.0 + float(step % 12) * 1.5
	draw_rect(Rect2(roundf(hit.x - ripple), hit.y, ripple * 2.0, 1.0), em(HOT))
	draw_rect(Rect2(roundf(hit.x - ripple * 1.35), hit.y + 3.0, ripple * 2.7, 1.0),
			em(Color(HOT_DEEP.r, HOT_DEEP.g, HOT_DEEP.b, 0.55)))
	# 汽：从落点往上飘的淡斑，整像素。
	for s in 4:
		var age := fmod(_t * 0.35 + float(s) * 0.27, 1.0)
		var sx := roundf(hit.x + sin(float(s) * 2.1 + _t) * 6.0)
		var sy := roundf(hit.y - 4.0 - age * 18.0)
		var steam := Color(0.75, 0.72, 0.68, (1.0 - age) * 0.28)
		draw_rect(Rect2(sx, sy, 2.0, 2.0), em(steam))
		draw_rect(Rect2(sx + 2.0, sy - 1.0, 1.0, 1.0), em(steam))


func _draw_overlay() -> void:
	var h := heat01()
	if not _pouring_enabled or h < 0.06:
		return
	var cup_center := Vector2(roundf(_x) + _swing(), PIVOT_Y + 6.0)
	_glow_at(cup_center, 44.0 + 18.0 * _tilt, Color(1.0, 0.55, 0.2, (0.28 + 0.22 * _tilt) * h))
	if _stream_bot > _stream_top:
		var span := stream_max()
		var u0 := _stream_top / span
		var u1 := _stream_bot / span
		for s in [0.2, 0.55, 0.85]:
			var p := stream_point(lerpf(u0, u1, s))
			_glow_at(p, 22.0, Color(1.0, 0.48, 0.14, 0.20 * h))
		_glow_at(stream_point(u0), 16.0, Color(1.0, 0.92, 0.7, 0.35 * h))
		if _landed:
			var flick := 0.8 + 0.2 * sin(_t * 31.0)
			_glow_at(impact_point() + Vector2(0.0, -2.0), 72.0, Color(1.0, 0.55, 0.18, 0.40 * h * flick))
			_glow_at(impact_point() + Vector2(0.0, -6.0), 22.0, Color(1.0, 0.95, 0.7, 0.28 * h * flick))
			if _splash_pulse > 0.01:
				_glow_at(impact_point() + Vector2(0.0, -2.0), 40.0 + 20.0 * _splash_pulse,
						Color(1.0, 0.92, 0.70, 0.50 * h * _splash_pulse))
		if _impact_flash > 0.01:
			_glow_at(impact_point(), 120.0 + 40.0 * _impact_flash,
					Color(1.0, 0.82, 0.45, 0.55 * h * _impact_flash))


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
