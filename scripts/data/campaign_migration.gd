extends RefCounted
## Layout epochs are independent of the character profile's save schema.
## Used only on explicit Continue. No scene load, reward or gameplay callbacks here.
const Graph := preload("res://scripts/data/campaign_graph.gd")
const LAYOUT_VERSION := 1
const LEGACY_DISTRICTS := {
	"Stage01_Graveyard.tscn": "A1", "Branch01_CorpsePit.tscn": "A1",
	"Stage02_Conduit.tscn": "A7", "Branch02_DiscardPit.tscn": "A7",
	"Stage03_Cathedral.tscn": "A12", "Branch03_Archive.tscn": "A12",
	"Stage04_Workshop.tscn": "A17", "Stage04b_RainGraveyard.tscn": "A17",
	"Stage05_BellFoundry.tscn": "A17", "Branch04_BellSummit.tscn": "A17",
	"Stage06_Ramparts.tscn": "A22", "Branch05_CliffStable.tscn": "A22",
	"Stage07_ForgeGate.tscn": "A22", "Stage08_TrueCore.tscn": "A22",
}
const LEGACY_BOSSES := {
	"boss_dead": "a6_boss_dead", "capstan_dead": "a11_boss_dead",
	"choir_dead": "a16_boss_dead", "founder_dead": "a21_boss_dead",
	"nightmare_dead": "a24_boss_dead", "furnace_mother_dead": "a25_boss_dead",
	"true_ending_done": "gauntlet_cleared", "game_complete": "gauntlet_cleared",
}
## Old lamps sharing a safe rest area converge on the corresponding new lamp.
const NEST_TARGETS := {
	"WakeNest": "A1", "PitNest": "A1", "BossPrepNest": "A5", "GateNest": "A5",
	"CourtyardNest": "A6", "ConduitEntryNest": "A7", "DiscardEntryNest": "A7",
	"SluiceGateNest": "A10", "SluicePreBossNest": "A10", "CathedralEntryNest": "A12",
	"ArchiveEntryNest": "A12", "CryptPreBossNest": "A15", "WorkshopNest": "A17",
	"RainGraveNest": "A17", "HoistNest": "A18", "ScrapYardNest": "A18",
	"BrokenSteleNest": "A18", "BellBaseNest": "A19", "BrokenStairNest": "A19",
	"FoundryPreBossNest": "A20", "SummitEntryNest": "A20", "RampartEntryNest": "A22",
	"ForgeHallNest": "A22", "TowerPlatformNest": "A23", "AshStairNest": "A23",
	"CliffPreBossNest": "A24", "StableEntryNest": "A24", "TrueCoreNest": "A24",
	"SoulFlowNest": "A24",
}
const NEST_NAMES := {
	"A1": "WakeNest", "A5": "PreBossNest", "A6": "CourtyardNest",
	"A7": "ConduitEntryNest", "A10": "SluicePreBossNest", "A12": "CathedralEntryNest",
	"A15": "CryptPreBossNest", "A17": "WorkshopNest", "A18": "ScrapYardNest",
	"A19": "BellBaseNest", "A20": "FoundryPreBossNest", "A22": "ForgeHallNest",
	"A23": "PreBossNest", "A24": "PreBossNest",
}


static func arrival(cfg: ConfigFile, world_path: String, old_levels: Dictionary) -> Dictionary:
	var scene := str(cfg.get_value("meta", "scene", ""))
	var extras: Variant = cfg.get_value("profile", "extras", {})
	if not extras is Dictionary:
		return {}
	if scene == world_path:
		var room := str(extras.get("saved_room", "A1"))
		var tag := str(extras.get("saved_spawn_tag", "west"))
		if not Graph.is_campaign_room(room):
			return {"room": "A1", "tag": "west"}
		return {"room": room, "tag": tag if tag in ["west", "east", "passage"] else "west"}
	if old_levels.values().has(scene):
		return {"room": "A1", "tag": "west"}
	if scene.get_base_dir() == world_path.get_base_dir() and LEGACY_DISTRICTS.has(scene.get_file()):
		return {"room": LEGACY_DISTRICTS[scene.get_file()], "tag": "west"}
	return {}


