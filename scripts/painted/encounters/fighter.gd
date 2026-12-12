extends Node2D
## Positions are room-local foot contacts. The palm, floor warning and active
## Hitbox share one locked footprint. A dodge cannot drag the impact along.
const BOLT := preload("res://scenes/combat/Projectile.tscn")
const ART := {
	"bones": preload("bones.webp"),
	"scrap": preload("scrap.webp"),
	"flue": preload("flue.webp"),
	"judge": preload("judge.webp"),
}
const EMBER := Color("ff813f")
const FROST := Color("95f9ff")
enum Move { REST, APPROACH, WINDUP, IMPACT, RECOVER }
enum Attack { PALM, CINDER, FISSURE }

var kind: String
var health: Health
var state := Move.REST
var move := Attack.PALM
var enraged := false
var hit_material := &"armour"
var _sprite := Sprite2D.new()
var _strike := Hitbox.new()
var _shape := RectangleShape2D.new()
var _clock := 0.0
var _time := 0.0
var _span := 0.0
var _face := -1.0
var _flash := 0.0
var _riposte := 0.0
var _next_fissure := false
var _walking := false
var _height := 0.0


func build(role: String, hp: int, delay: float) -> void:
	kind = role
	var boss := kind == "judge"
	hit_material = &"boss" if boss else &"armour"
	_height = 82.0 if boss else 44.0
	_sprite.texture = ART[kind]
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.hframes = 8
	_sprite.vframes = 3
	# Source plate is 128x104 with feet at row 100, baked at 2x or 3x.
	_sprite.position.y = -48.0 * _height / 88.0
	_sprite.scale = Vector2.ONE * _height / (88.0 * (3.0 if boss else 2.0))
	add_child(_sprite)
	health = Health.new()
	health.name = "Health"
	health.max_hp = hp
	health.hit_iframe_time = 0.15
	add_child(health)
	health.changed.connect(_on_hit)
	health.died.connect(_fall)
	var target := Hurtbox.new()
	target.name = "Hurtbox"
	target.team = &"enemy"
	var area := RectangleShape2D.new()
	area.size = Vector2(36, 68) if boss else Vector2(22, 36)
	target.position.y = -area.size.y * 0.5
	_box(target, area)
	_strike.team = &"enemy"
	_shape.size = Vector2(36, 20)
	_box(_strike, _shape)
	_enter(Move.REST, delay)


func _box(node: Area2D, shape: RectangleShape2D) -> void:
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	node.add_child(collision)
	add_child(node)


func _on_hit(current: int, maximum: int) -> void:
	_flash = 0.11
	if kind == "judge" and current > 0 and current*2 <= maximum and not enraged:
		enraged = true
		_next_fissure = true
		_enter(Move.RECOVER, 0.65)
		Sfx.play_at(&"hazard_bell", global_position, 0.05, -4.0)


func _fall() -> void:
	queue_redraw()
	_strike.disarm()
	Sfx.play_at(&"enemy_die", global_position)
	Fx.dust_puff(global_position)
	var collapse := create_tween().set_parallel()
	collapse.tween_property(self, "modulate:a", 0.0, 0.42)
	collapse.tween_property(self, "scale:y", 0.72, 0.38).set_trans(Tween.TRANS_QUAD)
	collapse.chain().tween_callback(queue_free)


func open_riposte() -> void:
	_riposte = CombatRules.RIPOSTE_TIME
	_enter(Move.RECOVER, _riposte)


func consume_riposte() -> int:
	if _riposte <= 0.0:
		return 1
	_riposte = 0.0
	return CombatRules.RIPOSTE_MULT


func _enter(next: Move, duration: float) -> void:
	_strike.disarm()
	state = next
	_time = duration
	_span = duration


func _prepare(attack: Attack, delta_x: float) -> void:
	move = attack
	var boss := kind == "judge"
	var warn := 0.67 if enraged else 0.84
	match move:
		Attack.PALM:
			_shape.size = Vector2(68, 28) if boss else Vector2(40, 19)
			_strike.position = Vector2((_shape.size.x * 0.5 - 7.0) * _face, -_shape.size.y * 0.5)
		Attack.CINDER:
			warn = 0.72
		Attack.FISSURE:
			_shape.size = Vector2(78, 44)
			_strike.position = Vector2(maxf(delta_x, 462.0 - position.x), -22)
			_next_fissure = false
			warn = 1.0
	Sfx.play_at(&"hazard_flame_warn" if move == Attack.FISSURE else &"spit_charge",
			global_position, 0.06, -6.0)
	_enter(Move.WINDUP, warn)


func _release() -> void:
	_enter(Move.IMPACT, 0.18 if move == Attack.FISSURE else 0.12)
	if move == Attack.CINDER:
		var bolt := BOLT.instantiate() as Projectile
		get_parent().add_child(bolt)
		bolt.setup(global_position + Vector2(_face * 15.0, -15), Vector2(_face, 0),
				167.0 if enraged else 126.0, &"enemy", self)
		Sfx.play_at(&"spit", global_position)
		return
	_strike.arm(Vector2(_face * 94.0, -40.0))
	_strike.sweep_now()
	Fx.dust_puff(_strike.global_position + Vector2.DOWN * _shape.size.y * 0.5)
	Sfx.play_at(&"hazard_flame" if move == Attack.FISSURE else &"hit_heavy", _strike.global_position)


