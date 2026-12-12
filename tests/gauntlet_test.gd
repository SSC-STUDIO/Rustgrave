extends TestCase

const GAUNTLET := preload("res://scenes/levels/Gauntlet.tscn")
const WAVE_ROOMS := [3, 5, 8, 10, 13, 15, 19, 20, 23]
const BOSS_ROOMS := [6, 11, 16, 21, 24, 25]
const ENTRY_AND_PREBOSS_ROOMS := [1, 5, 7, 10, 12, 15, 17, 18, 19, 20, 22, 23, 24]

var _original_save_path: String


func setup() -> void:
	_original_save_path = SaveData.save_path
	SaveData.save_path = "user://gauntlet_test.cfg"
	SaveData.delete_save()


func teardown() -> void:
	Director.abort()
	SaveData.delete_save()
	SaveData.save_path = _original_save_path


func _skip_press() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	return event


func _fail(id: String, message: String) -> void:
	ok(false, "%s: %s" % [id, message])


func test_east_gate_crossing_and_continue_from_the_saved_arrival() -> void:
	var initialized := SaveData.init_new_game()
	ok(initialized, "create fixture save")
	if not initialized:
		return
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	eq(stage.current_room_id, "A1", "start at the entrance")
	var player: Player = stage.get("_player")
	player.position = stage.layout.spawn_for_room("A1", "east")
	await flush(4)
	Input.action_press(&"move_right")
	var crossed := await wait_until(func() -> bool: return stage.current_room_id == "A2", 120)
	Input.action_release(&"move_right")
	ok(crossed, "ordinary movement enters A2")
	eq(stage.current_spawn_tag, "west", "the east gate leads to A2 west")
	eq(SaveData.get_extra("saved_room"), "A2", "gate auto-save needs no nest")
	stage.queue_free()
	await get_tree().process_frame
	StageRoomMemory.clear_all()

	var continued := GAUNTLET.instantiate() as StageLevel
	add_child(continued)
	eq(continued.current_room_id, "A2", "Continue restores the room from disk")
	eq(continued.current_spawn_tag, "west", "Continue restores the arrival side")


func test_campaign_wave_timings_cover_every_encounter_and_only_those() -> void:
	eq(CombatRules.WAVE_GAPS.size(), WAVE_ROOMS.size())
	for n in WAVE_ROOMS:
		var gaps: Array = CombatRules.WAVE_GAPS.get("A%d" % n, [])
		eq(gaps.size(), 2)
		for seconds in gaps:
			ok(seconds > 0.0 and seconds < 0.6)


