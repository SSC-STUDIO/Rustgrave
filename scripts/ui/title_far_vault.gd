extends Node2D
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
## 远景深层（FarVault，视差深度 -0.45）：
## 位于 HallFar 主拱之后，承托凹进墙面的三扇高窗和随云影变化的光柱。
##
## 约束与规范：

# --- 调色板（空气透视：冷、亮、低对比） ---


const COL_WIN_FRAME := Color(0.10, 0.13, 0.19, 0.92)      # 高窗石/铁窗框
const COL_WIN_GLASS := Color(0.43, 0.57, 0.65, 0.80)      # 高窗透光玻璃（苍青）
const COL_WIN_GLASS_CORE := Color(0.60, 0.74, 0.81, 0.72) # 高窗白亮核心

const COL_SHAFT_PENUMBRA := Color(0.52, 0.68, 0.78, 0.026) # 光柱外层柔边
const COL_SHAFT_BODY := Color(0.64, 0.78, 0.88, 0.052)     # 光柱主体
const COL_SHAFT_CORE := Color(0.80, 0.90, 0.96, 0.082)     # 光柱内层高光
const COL_SHAFT_RAY := Color(0.90, 0.95, 1.0, 0.11)        # 中心细亮束

const COL_MOTE := Color(0.86, 0.94, 1.0, 0.55)             # 漂浮微尘

# --- 高窗规格 [中心X, 拱顶Y, 窗台Y, 宽度] ---
const WINDOWS: Array = [
	[302.0, 81.0, 116.0, 12.0],
	[324.0, 65.0, 116.0, 20.0],
	[348.0, 80.0, 116.0, 13.0],
]

# --- 光柱规格 [来源窗索引, 基础倾角(rad), 长度, 顶宽, 底宽, 强度权重, 谐波1(A, w, phi), 谐波2(A, w, phi)] ---
const SHAFTS: Array = [
	[0, -0.18, 97.0, 10.0, 26.0, 0.48, Vector3(0.032, 0.16, 0.0), Vector3(0.010, 0.41, 1.2)],
	[1, -0.11, 122.0, 17.0, 42.0, 0.66, Vector3(0.036, 0.19, 2.1), Vector3(0.012, 0.47, 0.5)],
	[2, -0.11, 94.0, 11.0, 28.0, 0.46, Vector3(0.028, 0.14, 4.3), Vector3(0.009, 0.38, 2.8)],
]

# --- 浮尘预设 [所属光柱, 初始进度(0..1), 横向偏移(-1..1), 漂移速度, 摆幅, 漂移频, 闪烁频] ---
const MOTES: Array = [
	[0, 0.15, -0.40, 0.025, 2.0, 1.1, 1.8],
	[0, 0.35,  0.30, 0.018, 3.0, 0.8, 2.2],
	[0, 0.55, -0.20, 0.030, 2.5, 1.4, 1.5],
	[0, 0.75,  0.50, 0.022, 2.0, 0.9, 2.6],
	[0, 0.90, -0.10, 0.015, 3.5, 1.2, 1.9],
	[1, 0.12,  0.20, 0.028, 2.5, 1.0, 2.1],
	[1, 0.25, -0.50, 0.020, 3.0, 1.3, 1.7],
	[1, 0.38,  0.10, 0.032, 2.0, 0.7, 2.4],
	[1, 0.48,  0.60, 0.019, 3.5, 1.2, 1.6],
	[1, 0.62, -0.30, 0.026, 2.5, 0.9, 2.8],
	[1, 0.72,  0.40, 0.022, 3.0, 1.1, 2.0],
	[1, 0.85, -0.15, 0.030, 2.0, 1.5, 1.9],
	[1, 0.95,  0.25, 0.017, 3.5, 0.8, 2.3],
	[2, 0.18, -0.35, 0.024, 2.0, 1.2, 1.8],
	[2, 0.40,  0.45, 0.021, 3.0, 0.9, 2.5],
	[2, 0.58, -0.10, 0.029, 2.5, 1.4, 1.6],
	[2, 0.78,  0.30, 0.018, 2.0, 1.0, 2.2],
	[2, 0.88, -0.45, 0.025, 3.5, 1.3, 1.7],
]

var _t: float = 0.0
var _cloud: float = 1.0
var _quad_buffer := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 外部光照/云影调节接缝（TitleWorld 调度）
func set_cloud(cloud: float) -> void:
	_cloud = clampf(cloud, 0.0, 1.0)


func _draw() -> void:
	_draw_clerestory_wall()
	_draw_windows()
	_draw_light_shafts()
	_draw_dust_motes()


