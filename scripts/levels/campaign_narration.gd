extends RefCounted

const Text := preload("res://scripts/data/campaign_story.gd")
const Route := Text.Route


static func say(id: String, speaker: String, text: String, boss := false, interrupt := false) -> void:
	if Director.narrative() == null or not Director.narrative().is_live():
		return
	Director.live_voice().play_entry({"id": "gauntlet_" + id, "speaker": speaker,
			"text": text, "tone": &"boss" if boss else &"guide", "hold": 3.0}, interrupt)


static func enter(id: String) -> void:
	if SaveData.campaign_read_only() or Director.narrative() == null or not Director.narrative().is_live():
		return
	var n := Route.number(id)
	if n == 23 and SaveData.campaign_rooms("route_rewards").has("A22"):
		if SaveData.record_campaign_room("story_arrivals", id):
			read_relic("A22")
			SaveData.persist_progress()
		return
	if not Text.WAKE.has(n) or not SaveData.record_campaign_room("story_arrivals", id):
		return
	if Text.CROSSING.has(n):
		say("cross_" + id, Route.section(n), Text.CROSSING[n])
	say("wake_" + id, "Ember Knight" if LocaleCatalog.is_english() else "余烬骑士", Text.WAKE[n])
	SaveData.persist_progress()


static func read_relic(id: String) -> void:
	say("relic_" + id, Text.relic(id), Text.relic(id, true), false, true)


static func whisper(n: int) -> void:
	say("whisper_%d" % n, Route.boss(n), Text.WHISPER[n], true, true)


static func judgment(n: int) -> void:
	say("judgment_%d" % n, "Verdict" if LocaleCatalog.is_english() else "归名", Text.JUDGMENT[n], false, true)


## One profile write for the verdict, ending archive and gate. Preserve both
## endings when a player completes the collection after their first clear.
static func settle(actor: Node) -> String:
	if SaveData.campaign_read_only():
		return ""
	var before := SaveData.flags.duplicate()
	var previous := SaveData.ending
	var kind := Text.verdict(SaveData.lit_nests, SaveData.campaign_rooms("route_rewards"))
	if before.has(StoryFlow.BOARD_FLAG_PREFIX + "campaign_keep"):
		kind = "keep"
	var archive := StoryFlow.BOARD_FLAG_PREFIX + "campaign_" + kind
	if previous == kind and before.has(archive) and before.has("gauntlet_cleared"):
		return "repeat"
	SaveData.ending = kind
	SaveData.mark_flag(StoryFlow.done_flag("gauntlet"))
	SaveData.mark_flag(archive)
	if SaveData.persist_progress(actor):
		return kind
	SaveData.flags = before
	SaveData.ending = previous
	return ""
