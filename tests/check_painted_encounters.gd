extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tests/check_painted_encounters.gd
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, line: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL ", line)
	else:
		print("ok ", line)


func run() -> void:
	# Load after autoloads have entered the SceneTree.
	var module = load("res://scripts/painted/encounters/encounter.gd")
	for id in ["A2", "A3", "A5", "A6", "B4", "A1"]:
		var room := Node2D.new()
		room.position = Vector2(-83, 20)
		root.add_child(room)
		var ground := StaticBody2D.new()
		var foot := CollisionShape2D.new()
		var slab := RectangleShape2D.new()
		slab.size = Vector2(1024, 28)
		foot.shape = slab
		foot.position = Vector2(512, 300)
		ground.add_child(foot)
		room.add_child(ground)
		var player = load("res://scenes/player/Player.tscn").instantiate()
		player.position = Vector2(88, 286)
		room.add_child(player)
		var arena = module.new()
		room.add_child(arena)
		arena.setup(id, player, 286.0)
		if id == "A1":
			check(arena.cleared and arena.hint().is_empty(), "A1 stays peaceful")
			room.queue_free()
			break
		check(not arena.cleared and arena.hint() != "", id+" has combat and a prompt")
		for frame in 65:
			# Fast-forwarding the simulation should not elongate wall-clock hit stops.
			Engine.time_scale = 1.0
			await physics_frame
		for foe in arena.fighters:
			check(foe.position.x >= 460 and foe.position.x <= 780 and foe.position.y == 286, id+" on deck")
		var parried := false
		var first_gap := false
		var fire := false
		var dodge := -1
		var hp_before := 0
		var target := 0.0
		var rage := false
		for frame in 1500:
			Engine.time_scale = 1.0
			Input.action_release(&"move_right")
			Input.action_release(&"move_left")
			if arena.cleared:
				break
			Input.action_release(&"attack")
			if arena.fighters.is_empty():
				first_gap = true
			elif id == "A3" and arena.wave == 1:
				# At 126/s, 50 pixels allows the opening 180ms of windup.
				if player.position.x < 423.0:
					Input.action_press(&"move_right")
				for bolt in arena.get_children():
					if bolt.has_method("can_deflect"):
						if bolt.deflected:
							parried = true
						elif absf(bolt.position.x - player.position.x - 50.0) <= 1.05:
							Input.action_press(&"attack")
			else:
				var foe = arena.fighters[0]
				if foe.enraged:
					rage = true
				if not fire and "地面开裂" in arena.hint():
					fire = true
					dodge = frame
					target = foe._strike.global_position.x
					hp_before = player.health.current
					Input.action_press(&"dash")
				if dodge >= 0:
					if frame > dodge:
						Input.action_release(&"dash")
					if frame < dodge+33:
						Input.action_press(&"move_right")
					if frame == dodge+61:
						check(is_equal_approx(target, foe._strike.global_position.x), "A6 ground target stayed locked")
						check(absf(target-player.global_position.x) > 47 and hp_before == player.health.current,
								"A6 dashed beyond locked hazard and avoided damage")
					if frame < dodge+76:
						await physics_frame
						continue
				var gap: float = foe.position.x - player.position.x
				if gap > 33:
					Input.action_press(&"move_right")
				if dodge >= 0 and gap < -33:
					Input.action_press(&"move_left")
				if absf(gap) < 40 and frame%20 == 0 and (not rage or fire):
					Input.action_press(&"attack")
			await physics_frame
		Input.action_release(&"attack")
		Input.action_release(&"move_left")
		Input.action_release(&"dash")
		print(id," HP ",player.health.current," wave ",arena.wave," pos ",player.position)
		Input.action_release(&"move_right")
		check(arena.cleared and player.health.current > 0, id+" cleared with attack input")
		check(arena.hint().is_empty(), id+" removed prompt")
		if id == "A3":
			check(parried, "A3 real parry sent bolt back")
		if id == "A5":
			check(first_gap and arena.wave == 2, "A5 remained locked between waves")
		if id == "A6":
			check(rage and fire, "A6 second phase telegraphed")
		room.queue_free()
		await process_frame
	await process_frame
	print(checks," checks, ",failures," failed")
	quit(failures)
