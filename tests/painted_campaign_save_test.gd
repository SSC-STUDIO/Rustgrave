extends TestCase

const Graph := preload("res://scripts/data/campaign_graph.gd")
const Story := preload("res://scripts/data/campaign_story.gd")
const Migration := preload("res://scripts/data/campaign_migration.gd")
var _slot: String


func setup() -> void:
	_slot = SaveData.save_path
	SaveData.save_path = "user://painted_sample_%d.cfg" % OS.get_process_id()
	SaveData.delete_save()


func teardown() -> void:
	SaveData.delete_save()
	SaveData.save_path = _slot


func test_picker_and_formal_slot_are_isolated() -> void:
	if Graph.PREVIEW:
		var before := SaveData.save_path
		SaveData.save_path = SaveData.CAMPAIGN_SLOT
		eq(SaveData.save_path, SaveData.SAMPLE_SLOT)
		SaveData.save_path = before
	ok(SaveData.init_new_game())
	ok(SaveData.load_game(true))
	ok(SaveData.record_campaign_room("route_rewards", "A9"))
	ok(SaveData.persist_progress())
	ok(SaveData.load_game(true))
	eq(SaveData.campaign_rooms("route_rewards"), PackedStringArray(["A9"]))
	var cfg := ConfigFile.new()
	eq(cfg.load(SaveData.save_path), OK)
	eq(cfg.get_value("meta", "campaign_layout"), Migration.LAYOUT_VERSION)


func test_title_inspection_never_upgrades_an_old_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "scene", "res://scenes/levels/Branch03_Archive.tscn")
	cfg.set_value("player", "hp", 4)
	cfg.set_value("profile", "extras", {"route_rewards": ["A22"]})
	eq(cfg.save(SaveData.save_path), OK)
	var previous := FileAccess.get_sha256(SaveData.save_path)
	ok(SaveData.load_game())
	eq(FileAccess.get_sha256(SaveData.save_path), previous)
	if Graph.PREVIEW:
		ok(not SaveData.load_game(true))
		eq(FileAccess.get_sha256(SaveData.save_path), previous)
		ok(not FileAccess.file_exists(SaveData.save_path + ".bak"))


func test_v5_treaty_and_ending_conditions() -> void:
	eq(Story.EVIDENCE.keys(), Graph.EVIDENCE_ROOMS)
	var lamps := PackedStringArray()
	for id in Migration.NEST_NAMES:
		lamps.append("gauntlet_%s:Props/%s" % [id, Migration.NEST_NAMES[id]])
	eq(Story.verdict(lamps, Graph.EVIDENCE_ROOMS), "keep")
	eq(Story.verdict(lamps.slice(1), Graph.EVIDENCE_ROOMS), "rest")
	eq(Story.verdict(lamps, Graph.EVIDENCE_ROOMS.slice(1)), "rest")
