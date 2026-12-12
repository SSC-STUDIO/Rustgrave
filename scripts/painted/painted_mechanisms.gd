extends Node2D
## Local positions are measured in 640×360 logical world units, like the player's feet.
## A solid deck and its art share one transform. The suspended loads run on rear rails.
signal changed(label: String)

const FLYWHEEL := preload("mechanism_art/flywheel.png")
const GLOW := preload("mechanism_art/glow.png")
const LINK := preload("mechanism_art/link.png")
const STONES := [
	preload("mechanism_art/arch_0.png"),
	preload("mechanism_art/arch_1.png"),
	preload("mechanism_art/arch_2.png"),
]
const HINGE := Vector2(414, 264)
const BRIDGE_ANGLE := -56.0 * PI / 180.0
const TIP_EYE := Vector2(164.0, 3.0)
const PULLEY := Vector2(385.0, 39.0)
const CHANDELIER_PIN := Vector2(535, 35)
const SPAN := 130.0 / 3.0
const GRAVITY := 980.0

var activated := false
var _room: String
var _player: CharacterBody2D
var _clock := 0.0
var _timer := 0.0
var _control: Vector2
var _wheel: Sprite2D
var _halo: Sprite2D
var _add := CanvasItemMaterial.new()
var _swing := 0.0
var _omega := 0.0
var _cables: Array[Line2D] = []
var _cargo: Sprite2D
var _trolley: Sprite2D
var _bridge: AnimatableBody2D
var _weight: Sprite2D
var _sprocket: Sprite2D
var _guide: Sprite2D
var _chandelier: Sprite2D
var _rim: AnimatableBody2D
var _flames: Array[Sprite2D] = []
var _stones: Array[AnimatableBody2D] = []
var _cracks: Array[Line2D] = []
var _failure := -1.0
var _first_stone := 0


func setup(room_id: String, actor: CharacterBody2D) -> void:
	_room = room_id
	_player = actor
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_control = Vector2(352 if _room == "A14" else 340, 264 if _room == "A9" else 286)
	match _room:
		"A1":
			_setup_carriage()
		"A9":
			_setup_bridge()
		"A14":
			_setup_chapel()
	_paint(self, preload("mechanism_art/console.png"), _control, Vector2(18,43))
	_wheel = _gear(_control + Vector2(0, -28), 12)
	_halo = _glow(self, _wheel.position, 50)
	reset_devices()


func load_delivered() -> bool:
	return _room == "A1" and _timer >= 9.

func _close_enough() -> bool:
	if not is_instance_valid(_player):
		return false
	var offset := to_local(_player.global_position) - _control
	return absf(offset.x) <= 44.0 and absf(offset.y) <= 30.0


func prompt() -> String:
	if activated or not _close_enough():
		return ""
	match _room:
		"A1": return "启动运棺机"
		"A9": return "放下吊桥"
		"A14": return "升起吊灯"
	return ""


func use() -> bool:
	if prompt().is_empty():
		return false
	activated = true
	_timer = 0.0
	changed.emit({"A1":"绞盘咬合，运棺链开始收紧。","A9":"配重上升，吊桥正在下放。","A14":"收起吊灯，留意脚下的裂纹。"}[_room])
	return true


func reset_devices() -> void:
	activated = false
	_timer = 0.0
	_swing = 0.0
	_omega = 0.0
	_wheel.rotation = 0.0
	match _room:
		"A1": _update_carriage(0.0)
		"A9": _update_bridge()
		"A14":
			repair_arch()
			_update_lights(0.0)


func _physics_process(delta: float) -> void:
	if _wheel == null:
		return
	_clock += delta
	if activated:
		_timer += delta
	_wheel.rotation = TAU * 3 * smoothstep(0.0, 2.6, _timer)
	_halo.modulate.a = 0.07 if activated else 0.35 + 0.1 * sin(_clock * 3.2)
	match _room:
		"A1": _update_carriage(delta)
		"A9": _update_bridge()
		"A14":
			_update_lights(delta)
			_update_arch(delta)


func _paint(host: Node2D, tex: Texture2D, point: Vector2, pivot: Vector2) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = tex
	item.centered = false
	item.scale = Vector2(0.25, 0.25)
	item.offset = -pivot * 4
	item.position = point
	host.add_child(item)
	return item


func _gear(center: Vector2, radius: float) -> Sprite2D:
	var sprite := _paint(self, FLYWHEEL, center, Vector2(16,16))
	sprite.scale *= radius / 13.0
	return sprite