static func _remap_rewards(extras: Dictionary) -> bool:
	if not extras.has("route_rewards"):
		return true
	var rewards: Variant = extras.route_rewards
	if not (rewards is Array or rewards is PackedStringArray):
		return false
	var remapped: Array = []
	for id in rewards:
		var new_id: Variant = "A23" if str(id) == "A22" else id
		if new_id not in remapped:
			remapped.append(new_id)
	extras.route_rewards = remapped
	return true


static func _remap_paths(cfg: ConfigFile, section: String, old_levels: Dictionary) -> bool:
	var paths: Variant = cfg.get_value(section, "paths", [])
	if not (paths is Array or paths is PackedStringArray):
		return false
	var kept: Array[String] = []
	for path in paths:
		var key := str(path)
		var prefix := key.get_slice(":", 0)
		if old_levels.has(prefix) or ":" not in key:
			continue
		if prefix.begins_with("stage") or prefix.begins_with("branch"):
			var lamp := str(NEST_TARGETS.get(key.get_file(), ""))
			if section != "lit_nests" or lamp.is_empty():
				continue
			key = "gauntlet_%s:Props/%s" % [lamp, NEST_NAMES[lamp]]
		if key not in kept:
			kept.append(key)
	cfg.set_value(section, "paths", kept)
	return true


## Caller passes a freshly loaded ConfigFile and supplies the current room builder
## as a spawn resolver. On failure discard the ConfigFile, leaving the slot intact.
static func prepare(cfg: ConfigFile, world_path: String, old_levels: Dictionary, spawn_at: Callable) -> bool:
	var version := int(cfg.get_value("meta", "campaign_layout", 0))
	if version != 0:
		return version == LAYOUT_VERSION
	var request := arrival(cfg, world_path, old_levels)
	if request.is_empty() or not spawn_at.is_valid():
		return false
	var point: Variant = spawn_at.call(request.room, request.tag)
	if not point is Vector2 or not point.is_finite():
		return false
	var extras: Dictionary = cfg.get_value("profile", "extras", {}).duplicate(true)
	if not _remap_rewards(extras):
		return false
	extras.saved_stage = "gauntlet"
	extras.saved_room = request.room
	extras.saved_spawn_tag = request.tag
	extras.erase("checkpoint_nest")
	var flags: Variant = cfg.get_value("story", "flags", [])
	if not (flags is Array or flags is PackedStringArray):
		return false
	for legacy in LEGACY_BOSSES:
		if legacy in flags and LEGACY_BOSSES[legacy] not in flags:
			flags.append(LEGACY_BOSSES[legacy])
	if not _remap_paths(cfg, "lit_nests", old_levels) or not _remap_paths(cfg, "consumed", old_levels):
		return false
	# A moved door or moving assembly must not receive its discarded transform.
	if cfg.has_section("world"):
		for key in cfg.get_section_keys("world"):
			var prefix := key.get_slice(":", 0)
			if old_levels.has(prefix) or ":" not in key or prefix.begins_with("stage") \
					or prefix.begins_with("branch") or prefix.begins_with("gauntlet_"):
				cfg.erase_section_key("world", key)
	if str(cfg.get_value("meta", "scene", "")) != world_path:
		cfg.set_value("story", "opening_pending", false)
	cfg.set_value("story", "flags", flags)
	cfg.set_value("profile", "extras", extras)
	cfg.set_value("player", "pos_x", point.x)
	cfg.set_value("player", "pos_y", point.y)
	cfg.set_value("meta", "scene", world_path)
	cfg.set_value("meta", "campaign_layout", LAYOUT_VERSION)
	return true


## Kept outside the rotating .bak slot, so the next checkpoint cannot erase it.
static func backup_slot(path: String) -> bool:
	var digest := FileAccess.get_sha256(path)
	if digest.is_empty():
		return false
	var backup := path + ".pre-2d-" + digest.left(16) + ".bak"
	if not FileAccess.file_exists(backup) and DirAccess.copy_absolute(path, backup) != OK:
		return false
	return FileAccess.get_sha256(backup) == digest
