extends SceneTree
## Standalone. godot --headless --path . --script res://tests/check_painted_migration.gd
## No autoload or playable level is needed. Fixtures live in process-specific paths.
const Graph := preload("res://scripts/data/campaign_graph.gd")
const Migration := preload("res://scripts/data/campaign_migration.gd")
const WORLD := "res://scenes/levels/Gauntlet.tscn"
const LEVELS := {"level03": "res://scenes/levels/Level03_RustTown.tscn"}
var failures := 0
var checks := 0


func _check(result: bool, label: String) -> void:
	checks += 1
	if not result:
		printerr("FAIL: ", label)
		failures += 1


func _initialize() -> void:
	_graph()
	_rooms()
	_profile()
	_backup()
	print("Painted campaign graph and migration: %d/%d passed" % [checks - failures, checks])
	quit(1 if failures else 0)


func _graph() -> void:
	var ids := Graph.campaign_ids()
	_check(ids.size() == 50 and Graph.trial_ids().size() == 2, "campaign and trial sizes")
	_check(Graph.EVIDENCE_ROOMS == ["A4", "A9", "A14", "A18", "A23"], "five evidence positions")
	for id in ["A01", "A-1", "A26", "B0", "T1", "A1.0", "B25extra", ""]:
		_check(not Graph.is_campaign_room(id) and Graph.neighbors(id).is_empty(), "reject " + id)
	var seen := PackedStringArray(["A1"])
	var cursor := 0
	while cursor < seen.size():
		var id := seen[cursor]
		cursor += 1
		for adjacent in Graph.neighbors(id, ids):
			_check(id in Graph.neighbors(adjacent, ids), "%s ↔ %s" % [id, adjacent])
			if adjacent not in seen:
				seen.append(adjacent)
	_check(seen.size() == 50, "fifty connected campaign rooms")
	for id in ids:
		_check(id in seen, "reachable " + id)
		if Graph.PREVIEW:
			_check(Graph.is_playable(id) == (id in ["A1","A2","A3","A4","A5","A6","B1","B2","B3","B4","B5","A9","A14"]), "preview " + id)
		for linked in Graph.neighbors(id, ids, false):
			_check(linked.begins_with("A"), "time trial spine " + id)
	for route in Graph.DETOURS:
		var last := "B%d" % route.last
		_check(route.exit not in Graph.neighbors(last), "locked detour " + last)
		_check(route.exit in Graph.neighbors(last, [route.exit]), "open shortcut " + last)
		_check(route.start in Graph.neighbors("B%d" % route.first), "backtrack " + route.start)


func _slot(scene: String, room := "A22") -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "scene", scene)
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "ending", "keep")
	cfg.set_value("player", "pos_x", -100)
	cfg.set_value("player", "pouch", ["kiln_core"])
	cfg.set_value("equipment", "bag", ["iron_helm"])
	cfg.set_value("profile", "ember_xp", 321)
	cfg.set_value("profile", "extras", {"saved_room": room, "saved_spawn_tag": "east",
			"checkpoint_nest": "stale", "future": [19], "route_rewards": ["A4", "A22", "A23"]})
	cfg.set_value("story", "flags", ["boss_dead", "herald_dead", "unrelated_flag"])
	cfg.set_value("world", "gauntlet_A9:Props/OldElevator", {"height": 900})
	cfg.set_value("world", "elsewhere:Foo", {"custom": 1})
	cfg.set_value("lit_nests", "paths", ["stage03_S1:Props/CathedralEntryNest", "gauntlet_A6:Props/CourtyardNest"])
	return cfg


func _spawn(_id: String, tag: String) -> Vector2:
	return Vector2(921 if tag == "east" else 103, 245)


