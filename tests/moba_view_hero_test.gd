extends TestCase
## Per-id hero view pool: the player and the red AI knight use the same
## rendering path, distinguished only by the team tint inside the view.

const HERO_POOL := preload("res://scripts/moba/present/moba_hero_pool.gd")
const VIEW_MAP := preload("res://scripts/moba/present/moba_view_map.gd")

const STEP := 1.0 / 30.0


func _hero(id: int, team: int, lane_x: float, anim: StringName = &"run", alive: bool = true) -> Dictionary:
	return {
		"id": id, "team": team, "kind": &"hero", "pos": Vector2(lane_x, 0.0),
		"hp": 600.0 if alive else 0.0, "max_hp": 600.0, "facing": -1 if team == VIEW_MAP.TEAM_RED else 1,
		"anim": anim, "attack_t": 0.0, "alive": alive,
	}


func _pool():
	var pool = HERO_POOL.new()
	add_child(pool)
	return pool


func test_player_and_enemy_heroes_share_the_pool_and_team_look() -> void:
	var pool = _pool()
	var player = pool.ensure_player(7)
	ok(player != null, "the player view can be requested before the first sync")
	eq(pool.active_count(), 1)
	pool.sync_heroes(
			[_hero(7, VIEW_MAP.TEAM_BLUE, -20.0), _hero(9, VIEW_MAP.TEAM_RED, 18.0)],
			7, {"can_act": true, "respawn_remaining_ms": 0}, 1.0)
	eq(pool.active_count(), 2, "both heroes get a view from the same pool")
	eq(pool.created_count, 2)
	var blue: Variant = pool.view_for(7)
	var red: Variant = pool.view_for(9)
	ok(blue != null and red != null)
	eq(blue.knight.team, VIEW_MAP.TEAM_BLUE)
	eq(red.knight.team, VIEW_MAP.TEAM_RED)
	# The red knight carries the additive team tint; the blue one does not.
	ok(red._parts[0].material_overlay != null, "enemy hero is tinted red")
	ok(blue._parts[0].material_overlay == null, "player hero keeps its normal colours")
	# Lane positions go through the shared mapping.
	var blue_world := VIEW_MAP.lane_to_world(Vector2(-20.0, 0.0))
	almost(blue.global_position.x, blue_world.x, 0.0001)
	almost(blue.global_position.z, blue_world.z, 0.0001)
	eq(blue.name, "Hero7")
	pool.queue_free()


func test_entity_anim_and_attack_drive_the_knight_rig() -> void:
	var pool = _pool()
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"idle")], 7, {}, STEP)
	var view: Variant = pool.view_for(7)
	eq(view.is_attacking(), false)
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"attack")], 7, {}, STEP)
	ok(view.is_attacking(), "the sim attack anim starts the overhead swing")
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"run")], 7, {}, STEP)
	ok(view.speed > 0.0, "the run anim drives the walk cycle speed")
	pool.queue_free()


func test_player_state_and_death_cycle() -> void:
	var pool = _pool()
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0)], 7,
			{"can_act": false, "respawn_remaining_ms": 5200}, STEP)
	var view: Variant = pool.view_for(7)
	eq(view.controllable(), false, "can_act=false reaches the view")
	eq(view.respawn_ms(), 5200)
	# Data key must stay down when the sim reports the death state.
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"dead", false)], 7,
			{"can_act": false, "respawn_remaining_ms": 4000}, STEP)
	ok(view.is_down(), "the hero is down in the view")
	eq(view.visible, true, "the death fade still shows the body")
	for i in 40:
		pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"dead", false)], 7,
				{"can_act": false, "respawn_remaining_ms": 3000}, STEP * 2.0)
	eq(view.visible, false, "the body fades out completely")
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0, &"idle")], 7,
			{"can_act": true, "respawn_remaining_ms": 0}, STEP)
	eq(view.is_down(), false, "respawn puts the knight back on its feet")
	eq(view.visible, true)
	pool.queue_free()


func test_disappearing_heroes_are_released_and_clear_empties_the_pool() -> void:
	var pool = _pool()
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0), _hero(9, VIEW_MAP.TEAM_RED, 4.0)],
			7, {}, STEP)
	eq(pool.active_count(), 2)
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0)], 7, {}, STEP)
	eq(pool.active_count(), 1, "a vanished hero entity frees its view")
	eq(pool.view_for(9), null)
	pool.clear()
	eq(pool.active_count(), 0)
	pool.queue_free()


func test_flash_and_restart_state_are_visual_only() -> void:
	var pool = _pool()
	pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0)], 7, {}, STEP)
	var view: Variant = pool.view_for(7)
	pool.flash(7)
	ok(view._parts[0].material_overlay != null)
	for i in 5:
		pool.sync_heroes([_hero(7, VIEW_MAP.TEAM_BLUE, 0.0)], 7, {}, 2.0 * STEP)
	ok(view._parts[0].material_overlay == null, "the hit flash ends on its own")
	view.reset_state()
	eq(view.is_down(), false)
	eq(view.visible, true)
	pool.queue_free()