func test_campaign_rooms_and_encounters() -> void:
	var initialized := SaveData.init_new_game()
	ok(initialized, "create fixture save")
	if not initialized:
		return
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	if stage.layout == null:
		_fail("setup", "layout did not load")
		return
	if stage.layout.room_ids().size() != 50 or GameContext.WORLD_PATH != "res://scenes/levels/Gauntlet.tscn" \
			or TitleScreen.LEVEL_PATH != GameContext.WORLD_PATH or GameContext.LEVEL_ORDER != ["gauntlet"]:
		_fail("setup", "campaign registration or room count")
	var use_3d := Stage3DBackdrop.supported()
	for n in range(1, 26):
		var old_stage := stage.get_node_or_null("PerspectiveStage/Stage3DBackdrop")
		var id := "A%d" % n
		stage.load_room_immediate(id, "west")
		await get_tree().process_frame
		eq(stage.current_room_id, id, "load room " + id)
		var new_stage := stage.get_node_or_null("PerspectiveStage/Stage3DBackdrop") as Stage3DBackdrop
		eq(new_stage != null, use_3d, "%s uses the active renderer" % id)
		ok(not stage.has_node("ParallaxBackdrop"), "%s skips background plates" % id)
		if not use_3d:
			ok(stage.has_node("PerspectiveAtmosphere/DistantWorks"))
			ok(stage.has_node("PerspectiveAtmosphere/ServiceGallery"))
		else:
			ok(not is_instance_valid(old_stage), "%s released the previous 3D world" % id)
			var world := new_stage._world_root
			for layer in ["DistantWorks", "ServiceGallery"]:
				var group := world.get_node(layer)
				ok(not group.find_children("*", "MultiMeshInstance3D", false, false).is_empty(),
						"%s has built architecture in %s" % [id, layer])
		var expected_theme := "industrial" if n <= 6 else ("undercroft" if n <= 11 else ("cathedral" if n <= 16 else ("belltower" if n <= 21 else "forge_core")))
		var expected_perspective := "forge" if n >= 22 else expected_theme
		var perspective := stage.get_node_or_null("PerspectiveStage")
		if stage.layout.theme() != expected_theme or perspective == null or perspective.get("_theme_id") != expected_perspective:
			_fail(id, "room theme / perspective mismatch")
		var limits := Rect2(0, stage.layout.camera_top(), stage.layout.east_limit(), 468 - stage.layout.camera_top())
		for issue in LevelSanity.check(stage, limits):
			_fail(id, "LevelSanity: " + issue)
		for spawn_tag in ["west", "east"]:
			var pt := stage.layout.spawn_for_room(id, spawn_tag)
			if pt.x < 80.0 or pt.x > stage.layout.east_limit() - 80.0:
				_fail(id, "spawn too close to wall: " + spawn_tag)
		var west_spawn := stage.layout.spawn_for_room(id, "west")
		var east_spawn := stage.layout.spawn_for_room(id, "east")
		if not LevelSanity.is_reachable(stage, west_spawn, east_spawn, false):
			_fail(id, "east spawn is not reachable from west without hook")
		if not LevelSanity.is_reachable(stage, east_spawn, west_spawn, false):
			_fail(id, "west spawn is not reachable from east without hook")
			for segment in LevelSanity.reachable_segments(stage, east_spawn, false):
				print("  reachable ", segment.owner_name, " ", segment.x0, "..", segment.x1, " y=", segment.y)
		var props := stage.get_node_or_null("Props")
		var expected_gate_count := 1 if n in [1, 25] else 2
		var found_gates: Array[RoomGate] = []
		var nests := 0
		var pits := 0
		if props != null:
			for child in props.get_children():
				if child is EmberNest: nests += 1
				if child is RoomGate and (String(child.name).begins_with("GateWest_") or String(child.name).begins_with("GateEast_")):
					found_gates.append(child)
				if child is RoomGate and String(child.name).begins_with("GatePit_"):
					pits += 1
					if n != 9 or child.target_room != "A10" or child.target_spawn != "west" or child.target_stage != "":
						_fail(id, "unexpected pit transition")
		if pits != (1 if n == 9 else 0):
			_fail(id, "incorrect pit gate count")
		if found_gates.size() != expected_gate_count:
			_fail(id, "incorrect edge gate count")
		for gate in found_gates:
			var west := String(gate.name).begins_with("GateWest_")
			var destination := "A%d" % (n - 1 if west else n + 1)
			if gate.target_room != destination or gate.target_stage != "" or gate.target_spawn != ("east" if west else "west"):
				_fail(id, "incorrect edge destination")
		if n in ENTRY_AND_PREBOSS_ROOMS and nests == 0:
			_fail(id, "checkpoint missing")
		if n in WAVE_ROOMS:
			var arenas := stage.get_node_or_null("Arenas")
			var wave: BattleWaveArena = null
			if arenas != null:
				for child in arenas.get_children():
					if child is BattleWaveArena: wave = child
			if wave == null:
				_fail(id, "wave arena missing")
			elif wave.room_id != id or wave.get("_gates").size() != expected_gate_count:
				_fail(id, "wave gate registration")
		if n in BOSS_ROOMS and stage.get_node_or_null("Enemies") == null:
			_fail(id, "boss missing")
		var decor := stage.get_node_or_null("Decor")
		if decor != null:
			for child in decor.get_children():
				if child is Sprite2D and child.has_meta("prop_key"):
					if child.texture == null:
						_fail(id, "missing decor texture")
					elif n in BOSS_ROOMS and child.visible and child.has_meta("feet"):
						var bounds: Rect2 = child.get_rect()
						var width := bounds.size.x * absf(child.scale.x)
						var height := bounds.size.y * absf(child.scale.y)
						var x0: float = child.position.x + bounds.position.x * child.scale.x
						var centre: float = stage.layout.east_limit() * 0.5
						if height >= 64.0 and x0 < centre + 200.0 and x0 + width > centre - 200.0:
							_fail(id, "tall decor overlaps central boss area: " + String(child.get_meta("prop_key")))

	# Exercise a wave lock/clear/re-entry, then each boss lock and persistent flag.
	stage.load_room_immediate("A3")
	var wave := stage.get_node("Arenas/CryptWaveArena") as BattleWaveArena
	wave.activate()
	for gate in wave.get("_gates"):
		if not gate.locked: _fail("wave", "gate did not lock on activation")
	wave._physics_process(wave.telegraph_seconds - 0.01)
	eq(wave.live_enemy_count(), 0, "first warning has priority")
	wave._physics_process(0.02)
	eq(wave.live_enemy_count(), 1, "the spitters enter separately")
	ok(wave.telegraphing)
	wave._physics_process(0.56)
	eq(wave.live_enemy_count(), 2)
	wave._physics_process(0.32)
	ok(not wave.telegraphing)
	if wave.live_enemy_count() != (wave.waves[0] as Array).size():
		_fail("wave", "first wave did not spawn all configured enemies")
	for foe in wave.get("_live_enemies"):
		foe.queue_free()
	wave.call("_complete_arena")
	for gate in wave.get("_gates"):
		if gate.locked: _fail("wave", "gate did not unlock on clear")
	stage.load_room_immediate("A3")
	if not (stage.get_node("Arenas/CryptWaveArena") as BattleWaveArena).is_cleared():
		_fail("wave", "cleared encounter restarted on return")

	var names := ["Executioner", "CapstanWarden", "SilentChoir", "BellFounder", "Nightmare", "FurnaceMother"]
	for i in BOSS_ROOMS.size():
		var n: int = BOSS_ROOMS[i]
		var id := "A%d" % n
		stage.load_room_immediate(id)
		await get_tree().process_frame
		var arena := stage.get_node("Arenas/%sArena" % names[i]) as BossArena
		var foe := stage.get_node("Enemies/%s" % names[i])
		arena.activate()
		for gate in arena.get("_gate_targets"):
			if not gate.locked: _fail(id, "boss gate did not lock")
		var completion := stage.get_node_or_null("Props/GauntletCompletionGate") as RoomGate
		if completion != null and completion.is_gate_open():
			_fail(id, "completion gate opened before the boss was defeated")
		foe.emit_signal("slain")
		for gate in arena.get("_gate_targets"):
			if gate.locked: _fail(id, "boss gate did not unlock")
		var flag := "a%d_boss_dead" % n
		var cfg := ConfigFile.new()
		if cfg.load(SaveData.save_path) != OK or not (cfg.get_value("story", "flags", []) as Array).has(flag):
			_fail(id, "boss clear flag was not persisted")
		if completion != null:
			if not completion.is_gate_open(): _fail(id, "completion gate remained closed")
			completion.interact(stage.get("_player"))
			var report = get_tree().get_first_node_in_group("campaign_finish")
			ok(report != null, "campaign recap opened")
			if report:
				report._input(_skip_press())
				ok(report.summary_text().contains("6 / 6"))
				report.choose(&"continue")
				ok(not get_tree().paused)
			cfg.load(SaveData.save_path)
			if not SaveData.has_flag("gauntlet_cleared") or not (cfg.get_value("story", "flags", []) as Array).has("gauntlet_cleared"):
				_fail(id, "completion flag was not persisted")
		StageRoomMemory.clear_stage("gauntlet")
		if not SaveData.load_game(): _fail(id, "could not reload smoke-test save")
		stage.load_room_immediate(id)
		if stage.get_node_or_null("Enemies/%s" % names[i]) != null:
			_fail(id, "defeated boss returned after reload")
	stage.queue_free()
	await get_tree().process_frame


