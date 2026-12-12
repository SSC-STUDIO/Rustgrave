extends RefCounted
## Per-life accounting only. Never retain an attacker or write the campaign save.
const ROUTE := preload("res://scripts/data/campaign_route.gd")
const TIPS := {
	"toxin": ["毒素满溢", "离开毒池，弹反净化", "Toxin overflow", "Leave the pool and parry to purge."],
	"pendulum": ["摆锤", "等它荡远再过", "Pendulum", "Cross as it swings away."],
	"trap": ["机关", "预警时先撤，停歇时通过", "Trap", "Step back at the warning. Cross in the gap."],
	"bolt": ["飞弹", "迎着弹丸挥剑弹反", "Projectile", "Slash as the shot reaches you."],
	"foe": ["敌袭", "冲刺穿过攻击，转身追击", "Enemy attack", "Dash through and strike from behind."],
}
const OPENINGS := {
	6: ["躲开重劈，趁拔斧时反击", "Punish the axe after a missed slam."],
	11: ["泄压时击破侧面的阀门", "Break the side valve when it vents."],
	16: ["弹回合声光束，追击指挥", "Parry the chorus beam and hit the conductor."],
	21: ["避开熔池，弹回落锤", "Avoid molten pools and parry the hammer."],
	24: ["锁向后再闪，回身追击", "Dodge after the charge locks on, then turn."],
	25: ["先离开炉柱，等核心暴露再打", "Evade the pillars and hit the exposed core."],
}
var room := 0
var _losses := {}
var _main := ""


func enter(stage: String, id: String) -> void:
	room = ROUTE.number(id) if stage == "gauntlet" else 0
	_losses.clear()
	_main = ""


func record(attacker: Node, target: Node, amount: int) -> void:
	if room == 0 or target is not Player or amount <= 0 or SaveData.campaign_read_only():
		return
	var source := _source(attacker, target)
	_losses[source] = int(_losses.get(source, 0)) + amount
	# Most recent hit breaks a tie.
	if _losses[source] >= int(_losses.get(_main, 0)):
		_main = source


func _source(attacker: Node, target: Node) -> String:
	if attacker == target:
		return "toxin"
	while is_instance_valid(attacker):
		if attacker is Projectile:
			return "bolt"
		if attacker is PendulumHazard:
			return "pendulum"
		if attacker is CyclicHazard:
			return "trap"
		if attacker.has_method("boss_director"):
			return "boss"
		attacker = attacker.get_parent()
	return "foe"


func line(repeat: bool, english: bool) -> String:
	if _main.is_empty():
		return ""
	var k := int(english)
	var tip: Array = TIPS.get(_main, TIPS.foe)
	var cause := String(ROUTE.BOSSES[room][k]) if _main == "boss" and ROUTE.BOSSES.has(room) else String(tip[k * 2])
	if OPENINGS.has(room) and (_main == "boss" or repeat):
		return "%s  ·  %s" % [cause, OPENINGS[room][k]]
	return "%s  ·  %s" % [cause, tip[k * 2 + 1]]
