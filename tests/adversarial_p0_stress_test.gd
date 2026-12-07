extends TestCase
## Empirical Adversarial Stress Test Suite for Phase 0
## Covers Health.quiet, take_damage edge conditions, and Player arena depth / jump z-axis isolation.


var _hit_events: Array = []


func setup() -> void:
	if get_tree().paused:
		get_tree().paused = false
	_hit_events.clear()
	if not GameEvents.hit.is_connected(_on_game_hit):
		GameEvents.hit.connect(_on_game_hit)


func teardown() -> void:
	if GameEvents.hit.is_connected(_on_game_hit):
		GameEvents.hit.disconnect(_on_game_hit)
	_hit_events.clear()


func _on_game_hit(attacker: Node, target: Node, amount: int) -> void:
	_hit_events.append({
		"attacker": attacker,
		"target": target,
		"amount": amount,
	})


# -----------------------------------------------------------------------------
# 1. Health.take_damage Edge Conditions & GameEvents.hit Verification
# -----------------------------------------------------------------------------

func test_quiet_null_attacker_no_player_no_hit_signal() -> void:
	var dummy_host := Node2D.new()
	dummy_host.name = "DummyHost"
	add_child(dummy_host)
	var hp := Health.new()
	hp.name = "Health"
	hp.quiet = true
	dummy_host.add_child(hp)
	await flush(1)

	_hit_events.clear()
	var took := hp.take_damage(2, null)
	ok(took, "Damage should be taken with null attacker")
	eq(hp.current, hp.max_hp - 2, "HP should decrease by 2")
	eq(_hit_events.size(), 0, "GameEvents.hit must NOT be emitted when quiet=true and attacker=null on non-player")
	dummy_host.queue_free()


func test_quiet_player_attacker_emits_hit_signal() -> void:
	var dummy_host := Node2D.new()
	dummy_host.name = "VictimAI"
	add_child(dummy_host)
	var hp := Health.new()
	hp.name = "Health"
	hp.quiet = true
	dummy_host.add_child(hp)

	# Direct player attacker
	var player_node := Node2D.new()
	player_node.name = "FakePlayer"
	player_node.add_to_group("player")
	add_child(player_node)
	await flush(1)

	_hit_events.clear()
	var took := hp.take_damage(1, player_node)
	ok(took, "Damage should succeed")
	eq(_hit_events.size(), 1, "GameEvents.hit MUST be emitted when attacker is in group 'player'")
	if _hit_events.size() > 0:
		eq(_hit_events[0]["attacker"], player_node)
		eq(_hit_events[0]["target"], dummy_host)
		eq(_hit_events[0]["amount"], 1)

	# Sub-node attacker (e.g. projectile or hitbox child of player)
	var child_hitbox := Node2D.new()
	child_hitbox.name = "HitboxChild"
	player_node.add_child(child_hitbox)
	await flush(1)

	# Burn iframe
	hp._hit_iframe = 0.0
	_hit_events.clear()
	var took_child := hp.take_damage(1, child_hitbox)
	ok(took_child, "Damage should succeed from child hitbox")
	eq(_hit_events.size(), 1, "GameEvents.hit MUST be emitted when attacker's parent is in group 'player'")

	player_node.queue_free()
	dummy_host.queue_free()


func test_quiet_player_victim_emits_hit_signal() -> void:
	var player_host := Node2D.new()
	player_host.name = "PlayerHost"
	player_host.add_to_group("player")
	add_child(player_host)
	var hp := Health.new()
	hp.name = "Health"
	hp.quiet = true
	player_host.add_child(hp)

	var enemy_attacker := Node2D.new()
	enemy_attacker.name = "EnemyAttacker"
	add_child(enemy_attacker)
	await flush(1)

	# Enemy attacker hits player victim with quiet=true
	_hit_events.clear()
	var took := hp.take_damage(1, enemy_attacker)
	ok(took, "Player victim should take damage")
	eq(_hit_events.size(), 1, "GameEvents.hit MUST be emitted when victim host is in group 'player'")
	if _hit_events.size() > 0:
		eq(_hit_events[0]["attacker"], enemy_attacker)
		eq(_hit_events[0]["target"], player_host)

	# Null attacker hitting player victim with quiet=true (e.g. environmental hazard)
	hp._hit_iframe = 0.0
	_hit_events.clear()
	var took_null := hp.take_damage(1, null)
	ok(took_null, "Player victim should take damage from null attacker")
	eq(_hit_events.size(), 1, "GameEvents.hit MUST be emitted when victim is player even if attacker is null")

	player_host.queue_free()
	enemy_attacker.queue_free()