func advance(dt: float, actor_x: float) -> void:
	var boss := kind == "judge"
	var dx := actor_x - position.x
	_walking = false
	_time = maxf(_time - dt, 0.0)
	_flash = maxf(_flash - dt, 0.0)
	_riposte = maxf(_riposte - dt, 0.0)
	_clock += dt
	if state == Move.APPROACH or state == Move.REST:
		if absf(dx) > 1.0:
			_face = signf(dx)
	match state:
		Move.REST:
			if _time <= 0 and absf(dx) < (177 if kind in ["scrap","bones"] else 290):
				_enter(Move.APPROACH, 0)
		Move.APPROACH:
			if _next_fissure and actor_x >= 425 and absf(dx) <= 288:
				_prepare(Attack.FISSURE, dx)
			elif (kind == "flue" or (boss and absf(dx) >= 54)) and absf(dx) < 288:
				_prepare(Attack.CINDER, dx)
			elif absf(dx) < (54 if boss else 31):
				_prepare(Attack.PALM, dx)
			elif kind in ["scrap","bones"]:
				var next := clampf(position.x + _face * 52.0 * dt, 660.0 if kind=="bones" else 460.0, 780.0)
				_walking = not is_equal_approx(next, position.x)
				position.x = next
		Move.WINDUP:
			if _time <= 0:
				_release()
		Move.IMPACT:
			if _time <= 0:
				if enraged and move != Attack.FISSURE:
					_next_fissure = true
				_enter(Move.RECOVER, 0.88 if enraged else 1.22)
		Move.RECOVER:
			if _time <= 0:
				_enter(Move.REST, 0.1)
	_animate()
	queue_redraw()


func _animate() -> void:
	_sprite.flip_h = _face > 0
	var frame := int(_clock * 7) % 8
	if _walking:
		frame = 8 + int(_clock * 13) % 8
	elif state == Move.WINDUP:
		frame = 16 + clampi(int(5 * (1.0 - _time / _span)), 0, 3)
	elif state == Move.IMPACT:
		frame = 20
	elif state == Move.RECOVER:
		frame = 21 + clampi(int((_span - _time)*8.0), 0, 2)
	_sprite.frame = frame
	var tint := Color("ffad78") if enraged else Color.WHITE
	if _flash > 0:
		tint = Color(2.5, 2.0, 1.65)
	elif state == Move.WINDUP:
		tint = Color(1.1, 1.5, 1.45) if move == Attack.CINDER else Color(1.45, 0.87, 0.72)
	_sprite.modulate = tint


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1.0, 0.14))
	draw_circle(Vector2.ZERO, _height*0.36, Color(0.04, 0.02, 0.06, 0.67))
	draw_set_transform(Vector2.ZERO)
	if health.current <= 0:
		return
	var half := 41.0 if kind == "judge" else 14.0
	var pin := Vector2(0, -_height - 9)
	draw_line(pin - Vector2(half+1,0), pin + Vector2(half+1,0), Color("170f17"), 4)
	draw_line(pin - Vector2(half,0), pin + Vector2(half*(2.0*health.current/health.max_hp - 1), 0),
			EMBER if enraged else Color("efd298"), 2)
	if _riposte > 0:
		draw_arc(pin - Vector2(0,6), 3, 0, TAU, 16, FROST, 1.5, true)
	if state != Move.WINDUP and state != Move.IMPACT:
		return
	var progress := 1.0 - _time/_span if state == Move.WINDUP else 1.0
	if move == Attack.CINDER:
		var mouth := Vector2(_face * 15.0, -15)
		draw_arc(mouth, 13.0 - 7.0 * progress, 0, TAU, 24, FROST, 1.3, true)
		draw_circle(mouth, progress * 4.5, FROST)
		return
	var end := Vector2(_shape.size.x * 0.5, 0)
	var center := Vector2(_strike.position.x,-1)
	draw_line(center-end, center+end, Color(EMBER,0.48), 3)
	draw_line(center-end*progress, center+end*progress, Color("ffdeb0"), 2)
	for side in [-1, 1]:
		draw_line(center+end*side, center+end*side+Vector2(0,-6), EMBER, 1.5)
	if move == Attack.FISSURE:
		for i in range(11):
			var foot := center + end * (i - 5) / 5.0
			var v := 0.75 + 0.25*sin(_clock*32.0+i)
			var length := 44.0 * v if state == Move.IMPACT else 10.0 * progress * v
			draw_line(foot, foot+Vector2(1,-length), Color(EMBER,0.85), 5.0, true)
			draw_line(foot, foot+Vector2(0,-length*0.65), Color("ffedb5"), 2.0, true)