func test_room_snapshots_keep_vitals_world_and_distinct_nests() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Player = stage.get("_player")
	for room in ["A5", "A23", "A24"]:
		stage.load_room_immediate(room)
		var nest := stage.get_node("Props/PreBossNest") as EmberNest
		nest.interact(player)
		eq(SaveData.data.player.pos, nest.position, "rest saves at the nest")
	eq(SaveData.lit_nests.size(), 3, "identical leaf names belong to different rooms")
	player.health.current = 2
	player.toxin.toxin = 17.0
	stage.load_room_immediate("A9", "east")
	var expected := player.position
	stage.free()
	StageRoomMemory.clear_all()
	var restored := GAUNTLET.instantiate() as StageLevel
	add_child(restored)
	restored.process_mode = Node.PROCESS_MODE_DISABLED
	player = restored.get("_player")
	eq(restored.current_room_id, "A9")
	eq(player.position, expected, "recover the elevated east entrance")
	eq(player.controller.facing, -1)
	eq(player.health.current, 2)
	eq(player.toxin.toxin, 17.0)
	eq(SaveData.campaign_rooms("visited_rooms").size(), 5)
	for room in ["A5", "A23", "A24"]:
		var key := "gauntlet_%s:Props/PreBossNest" % room
		ok(SaveData.data.world.get(key, {}).get("lit", false), "saved world remembers " + key)
		restored.load_room_immediate(room)
		ok(restored.get_node("Props/PreBossNest").is_lit())
		eq(player._resolve_lit_nest(), null, "backtracking resets checkpoint to the entrance")


