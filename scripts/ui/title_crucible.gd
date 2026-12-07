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

const RAIL_Y := 155.0
const RAIL_X0 := 40.0
const RAIL_X1 := 604.0
## 装料位在右侧塔后面（x>550 被 MassRight 挡住）。
const LOAD_X := 572.0
## 倒铁水的位置：主桁梁下方的中央天窗槽（左火盆 272 与骑士 326 之间的明河缺口）。
const POUR_X := 296.0
const RIVER_Y := 336.0
const PIVOT_Y := 183.0
const STREAM_SPEED := 420.0
const SPLASH_EVERY := 0.55
## 烘焙的坩埚姿态帧（5 帧、每帧 40px，吊点在帧内的 (20, 16)）。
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
## 坩埚口朝上时的四个角（相对吊点）与铁水面；倾转时顺时针绕吊点转 90°。
const CUP: Array[Vector2] = [Vector2(-9.8, -8.5), Vector2(9.2, -8.5), Vector2(7.6, 8.8), Vector2(-7.6, 8.8)]
const SURFACE: Array[Vector2] = [Vector2(-7.5, -7.0), Vector2(8.0, -7.0), Vector2(6.5, -2.5), Vector2(-6.5, -2.5)]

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


## 铁水落到河面的位置（本节点坐标）。火星和落点光团都用它。
func impact_point() -> Vector2:
	return Vector2(lip_point().x + 8.0, RIVER_Y)


## 倾嘴朝右；离开口沿的铁水保留少量水平速度。
const LIP_LOCAL := Vector2(12.5, -9.5)


func lip_point() -> Vector2:
	var pivot := Vector2(POUR_X, PIVOT_Y)
	return LIP_LOCAL.rotated(PI * 0.5) + pivot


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


func _cup_points(pad: float, source: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pivot := Vector2(_x + _swing(), PIVOT_Y)
	var angle := _tilt * (PI * 0.5)
	for p in source:
		var q := Vector2(p.x + signf(p.x) * pad, p.y + (pad if p.y > 1.0 else -pad))
		out.append(q.rotated(angle) + pivot)
	return out


func _draw() -> void:
	var rail_w := RAIL_X1 - RAIL_X0
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 3.0), IRON_DARK)
	draw_rect(Rect2(RAIL_X0, RAIL_Y - 1.0, rail_w, 1.0), IRON)
	# Roof hangers bolt to the top flange, clear of the trolley underneath.
	for hanger_x: float in [168.0, 344.0, 520.0]:
		draw_line(Vector2(hanger_x, -32.0), Vector2(hanger_x, RAIL_Y - 1.0), IRON_DARK, 2.0)
		draw_rect(Rect2(hanger_x - 3.0, RAIL_Y - 3.0, 6.0, 2.0), IRON)
	var x := _x
	# 小车
	draw_rect(Rect2(x - 6.0, RAIL_Y - 3.0, 12.0, 7.0), OUTLINE)
	draw_rect(Rect2(x - 5.0, RAIL_Y - 2.0, 10.0, 5.0), IRON)
	draw_rect(Rect2(x - 5.0, RAIL_Y - 2.0, 10.0, 1.0), IRON_LIGHT)
	# The atlas includes the yoke. Its top crossbar is two pixels below the frame edge.
	var pin := Vector2(x, RAIL_Y + 3.0)
	var origin := Vector2(x + _swing(), PIVOT_Y) - CUP_PIVOT
	var yoke := origin + Vector2(CUP_PIVOT.x, 2.0)
	draw_line(pin, yoke, IRON_DARK, 2.2, true)
	draw_line(pin, yoke, IRON_LIGHT, 0.8, true)
	if _cup_tex != null:
		var frame := clampi(roundi(_tilt * float(CUP_FRAMES - 1)), 0, CUP_FRAMES - 1)
		draw_texture_rect_region(_cup_tex, Rect2(origin, Vector2(CUP_FRAME, CUP_FRAME)),
				Rect2(float(frame * CUP_FRAME), 0.0, CUP_FRAME, CUP_FRAME))
	var hot := _pouring_enabled and heat01() > 0.1
	var pts := _cup_points(0.0, SURFACE)
	var center := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	if hot:
		FxParticles.draw_glow(self, center, 18.0, _em_hot(Color(HOT.r, HOT.g * 0.72, HOT.b, 0.42)))
		FxParticles.draw_glow(self, (pts[0] + pts[1]) * 0.5, 10.0, _em_hot(Color(HOT_CORE.r, HOT_CORE.g, HOT_CORE.b, 0.80)))
	else:
		draw_colored_polygon(pts, Color(0.18, 0.08, 0.07, 0.85))
	_draw_stream()


