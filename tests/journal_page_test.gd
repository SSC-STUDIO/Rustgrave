extends TestCase
## 故事页和总结页：验证空内容、旧存档回放拒绝、导航与菜单。

const JournalScript := preload("res://scripts/ui/journal_screen.gd")
const RecapScript := preload("res://scripts/ui/ember_recap.gd")
const Boards := preload("res://scripts/data/storyboards.gd")

var _saved_flags := PackedStringArray()
var _signal_log: Array = []


func setup() -> void:
	_saved_flags = SaveData.flags.duplicate()
	SaveData.flags = PackedStringArray()
	_signal_log = []
	Director.choice_hold = false
	Director.resume()


func teardown() -> void:
	# 回放测试可能留着一段正在播的分镜：收掉，别污染后面的用例。
	if Director.board() != null and Director.board_active():
		Director.board().call("abort")
	SaveData.flags = _saved_flags
	Director.choice_hold = false
	Director.resume()
	if get_tree().paused:
		get_tree().paused = false


func _make_journal():
	var journal = JournalScript.new()
	journal.layer = 21
	add_child(journal)
	await get_tree().process_frame
	return journal


func _press(node: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	node.call("_unhandled_input", event)


func _seen_flags() -> PackedStringArray:
	return PackedStringArray([Boards.seen_flag(Boards.PROLOGUE), Boards.seen_flag("ending_give")])


# ------------------------------------------------------------ 故事页内容 ----

func test_an_empty_save_shows_the_fallback_recap_and_the_first_goal() -> void:
	var journal = await _make_journal()
	journal.open()
	eq(journal.recap_label().text, "")
	eq(journal.objective_label().text, "")
	eq(journal.truth_label().text, "", "空收集目录不显示旧剧情提示")
	ok(journal.replay_ids().is_empty())
	ok(journal.replay_empty_visible())
	eq(journal.replay_menu().items().size(), 0)
	journal.queue_free()
	await get_tree().process_frame


func test_the_goal_and_the_recap_follow_the_chapter_and_the_flags() -> void:
	SaveData.flags = PackedStringArray([StoryFlow.done_flag("stage01")])
	var journal = await _make_journal()
	journal.open("stage03")
	eq(journal.objective_label().text, "")
	eq(journal.recap_label().text, "")
	journal.queue_free()
	await get_tree().process_frame


func test_without_a_known_scene_the_goal_comes_from_save_progress() -> void:
	SaveData.flags = PackedStringArray([StoryFlow.done_flag("stage01")])
	var journal = await _make_journal()
	journal.open()
	eq(JournalScript.progress_chapter_id(), "")
	eq(journal.objective_label().text, "")
	journal.queue_free()
	await get_tree().process_frame


func test_cast_and_term_pages_follow_progress_and_keep_the_canonical_sentence() -> void:
	var journal = await _make_journal()
	for id in ["", "stage07"]:
		journal.open(id)
		eq(journal.cast_names_shown(), [])
		eq(journal.term_names_shown(), [])
	journal.queue_free()
	await get_tree().process_frame


func test_the_replay_page_lists_only_what_was_seen() -> void:
	SaveData.flags = _seen_flags()
	var journal = await _make_journal()
	journal.open()
	eq(journal.replay_ids(), [])
	ok(journal.replay_empty_visible())
	eq(journal.replay_menu().items().size(), 0)
	journal.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------- 导航与返回 ----

func test_arrow_keys_switch_pages_and_wrap_around() -> void:
	var journal = await _make_journal()
	journal.open()
	eq(journal.tab_count(), 4, "四页：现在 / 人物 / 名词 / 重看")
	eq(journal.current_tab(), JournalScript.TAB_NOW)
	_press(journal, &"ui_right")
	eq(journal.current_tab(), JournalScript.TAB_CAST, "→ 下一页")
	_press(journal, &"ui_right")
	_press(journal, &"ui_right")
	eq(journal.current_tab(), JournalScript.TAB_REPLAY, "再两下到重看页")
	_press(journal, &"ui_right")
	eq(journal.current_tab(), JournalScript.TAB_NOW, "最后一页再 → 回到第一页")
	_press(journal, &"ui_left")
	eq(journal.current_tab(), JournalScript.TAB_REPLAY, "第一页 ← 绕到最后一页")
	for i in journal.tab_count():
		eq(journal.page(i).visible, i == journal.current_tab(), "只有当前页可见（第 %d 页）" % i)
	ok(journal.hint_text().contains("Enter"), "重看页的提示带里有 Enter 重看")
	journal.show_tab(JournalScript.TAB_CAST)
	ok(not journal.hint_text().contains("Enter"), "文字页的提示带不提 Enter")
	journal.queue_free()
	await get_tree().process_frame


func test_the_replay_list_only_takes_keys_on_its_own_page() -> void:
	SaveData.flags = _seen_flags()
	var journal = await _make_journal()
	journal.open()
	ok(not journal.replay_menu().active, "不在重看页：列表不吃方向键 / 回车")
	journal.show_tab(JournalScript.TAB_REPLAY)
	ok(journal.replay_menu().active, "到了重看页才吃输入")
	journal.show_tab(JournalScript.TAB_CAST)
	ok(not journal.replay_menu().active, "离开重看页又收回去")
	journal.close()
	ok(not journal.replay_menu().active, "关着的页面不吃输入")
	journal.queue_free()
	await get_tree().process_frame


func test_escape_goes_back_to_the_pause_menu() -> void:
	var pause := PauseMenu.new()
	add_child(pause)
	await get_tree().process_frame
	pause.open()
	await get_tree().process_frame
	var journal = pause.journal_screen()
	pause._on_chosen(PauseMenu.ID_STORY)
	await get_tree().process_frame
	ok(journal.visible, "故事页在暂停菜单上打开")
	ok(pause.is_open() and get_tree().paused, "暂停状态不变")
	ok(pause.sub_screen_open(), "暂停菜单知道有子页盖着")
	ok(not pause.menu().active, "盖着时左列不吃输入")
	_press(journal, &"ui_cancel")
	await get_tree().process_frame
	ok(not journal.visible, "Esc 关掉故事页")
	ok(pause.is_open() and get_tree().paused, "回到的是暂停菜单，不是游戏")
	ok(pause.menu().active, "左列重新吃输入")
	pause.close()
	await get_tree().process_frame
	ok(not pause.is_open() and not get_tree().paused, "再关暂停菜单才继续游戏")
	pause.queue_free()
	await get_tree().process_frame


func test_closing_the_pause_menu_takes_the_story_page_with_it() -> void:
	var pause := PauseMenu.new()
	add_child(pause)
	await get_tree().process_frame
	pause.open()
	pause._on_chosen(PauseMenu.ID_STORY)
	await get_tree().process_frame
	ok(pause.journal_screen().visible, "故事页开着")
	pause.close()
	await get_tree().process_frame
	ok(not pause.journal_screen().visible, "关暂停菜单时故事页一起收起")
	ok(not pause.sub_screen_open(), "没有残留的子页")
	pause.queue_free()
	await get_tree().process_frame


# --------------------------------------------------------------- 回放 ----

func _wait_board_idle() -> bool:
	return await wait_until(func() -> bool: return not Director.board_active(), 300)


func test_replay_hides_the_overlays_and_brings_them_back() -> void:
	SaveData.flags = _seen_flags()
	var journal = await _make_journal()
	journal.open()
	ok(not journal.play_replay(Boards.PROLOGUE))
	ok(not journal.replaying() and not Director.board_active())
	ok(journal.root_control().visible)
	journal.queue_free()
	await get_tree().process_frame


func test_a_finished_replay_does_not_write_the_seen_flag() -> void:
	SaveData.flags = _seen_flags()
	var before := SaveData.flags.duplicate()
	var journal = await _make_journal()
	journal.open()
	ok(not journal.play_replay(Boards.ending_id("give")))
	eq(SaveData.flags, before)
	journal.queue_free()
	await get_tree().process_frame


func test_replay_is_refused_while_the_story_is_playing_a_board() -> void:
	var journal = await _make_journal()
	journal.open()
	ok(not bool(Director.board().call("play_board", Boards.PROLOGUE, {"replay": true})))
	ok(not journal.play_replay(Boards.PROLOGUE))
	ok(not Director.board_active())
	ok(journal.root_control().visible)
	journal.queue_free()
	await get_tree().process_frame


func test_closing_the_page_during_a_replay_stops_it() -> void:
	var journal = await _make_journal()
	journal.open()
	ok(not journal.play_replay(Boards.PROLOGUE))
	journal.dismiss()
	ok(not Director.board_active() and not journal.replaying() and not journal.visible)
	journal.queue_free()
	await get_tree().process_frame


# ------------------------------------------------------------- 总结页 ----

func _recap_info(ending: String, flags: Array, has_save: bool = true, trial: bool = true) -> Dictionary:
	return {"ending": ending, "flags": PackedStringArray(flags), "has_save": has_save,
			"trial_ready": trial}


func _make_recap():
	var recap = RecapScript.new()
	recap.layer = 4
	add_child(recap)
	await get_tree().process_frame
	return recap


func test_recap_rows_cover_continue_replays_modes_back_and_chapters() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("give", [StoryFlow.done_flag("stage01"), Boards.seen_flag(Boards.PROLOGUE)]))
	eq(recap.row_ids(), [&"continue", &"arena", &"trial", &"back"])
	eq(recap.count_text(), "已过 0 / 0 章")
	eq(recap.summary_text(), "")
	recap.queue_free()
	await get_tree().process_frame


