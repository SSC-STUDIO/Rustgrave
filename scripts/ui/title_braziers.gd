extends "res://scripts/ui/title_prop.gd"
## 桥头两座火盆：独立铁盆图 + 连根逐帧火舌 + 稀疏飞火与加色光晕。
## 随进度点亮：
##   没通关任何一章 / 熄火结局 = 两盆都是冷的（炉膛压暗，只有炭里一点将熄的红）；
##   通关第一章起点第一座，第七章起点第二座，亮度随幕次递增；
##   还火结局两盆稳稳地亮着；守炉结局两盆最亮（火舌更高、光晕更大）。
## boost 是菜单聚焦「余烬竞技场」时的一次加亮（0..1，由 TitleWorld 衰减）：
## 亮着的盆更旺，冷盆也会跳起一点火。
##
## 火舌以原创16帧像素轮廓表现，普通混合保留橙红外缘。另有定长飞火池：粒子从炉口升起，
## 受浮力加速、被侧风（bridge 大厅里朝炉口的穿堂风 + 周期阵风）推着走，一边上升
## 一边从白热核心冷成锈红，最后散成几粒随风飘的烟。阵风过境时两盆火会一起歪。
##
## 摆在 TitleWorld 的 Stage 上、桥面之后、近侧栏杆（BridgeFront）之后。左侧机房
## mass_left 画到世界 x=240，视差深度 1 时指针还能再把它往右推 9px，所以火盆左缘
## 要留在 x≥256。骑士站在 x=326，两盆分立骑士两侧：左盆 272 躲开机房视差线，右盆 426 在骑士右侧。
## 节点：本体（两个炉膛 + 烟）+ Glow（飞火与光晕）+ RootedFlames = 3个。

const FURNACE := "res://assets/title/brazier_furnace.png"
const FireStrip := preload("res://scripts/fx/connected_fire_strip.gd")
const FIRE_CRADLE_SHADER := """shader_type canvas_item;
render_mode unshaded, blend_mix;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 cell = vec2(fract(UV.x * 16.0), UV.y);
	float dx = (cell.x - 0.5) / 0.22;
	float cut = 0.916 - 0.068 * dx * dx;
	float cradle = smoothstep(cut, cut - 0.055, cell.y);
	COLOR = vec4(c.rgb, c.a * cradle);
}
"""
const FIRE_SHADER_PATH := "res://assets/shaders/title_brazier_fire.gdshader"
static var _fire_shader: Shader
var _fire_mat: ShaderMaterial
## gh_furnace 是 32×96 的整座炉子（烟囱 + 炉膛 + 底座）：火盆只要下面 36 行。
const REGION_Y := 60.0
const REGION_H := 36.0
## 炉膛里那团火的底边在这 36 行里的 y（落在炭盆中心，不盖住前金属盆沿）。
const FLAME_AT := 10.0
const FEET_Y := 266.0
const XS: Array[float] = [272.0, 400.0]
const DEAD := Color(0.30, 0.28, 0.32)
## 铁盆本身不发光：亮着时只到 1.2 左右，允许过 bloom 的是上方的火舌芯，不是金属盆。
const LIT := Color(1.10, 0.96, 0.82)

## 每盆火焰的粒子数上限。发射速率按点亮程度调，池子是定长的。
const POOL := 26
## 穿堂风：基础风 + 快慢两层起伏 + 周期阵风（正 = 朝炉口方向吹）。
const WIND_BASE := 7.0
const WIND_SWAY := 5.0
const WIND_GUST := 20.0

var boost := 0.0

var _levels: Array[float] = [0.0, 0.0]
var _body: Texture2D
## 粒子池：两盆共用一段定长数组（下标 = 盆 * POOL + 槽位）。
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _age := PackedFloat32Array()
var _span := PackedFloat32Array()
var _emit: Array[float] = [0.0, 0.0]
var _rng := 0x2545F491
var _wind := 0.0
var _fire: FireStrip


func _setup() -> void:
	_body = DensityTextures.load_texture(FURNACE)
	var n := POOL * XS.size()
	_px.resize(n)
	_py.resize(n)
	_vx.resize(n)
	_vy.resize(n)
	_age.resize(n)
	_span.resize(n)
	# 全部置死（age >= span = 不在场）。
	_span.fill(0.0)
	_age.fill(1.0)
	_fire = FireStrip.new()
	_fire.name = "RootedFlames"
	_fire.size_scale = 0.85
	_fire.origins = PackedVector2Array([Vector2(XS[0] - 0.125, flame_base_y()),
			Vector2(XS[1] - 0.125, flame_base_y())])
	_fire.levels = PackedFloat32Array([0.0, 0.0])
	_fire.offsets = PackedFloat32Array([0.0, 0.43])
	if _fire_shader == null:
		if ResourceLoader.exists(FIRE_SHADER_PATH):
			_fire_shader = load(FIRE_SHADER_PATH) as Shader
		else:
			_fire_shader = Shader.new()
			_fire_shader.code = FIRE_CRADLE_SHADER
	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = _fire_shader
	_fire.material = _fire_mat
	add_child(_fire)