func _draw_clerestory_wall() -> void:
	# The dark reveal sits behind the masonry opening. Its lintel carries the three panes.
	var outline := PackedVector2Array([
		Vector2(279, 126), Vector2(279, 97), Vector2(293, 75),
		Vector2(324, 58), Vector2(354, 74), Vector2(371, 97), Vector2(371, 126),
	])
	var face := Color(0.17, 0.23, 0.28, 0.83)
	draw_colored_polygon(outline, face)
	draw_polyline(outline, Color(0.30, 0.38, 0.43, 0.65), 1.3, true)
	draw_rect(Rect2(274, 118, 102, 3), Color(0.31, 0.39, 0.43, 0.72))
	draw_rect(Rect2(279, 121, 92, 5), Color(0.11, 0.16, 0.21, 0.90))
	for x in [282.0, 367.0]:
		draw_rect(Rect2(x, 125, 4, 47), face)
		draw_line(Vector2(x + 4, 126), Vector2(x + 4, 171), Color(0.28, 0.33, 0.36, 0.65), 1.0)


func _draw_windows() -> void:
	for win in WINDOWS:
		var cx: float = win[0]
		var arch_top_y: float = win[1]
		var sill_y: float = win[2]
		var w: float = win[3]
		var hw := w * 0.5
		var spring_y := arch_top_y + (sill_y - arch_top_y) * 0.35

		# 窗体轮廓与玻璃底色 (Window Body)
		var win_rect := Rect2(Vector2(cx - hw, spring_y), Vector2(w, sill_y - spring_y))
		draw_rect(win_rect, COL_WIN_GLASS)

		# 尖拱顶 (Pointed Arch Head)
		var arch_pts := PackedVector2Array()
		arch_pts.append(Vector2(cx - hw, spring_y))
		arch_pts.append(Vector2(cx - hw * 0.5, arch_top_y + 4.0))
		arch_pts.append(Vector2(cx, arch_top_y))
		arch_pts.append(Vector2(cx + hw * 0.5, arch_top_y + 4.0))
		arch_pts.append(Vector2(cx + hw, spring_y))
		draw_colored_polygon(arch_pts, COL_WIN_GLASS)

		# 玻璃明亮中心带 (Luminous Glass Core)
		var core_hw := hw * 0.5
		draw_rect(Rect2(Vector2(cx - core_hw, spring_y + 2.0), Vector2(core_hw * 2.0, sill_y - spring_y - 4.0)), COL_WIN_GLASS_CORE)

		# 窗棂与格栅 (Stone Tracery & Mullion/Transom)
		# 窗框外围 (2px)
		draw_polyline(arch_pts, COL_WIN_FRAME, 2.0)
		draw_line(Vector2(cx - hw, spring_y), Vector2(cx - hw, sill_y), COL_WIN_FRAME, 2.0)
		draw_line(Vector2(cx + hw, spring_y), Vector2(cx + hw, sill_y), COL_WIN_FRAME, 2.0)
		# 突出窗台 (Sill ledge)
		draw_rect(Rect2(Vector2(cx - hw - 3.0, sill_y), Vector2(w + 6.0, 3.0)), COL_WIN_FRAME)
		# 中竖窗棂 (Central Mullion)
		draw_line(Vector2(cx, arch_top_y + 2.0), Vector2(cx, sill_y), COL_WIN_FRAME, 2.0)
		# 横隔横梁 (Transoms)
		draw_line(Vector2(cx - hw, spring_y), Vector2(cx + hw, spring_y), COL_WIN_FRAME, 2.0)
		var mid_transom := (spring_y + sill_y) * 0.5
		draw_line(Vector2(cx - hw, mid_transom), Vector2(cx + hw, mid_transom), COL_WIN_FRAME, 2.0)


