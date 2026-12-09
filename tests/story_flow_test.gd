extends TestCase
## 章节切换、结局和存档旗标的回归。

const Boards := preload("res://scripts/data/storyboards.gd")

var _save_path := ""


func setup() -> void:
	_save_path = SaveData.save_path
	SaveData.save_path = "user://rustgrave_story_flow_test.cfg"
	SaveData.delete_save()
	SaveData.flags.clear()
	SaveData.ending = ""
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	StoryStage.forget()
	if get_tree().paused:
		get_tree().paused = false


func teardown() -> void:
	Director.test_boards = false
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	if get_tree().paused:
		get_tree().paused = false
	SaveData.delete_save()
	SaveData.save_path = _save_path
	SaveData.flags.clear()
	SaveData.ending = ""
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false


func test_chapter_arrival_releases_the_previous_cinematic() -> void:
	for id in ["gauntlet", "stage01", "branch01", "stage08_true"]:
		Director.play([{"kind": "lock"}, {"kind": "wait", "seconds": 20.0}], true)
		ok(Director.is_input_locked(), "fixture starts with input locked")
		GameEvents.chapter_started.emit(id)
		await get_tree().process_frame
		ok(not Director.is_input_locked(), "%s arrival releases input" % id)
		ok(not Director.board_active(), "%s arrival starts no blocking board" % id)


func test_four_endings_sequences_and_boards_align_with_registry() -> void:
	for kind in ["give", "keep", "snuff", "true_break"]:
		var post := StoryFlow.post_ending_steps(kind)
		ok(not post.is_empty(), "%s ending has post_ending_steps" % kind)
		eq(String((post[0] as Dictionary).get("kind", "")), "lock")
		eq(String((post[post.size() - 1] as Dictionary).get("kind", "")), "unlock")
		ok(StoryFlow.post_ending_line(kind) != "", "%s has closing framing line" % kind)

		var steps := StoryFlow.ending_steps(kind)
		eq(steps.size(), 2, "%s ending plays ending board + credits" % kind)
		eq(String((steps[0] as Dictionary).get("id", "")), Boards.ending_id(kind))
		eq(String((steps[1] as Dictionary).get("id", "")), Boards.CREDITS)
		for raw in steps:
			eq(String((raw as Dictionary).get("kind", "")), "board")
			ok(Boards.has(String((raw as Dictionary).get("id", ""))), "%s board exists" % kind)
			eq(bool((raw as Dictionary).get("skip_all", true)), false)

		var expected: Array[String] = []
		for line in ChapterText.ending_lines_of(kind):
			expected.append(String(line))
		expected.append(StoryFlow.post_ending_line(kind))
		eq(Boards.lines_of(Boards.ending_id(kind)), expected,
				"%s board reads ending lines + closing line" % kind)
		eq(Boards.title_of(Boards.ending_id(kind)), "结局 · %s" % Boards.ending_name(kind))


func test_completion_flags_keep_their_saved_ids() -> void:
	eq(StoryFlow.done_flag("level01"), "boss_dead")
	eq(StoryFlow.done_flag("stage01"), "stage01_done")
	eq(StoryFlow.done_flag("gauntlet"), "gauntlet_cleared")


func test_recap_includes_saved_truth_fragment_progress() -> void:
	eq(StoryFlow.recap_text(), StoryFlow.RECAP_FALLBACK)
	SaveData.mark_flag("truth_1")
	ok(StoryFlow.recap_text().contains("真名残片 1 / 5"))