func set_levels(first: float, second: float) -> void:
	_levels[0] = first
	_levels[1] = second


## 现在这座盆的有效亮度（含加亮）。0 = 没火。
func level_of(index: int) -> float:
	var base := _levels[index]
	return maxf(base * (1.0 + boost * 0.8), boost * 0.35)


func flame_base_y() -> float:
	return FEET_Y - REGION_H + FLAME_AT


## 确定性伪随机（异或移位）：截图 / 测试两轮跑出同一条火焰。
func _rand() -> float:
	_rng ^= _rng << 13
	_rng ^= _rng >> 17
	_rng ^= _rng << 5
	_rng &= 0x7FFFFFFF
	if _rng == 0:
		_rng = 0x2545F491
	return float(_rng % 10000) / 10000.0


## 侧风（px/s²）：常年的穿堂风 + 两层起伏，阵风每 ~30 秒压过来一阵。
func _wind_at(t: float) -> float:
	var sway := WIND_BASE + WIND_SWAY * sin(t * 0.37) + 2.5 * sin(t * 1.13 + 1.7)
	var gust := pow(maxf(0.0, sin(t * 0.21 + 1.3)), 6.0) * WIND_GUST
	return sway + gust


func _step(dt: float) -> void:
	_wind = _wind_at(_t)
	for i in XS.size():
		var level := clampf(level_of(i), 0.0, 1.4)
		if level > 0.04:
			# 点亮程度 → 每秒新粒子数；守炉（>1）更密更高。
			_emit[i] += 34.0 * minf(level, 1.2) * dt
			while _emit[i] >= 1.0:
				_emit[i] -= 1.0
				_spawn(i, level)
		for s in POOL:
			var p := i * POOL + s
			if _age[p] >= _span[p]:
				continue
			_age[p] += dt
			# 浮力：越烧越往上蹿；侧风 + 抖动往两边推。
			_vy[p] -= 30.0 * dt
			_vx[p] += (_wind - _vx[p] * 1.6) * 2.0 * dt
			_vx[p] += sin(_t * 6.1 + float(p) * 2.39) * 14.0 * dt
			_px[p] += _vx[p] * dt
			_py[p] += _vy[p] * dt
		_fire.levels[i] = level * minf(heat, 1.0)
	_fire.time = _t
	if _fire_mat != null:
		_fire_mat.set_shader_parameter("time_sec", _t)
		_fire_mat.set_shader_parameter("wind_push", _wind)
		_fire_mat.set_shader_parameter("heat_boost", clampf(maxf(level_of(0), level_of(1)) * maxf(heat, 0.4), 0.3, 1.8))
	_fire.queue_redraw()


## 从炉口托起一粒火：初速向上，横向一点随机，寿命随点亮程度拉长（火舌更高）。
func _spawn(i: int, level: float) -> void:
	for s in POOL:
		var p := i * POOL + s
		if _age[p] < _span[p]:
			continue
		_px[p] = XS[i] + (_rand() - 0.5) * 7.0
		_py[p] = flame_base_y()
		_vx[p] = (_rand() - 0.5) * 3.0
		_vy[p] = -(13.0 + _rand() * 9.0) * (0.75 + 0.45 * minf(level, 1.0))
		_age[p] = 0.0
		_span[p] = (0.42 + _rand() * 0.38) * (0.7 + 0.5 * minf(level, 1.0))
		return


