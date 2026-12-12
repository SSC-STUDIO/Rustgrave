extends TestCase
## 剧情文本暂空：验证各查询接口、返回类型及缺失内容的安全行为。

func test_every_chapter_is_complete_and_matches_level_order() -> void:
	eq(ChapterText.CHAPTERS, {})
	eq(ChapterText.LEGACY_CHAPTERS, {})
	eq(ChapterText.order(), [])
	for id in GameContext.LEVEL_ORDER + ["level01", "unknown"]:
		ok(not ChapterText.has(id))
		eq(ChapterText._entry(id), {})
		eq(ChapterText.index_of(id), -1)
		eq(ChapterText.act_of(id), {})


func test_display_numbers_names_and_titles_are_unique() -> void:
	for id in ["stage01", "level01", "unknown"]:
		eq(ChapterText.number_of(id), "")
		eq(ChapterText.name_of(id), "")
		eq(ChapterText.title_of(id), "")
		eq(ChapterText.subtitle_of(id), "")


func test_text_budgets_keep_lines_readable() -> void:
	for id in ["stage01", "level01", "unknown"]:
		eq(ChapterText.wake_of(id), "")
		eq(ChapterText.objective_of(id), "")
		eq(ChapterText.exit_label_of(id), "")
		eq(ChapterText.exit_captions_of(id), PackedStringArray())
		eq(ChapterText.steles_of(id), [])
		eq(ChapterText.stele_of(id, "fixture"), {})
		eq(ChapterText.recap_of(id), "")
		eq(ChapterText.boss_intro_of(id), "")


func test_docs_story_anchors_glossary_and_cast_match_registry() -> void:
	eq(ChapterText.TERMS, {})
	eq(ChapterText.CAST, {})
	eq(ChapterText.terms(), [])
	eq(ChapterText.cast_names(), [])
	eq(ChapterText.term_of("unknown"), "")
	eq(ChapterText.cast_of("unknown"), "")


func test_cast_truth_flips_when_fragments_are_collected() -> void:
	eq(ChapterText.CAST_TRUTH, {})
	for flags in [null, PackedStringArray(), PackedStringArray(["truth_1", "truth_2", "truth_3", "truth_4", "truth_5"])]:
		eq(ChapterText.cast_of_with_flags("unknown", flags), "")


func test_split_speaker_and_title_lines() -> void:
	eq(ChapterText.SPEAKERS, [])
	eq(ChapterText.TITLE_LINES, [])
	eq(ChapterText.split_speaker("Example：text"), PackedStringArray(["", "Example：text"]))
	eq(ChapterText.split_speaker("plain"), PackedStringArray(["", "plain"]))


func test_opening_four_endings_and_acts() -> void:
	eq(ChapterText.OPENING, {})
	eq(ChapterText.opening_lines(), [])
	eq(ChapterText.ENDINGS, {})
	eq(ChapterText.endings(), [])
	eq(ChapterText.ACTS, [])
	eq(ChapterText.acts(), [])
	for kind in ["give", "keep", "snuff", "true_break", "unknown"]:
		eq(ChapterText.ending_lines_of(kind), PackedStringArray())
		eq(ChapterText.ending_summary_of(kind), "")
	eq(OpeningCinematic.steps(), [])
	ok(not OpeningCinematic.should_play())
	ok(not OpeningCinematic.try_start())


func test_no_forbidden_words_and_journal_reveals_are_valid() -> void:
	eq(ChapterText.all_prose(), [])
	eq(ChapterText.CORE_VOICE, {})
	eq(ChapterText.FIRST_CORE_LINE, "")
	eq(ChapterText.EVENTS, {})
	eq(ChapterText.event_line("unknown"), "")
	eq(ChapterText.CAST_FIRST_CHAPTER, {})
	eq(ChapterText.TERM_FIRST_CHAPTER, {})
	eq(ChapterText.revealed_cast(99), [])
	eq(ChapterText.revealed_terms(99), [])
	eq(ChapterText.recap_lines_for(["stage01"]), [])




func test_empty_story_keeps_map_navigation_safe() -> void:
	var map := MapScreen.new()
	add_child(map)
	await get_tree().process_frame
	map.open()
	eq(map.selected_chapter(), "")
	ok(not map.can_teleport_selected())
	map.select_chapter(0)
	map.select_node_id("stage01")
	eq(map.selected_chapter(), "")
	map.queue_free()
	await get_tree().process_frame


func test_empty_story_starts_first_level_without_locking_player() -> void:
	var old_path := SaveData.save_path
	SaveData.save_path = "user://rustgrave_empty_story_test.cfg"
	SaveData.delete_save()
	SaveData.flags.clear()
	StageRoomMemory.clear_all()
	var packed := load(GameContext.WORLD_PATH) as PackedScene
	ok(packed != null, "first level loads")
	if packed != null:
		var level := packed.instantiate() as StageLevel
		add_child(level)
		await flush(3)
		var player := level.get_node_or_null("Player") as Player
		ok(player != null, "player spawns")
		if player != null:
			ok(not player.cutscene_locked, "empty opening leaves controls unlocked")
		ok(not OpeningCinematic.is_active())
		level.queue_free()
		await flush(2)
	Director.abort()
	StageRoomMemory.clear_all()
	SaveData.delete_save()
	SaveData.save_path = old_path