func test_fixed_cores_and_selected_socket_swap_survive_continue() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Player = stage.get("_player")
	for n in [2, 3, 16]:
		stage.load_room_immediate("A%d" % n)
		var pickup := stage.get_node("Pickups").get_child(0) as CorePickup
		ok(pickup != null)
		pickup.interact(player)
		await get_tree().process_frame
	var inv := player.inventory
	inv.add_to_pouch(AbilityCatalog.ember_core())
	eq(inv.pouch.size(), 3)
	ok(inv.insert_into_socket(0, 1))
	ok(inv.insert_into_socket(1, 1))
	ok(inv.has_pair(AbilityIds.EMBER_STEP, AbilityIds.HOOKSHOT_TETHER))
	ok(inv.synergy() != "")
	ok(inv.insert_into_socket(0))
	eq(inv.pouch[0].id, &"tether_core")
	ok(SaveData.load_game())
	eq(SaveData.data.player.sockets, ["kiln_core", "ember_core"])
	for n in [2, 3, 16]:
		stage.load_room_immediate("A%d" % n)
		var group := stage.get_node_or_null("Pickups")
		ok(group == null or group.get_child_count() == 0, "no duplicate in A%d" % n)


func test_optional_routes_require_skills_and_award_once_per_save() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var hero: Player = stage.get("_player")
	var start := SaveData.ember_xp
	for id in ["A4", "A9", "A14", "A18", "A22"]:
		stage.load_room_immediate(id)
		var reward := stage.get_node("Props/RouteEmber")
		ok(not reward.eligible(hero), "approaching alone is insufficient in " + id)
		match id:
			"A4": reward.set("_hooked", true)
			"A9": stage.get_node("Props/SluiceSideDoor").melt(hero)
			"A14":
				stage.get_node("Platforms/WindowRunUp").trigger()
				reward._physics_process(0.016)
			"A18":
				hero.inventory.add_to_pouch(AbilityCatalog.ember_core())
				hero.inventory.insert_into_socket(0)
				reward._on_jump(true)
			"A22":
				hero.inventory.add_to_pouch(AbilityCatalog.tether_core())
				hero.inventory.insert_into_socket(1)
				reward._on_jump(true)
				ok(not reward.eligible(hero))
				reward.set("_hooked", true)
				reward._on_jump(true)
		ok(reward.eligible(hero), "correct traversal unlocks " + id)
		hero.position = reward.global_position + Vector2(0, 14)
		reward._physics_process(0.016)
		reward._claim()
		ok(SaveData.load_game())
		stage.load_room_immediate(id)
		ok(not stage.has_node("Props/RouteEmber"), "no farming " + id)
		var seal := stage.get_node("Props/RouteSeal") as Sprite2D
		ok(seal.texture == reward.ICON and seal.z_index < 0, "completed seal stays behind the player")
	eq(SaveData.ember_xp, start + 150)