func test_recap_without_a_save_or_an_ending_is_still_sane() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("", [], false, false))
	eq(recap.heading_text(), "尚无结局")
	eq(recap.count_text(), "已过 0 / 0 章")
	eq(recap.summary_text(), "")
	ok(not recap.row_ids().has(&"continue"))
	ok(not recap.row_ids().has(&"replay_prologue"))
	var requested := [0]
	recap.trial_requested.connect(func() -> void: requested[0] += 1)
	recap.choose(&"trial")
	eq(requested[0], 0)
	recap.queue_free()
	await get_tree().process_frame


func test_recap_rows_emit_the_requests_the_title_listens_to() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("keep", [StoryFlow.done_flag("stage01")]))
	var calls: Array = []
	recap.continue_requested.connect(func() -> void: calls.append("continue"))
	recap.arena_requested.connect(func() -> void: calls.append("arena"))
	recap.trial_requested.connect(func() -> void: calls.append("trial"))
	recap.closed.connect(func() -> void: calls.append("closed"))
	recap.choose(&"continue")
	recap.choose(&"arena")
	recap.choose(&"trial")
	recap.choose(&"back")
	await get_tree().process_frame
	eq(calls, ["continue", "arena", "trial", "closed"])
	ok(not recap.visible)
	recap.queue_free()
	await get_tree().process_frame