func test_quiet_ai_vs_ai_strictly_suppressed() -> void:
	var vic := Node2D.new()
	vic.name = "MinionVic"
	add_child(vic)
	var hp := Health.new()
	hp.name = "Health"
	hp.quiet = true
	vic.add_child(hp)

	var atk := Node2D.new()
	atk.name = "MinionAtk"
	add_child(atk)
	await flush(1)

	_hit_events.clear()
	var took := hp.take_damage(1, atk)
	ok(took, "Damage taken")
	eq(_hit_events.size(), 0, "AI vs AI must NOT emit GameEvents.hit when quiet=true")

	# Flip quiet to false
	hp._hit_iframe = 0.0
	hp.quiet = false
	_hit_events.clear()
	var took2 := hp.take_damage(1, atk)
	ok(took2, "Damage taken")
	eq(_hit_events.size(), 1, "AI vs AI MUST emit GameEvents.hit when quiet=false")

	vic.queue_free()
	atk.queue_free()


func test_force_quiet_overrides() -> void:
	var vic := Node2D.new()
	add_child(vic)
	var hp := Health.new()
	hp.quiet = false
	vic.add_child(hp)
	var atk := Node2D.new()
	add_child(atk)
	await flush(1)

	# quiet=false, but force_quiet=true
	_hit_events.clear()
	hp.take_damage(1, atk, true)
	eq(_hit_events.size(), 0, "force_quiet=true should suppress hit signal even when quiet=false")

	# quiet=true, but force_quiet=false
	hp._hit_iframe = 0.0
	hp.quiet = true
	_hit_events.clear()
	hp.take_damage(1, atk, false)
	eq(_hit_events.size(), 1, "force_quiet=false should emit hit signal even when quiet=true")

	# force_quiet with player involved: player involvement always overrides quiet
	var player_atk := Node2D.new()
	player_atk.add_to_group("player")
	add_child(player_atk)
	await flush(1)

	hp._hit_iframe = 0.0
	_hit_events.clear()
	hp.take_damage(1, player_atk, true)
	eq(_hit_events.size(), 1, "Player attacker still emits hit even if force_quiet=true")

	vic.queue_free()
	atk.queue_free()
	player_atk.queue_free()


func test_rapid_fire_damage_and_iframes() -> void:
	var hp := Health.new()
	hp.max_hp = 100
	add_child(hp)
	await flush(1)

	var land_count := 0
	# Attempt 100 rapid calls to take_damage in the same frame
	for i in 100:
		if hp.take_damage(1):
			land_count += 1
	eq(land_count, 1, "Rapid fire in same frame should only land exactly 1 hit due to iframes")
	eq(hp.current, hp.max_hp - 1, "Only 1 damage should be subtracted")

	# Burn iframes via manual process
	hp._process(hp.hit_iframe_time + 0.05)
	ok(not hp.is_invincible(), "Iframes should have expired")
	ok(hp.take_damage(2), "Next hit should land after iframe expiration")
	eq(hp.current, hp.max_hp - 3)

	# Test grant_iframes
	hp._hit_iframe = 0.0
	hp.grant_iframes(2.0)
	ok(hp.is_invincible(), "grant_iframes should make pool invincible")
	ok(not hp.take_damage(5), "Damage during granted iframes must be rejected")
	# grant_iframes with shorter time should NOT reduce running iframe
	hp.grant_iframes(0.1)
	ok(hp._hit_iframe > 1.5, "grant_iframes must never shorten existing window")

	# Test death latch under rapid fire
	hp._hit_iframe = 0.0
	var died_signals := [0]
	var on_died := func():
		died_signals[0] += 1
	hp.died.connect(on_died)
	var took_deadly := hp.take_damage(hp.max_hp + 50)
	eq(hp.current, 0, "HP should clamp to 0 on death")
	eq(died_signals[0], 1, "died signal should fire once")
	for i in 50:
		ok(not hp.take_damage(1), "Further damage after death must return false")
	eq(died_signals[0], 1, "died signal must NEVER fire multiple times")

	hp.queue_free()


func test_attacker_queue_freed_during_damage_processing() -> void:
	var host := Node2D.new()
	add_child(host)
	var hp := Health.new()
	host.add_child(hp)
	var atk := Node2D.new()
	add_child(atk)
	await flush(1)

	var callback := func(_c, _m):
		if is_instance_valid(atk):
			atk.queue_free()
	hp.changed.connect(callback)
	var ok_hit := hp.take_damage(1, atk)
	ok(ok_hit, "take_damage should handle attacker queue_free during changed callback")
	hp.changed.disconnect(callback)
	host.queue_free()


func test_host_queue_freed_during_damage_processing() -> void:
	var host := Node2D.new()
	add_child(host)
	var hp := Health.new()
	host.add_child(hp)
	await flush(1)

	var callback := func(_c, _m):
		if is_instance_valid(host):
			host.queue_free()
	hp.changed.connect(callback)
	var ok_hit := hp.take_damage(1, null)
	ok(ok_hit, "take_damage should handle host queue_free during changed callback")
	hp.changed.disconnect(callback)