func _draw_light_shafts() -> void:
	for shaft in SHAFTS:
		var win_idx: int = shaft[0]
		var theta_base: float = shaft[1]
		var length: float = shaft[2]
		var w_top: float = shaft[3]
		var w_bot: float = shaft[4]
		var weight: float = shaft[5]
		var h1: Vector3 = shaft[6]
		var h2: Vector3 = shaft[7]

		var win = WINDOWS[win_idx]
		var p_top := Vector2(win[0], win[2]) # 从窗台发出

		# 双谐波摆角计算 (Dual-Harmonic Sine Oscillation)
		var theta := theta_base + h1.x * sin(_t * h1.y + h1.z) + h2.x * sin(_t * h2.y + h2.z)
		# 强度微幅呼吸
		var breathe := (0.88 + 0.12 * sin(_t * 0.22 + float(win_idx) * 1.7)) * weight * _cloud

		var dir := Vector2(sin(theta), cos(theta))
		var norm := Vector2(dir.y, -dir.x) # 法向量
		var p_bot := p_top + dir * length

		# 1. 外层柔和半影 (Outer Penumbra Quad)
		_draw_beam_quad(p_top, p_bot, norm, w_top * 1.35, w_bot * 1.25, Color(COL_SHAFT_PENUMBRA.r, COL_SHAFT_PENUMBRA.g, COL_SHAFT_PENUMBRA.b, COL_SHAFT_PENUMBRA.a * breathe))
		# 2. 主体积光柱 (Main Body Quad)
		_draw_beam_quad(p_top, p_bot, norm, w_top, w_bot, Color(COL_SHAFT_BODY.r, COL_SHAFT_BODY.g, COL_SHAFT_BODY.b, COL_SHAFT_BODY.a * breathe))
		# 3. 核心亮轴 (Core Quad)
		_draw_beam_quad(p_top, p_bot, norm, w_top * 0.45, w_bot * 0.40, Color(COL_SHAFT_CORE.r, COL_SHAFT_CORE.g, COL_SHAFT_CORE.b, COL_SHAFT_CORE.a * breathe))
		# 4. 中心天光脊线：上一版是 2px 的实线，叠在炉光上会读成一条斜着掉下来的亮链
		#    （用户反馈「太斜了，难道有风吗」）。改成很淡的 1px，只留一点方向感。
		draw_line(p_top, p_bot, Color(COL_SHAFT_RAY.r, COL_SHAFT_RAY.g, COL_SHAFT_RAY.b, COL_SHAFT_RAY.a * breathe * 0.35), 1.0)


func _draw_beam_quad(p_top: Vector2, p_bot: Vector2, norm: Vector2, wt: float, wb: float, col: Color) -> void:
	if col.a <= 0.002:
		return
	var hwt := wt * 0.5
	var hwb := wb * 0.5
	_quad_buffer[0] = p_top - norm * hwt
	_quad_buffer[1] = p_top + norm * hwt
	_quad_buffer[2] = p_bot + norm * hwb
	_quad_buffer[3] = p_bot - norm * hwb
	draw_colored_polygon(_quad_buffer, col)


func _draw_dust_motes() -> void:
	for mote in MOTES:
		var shaft_idx: int = mote[0]
		var u0: float = mote[1]
		var v_lat: float = mote[2]
		var speed: float = mote[3]
		var drift_amp: float = mote[4]
		var drift_freq: float = mote[5]
		var twinkle_freq: float = mote[6]

		var shaft = SHAFTS[shaft_idx]
		var win = WINDOWS[int(shaft[0])]
		var p_top := Vector2(win[0], win[2])
		var theta_base: float = shaft[1]
		var length: float = shaft[2]
		var w_top: float = shaft[3]
		var w_bot: float = shaft[4]
		var h1: Vector3 = shaft[6]
		var h2: Vector3 = shaft[7]

		var theta := theta_base + h1.x * sin(_t * h1.y + h1.z) + h2.x * sin(_t * h2.y + h2.z)
		var dir := Vector2(sin(theta), cos(theta))
		var norm := Vector2(dir.y, -dir.x)
		var p_bot := p_top + dir * length

		# 沿光柱运动进度 (0..1 循环循环)
		var prog := fposmod(u0 - _t * speed, 1.0)
		var cur_center := p_top.lerp(p_bot, prog)
		var cur_w := lerpf(w_top, w_bot, prog)

		# 横向正弦轻晃
		var lat_offset := v_lat * 0.5 * cur_w + drift_amp * sin(_t * drift_freq + float(shaft_idx))
		var mote_pos := cur_center + norm * lat_offset

		# 边缘与端点羽化 + 闪烁 (Edge fade & Twinkle)
		var edge_fade := sin(prog * PI) * (1.0 - absf(v_lat) * 0.7)
		var twinkle := 0.6 + 0.4 * sin(_t * twinkle_freq + u0 * 10.0)
		var alpha := COL_MOTE.a * edge_fade * twinkle * _cloud

		if alpha > 0.04:
			var ember_col := Color(COL_MOTE.r, COL_MOTE.g, COL_MOTE.b, alpha * 0.9)
			FxParticles.draw_glow(self, mote_pos, 5.5, Color(ember_col.r, ember_col.g, ember_col.b, alpha * 0.32))
			FxParticles.draw_ash(self, mote_pos, _t * 1.4 + u0 * 9.0,
					Vector2.ONE * (2.6 + 0.8 * sin(_t * 2.0 + u0 * 6.0)), shaft_idx, ember_col)


# ---------------------------------------------------------------- 查询接口 -------

func light_shaft_count() -> int:
	return SHAFTS.size()



func window_count() -> int:
	return WINDOWS.size()
