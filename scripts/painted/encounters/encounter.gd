extends Node2D
## One encounter belongs to one room. No shared counters or campaign writes.
const Fighter := preload("fighter.gd")
const WAVES := {
	"A2": [[["scrap", 576, 5]]],
	"A3": [[["flue", 660, 2]], [["scrap", 690, 2]]],
	"A4": [[["bones", 713, 2], ["bones", 779, 2]]],
	"A5": [[["scrap", 540, 6]], [["scrap", 526, 5], ["flue", 743, 2]]],
	"A6": [[["judge", 622, 22]]],
	"B4": [[["scrap", 520, 4], ["scrap", 738, 4]]],
}
const INTERMISSION := 1.25

var cleared := false
var fighters: Array[Fighter] = []
var wave := 0
var _player: Player
var _floor: float
var _id: String
var _pause := 0.0


func setup(id: String, actor: Player, floor_y: float) -> void:
	_id = id
	_player = actor
	_floor = floor_y
	cleared = not WAVES.has(id)
	if not cleared:
		_spawn()


func _spawn() -> void:
	var group: Array = WAVES[_id][wave]
	wave += 1
	for row in group:
		var foe := Fighter.new()
		foe.position = Vector2(row[1], _floor)
		add_child(foe)
		foe.build(row[0], row[2], 0.65 + 0.4 * fighters.size())
		fighters.append(foe)
	queue_redraw()


func _physics_process(dt: float) -> void:
	if cleared or not is_instance_valid(_player) or _player.health.current <= 0 \
			or _player.cutscene_locked or Director.is_input_locked():
		return
	if _pause > 0.0:
		_pause = maxf(_pause - dt, 0.0)
		if _pause <= 0.0:
			_spawn()
		queue_redraw()
		return
	var x := to_local(_player.global_position).x
	for i in range(fighters.size()-1, -1, -1):
		var foe := fighters[i]
		if not is_instance_valid(foe) or foe.health.current <= 0:
			fighters.remove_at(i)
		else:
			foe.advance(dt, x)
	if not fighters.is_empty():
		return
	for child in get_children():
		if child is Projectile:
			child.queue_free()
	if wave < WAVES[_id].size():
		_pause = INTERMISSION
		Sfx.play(&"gate")
	else:
		cleared = true
		Sfx.play(&"door_open")
	queue_redraw()


func hint() -> String:
	if cleared:
		return ""
	var attack := KeyLabels.label(&"attack")
	var dash := KeyLabels.label(&"dash")
	if _pause > 0.0:
		return "石像后的守军听到了响声" if _id=="A3" else "第二拨守军正在靠近，避开地上的光圈"
	if _id == "A6" and not fighters.is_empty():
		var boss := fighters[0]
		if boss.state == Fighter.Move.WINDUP:
			if boss.move == Fighter.Attack.FISSURE:
				return "地面开裂！按 %s 冲出火线" % dash
			if boss.move == Fighter.Attack.CINDER:
				return "面向青环，靠近时按 %s 弹反" % attack
			return "处刑者举起铁拳，按 %s 冲到他背后" % dash
		if boss.state == Fighter.Move.RECOVER:
			return "处刑者露出破绽，靠近连按 %s" % attack
		return "处刑者 · 熔炉复燃　留意脚下" if boss.enraged else "处刑者 · 近身交锋，远处弹反"
	match _id:
		"A2": return "靠近后连按 %s 挥砍，红线亮起时按 %s 冲刺" % [attack, dash]
		"A3": return "靠近守军，按 %s 挥砍" % attack if wave==2 else "面向青环，距两步时按 %s 弹反，也可近身攻击" % attack
		"A4": return "清理名册台旁的锈骨残兵　·　靠近按 %s 挥砍" % attack
		"A5": return "刑场前廊 · 第一拨　留意铁拳落点" if wave == 1 else "刑场前廊 · 第二拨　按 %s 弹回青环" % attack
		"B4": return "逐个引开守军，按 %s 冲过红线" % dash
	return ""


func _draw() -> void:
	if _pause <= 0.0:
		return
	for row in WAVES[_id][wave]:
		var center := Vector2(row[1], _floor - 2)
		draw_set_transform(center, 0, Vector2(1, 0.3))
		draw_arc(Vector2.ZERO, 11.0+16.0*_pause/INTERMISSION, 0, TAU, 32, Fighter.EMBER, 3, true)
		draw_set_transform(Vector2.ZERO)