func _glow(host: Node2D, center: Vector2, diameter: float) -> Sprite2D:
	var halo := _paint(host, GLOW, center, Vector2(22.5,22.5))
	halo.scale *= diameter / 45
	halo.material = _add
	return halo


func _chain(start: Vector2, end: Vector2, size := 3.8) -> Line2D:
	var chain := Line2D.new()
	chain.width = size
	chain.texture = LINK
	chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	chain.texture_mode = Line2D.LINE_TEXTURE_TILE
	chain.points = PackedVector2Array([start, end])
	add_child(chain)
	_cables.append(chain)
	return chain


func _platform(label: String, start: Vector2, width: float, depth: float) -> AnimatableBody2D:
	var body := AnimatableBody2D.new()
	body.name = label
	body.sync_to_physics = true
	body.position = start
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, depth)
	collider.shape = box
	collider.position = box.size * 0.5
	body.add_child(collider)
	add_child(body)
	return body


func _setup_carriage() -> void:
	_paint(self, preload("mechanism_art/gantry.png"), Vector2(349,286), Vector2(0,225))
	for i in 2:
		_chain(Vector2.ZERO, Vector2.DOWN)
	_trolley = _paint(self, preload("mechanism_art/trolley.png"), Vector2.ZERO, Vector2(47,30))
	_cargo = _paint(self, preload("mechanism_art/coffin.png"), Vector2.ZERO, Vector2(50,4))


func _update_carriage(delta: float) -> void:
	# Rise, traverse, then settle on the receiving floor. Both sling ends
	# move in parallel, so the iron-bound bier remains level as it swings.
	var lift := smoothstep(0.2, 2.3, _timer) - smoothstep(6.8, 9.0, _timer)
	var stroke := clampf((_timer - 2.5) / 3.9, 0.0, 1.0)
	var distance := 234.0
	var acceleration := 0.0
	if stroke > 0 and stroke < 1:
		acceleration = distance * (6 - 12 * stroke) / (3.9 * 3.9)
	var length := 164.0 - 97 * lift
	_omega += ((-GRAVITY * sin(_swing) - acceleration * cos(_swing)) / length - _omega * 1.75) * delta
	_swing = (_swing + _omega * delta) * minf(1, lift * 6)
	_trolley.position = Vector2(430 + distance * smoothstep(0.0, 1.0, stroke), 92)
	_cargo.position = _trolley.position + Vector2.DOWN.rotated(_swing) * length
	for i in 2:
		var eye := Vector2(-31 if i == 0 else 31,0)
		_cables[i].points = PackedVector2Array([_trolley.position + eye, _cargo.position + eye])


func _setup_bridge() -> void:
	_paint(self, preload("mechanism_art/tower.png"), Vector2(332,264), Vector2(0,245))
	_chain(PULLEY, HINGE, 4.5)
	_chain(Vector2(351,44), PULLEY, 3.7)
	_guide = _gear(Vector2(351,39),9)
	_weight = _paint(self, preload("mechanism_art/weight.png"), Vector2.ZERO, Vector2(10,5))
	_sprocket = _gear(PULLEY, 16)
	_bridge = _platform("Drawbridge", HINGE, 172, 11)
	_paint(_bridge, preload("mechanism_art/bridge.png"), Vector2.ZERO, Vector2(0,6))
	_paint(self, preload("mechanism_art/shoe.png"), HINGE, Vector2(20,0))
	var shoe := _paint(self, preload("mechanism_art/shoe.png"), Vector2(586,264), Vector2(20,0))
	shoe.flip_h = true
	shoe.offset.x = -36
	_gear(HINGE + Vector2(1,4), 7)


func _update_bridge() -> void:
	var angle := BRIDGE_ANGLE * (1.0 - smoothstep(0.0, 3.25, _timer))
	var end := HINGE + TIP_EYE.rotated(angle)
	# Two supporting strands share the counterweight. Pay out one metre
	# at the leaf and the sliding weight rises half a metre.
	var travel := PULLEY.distance_to(end) - PULLEY.distance_to(HINGE + TIP_EYE.rotated(BRIDGE_ANGLE))
	_weight.position = Vector2(351,190 - 0.5 * travel)
	_cables[0].set_point_position(1, end)
	_cables[1].points = PackedVector2Array([Vector2(354,48),_weight.position + Vector2(3,0),
			_weight.position - Vector2(3,0),Vector2(348,39),PULLEY])
	_guide.rotation = travel / 8
	_sprocket.rotation = travel / 14
	_bridge.rotation = angle


