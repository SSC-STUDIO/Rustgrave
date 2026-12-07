extends TestCase
## Geometry regression for route checks. Physics input checks live below separately.


func setup() -> void:
	SaveData.delete_save()
	SaveData.flags.clear()
	SaveData.pending_spawn = Vector2.INF
	Director.abort()


func teardown() -> void:
	SaveData.delete_save()
	SaveData.flags.clear()
	SaveData.pending_spawn = Vector2.INF
	Director.abort()
	Input.action_release("jump")
	Input.action_release("move_right")
	Input.action_release("move_left")


func _solid(host: Node2D, at: Vector2, size: Vector2) -> void:
	var p := SolidPlatform.new()
	p.position = at
	p.size = size
	host.add_child(p)


func test_a_long_floor_does_not_teleport_the_route_through_a_wall() -> void:
	var host := Node2D.new()
	add_child(host)
	_solid(host, Vector2(0, 320), Vector2(640, 80))
	_solid(host, Vector2(300, 120), Vector2(32, 200))
	ok(not LevelSanity.is_reachable(host, Vector2(96, 320), Vector2(480, 320), false),
			"a wall splits an otherwise continuous floor into disconnected regions")


## A solid that has its own walkable top is a step you stand on, not a wall:
## the floor beneath it must stay walkable, or a two-step climb reads as a wall
## and everything east of it becomes unreachable (level03's street to plaza).
func test_a_step_standing_on_the_floor_does_not_split_it() -> void:
	var host := Node2D.new()
	add_child(host)
	_solid(host, Vector2(0, 320), Vector2(640, 80))
	# Two stacked 32px steps on the floor, both with their own top at y=256.
	_solid(host, Vector2(300, 288), Vector2(48, 32))
	_solid(host, Vector2(300, 256), Vector2(48, 32))
	await flush(1)
	ok(LevelSanity.is_reachable(host, Vector2(96, 320), Vector2(560, 320), false),
			"the street under a step pair stays walkable, so the route runs through")


func test_route_uses_real_gap_and_collision_envelope() -> void:
	var a := LevelSanity.TopSeg.new(0, 64, 320, "A")
	var b := LevelSanity.TopSeg.new(136, 200, 320, "B")
	ok(not LevelSanity._can_hop(a, b), "old 72px magic number is not a jump")
	var near := LevelSanity.TopSeg.new(80, 144, 320, "Near")
	var walls: Array[Rect2] = [Rect2(72, 0, 16, 400)]
	ok(not LevelSanity._can_hop(a, near, walls), "route graph checks body clearance along the arc")


func test_is_reachable_rejects_unreachable_elevated_platforms_unless_hover_opted_in() -> void:
	var host := Node2D.new()
	add_child(host)
	_solid(host, Vector2(0, 320), Vector2(640, 80))
	_solid(host, Vector2(200, 264), Vector2(96, 16))  # 56px above floor
	_solid(host, Vector2(360, 283), Vector2(96, 16))  # 37px above floor
	await flush(1)
	ok(not LevelSanity.is_reachable(host, Vector2(64, 320), Vector2(248, 264), false),
			"56px elevated platform must not pass default is_reachable()")
	ok(not LevelSanity.is_reachable(host, Vector2(64, 320), Vector2(408, 283), false),
			"37px elevated platform must not pass default is_reachable()")
	ok(not LevelSanity.is_reachable(host, Vector2(64, 320), Vector2(120, 288), false),
			"32px hovering pickup over floor requires explicit hover opt-in")
	ok(LevelSanity.is_reachable(host, Vector2(64, 320), Vector2(120, 288), false, LevelSanity.PICKUP_HOVER_MAX),
			"32px hovering pickup over floor passes with PICKUP_HOVER_MAX")
	host.free()
	await flush(1)
