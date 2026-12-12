extends TestCase
## 叙事目录暂空：节点、残片和语音查询仍保持安全且不会误触发。

func setup() -> void:
	SaveData.save_path = "user://rustgrave_test_save.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	NarrativeDirector.forget_session()
	if Director.live_voice() != null:
		Director.live_voice().clear()


func teardown() -> void:
	if Director.narrative() != null:
		Director.narrative().test_enabled = false
	if Director.live_voice() != null:
		Director.live_voice().clear()
	NarrativeDirector.forget_session()
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()


func test_stage_nodes_and_fragments_schema() -> void:
	eq(NarrativeCatalog.NODE_ORDER, [])
	eq(NarrativeCatalog.MAIN_SPINE, [])
	eq(NarrativeCatalog.BRANCH_IDS, [])
	eq(NarrativeCatalog.FRAGMENT_IDS, [])
	eq(NarrativeCatalog.STAGE_NODES, {})
	eq(NarrativeCatalog.TRUTH_FRAGMENTS, {})
	eq(NarrativeCatalog.node_spec("stage01"), {})
	eq(NarrativeCatalog.fragment_spec("truth_1"), {})
	ok(not NarrativeCatalog.has_node_id("stage01"))
	ok(not NarrativeCatalog.is_node_unlocked("stage01", PackedStringArray()))
	ok(not NarrativeCatalog.is_node_cleared("stage01", PackedStringArray(["stage01_done"])))
	eq(NarrativeCatalog.fragment_count(PackedStringArray(["truth_1"])), 0)
	ok(not NarrativeCatalog.all_fragments_collected(null))
	ok(not NarrativeCatalog.all_fragments_collected(PackedStringArray()), "zero configured fragments must not unlock rewards")


func test_voice_clips_budget_and_dark_setting_tone() -> void:
	eq(NarrativeCatalog.VOICE_CLIPS, {})
	eq(NarrativeCatalog.SPEAKER_BY_TONE, {})
	eq(NarrativeCatalog.clip_spec("s1_r1_wake"), {})
	eq(NarrativeCatalog.speaker_of_clip("s1_r1_wake"), "")
	ok(NarrativeCatalog.TONE_GUIDE != &"" and NarrativeCatalog.TONE_BOSS != &"")


func test_live_voice_bar_interrupts_without_locking_input() -> void:
	var nd := Director.narrative()
	var bar := Director.live_voice()
	ok(nd != null and bar != null)
	nd.test_enabled = true
	var input_before := GameContext.gameplay_input_enabled()
	ok(not nd.say("s1_r1_wake", false, true), "missing clip is ignored")
	GameEvents.voice_triggered.emit("s1_r1_seal_hit_1", true)
	ok(not bar.is_speaking())
	ok(not Director.is_input_locked())
	eq(GameContext.gameplay_input_enabled(), input_before, "missing voice preserves gameplay input state")
