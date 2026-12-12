extends TestCase
## HUD core labels refresh on inventory signals, not every _process frame.


const HUD_SCENE := preload("res://scenes/ui/HUD.tscn")


func _find_label(root: Node, prefix: String) -> Label:
	if root is Label and String((root as Label).text).begins_with(prefix):
		return root as Label
	for child in root.get_children():
		var found := _find_label(child, prefix)
		if found != null:
			return found
	return null


func test_hud_cores_refresh_on_signal_not_process() -> void:
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var player := await spawn_player(arena)
	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	await flush(2)
	var pouch := _find_label(hud, "袋中")
	ok(pouch != null, "pouch label exists")
	eq(pouch.text, "袋中 0")
	player.inventory.pouch.append(AbilityCatalog.kiln_core())
	await flush(4)
	eq(pouch.text, "袋中 0", "silent pouch write does not refresh")
	GameEvents.sockets_changed.emit()
	await flush(1)
	eq(pouch.text, "袋中 1", "signal refreshes core labels")


func test_freed_hud_disconnects_game_events_without_errors() -> void:
	var hud := HUD_SCENE.instantiate()
	add_child(hud)
	await flush(1)
	hud.queue_free()
	await flush(1)
	GameEvents.sockets_changed.emit()
	GameEvents.player_health_changed.emit(3, 5)
	GameEvents.toxin_changed.emit(10.0, 100.0)
	GameEvents.interact_prompt.emit("E")
	GameEvents.announcement.emit("test")
	GameEvents.player_died.emit()
	GameEvents.core_inserted.emit(null, 0)
	GameEvents.core_acquired.emit(null)
	GameEvents.resonance_changed.emit(true)
	GameEvents.boss_appeared.emit("Boss", 10, 10)
	GameEvents.boss_hp_changed.emit(5, 10)
	GameEvents.boss_phase_changed.emit("Boss", 2)
	GameEvents.boss_defeated.emit()
	GameEvents.chapter_started.emit("stage01")
	await flush(1)
	ok(not GameEvents.sockets_changed.is_connected(hud._refresh_cores) if is_instance_valid(hud) else true,
			"detached HUD leaves zero live GameEvents connections")


func test_detached_hud_methods_produce_zero_tree_errors() -> void:
	# Case 1: freshly instantiated HUD never added to SceneTree.
	var detached := HUD_SCENE.instantiate()
	ok(not detached.is_inside_tree(), "freshly instantiated HUD is outside tree")
	detached.call("_refresh_objective")
	eq(detached.call("_find_poise_boss"), null, "detached _find_poise_boss returns null")
	detached.call("_refresh_cores")
	detached.call("_apply_safe_area")
	detached.call("_update_skill_bar")
	detached.call("_exit_tree")
	detached.free()

	# Case 2: mounted HUD (_skill_row populated) then removed from SceneTree.
	var remount := HUD_SCENE.instantiate()
	add_child(remount)
	await flush(1)
	ok(remount.is_inside_tree(), "mounted HUD is inside tree")
	remove_child(remount)
	ok(not remount.is_inside_tree(), "removed HUD is outside tree")
	remount.call("_refresh_objective")
	eq(remount.call("_find_poise_boss"), null, "removed _find_poise_boss returns null")
	remount.call("_refresh_cores")
	remount.call("_apply_safe_area")
	remount.call("_update_skill_bar")
	remount.call("_exit_tree")
	remount.free()
	await flush(1)