## 铁水是画面主光：颜色要饱和、只让核心轻轻过 bloom。基类 em() 为抵消 CanvasModulate
## 会把 G/B 放大得比 R 更多（冷厅 lift≈(1.43,1.49,1.33)），铁水会被推成一根白条、
## 整根柱子都在 bloom 里散开。这里对 lift 做上限、且 G/B 上限更低，保住橙金色。
func _em_hot(color: Color) -> Color:
	var m := Color(minf(lift.r, 1.22), minf(lift.g, 1.06), minf(lift.b, 0.90), 1.0)
	return Color(color.r * m.r, color.g * m.g, color.b * m.b, color.a)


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
	return _em_hot(col)


func _stream_depth(y: float) -> float:
	# 远景栈桥（y≈224..236）与近景主桥实体（y≈256..292）遮挡铁水柱，避免穿模亮线。
	if y > 224.0 and y < 236.0:
		return 0.18
	if y > 256.0 and y < 292.0:
		return 0.14
	return 1.0


## 铁水是一道**粘稠的铁柱**，色温随炉温（heat）真实变化：
##   冷炉（cold）仅留暗红冷却残流；旺炉（act2..act4 / keep）为耀眼白热熔铁瀑布并带炽热蒸气与火星冠。
func _draw_stream() -> void:
	if _stream_bot <= _stream_top:
		return
	var pts := stream_polyline(-1)
	if pts.size() < 2:
		return
	var h := clampf((heat - 0.10) / 0.55, 0.0, 1.35)
	var temp := clampf(0.18 + h * 0.95, 0.16, 1.35)
	var n_segs := pts.size() - 1
	for i in n_segs:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var mid_y := (p0.y + p1.y) * 0.5
		var depth := _stream_depth(mid_y)
		var k := clampf(float(i) / float(n_segs), 0.0, 1.0)
		var wob := sin(p0.y * 0.045 + _t * 1.6) * 0.9
		var width := (3.6 - 1.0 * k) + 0.85 * sin(p0.y * 0.11 - _t * 2.5)
		width = clampf(width, 2.0, 4.8) * (0.78 + 0.25 * minf(temp, 1.0))
		var a := Vector2(p0.x + wob, p0.y)
		var b := Vector2(p1.x + wob, p1.y)
		var cold_crust := Color(0.28, 0.06, 0.04)
		var crust_base := cold_crust.lerp(HOT_DEEP * 0.85, clampf(temp, 0.0, 1.0))
		var body_base := Color(0.54, 0.14, 0.06).lerp(HOT * 1.05, clampf(temp, 0.0, 1.0))
		var core_base := Color(0.82, 0.30, 0.12).lerp(HOT_CORE * 1.18, clampf(h, 0.0, 1.0))
		var crust := _em_hot(Color(crust_base.r, crust_base.g, crust_base.b, 0.58 * depth))
		var body := _em_hot(Color(body_base.r, body_base.g, body_base.b, (0.68 + 0.32 * minf(temp, 1.0)) * depth))
		var core := _em_hot(Color(core_base.r, core_base.g, core_base.b, (0.45 + 0.55 * minf(h, 1.0)) * depth))
		draw_line(a, b, crust, width + 2.2, true)
		draw_line(a, b, body, width, true)
		draw_line(a, b, core, 1.35, true)
		if i % 6 == 3 and depth > 0.3 and h > 0.15:
			var bx := p0.x + wob
			var by := p0.y
			var seg_vel := b - a
			FxParticles.draw_glow(self, Vector2(bx, by), 15.0 * depth * minf(temp, 1.2),
					_em_hot(Color(HOT.r, HOT.g * 0.82, HOT.b, 0.22 * depth * minf(h, 1.0))))
			FxParticles.draw_spark(self, Vector2(bx, by), seg_vel, 8.0, 2.8,
					_em_hot(Color(HOT_CORE.r, HOT_CORE.g, HOT_CORE.b, 0.62 * depth * minf(h, 1.0))))
	if _landed:
		_draw_splash(pts[pts.size() - 1])


