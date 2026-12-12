class_name ParryCue
extends Node2D
## 可弹反弹丸的电报环（纯表现层，挂在 Projectile 下）。
##
## 敌方弹丸身上出现一圈青色脉冲环 + 中心小菱形：玩家在「弹反窗口里挥剑」之前
## 就能从画面上读出「这发可以打回去」。被弹反后变成白热的「回敬」样式，提示
## 归属已反转。判定仍只走 MeleeCombat.try_deflect / Projectile.can_deflect，
## 这个节点永远不参与任何逻辑。
##
## 约束：用 draw_* 手绘，不依赖贴图/导入；过场锁定时不推进；headless 下不绘制
## 但状态（反射标记/脉冲相位）照常可测。

const Z := 2

## 同屏可弹反电报数（诊断 / 测试用）。
static var live: int = 0

var pulse_hz: float = CombatRules.PARRY_CUE_PULSE_HZ
var radius: float = CombatRules.PARRY_CUE_RADIUS
var color: Color = CombatRules.PARRY_CUE_COLOR
var _t: float = 0.0
var _reflected := false


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live = maxi(0, live - 1)


func _ready() -> void:
	z_index = Z
	z_as_relative = false
	material = Fx.additive_mat()
	set_process(true)


## 被弹反：切换成白热「回敬」样式（小延迟后随弹丸一起消失）。
func mark_reflected() -> void:
	_reflected = true
	color = Color(1.6, 1.7, 1.5, 0.95)
	pulse_hz *= 1.8
	_t = 0.0
	queue_redraw()


func is_reflected() -> bool:
	return _reflected


## 推进一帧（公开给测试手动驱动，不依赖真实时间）。
func tick(delta: float) -> void:
	_t += maxf(delta, 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	if Director.is_input_locked():
		return
	tick(delta)


func _draw() -> void:
	var pulse := 0.55 + 0.45 * sin(_t * TAU * pulse_hz)
	var ring_radius := radius * (0.92 if _reflected else 0.85 + 0.18 * pulse)
	var line := Color(color.r, color.g, color.b, color.a * (0.55 + 0.45 * pulse))
	# 外环：呼吸式收放；被弹反后换白热粗环。
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 24, line,
			2.2 if _reflected else 1.2, true)
	# 中心菱形：方向/归属标识。
	var half := 2.6 if _reflected else 1.9
	var diamond := PackedVector2Array([
		Vector2(0.0, -half), Vector2(half, 0.0), Vector2(0.0, half), Vector2(-half, 0.0),
	])
	draw_colored_polygon(diamond, line)
	# 四个小刻度：让脉冲环读起来像「可拦截」的瞄准框。
	if not _reflected:
		for i in 4:
			var angle := TAU * float(i) / 4.0 + _t * 0.6
			var inner := Vector2(cos(angle), sin(angle)) * (radius + 1.5)
			var outer := Vector2(cos(angle), sin(angle)) * (radius + 4.5)
			draw_line(inner, outer, Color(line.r, line.g, line.b, line.a * 0.8), 1.0, true)


# ---------------------------------------------------------------------------
# 诊断 / 测试读
# ---------------------------------------------------------------------------
func phase() -> float:
	return _t