func _draw() -> void:
	if _body == null:
		return
	for i in XS.size():
		var level := level_of(i)
		var tint := DEAD.lerp(LIT, clampf(level, 0.0, 1.0))
		draw_texture_rect_region(_body, Rect2(XS[i] - 16.0, FEET_Y - REGION_H, 32.0, REGION_H),
				Rect2(0.0, REGION_Y, 32.0, REGION_H), tint)
		if level < 0.05 and heat > 0.1:
			# Cold coal bed ember sheen without rectangular pixels
			var glint := 0.45 + 0.35 * sin(_t * 1.7 + float(i) * 2.0)
			FxParticles.draw_glow(self, Vector2(XS[i] - 2.0, flame_base_y() + 0.4), 9.0,
					em(Color(0.85, 0.22, 0.06, glint * 0.48)))
			FxParticles.draw_glow(self, Vector2(XS[i] + 3.0, flame_base_y() + 1.0), 6.0,
					em(Color(0.75, 0.18, 0.05, glint * 0.38)))
		elif level >= 0.05:
			# Backlit swirling dark smoke wisps & hot ember coal bed glow inside bowl
			FxParticles.draw_glow(self, Vector2(XS[i], flame_base_y() + 1.0), 12.0,
					em(Color(1.0, 0.44, 0.10, 0.44 * minf(level, 1.2))))
			for k in 4:
				var ph := fposmod(_t * 0.22 + float(k) * 0.25 + float(i) * 0.31, 1.0)
				var sx := XS[i] + sin(float(k) * 4.2 + _t * 1.2) * (2.5 + ph * 4.5) + _wind * ph * 1.15
				var sy := flame_base_y() - 16.0 - ph * 28.0
				var fade := sin(PI * ph)
				var smoke_col := Color(0.24, 0.16, 0.14).lerp(Color(0.14, 0.12, 0.16), ph)
				FxParticles.draw_glow(self, Vector2(sx, sy), 9.0 + ph * 13.0,
						Color(smoke_col.r, smoke_col.g, smoke_col.b, 0.34 * fade * minf(level, 1.1)))


## 火的色阶：白热核心 → 余烬 → 橙 → 锈红 → 将熄。
func _flame_color(t: float) -> Color:
	if t > 0.78:
		return Color(1.0, 0.96, 0.78)
	if t > 0.55:
		return Color(1.0, 0.76, 0.29)
	if t > 0.34:
		return Color(1.0, 0.52, 0.16)
	if t > 0.16:
		return Color(0.82, 0.32, 0.10)
	return Color(0.45, 0.16, 0.06)


func _draw_overlay() -> void:
	for i in XS.size():
		var level := level_of(i)
		if level < 0.04:
			continue
		var alpha_scale := clampf(0.5 + 0.4 * level, 0.0, 1.0)
		for s in POOL:
			var p := i * POOL + s
			if _age[p] >= _span[p]:
				continue
			var t := 1.0 - _age[p] / _span[p]
			var c := _flame_color(t)
			# 更多飞火火星沿着热气流与穿堂风翻卷飞出
			if s % 2 != 0 or t > 0.72:
				continue
			var sc := Color(c.r * lift.r * 1.15, c.g * lift.g * 1.10, c.b * lift.b, 0.68 * t * alpha_scale)
			FxParticles.draw_spark(_overlay, Vector2(_px[p], _py[p]), Vector2(_vx[p], _vy[p]),
					6.5 + 4.5 * t, 2.0, sc)
		var x := XS[i]
		var lvl := clampf(level, 0.0, 1.3)
		var flick := 0.86 + 0.14 * sin(_t * 18.9 + float(i)) + 0.06 * sin(_t * 31.3 + float(i) * 2.0)
		# 火舌芯允许过 bloom；外圈光晕收敛，别让两座火盆变成画面里最大的两个亮球。
		_glow_at(Vector2(x, flame_base_y() - 7.0), 38.0 + 22.0 * lvl,
				Color(1.0, 0.50, 0.15, 0.20 * lvl * flick))
		_glow_at(Vector2(x, flame_base_y() - 4.0), 20.0 + 10.0 * lvl,
				Color(1.0, 0.88, 0.55, 0.26 * lvl * flick))
		# 桥面暖池：火盆不是只在自己头顶发光，脚下的桥板要接住一圈暖光（老版本火盆底下是亮的）。
		_glow_at(Vector2(x, FEET_Y + 10.0), 112.0 + 44.0 * lvl,
				Color(1.0, 0.43, 0.13, 0.055 * lvl * flick))


# --- 测试 / 工具用 ------------------------------------------------------------

func levels() -> Array[float]:
	return _levels.duplicate()


func lit_count() -> int:
	var n := 0
	for level in _levels:
		if level > 0.05:
			n += 1
	return n


func brightest() -> float:
	return maxf(_levels[0], _levels[1])


## 当前侧风（截图 / 测试可读：阵风过境时火焰该往一边倒）。
func wind() -> float:
	return _wind


## 在场火焰粒子数（测试读：冷盆 = 0，点亮后 > 0）。
func flame_count() -> int:
	var n := 0
	for p in _age.size():
		if _age[p] < _span[p]:
			n += 1
	return n