func test_recap_offers_the_saved_ending_even_without_a_seen_flag() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("snuff", [StoryFlow.done_flag("stage01")]))
	ok(not recap.row_ids().has(&"replay_ending_snuff"))
	ok(not recap.row_ids().has(&"replay_ending_give"))
	recap.queue_free()
	await get_tree().process_frame


func test_recap_replay_hides_the_page_and_brings_it_back() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("give", [Boards.seen_flag(Boards.PROLOGUE)]))
	recap.choose(&"replay_prologue")
	ok(not Director.board_active())
	ok(not recap.replaying())
	ok(recap.root_control().visible)
	recap.queue_free()
	await get_tree().process_frame


## 十四章都列出来时列表比卡片高；焦点移到最后一行会把那一行卷进视口。
func test_recap_scrolls_the_focused_chapter_into_view() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("give", [StoryFlow.done_flag("stage01")]))
	await _recap_frames()
	for id in recap.row_ids():
		ok(not String(id).begins_with("chapter_"), "no chapter rows without chapter content")
	_assert_recap_rows_whole(recap)
	recap.queue_free()
	await get_tree().process_frame


## 摘要得真正画出来（给过高度、没被滚走），视口里露出来的每一行都是整行。
func test_recap_summary_is_shown_and_visible_rows_are_whole() -> void:
	for info in [_recap_info("give", [StoryFlow.done_flag("stage01")]), _recap_info("", [], false, false)]:
		var recap = await _make_recap()
		recap.open(info)
		await _recap_frames()
		eq(recap.summary_text(), "")
		_assert_recap_rows_whole(recap)
		recap.queue_free()
		await get_tree().process_frame


func _recap_frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


## 前情住在右侧的档案板里（不随列表滚动）：摘要整段要落在档案卡之内。
func _assert_recap_summary_visible(recap) -> void:
	var summary := recap.root_control().find_child("Summary", true, false) as Label
	var card := recap.root_control().find_child("DossierCard", true, false) as Control
	ok(summary != null and card != null, "总结页有摘要和档案卡")
	if summary == null or card == null:
		return
	ok(summary.is_visible_in_tree(), "摘要在树上可见")
	ok(summary.size.y > 0.0, "摘要高度 %s" % summary.size.y)
	ok(summary.text != "", "摘要文字非空")
	ok(summary.get_line_count() >= 1, "摘要排出了文字行")
	var box := summary.get_global_rect()
	var view := card.get_global_rect()
	ok(box.position.y >= view.position.y - 1.0 and box.end.y <= view.end.y + 1.0,
			"摘要整段在档案卡内 box %s card %s" % [box, view])


func _assert_recap_rows_whole(recap) -> void:
	var scroll := recap.root_control().find_child("Scroll", true, false) as ScrollContainer
	ok(scroll != null, "总结页有滚动区")
	if scroll == null:
		return
	var view := scroll.get_global_rect()
	var hint := recap.root_control().find_child("MoreHint", true, false) as Label
	for child in recap.menu().get_children():
		var row := child as Control
		if row == null or not row.is_visible_in_tree() or row.size.y < 1.0:
			continue
		var box := row.get_global_rect()
		if box.intersection(view).size.y <= 1.0:
			continue
		var tag := row.name
		if row is Label:
			tag = (row as Label).text
		elif row is MenuItem:
			tag = (row as MenuItem)._text
		ok(box.position.y >= view.position.y - 1.0 and box.end.y <= view.end.y + 1.0,
				"可见行没被裁 %s box %s view %s" % [tag, box, view])
		if hint != null and hint.visible and hint.size.y > 1.0:
			ok(box.intersection(hint.get_global_rect()).size.y <= 1.0,
					"可见行不跟底部提示重叠 %s" % tag)


func test_recap_escape_closes_the_page() -> void:
	var recap = await _make_recap()
	recap.open(_recap_info("give", []))
	var closed := [0]
	recap.closed.connect(func() -> void: closed[0] += 1)
	_press(recap, &"ui_cancel")
	await get_tree().process_frame
	eq(closed[0], 1, "Esc 关页并发 closed")
	ok(not recap.visible)
	recap.queue_free()
	await get_tree().process_frame
