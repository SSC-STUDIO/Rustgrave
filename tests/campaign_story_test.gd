extends TestCase

const Narration := preload("res://scripts/levels/campaign_narration.gd")
const Story := Narration.Text
const Route := Story.Route
var _path: String


func setup() -> void:
	_path = SaveData.save_path
	SaveData.save_path = "user://v5_campaign.cfg"
	SaveData.delete_save()
	ok(SaveData.init_new_game())


func teardown() -> void:
	Director.abort()
	Director.narrative().test_enabled = false
	Director.live_voice().clear()
	SaveData.delete_save()
	SaveData.save_path = _path


func test_legacy_clear_can_upgrade_and_cannot_lose_either_ending() -> void:
	SaveData.mark_flag("gauntlet_cleared")
	for n in Route.NEST_ROOMS:
		SaveData.lit_nests.append("gauntlet_A%d:TestNest" % n)
	for id in ["A4", "A9", "A14", "A18", "A20"]:
		SaveData.record_campaign_room("route_rewards", id)
	for id in ["B5", "B10", "B15", "B20", "B25"]:
		SaveData.record_campaign_room("excursions", id)
	eq(Narration.settle(null), "rest")
	ok(SaveData.load_game())
	eq(SaveData.ending, "rest")
	var xp := SaveData.ember_xp
	SaveData.record_campaign_room("route_rewards", "A23")
	eq(Story.verdict(SaveData.lit_nests.slice(1), Story.EVIDENCE.keys()), "rest")
	eq(Narration.settle(null), "keep")
	ok(SaveData.load_game())
	eq(SaveData.ending, "keep")
	ok(SaveData.has_flag("board_seen_campaign_rest"))
	ok(SaveData.has_flag("board_seen_campaign_keep"))
	eq(Narration.settle(null), "repeat")
	eq(SaveData.ember_xp, xp)


func test_gate_does_not_claim_a_failed_save() -> void:
	SaveData.delete_save()
	var before := SaveData.flags.duplicate()
	eq(Narration.settle(null), "")
	eq(SaveData.flags, before)
	eq(SaveData.ending, "")


func test_live_lines_are_nonblocking_and_enter_once() -> void:
	eq(Story.EVIDENCE.keys(), preload("res://scripts/levels/stages/route_ember.gd").ROUTES.keys())
	eq(Story.JUDGMENT.keys(), Route.BOSS_ROOMS)
	eq(Story.WHISPER.keys(), [6, 11, 16, 21])
	eq(Story.EPITAPHS.size(), 12)
	Director.narrative().test_enabled = true
	Narration.enter("A7")
	eq(Director.live_voice().active_clip_id(), "gauntlet_cross_A7")
	Director.live_voice().clear()
	Narration.enter("A7")
	ok(not Director.live_voice().is_speaking())
	Narration.whisper(11)
	eq(Director.live_voice().active_clip_id(), "gauntlet_whisper_11")
	Narration.judgment(11)
	eq(Director.live_voice().active_clip_id(), "gauntlet_judgment_11")
	ok(not Director.is_input_locked())