func _setup_chapel() -> void:
	for x in [352,523]:
		_paint(self, preload("mechanism_art/pulley.png"), Vector2(x,35), Vector2(23,54))
		var drum := _gear(Vector2(x,35),13)
		if x == 352:
			_guide = drum
		else:
			_sprocket = drum
	_chain(Vector2(341,259), Vector2(340,35),3.45)
	_chain(Vector2(352,23), Vector2(523,23),3.45)
	_chain(CHANDELIER_PIN, CHANDELIER_PIN + Vector2.DOWN)
	_rim = _platform("CandleRing",Vector2(499,250),72,17)
	_chandelier = _paint(self, preload("mechanism_art/chandelier.png"), Vector2.ZERO, Vector2(48,5))
	for side in [-1,1]:
		for i in 3:
			# The parent artwork is at quarter scale.
			var wick := Vector2(side * (12 + 13*i),15 + 8*i) * 4
			var halo := _glow(_chandelier, wick, 184)
			halo.modulate.a = 0.39
			var flame := _glow(_chandelier, wick - Vector2(0,7), 60)
			_flames.append(flame)
	for i in 3:
		var part := _platform("VaultStone%d" % i, _stone_pos(i), SPAN, 12)
		var block := _paint(part, STONES[i], Vector2.ZERO, Vector2(0,2))
		block.scale.x *= SPAN / 44
		_stones.append(part)
		var crack := Line2D.new()
		crack.width = 0.82
		crack.default_color = Color(1.0,0.76,0.4,0.75)
		crack.points = PackedVector2Array([Vector2(20,0),Vector2(23,4),Vector2(19,8),Vector2(25,15)])
		part.add_child(crack)
		_cracks.append(crack)


func chandelier_center() -> Vector2:
	return _chandelier.position + Vector2(0,22)

func _update_lights(delta: float) -> void:
	var travel := smoothstep(0.0, 2.8, _timer)
	var length := 192 - travel * 138
	_guide.rotation = -travel * 138 / 12
	_sprocket.rotation = _guide.rotation
	# Angular acceleration scales with rope length. A light cross-draft
	# keeps the fixture in motion even before the winch is engaged.
	_omega += (-GRAVITY / length * sin(_swing) - 0.35*_omega + 0.13*sin(2.5*_clock)) * delta
	_swing = clampf(_swing + _omega * delta, -0.15, 0.15)
	_chandelier.position = CHANDELIER_PIN + Vector2.DOWN.rotated(_swing) * length
	_chandelier.rotation = _swing * 0.52
	_rim.transform = Transform2D(_chandelier.rotation, _chandelier.position + Vector2(-36,22).rotated(_chandelier.rotation))
	_cables[2].set_point_position(1, _chandelier.position)
	for i in _flames.size():
		var flicker := sin(_clock * 7.8 + i) * 0.07 + sin(_clock * 15 + i*3) * 0.05
		_flames[i].scale = Vector2(.13 + .16*flicker, .33 + .4*flicker)
		_flames[i].modulate = Color(2.3,2.0,1.5,0.88 + flicker)


func _stone_pos(i: int) -> Vector2:
	return Vector2(430 + SPAN * i,286)


func repair_arch() -> void:
	_failure = -1.0
	for i in 3:
		_stones[i].transform = Transform2D(0.0, _stone_pos(i))
		_stones[i].collision_layer = 1
		_stones[i].show()
		_cracks[i].hide()


func _update_arch(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var foot := to_local(_player.global_position)
	if _failure < 0.0:
		if _player.is_on_floor() and foot.x > 430 and foot.x < 560 and absf(foot.y-286) < 2:
			_first_stone = clampi(floori((foot.x - 430) / SPAN), 0,2)
			_failure = 0.0
			changed.emit("石拱开裂，快离开！")
		return
	_failure += delta
	if _failure > 2.5:
		return
	for i in 3:
		var t := _failure - absf(i - _first_stone)*0.30
		if t <= 0:
			continue
		var part := _stones[i]
		var fall := t - 0.74
		if fall < 0:
			_cracks[i].show()
			part.position = _stone_pos(i) + Vector2(0.6*sin(51*t), 0.6*cos(69*t))
		elif fall < 0.67:
			# Release contact once the stone accelerates faster than a
			# supported character. Avoid pushing the player into the bank.
			part.collision_layer = 0
			part.transform = Transform2D((i-1.25)*fall*1.1,
					_stone_pos(i) + Vector2((i-1)*fall*13,GRAVITY * fall * fall * 0.5))
		else:
			part.hide()
