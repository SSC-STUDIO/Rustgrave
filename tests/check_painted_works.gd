extends SceneTree
## godot --headless --fixed-fps 60 --script res://tests/check_painted_works.gd
const Assembly := preload("res://scripts/painted/works/assembly.gd")

class GustProbe extends Node:
	var maximum := 0.0
	func add_environment(push: Vector2, _drag: float) -> void:
		maximum = maxf(maximum, -push.x)

var room: Node2D
var actor: CharacterBody2D
var device: Assembly
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		push_error(label)
		failures += 1


func _bank(x0: float, x1: float) -> void:
	var ground := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var foot := RectangleShape2D.new()
	foot.size = Vector2(x1 - x0, 72)
	collider.shape = foot
	collider.position = Vector2((x0+x1)*0.5, Assembly.Y+36)
	ground.add_child(collider)
	room.add_child(ground)


func _step(frames: int, velocity := 0.0) -> void:
	for i in frames:
		await physics_frame
		actor.velocity.x = velocity
		actor.velocity.y = minf(410, actor.velocity.y + 980.0/60.0)
		actor.move_and_slide()


func _run() -> void:
	for id in ["A4", "B1", "B2", "B3"]:
		room = Node2D.new()
		room.position.x = -102.0
		root.add_child(room)
		actor = CharacterBody2D.new()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(14, 26)
		shape.shape = box
		shape.position = Vector2(0, -13)
		actor.add_child(shape)
		actor.collision_layer = 2
		actor.collision_mask = 1
		actor.floor_snap_length = 4
		room.add_child(actor)
		if id == "A4":
			_bank(0, 420)
			_bank(600, 1024)
		elif id == "B3":
			_bank(0, 400)
			_bank(532, 1024)
		else:
			_bank(0, 1024)
		actor.position = Vector2(117, Assembly.Y)
		device = Assembly.new()
		room.add_child(device)
		device.setup(id, actor)
		await _step(6)
		_check(not device.completed and not device.hint().is_empty(), id+" has an objective")
		_check(device.prompt().is_empty() and not device.use(), id+" rejects distant interaction")
		match id:
			"A4": await _ferry()
			"B1": await _wagon()
			"B2": await _valves()
			"B3": await _table()
		_check(device.completed and device.hint().is_empty(), id+" complete")
		room.queue_free()
		await process_frame
	print("Foundry assemblies: %d checks, %d failed" % [checks, failures])
	quit(mini(1, failures))


func _ferry() -> void:
	actor.position.x = 395
	_check(device.use() and not device.use(), "hoist engages only once")
	await _step(90)
	_check(is_equal_approx(device._deck.position.x, 465.0), "no premature departure")
	await _step(39, 108)
	var left := actor.position
	await _step(128)
	_check(absf(actor.position.x - left.x - 90.0) < 2.0 and actor.is_on_floor(),
			"moving collision carries idle rider from bank to bank")
	await _step(165, 108)
	_check(actor.position.x > 820 and not device.completed, "right bank reachable before reading")
	_check(device.use() and not device.use(), "ledger is recovered once")
	actor.position.x = 395
	_check(device.use(), "stranded rider can call the hoist")
	await _step(123)
	_check(is_equal_approx(device._deck.position.x, 465.0), "empty return engages left bearing")


func _wagon() -> void:
	actor.position.x = 520
	_check(not device.use(), "brake engages only in marked zone")
	await _step(90)
	_check(device.use() and not device.use(), "brake accepts one pull")
	var before := device._cart.position
	await _step(35)
	var after := device._cart.position
	_check(after.x > before.x and after.y > before.y, "stopping distance follows incline")
	await _step(90)
	_check(after.is_equal_approx(device._cart.position), "braked cart cannot restart")


func _valves() -> void:
	var gust := GustProbe.new()
	gust.name = "PlayerController"
	actor.add_child(gust)
	actor.position.x = 210
	await _step(160)
	_check(gust.maximum > 70 and gust.maximum < 108, "wind is strong but traversable")
	actor.position.x = 307
	_check(device.use() and not device.use() and not device.completed, "west valve seals independently")
	gust.maximum = 0
	await _step(160)
	_check(is_zero_approx(gust.maximum), "closed supply no longer applies pressure")
	actor.position.x = 723
	_check(device.use(), "east valve seals")


func _table() -> void:
	actor.position.x = 360
	_check(device.use() and not device.use(), "start cooling")
	await _step(460)
	_check(device._deck.position.y > 350 and not device.completed, "missed opportunity resets")
	_check(device.use(), "cooling can be retried")
	await _step(116)
	_check(is_equal_approx(device._deck.position.y, Assembly.Y), "mould is flush with both banks")
	await _step(116, 108)
	_check(actor.is_on_floor() and actor.position.x > 550, "cooled crossing is physically walkable")
	await _step(310)
	_check(is_equal_approx(device._deck.position.y, Assembly.Y), "latch keeps the route open")
	device.queue_free()
	await process_frame
	device = Assembly.new()
	room.add_child(device)
	device.setup("B3", actor)
	_check(device.use(), "return through the room from the east")
	await _step(116)
	_check(not device.completed, "cooling alone is not a crossing")
	await _step(120, -108)
	_check(actor.position.x < 385 and actor.is_on_floor(), "return reaches west bank")