func _draw_splash(at: Vector2) -> void:
	var h := clampf((heat - 0.10) / 0.55, 0.0, 1.35)
	var phase_t := _t * 14.0
	var hit := impact_point()
	var spot_d := (14.0 + 8.0 * minf(h, 1.2)) + (5.5 if _splash_pulse > 0.3 else 0.0)
	FxParticles.draw_glow(self, at, spot_d, _em_hot(Color(HOT.r, HOT.g * 0.85, HOT.b, (0.24 + 0.40 * minf(h, 1.0)))))
	if h > 0.12:
		FxParticles.draw_glow(self, at, spot_d * 0.52, _em_hot(Color(HOT_CORE.r * 1.1, HOT_CORE.g * 1.05, HOT_CORE.b, 0.62 * minf(h, 1.0))))
	# Erupting molten crown streaks radiating outward along parabolic arcs
	var rays := 11 if h > 0.3 else 5
	for k in rays:
		var ang := float(k) / float(maxi(rays - 1, 1)) * PI
		var reach := 4.5 + fmod(phase_t + float(k % 3) * 1.7, 8.5) * (0.55 + 0.55 * minf(h, 1.2))
		var dir := Vector2(cos(ang), -sin(ang) * 0.95)
		var p_tip := at + dir * reach
		var spark := HOT_CORE.lerp(HOT_DEEP, float(k) / float(maxi(rays - 1, 1)))
		spark.a = 0.40 + 0.60 * minf(h, 1.0)
		FxParticles.draw_spark(self, p_tip, dir, 5.5 + float(k % 2) * 2.4, 2.0, _em_hot(spark))
	var ripple := 8.0 + fmod(phase_t, 14.0) * 1.7
	FxParticles.draw_glow(self, hit, ripple * 2.5, _em_hot(Color(HOT.r, HOT.g * 0.65, HOT.b, 0.30 * (0.25 + 0.75 * minf(h, 1.0)))))
	# Billowing backlit foundry steam column rising above molten splash
	for s in 6:
		var age := fmod(_t * 0.38 + float(s) * 0.17, 1.0)
		var sx := hit.x + sin(float(s) * 2.3 + _t * 1.1) * (5.0 + age * 8.0)
		var sy := hit.y - 4.0 - age * 28.0
		var steam_tint := Color(0.68, 0.62, 0.60).lerp(Color(1.0, 0.62, 0.32), (1.0 - age) * 0.65 * minf(h, 1.0))
		steam_tint.a = sin(age * PI) * (0.22 + 0.24 * minf(h, 1.0))
		FxParticles.draw_glow(self, Vector2(sx, sy), 11.0 + age * 14.0, em(steam_tint))


func _draw_overlay() -> void:
	var h := heat01()
	if not _pouring_enabled or h < 0.06:
		return
	var cup_center := Vector2(_x + _swing(), PIVOT_Y + 6.0)
	_glow_at(cup_center, 30.0 + 12.0 * _tilt, Color(1.0, 0.57, 0.26, (0.12 + 0.13 * _tilt) * h))
	if _stream_bot > _stream_top:
		var lip_heat := h * (1.0 - smoothstep(0.0, 6.0, _stream_top))
		if lip_heat > 0.01:
			_glow_at(stream_point(0.0), 13.0, Color(1.0, 0.89, 0.67, 0.24 * lip_heat))
		if _landed:
			var flick := 0.92 + 0.08 * sin(_t * 8.4)
			_glow_at(impact_point() + Vector2(0.0, -2.0), 46.0, Color(1.0, 0.55, 0.22, 0.22 * h * flick))
			_glow_at(impact_point() + Vector2(0.0, -6.0), 16.0, Color(1.0, 0.92, 0.66, 0.17 * h * flick))
			if _splash_pulse > 0.01:
				_glow_at(impact_point() + Vector2(0.0, -2.0), 28.0 + 16.0 * _splash_pulse,
						Color(1.0, 0.92, 0.70, 0.32 * h * _splash_pulse))
		if _impact_flash > 0.01:
			_glow_at(impact_point(), 52.0 + 20.0 * _impact_flash,
					Color(1.0, 0.82, 0.45, 0.22 * h * _impact_flash))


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
