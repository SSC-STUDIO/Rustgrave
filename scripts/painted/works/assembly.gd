extends Node2D
## Local coordinates follow the room's bearing surfaces. The rack, hoist and
## casting table act on the character through the regular physics solver.
const FLYWHEEL := preload("../mechanism_art/flywheel.png")
const LAMP := preload("../mechanism_art/glow.png")
const LINK := preload("../mechanism_art/link.png")
const CONSOLE := preload("../mechanism_art/console.png")
const Y := 270.0
const FERRY_TIME := 1.9
const DOCK := [465.0, 555.0]
const BRAKE_TIME := 0.36
const VALVES := [307.0, 723.0]
# Both frames stand on the flat part of B2, before the incline at x800.
const PUMPS := [307.0, 650.0]
const LIFT := 1.8
const HOLD := 4.0
const LOWER := 1.2

var completed := false
var _room: String
var _actor: CharacterBody2D
var _clock := 0.0
var _add := CanvasItemMaterial.new()
var _knobs: Array[Sprite2D] = []
var _halos: Array[Sprite2D] = []
var _deck: AnimatableBody2D

# A4. An empty trip calls the cage back to whichever bank needs it.
var _bank := 0
var _armed := false
var _trip := -1.0
var _ferried := false
var _register: Sprite2D

# B1. The brake decelerates the coal truck over a finite distance.
var _cart: Node2D
var _wheels: Array[Sprite2D] = []
var _braking := -1.0
var _initial_x := 0.0
var _speed := 0.0
var _signal_lamps: Array[Sprite2D] = []

# B2. The two bellows have separate air supplies and staggered strokes.
var _closed := [false, false]
var _bellows: Array[Sprite2D] = []
var _pressure := [0.0, 0.0]

# B3. The mould is raised cold, then reheated and lowered unless latched.
var _cycle := -1.0
var _from_west := true
var _mould: Sprite2D
var _heat: Sprite2D


func setup(id: String, actor: CharacterBody2D) -> void:
	_room = id
	_actor = actor
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match id:
		"A4": _hoist()
		"B1": _incline()
		"B2": _pumps()
		"B3": _casting_table()


func _feet() -> Vector2:
	return to_local(_actor.global_position)


func _near(x: float) -> bool:
	var delta := _feet() - Vector2(x, Y)
	return absf(delta.x) <= 38 and absf(delta.y) < 16


func prompt() -> String:
	if not is_instance_valid(_actor):
		return ""
	match _room:
		"A4":
			if _ferried and not completed and _near(857):
				return "查阅《断腕降兵名册》"
			if _trip < 0 and (_near(395) or _near(625)):
				if _near(395 if _bank == 1 else 625):
					return "召回吊篮"
				if not _armed:
					return "给吊篮送电"
		"B1":
			if _near(520) and _can_brake():
				return "拉下煤车制动闸"
		"B2":
			for i in 2:
				if not _closed[i] and _near(VALVES[i]):
					return "关闭西侧风阀" if i == 0 else "关闭东侧风阀"
		"B3":
			if _cycle < 0 and (_near(360) or _near(571)):
				return "注水冷却铸模"
	return ""


func use() -> bool:
	if prompt().is_empty():
		return false
	match _room:
		"A4":
			if _near(857):
				completed = true
				_register.hide()
			else:
				_armed = true
				if _near(395 if _bank == 1 else 625):
					_trip = 0.0
		"B1":
			_braking = 0.0
			_initial_x = _cart.position.x
			_speed = 206 * 0.94 * sin(_clock * 0.94)
		"B2":
			_closed[0 if _near(VALVES[0]) else 1] = true
			completed = _closed[0] and _closed[1]
		"B3":
			_cycle = 0.0
			_from_west = _near(360)
	return true


func hint() -> String:
	if completed:
		return ""
	match _room:
		"A4":
			if _ferried and _feet().x >= 600:
				return "查阅右岸的降兵名册"
			if _trip >= 0:
				return "吊篮正在靠岸" if _armed else "站稳，等吊篮靠岸"
			if _armed and (_feet().x < 510) == (_bank == 0):
				return "走到吊篮中央，松开方向键"
			return "在岸边转动手轮，启动吊篮"
		"B1":
			if _braking >= 0:
				return "制动链正在收紧"
			return "守在轨道中央的手轮旁，煤车进入两盏灯之间时制动"
		"B2":
			if _closed[0] or _closed[1]:
				return "关闭东侧风阀" if _closed[0] else "关闭西侧风阀"
			return "趁风箱吸气时前进，关闭两处风阀"
		"B3":
			if _cycle < 0:
				return "转动岸边手轮，给铸模降温"
			if _cycle < LIFT:
				return "等铸模升到与岸边齐平"
			if _cycle < LIFT + HOLD:
				return "穿过铸模到达%s岸 · 剩余 %.1f 秒" % ["右" if _from_west else "左", LIFT + HOLD - _cycle]
			return "铸模正在下沉，回到手轮旁重新冷却"
	return ""


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_actor):
		return
	_clock += delta
	match _room:
		"A4": _crossing(delta)
		"B1": _truck(delta)
		"B2": _gusts(delta)
		"B3": _cool(delta)


