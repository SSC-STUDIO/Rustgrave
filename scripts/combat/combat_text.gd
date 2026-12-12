class_name CombatText
extends Node2D
## 世界坐标的战斗飘字（纯表现层）：弹反 / 破绽 / 技能名。
##
## 为什么不用 HUD Label：这些提示要贴在世界里的出手点/命中点上，玩家视线在
## 战斗焦点上；HUD 播报（GameEvents.announcement）继续负责屏幕下方的长文案。
##
## 约束：
##  · 同屏上限 CombatRules.BUDGET[&"combat_texts"]，超出时 spawn() 返回 null，
##    调用方不需要处理（与 CombatMarker 同一套预算哲学）；
##  · 寿命/上浮/字号全部来自 CombatRules，不散落魔法数字；
##  · 过场锁定（Director.is_input_locked）期间不推进 —— 与 CombatMarker 一致；
##  · 用引擎内置字体绘制（ThemeDB.fallback_font），不依赖任何美术资源/导入，
##    headless 下 _draw 不会执行但节点逻辑（寿命/预算/测试 tick）照常。
##  · 测试用 tick(delta) 精确驱动，不依赖真实时间阈值。

## 当前在树内的飘字数（预算 / 测试用）。
static var live: int = 0
## 最近生成的一条（测试 / 诊断读；节点退场时清空，避免悬空引用）。
## 并行期不写自身 class_name 类型（新类还没进全局类表，会编译失败）。
static var last = null

const Z := 11
const OUTLINE := Color(0.05, 0.04, 0.04, 0.9)

var text: String = ""
var color: Color = Color.WHITE
var lifetime: float = CombatRules.COMBAT_TEXT_LIFE
var rise: float = CombatRules.COMBAT_TEXT_RISE
var font_size: int = CombatRules.COMBAT_TEXT_SIZE
var _age: float = 0.0
var _origin := Vector2.ZERO


## 生成一条飘字。parent 必须已在树内；预算满返回 null。
static func spawn(parent: Node, p_text: String, at: Vector2,
		p_color: Color = Color.WHITE, p_lifetime: float = CombatRules.COMBAT_TEXT_LIFE) -> Node2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	if p_text == "":
		return null
	if live >= int(CombatRules.BUDGET[&"combat_texts"]):
		return null
	# 并行期新类还没进全局类表，不能写 CombatText.new()；按路径取脚本实例化。
	var script: GDScript = load("res://scripts/combat/combat_text.gd")
	var node: Node2D = script.new()
	node.text = p_text
	node.position = at
	node.color = p_color
	node.lifetime = maxf(p_lifetime, 0.05)
	parent.add_child(node)
	last = node
	return node


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live = maxi(0, live - 1)
	if last == self:
		last = null


func _ready() -> void:
	z_index = Z
	z_as_relative = false
	_origin = position


func _process(delta: float) -> void:
	# 过场期间冻结：提示不该在没有战斗的时候自己烧掉寿命。
	if Director.is_input_locked():
		return
	tick(delta)


## 推进一帧（公开给测试 / 未来 AI shim 手动驱动）。
func tick(delta: float) -> void:
	_age += maxf(delta, 0.0)
	var k := clampf(_age / lifetime, 0.0, 1.0)
	# 先快后慢的上浮：前 35% 时间走完 85% 位移，读起来像被打击弹出来。
	var eased := 1.0 - pow(1.0 - k, 3.0)
	position = _origin + Vector2(0.0, -rise * eased)
	queue_redraw()
	if _age >= lifetime:
		queue_free()


func _draw() -> void:
	var fade := clampf(1.0 - _age / lifetime, 0.0, 1.0)
	# 先画 1px 深色描边（四向偏移），保证在亮背景/高亮斩击上也读得清。
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var base := Vector2(-width * 0.5, 0.0)
	var outline := Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, OUTLINE.a * fade)
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, base + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size, outline)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color(color.r, color.g, color.b, color.a * fade))


# ---------------------------------------------------------------------------
# 诊断 / 测试读
# ---------------------------------------------------------------------------
func age() -> float:
	return _age


func is_expired() -> bool:
	return _age >= lifetime
