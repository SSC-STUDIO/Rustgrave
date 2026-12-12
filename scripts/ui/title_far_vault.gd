extends Node2D
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
## Three glazed bays painted into one recessed foundry wall. The dust and the
## shaft highlights move with this plate, behind the travelling ladle and rail.
const VAULT := preload("res://assets/hd/title/foundry_vault.png")
const PLATE := Rect2(192, 0, 256, 352)
const COL_MOTE := Color(0.86, 0.94, 1.0, 0.55)

# Window centers, tops, sills and widths in the 640 x 360 world.
const WINDOWS: Array = [
	[287.0, 64.0, 140.5, 15.0],
	[320.0, 35.0, 140.5, 17.0],
	[353.0, 64.0, 140.5, 15.0],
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
var _angles := PackedFloat32Array()


func _ready() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	_angles.resize(SHAFTS.size())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 外部光照/云影调节接缝（TitleWorld 调度）
func set_cloud(cloud: float) -> void:
	_cloud = clampf(cloud, 0.0, 1.0)


func _draw() -> void:
	draw_texture_rect(VAULT, PLATE, false, Color(0.92, 0.83, 0.74))
	for i in SHAFTS.size():
		var shaft: Array = SHAFTS[i]
		var win: Array = WINDOWS[shaft[0]]
		var h1: Vector3 = shaft[6]
		var h2: Vector3 = shaft[7]
		var theta: float = shaft[1] + h1.x * sin(_t * h1.y + h1.z) + h2.x * sin(_t * h2.y + h2.z)
		_angles[i] = theta
		# Feather each shaft into the painted haze without a hard end across the bridge.
		var span: float = shaft[2]
		var width: float = shaft[4]
		var alpha: float = (0.14 + 0.02 * sin(_t * 0.22 + i * 1.7)) * shaft[5] * _cloud
		draw_set_transform(Vector2(win[0], win[2]), -theta)
		draw_texture_rect(FxParticles.soft_glow(), Rect2(-width * 0.5, -0.4 * span, width, 1.5 * span),
				false, Color(0.52, 0.77, 0.93, alpha))
	draw_set_transform(Vector2.ZERO)
	_draw_dust_motes()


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
		var length: float = shaft[2]
		var w_top: float = shaft[3]
		var w_bot: float = shaft[4]
		var theta := _angles[shaft_idx]
		var dir := Vector2(sin(theta), cos(theta))
		var norm := Vector2(dir.y, -dir.x)
		var p_bot := p_top + dir * length

		# 沿光柱运动进度 (0..1 循环)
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