func _rooms() -> void:
	_check(Migration.LEGACY_DISTRICTS.size() == 14, "all Stage/Branch entries")
	for file in Migration.LEGACY_DISTRICTS:
		var cfg := _slot(WORLD.get_base_dir().path_join(file), "old")
		_check(Migration.prepare(cfg, WORLD, LEVELS, _spawn), "convert " + file)
		_check(cfg.get_value("profile", "extras").saved_room == Migration.LEGACY_DISTRICTS[file], "district " + file)
		_check(cfg.get_value("player", "pos_x") == 103, "safe west spawn " + file)
	var legacy := _slot(LEVELS.level03)
	_check(Migration.prepare(legacy, WORLD, LEVELS, _spawn), "old linear level")
	_check(legacy.get_value("profile", "extras").saved_room == "A1", "legacy A1")
	for id in Graph.campaign_ids():
		var cfg := _slot(WORLD, id)
		_check(Migration.prepare(cfg, WORLD, LEVELS, _spawn), "convert " + id)
		_check(cfg.get_value("profile", "extras").saved_room == id, "keep " + id)
		_check(cfg.get_value("player", "pos_x") == 921, "recompute " + id)
	var invalid := _slot(WORLD, "T1")
	_check(Migration.prepare(invalid, WORLD, LEVELS, _spawn) and
			invalid.get_value("profile", "extras").saved_room == "A1", "retired room fallback")
	_check(not Migration.prepare(_slot(WORLD), WORLD, LEVELS, func(_id, _tag): return Vector2.INF), "invalid spawn")
	_check(not Migration.prepare(_slot("unknown"), WORLD, LEVELS, _spawn), "unknown scene")
	var newer := _slot(WORLD)
	newer.set_value("meta", "campaign_layout", 100)
	_check(not Migration.prepare(newer, WORLD, LEVELS, _spawn), "newer layout cannot downgrade")


func _profile() -> void:
	var cfg := _slot(WORLD)
	_check(Migration.prepare(cfg, WORLD, LEVELS, _spawn), "campaign")
	var extras: Dictionary = cfg.get_value("profile", "extras")
	_check(extras.route_rewards == ["A4", "A23"], "A22→A23 deduplicated")
	_check(extras.saved_room == "A22", "reward remap does not relocate the player")
	_check(not extras.has("checkpoint_nest") and extras.future == [19], "keep unrelated extras")
	_check(cfg.get_value("meta", "ending") == "keep" and cfg.get_value("meta", "version") == 3, "ending and schema")
	_check(cfg.get_value("profile", "ember_xp") == 321, "no XP paid")
	_check(cfg.get_value("player", "pouch") == ["kiln_core"], "cores")
	_check(cfg.get_value("equipment", "bag") == ["iron_helm"], "gear")
	_check(cfg.get_value("world", "elsewhere:Foo") == {"custom": 1}, "other worlds")
	_check(not cfg.has_section_key("world", "gauntlet_A9:Props/OldElevator"), "remove stale transforms")
	_check("gauntlet_A12:Props/CathedralEntryNest" in cfg.get_value("lit_nests", "paths"), "old lamp")
	_check("gauntlet_A6:Props/CourtyardNest" in cfg.get_value("lit_nests", "paths"), "current lamp")
	_check(cfg.get_value("story", "flags") == ["boss_dead", "herald_dead", "unrelated_flag", "a6_boss_dead"], "old and new flags")
	var first := cfg.encode_to_text()
	_check(Migration.prepare(cfg, WORLD, LEVELS, Callable()) and first == cfg.encode_to_text(), "idempotent")


func _backup() -> void:
	var slot := "user://painted-check-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(_slot(WORLD).save(slot) == OK, "write isolated test slot")
	var before := FileAccess.get_sha256(slot)
	var backup := slot + ".pre-2d-" + before.left(16) + ".bak"
	_check(Migration.backup_slot(slot) and Migration.backup_slot(slot), "backup can be retried")
	_check(FileAccess.get_sha256(backup) == before, "backup hash")
	_check(FileAccess.get_sha256(slot) == before, "primary untouched")
	DirAccess.remove_absolute(slot)
	DirAccess.remove_absolute(backup)