func _paint(host: Node2D, tex: Texture2D, at: Vector2, pivot: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.position = at
	sprite.offset = -pivot * 4.0
	sprite.scale = Vector2.ONE * 0.25
	host.add_child(sprite)
	return sprite


func _lamp(host: Node2D, at: Vector2, diameter: float) -> Sprite2D:
	var light := _paint(host, LAMP, at, Vector2(22.5, 22.5))
	light.scale *= diameter / 45.0
	light.material = _add
	return light


func _station(x: float) -> void:
	var pin := Vector2(x, Y - 28)
	_paint(self, CONSOLE, Vector2(x, Y), Vector2(18, 43))
	_knobs.append(_paint(self, FLYWHEEL, pin, Vector2(16, 16)))
	_halos.append(_lamp(self, pin, 70.0))


func _dial(index: int, lit: bool, delta: float) -> void:
	_halos[index].modulate.a = 0.78 + 0.21 * sin(4 * _clock) if lit else 0.06
	_knobs[index].rotation = move_toward(_knobs[index].rotation, 0 if lit else 4.3, 6 * delta)


func _platform(label: String, point: Vector2, width: float) -> void:
	_deck = AnimatableBody2D.new()
	_deck.name = label
	_deck.position = point
	_deck.collision_layer = 1
	_deck.collision_mask = 0
	_deck.sync_to_physics = true
	var shape := CollisionShape2D.new()
	var slab := RectangleShape2D.new()
	slab.size = Vector2(width, 12)
	shape.shape = slab
	shape.position.y = 6
	_deck.add_child(shape)
	add_child(_deck)


func _chain(host: Node2D, a: Vector2, b: Vector2) -> void:
	var cable := Line2D.new()
	cable.texture = LINK
	cable.texture_mode = Line2D.LINE_TEXTURE_TILE
	cable.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	cable.width = 4
	cable.points = PackedVector2Array([a, b])
	host.add_child(cable)


func _hoist() -> void:
	_paint(self, preload("../mechanism_art/gantry.png"), Vector2(510, Y), Vector2(197, 225))
	_platform("SuspendedFerry", Vector2(DOCK[0], Y), 90)
	for x in [-31, 31]:
		_chain(_deck, Vector2(x, -194), Vector2(x, -22))
	_paint(_deck, preload("../mechanism_art/trolley.png"), Vector2(0, -194), Vector2(47, 30))
	_paint(_deck, preload("cradle.png"), Vector2.ZERO, Vector2(45, 26))
	for x in [395, 625]:
		_station(x)
	_paint(self, preload("register.png"), Vector2(857, Y), Vector2(21, 52))
	_register = _lamp(self, Vector2(857, Y - 42), 78)


func _crossing(delta: float) -> void:
	for i in 2:
		_dial(i, (not _armed or i != _bank) and _trip < 0, delta)
	_register.modulate.a = 0.54 + 0.18 * sin(3 * _clock)
	if _trip < 0:
		# Wait for the rider to come to rest inside the suspension points.
		if _armed and _actor.is_on_floor() and absf(_actor.velocity.x) < 14 \
				and absf(_feet().x - DOCK[_bank]) < 29 and absf(_feet().y - Y) < 2:
			_trip = 0.0
			_armed = false
			if _bank == 0:
				_ferried = true
		return
	_trip += delta
	_deck.position.x = lerpf(DOCK[_bank], DOCK[1 - _bank], smoothstep(0, FERRY_TIME, _trip))
	if _trip >= FERRY_TIME:
		_bank = 1 - _bank
		_trip = -1.0


func _incline() -> void:
	_paint(self, preload("trestle.png"), Vector2(220, Y), Vector2(0, 150))
	_chain(self, Vector2(240, 114), Vector2(800, 198))
	for x in [240, 800]:
		_wheels.append(_paint(self, FLYWHEEL, Vector2(x, _grade(x)+4), Vector2(16, 16)))
	_cart = Node2D.new()
	_cart.name = "CoalWagon"
	_cart.rotation = atan(0.15)
	add_child(_cart)
	_paint(_cart, preload("wagon.png"), Vector2.ZERO, Vector2(50, 60))
	for x in [-31, 31]:
		var wheel := _paint(_cart, FLYWHEEL, Vector2(x, -9), Vector2(16, 16))
		wheel.scale *= 9.0 / 13.0
		_wheels.append(wheel)
	for x in [440, 600]:
		_signal_lamps.append(_lamp(self, Vector2(x, _grade(x)+12), 75))
	_station(520)
	_truck(0)


func _grade(x: float) -> float:
	return Y - 150.0 + (x - 220) * 0.15


func _can_brake() -> bool:
	return _braking < 0 and absf(_cart.position.x - 520) <= 80


func _truck(delta: float) -> void:
	if completed:
		return
	var x := 520.0 - 206 * cos(_clock * 0.94)
	if _braking >= 0:
		_braking = minf(BRAKE_TIME, _braking + delta)
		x = _initial_x + _speed * _braking * (1.0 - 0.5 * _braking / BRAKE_TIME)
		completed = _braking >= BRAKE_TIME
	_cart.position = Vector2(x, _grade(x))
	for i in _wheels.size():
		_wheels[i].rotation = x * sqrt(1.0 + 0.15 * 0.15) / (13 if i < 2 else 9)
	_dial(0, _can_brake(), delta)
	for lamp in _signal_lamps:
		lamp.modulate.a = 1.0 if _can_brake() else 0.19


func _pumps() -> void:
	for i in 2:
		var x: float = PUMPS[i]
		_paint(self, preload("brace.png"), Vector2(x+103, Y), Vector2(44, 136))
		var folds := _paint(self, preload("bellows.png"), Vector2(x+38, 167), Vector2(0, 29))
		_bellows.append(folds)
		_paint(self, preload("wind_pipe.png"), Vector2(x-36, 157), Vector2.ZERO)
		_station(VALVES[i])


func _gusts(delta: float) -> void:
	var p := _feet()
	for i in 2:
		var x: float = PUMPS[i]
		var phase := 2.35 * _clock + PI * i
		var length := 0.85 + 0.15 * cos(phase)
		var pressure := maxf(0.0, sin(phase)) * (0.0 if _closed[i] else 1.0)
		_pressure[i] = pressure
		_bellows[i].scale.x = move_toward(_bellows[i].scale.x, 0.25 * (0.70 if _closed[i] else length), delta * 0.16)
		_dial(i, not _closed[i], delta)
		if pressure > 0 and p.x > x-209 and p.x < x-36 and p.y > 202 and p.y < Y+3:
			var controller := _actor.get_node_or_null("PlayerController")
			if controller != null:
				controller.add_environment(Vector2(-76, -38) * pressure, 0.0)
	queue_redraw()


func _draw() -> void:
	if _room == "B3":
		_spray()
		return
	if _room != "B2":
		return
	for i in 2:
		var power: float = _pressure[i]
		if power < 0.01:
			continue
		for j in 24:
			var t := fposmod(_clock * 1.37 + j * 0.618, 1.0)
			var flutter := sin(t * TAU + j) * 2
			var a := Vector2(PUMPS[i] - 36 - t * 173, 246 + (j % 7 - 3) * (2 + t*4.8) + flutter)
			var b := a + Vector2(-4 - 16 * power, flutter * 0.37)
			var color := Color(0.86, 0.91, 0.95, (1.0 - t) * power * 0.65)
			draw_line(a, b, color, 0.6 + (j % 3) * 0.19, true)


func _spray() -> void:
	if _cycle <= 0 or _cycle >= LIFT:
		return
	# Water leaves the rose in staggered droplets. Truncate each streak
	# at its moving contact point so it cannot pass through the mould.
	var span := _deck.position.y - 150
	for x in [430, 502]:
		for j in 52:
			var age := fposmod(_cycle + j * 0.3753, 0.64)
			if age > _cycle or _cycle - age > LIFT - 0.48:
				continue
			var height := 95 * age + 490 * age * age
			if height >= span:
				continue
			var lateral := (j % 9 - 4) * 2.3
			var at := Vector2(x + lateral * (1 + age * 3), 150 + height)
			var end := at + Vector2(lateral * 0.075, minf(span - height, 3 + 18 * age))
			draw_line(at, end, Color(0.61, 0.84, 0.96, 0.52), 1.2, true)


func _casting_table() -> void:
	_paint(self, preload("quench.png"), Vector2(466, Y), Vector2(156, 182))
	_platform("CastingTable", Vector2(466, Y + 89), 132)
	for x in [-36, 36]:
		_paint(_deck, preload("piston.png"), Vector2(x, 22), Vector2(16, 0))
	_mould = _paint(_deck, preload("mould.png"), Vector2.ZERO, Vector2(66, 0))
	_heat = _lamp(_deck, Vector2(0, 13), 201)
	_heat.scale.y *= 0.63
	for x in [360, 571]:
		_station(x)
	_cool(0)


func _cool(delta: float) -> void:
	if completed:
		return
	for i in 2:
		_dial(i, _cycle < 0, delta)
	if _cycle >= 0:
		queue_redraw()
		_cycle += delta
		if _cycle >= LIFT + HOLD + LOWER:
			_cycle = -1
	var lift := smoothstep(0.35, LIFT, _cycle) - smoothstep(LIFT+HOLD, LIFT+HOLD+LOWER, _cycle)
	_deck.position.y = Y + 89 * (1.0 - lift)
	var cold := smoothstep(0, LIFT, _cycle) - smoothstep(LIFT+HOLD-1.25, LIFT+HOLD, _cycle)
	# Once the far bearing catches, the plunger stays extended until room exit.
	var across := _feet().x >= 545 if _from_west else _feet().x <= 387
	if _cycle >= LIFT and _cycle <= LIFT+HOLD and across and _actor.is_on_floor():
		completed = true
		cold = 1.0
	_heat.modulate.a = (1.0 - cold) * (0.89 + 0.11*sin(_clock * 18))
	_mould.modulate = Color(2.8, 0.74, 0.42).lerp(Color(1.2, 1.35, 1.56), cold)