func test_input_routes_from_their_approach_platforms() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	await flush(5)
	var hero: Player = stage.get("_player")
	hero.inventory.add_to_pouch(AbilityCatalog.tether_core())
	hero.inventory.add_to_pouch(AbilityCatalog.ember_core())
	hero.inventory.add_to_pouch(AbilityCatalog.kiln_core())
	hero.inventory.insert_into_socket(0)
	# Ember is obtained later in the campaign.
	var starts := {"A4": Vector2(224, 320), "A22": Vector2(225, 320), "A18": Vector2(682, 292),
			"A14": Vector2(410, 256), "A9": Vector2(280, 292)}
	for id in starts:
		stage.load_room_immediate(id)
		# Isolate terrain and input from enemy knockback.
		if stage.has_node("Enemies"):
			stage.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
		if id == "A14":
			stage.find_child("NaveCandleSpan", true, false).ignite()
			hero.inventory.insert_into_socket(1)
		hero.position = starts[id]
		if id == "A22":
			hero.inventory.insert_into_socket(1)
			await flush(34)
		await flush(5)
		var direction := &"move_left" if id == "A9" else &"move_right"
		Input.action_press(direction)
		var used_hook: bool = id in ["A4", "A22"]
		Input.action_press(&"hookshot" if used_hook else &"jump")
		var trail := ""
		for frame in 110:
			await flush(1)
			if frame % 5 == 0:
				trail += "%s%s " % [frame, hero.position.round()]
			if SaveData.campaign_rooms("route_rewards").has(id):
				break
			if frame == 1:
				Input.action_release(&"hookshot")
			if frame == 14 and id == "A18":
				Input.action_release(&"jump")
			if frame == 16 and id == "A18":
				Input.action_press(&"jump")
			if frame == 38 and id == "A22":
				Input.action_press(&"jump")
			if frame == 26 and id == "A14":
				Input.action_release(&"jump")
			if frame == 36 and id == "A14":
				Input.action_press(&"jump")
			if frame == 62 and id == "A9":
				Input.action_press(&"interact")
		for action in [direction, &"hookshot", &"jump", &"interact"]:
			Input.action_release(action)
		ok(SaveData.campaign_rooms("route_rewards").has(id), "%s traversal %s" % [id, trail])
		await flush(3)


func test_route_objective_tracks_live_waves_and_optional_challenges() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var player: Player = stage.get("_player")
	var hud: Node = stage.get("_hud")
	for id in ["A1", "A2", "A3", "A4", "A6", "A14", "A25"]:
		stage.load_room_immediate(id)
		hud._refresh_objective()
		var goal := String(hud.objective_text())
		ok(goal.begins_with(id + " · "), "objective points to " + id + " not " + goal)
		ok(not goal.contains("{"), "bindings resolved")
		if id == "A3":
			var wave := stage.get_node("Arenas/CryptWaveArena") as BattleWaveArena
			wave.activate()
			hud._refresh_objective()
			ok(hud.objective_text().contains("1/1"))


func test_route_map_inspects_without_teleport_and_swaps_selected_core() -> void:
	ok(SaveData.init_new_game())
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.load_room_immediate("A14")
	var hero: Player = stage.get("_player")
	hero.inventory.add_to_pouch(AbilityCatalog.kiln_core())
	hero.inventory.add_to_pouch(AbilityCatalog.tether_core())
	var screen := MapScreen.new()
	add_child(screen)
	screen.open()
	await flush(3)
	var panel := screen.find_child("CampaignMap", true, false)
	ok(panel != null and panel.visible)
	eq(panel._rooms.size(), 25)
	eq(panel._selected, 14)
	panel._rooms[24].pressed.emit()
	eq(panel._selected, 25)
	eq(panel._rooms[24].text, "·")
	ok(not panel._detail.text.contains("A25"))
	eq(stage.current_room_id, "A14")
	ok(not screen.can_teleport_selected())
	panel._next.pressed.emit()
	panel._slots[1].pressed.emit()
	eq(hero.inventory.socket_core(1).id, &"tether_core")
	panel._slots[1].pressed.emit()
	eq(hero.inventory.socket_core(1).id, &"tether_core")
	ok(panel._pair.text.contains("→"))
	panel._slots[1].pressed.emit()
	eq(hero.inventory.socket_core(1).id, &"kiln_core")
	ok(panel.get_combined_minimum_size().x <= panel.size.x)
	screen.close()
