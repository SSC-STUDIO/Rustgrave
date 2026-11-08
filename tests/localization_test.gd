extends TestCase
## P2 本地化基础设施测试：验证中英双语切换、Settings 持久化、键位/章节/UI 翻译及 CSV 词表完整性。

const TEST_SETTINGS := "user://rustgrave_locale_test_settings.cfg"
var _old_path := ""


func setup() -> void:
	_old_path = Settings.save_path
	Settings.save_path = TEST_SETTINGS
	_remove(TEST_SETTINGS)
	_remove(TEST_SETTINGS + ".tmp")
	Settings.load_settings()


func teardown() -> void:
	Settings.set_locale(LocaleCatalog.LOCALE_ZH, false)
	Settings.save_path = _old_path
	Settings.load_settings()
	_remove(TEST_SETTINGS)
	_remove(TEST_SETTINGS + ".tmp")


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_default_locale_is_chinese_and_preserves_original_strings() -> void:
	eq(Settings.locale(), "zh_CN", "默认语言为简体中文")
	eq(KeyLabels.action_name(&"jump"), "跳跃", "中文下动作名为原文字列")
	eq(KeyLabels.action_name(&"skill_2"), "主动技能 2", "中文下技能 2 名称")
	eq(ChapterText.title_of("stage01"), "锈墓・壹 — 腐液墓园", "中文下第一章标题格式不变")


func test_switching_to_english_translates_actions_chapters_and_ui_and_persists() -> void:
	Settings.set_locale("en")
	eq(Settings.locale(), "en", "Settings.locale() 切换为 en")
	ok(LocaleCatalog.is_english(), "TranslationServer 当前处于英文模式")

	# 1. 全部 12 个可改键动作在英文下均有非中文的英文译名
	for action in Settings.REBINDABLE:
		var en_name := KeyLabels.action_name(action)
		ok(not en_name.is_empty(), "%s has an English name" % String(action))
		ok(en_name.to_ascii_buffer().get_string_from_ascii() == en_name,
				"%s English label (%s) is pure ASCII" % [String(action), en_name])
	eq(KeyLabels.action_name(&"attack"), "Attack")
	eq(KeyLabels.action_name(&"hookshot"), "Hookshot")
	eq(KeyLabels.pretty("Space"), "Space")
	eq(KeyLabels.pad_token_label("btn:%d" % JOY_BUTTON_DPAD_UP), "D-Up")

	# 2. 全 14 章战役（8 主线 + 5 裂隙支线 + 1 真结局终章）标题、目标、苏醒词与回顾完成英文化
	for ch_id in ChapterText.order():
		var title_en := ChapterText.title_of(ch_id)
		var obj_en := ChapterText.objective_of(ch_id)
		var wake_en := ChapterText.wake_of(ch_id)
		var recap_en := ChapterText.recap_of(ch_id)
		ok(title_en.begins_with("Rustgrave · "), "%s has English title: %s" % [ch_id, title_en])
		ok(not obj_en.is_empty() and not obj_en.contains("，"), "%s has English objective: %s" % [ch_id, obj_en])
		ok(not wake_en.is_empty() and not wake_en.contains("："), "%s has English wake line: %s" % [ch_id, wake_en])
		ok(not recap_en.is_empty() and not recap_en.contains("。"), "%s has English recap: %s" % [ch_id, recap_en])
	eq(ChapterText.title_of("stage01"), "Rustgrave · I — Putrid Graveyard")
	eq(ChapterText.title_of("branch01"), "Rustgrave · Rift I — Boneyard Pit")
	eq(ChapterText.title_of("stage05"), "Rustgrave · VI — Tongueless Belltower")
	eq(ChapterText.title_of("stage08_true"), "Rustgrave · Finale — Zeroed Master Mold")
	eq(ChapterText.boss_intro_of("stage01"), "HEARTH EXECUTIONER")
	eq(ChapterText.boss_intro_of("stage08_true"), "MASTER MOLD · SHEPHERD ECHO")

	# 2b. 四大结局概述与短名均已英文化
	eq(TitleScreen.ending_name("give"), "Return the Flame")
	eq(TitleScreen.ending_name("keep"), "Keep the Hearth")
	eq(TitleScreen.ending_name("snuff"), "Snuff the Ember")
	eq(TitleScreen.ending_name("true_break"), "Break the Pact")

	# 2c. 故事手札（JournalScreen）中的世界观名词（TERMS）、人物图鉴（CAST / CAST_TRUTH）与真名残片完成英文化
	for term in ChapterText.terms():
		var t_en := ChapterText.term_of(term)
		ok(not t_en.is_empty() and not t_en.contains("。"), "term %s has English definition" % term)
	for who in ChapterText.cast_names():
		var c_en := ChapterText.cast_of(who)
		ok(not c_en.is_empty() and not c_en.contains("。"), "cast %s has English bio" % who)
	var truth_knight := ChapterText.cast_of_with_flags("余烬骑士", ["truth_1"])
	ok(truth_knight.contains("Unit Forty-Nine"), "收集残片翻转后的真相人物描述也已英文化")
	for fid in NarrativeCatalog.FRAGMENT_IDS:
		var fspec := NarrativeCatalog.fragment_spec(fid)
		ok(String(fspec.get("title", "")).begins_with("True-Name Fragment"), "%s title is English" % fid)
		ok(not String(fspec.get("summary", "")).contains("。"), "%s summary is English" % fid)

	# 2d. 回看余烬（EmberRecap）与分镜标题（Storyboards）完成英文化
	var Boards := preload("res://scripts/data/storyboards.gd")
	var Recap := preload("res://scripts/ui/ember_recap.gd")
	eq(Boards.title_of(Boards.PROLOGUE), "Prologue · The Furnace Pact")
	eq(Boards.title_of(Boards.ending_id("true_break")), "Ending · True Ending · Break the Pact")
	eq(Recap.heading_for("give"), "Ending · Return the Flame")
	eq(Recap.count_line(5), "Cleared 5 / 14 Chapters")
	eq(Recap.chapter_text("stage01"), "Re-enter I · Putrid Graveyard")
	var recap_rows := Recap.rows_for({"has_save": true, "trial_ready": false, "ending": "give", "flags": ["opening_seen"]})
	eq(String(recap_rows[0]["text"]), "CONTINUE")
	eq(String(recap_rows[1]["text"]), "REPLAY PROLOGUE")

	# 3. 标题屏与设置页关键文案支持标准 tr() 调用
	eq(tr("点 燃 余 烬"), "KINDLE EMBER")
	eq(tr("离 开 锈 墓"), "LEAVE")
	eq(tr("炉前演武"), "Forge Skirmish")
	eq(tr("主音量"), "Master")

	# 4. 持久化落盘与重载
	Settings.set_locale("zh_CN", false)
	eq(Settings.locale(), "zh_CN", "内存临时切回中文")
	ok(Settings.load_settings(), "从配置文件重新加载")
	eq(Settings.locale(), "en", "持久化的英文设置重载后恢复")


func test_csv_source_file_exists_and_stays_in_sync_with_catalog() -> void:
	ok(FileAccess.file_exists("res://assets/locale/en.csv"), "assets/locale/en.csv 存在")
	var raw := FileAccess.get_file_as_string("res://assets/locale/en.csv").strip_edges()
	var lines := raw.split("\n", false)
	ok(lines.size() > 40, "CSV 词表包含核心 UI 与前 3 章词条 (%d 行)" % lines.size())
	eq(lines[0].strip_edges(), "keys,zh_CN,en", "CSV 表头符合 Godot 标准格式")
	for i in range(1, lines.size()):
		var cols := lines[i].split(",", false, 2)
		eq(cols.size(), 3, "第 %d 行包含 keys, zh_CN, en 三列" % i)
		if cols.size() == 3:
			var k := cols[0]
			var en_val := cols[2].trim_prefix("\"").trim_suffix("\"")
			ok(LocaleCatalog.EN_TABLE.has(k), "CSV 键 '%s' 已同步注册在 LocaleCatalog.EN_TABLE" % k)
			eq(String(LocaleCatalog.EN_TABLE.get(k, "")), en_val, "CSV 译文与 LocaleCatalog 一致: %s" % k)


func test_settings_screen_language_choice_refreshes_title_and_settings_live() -> void:
	var title := TitleScreen.new()
	title.live_scene_enabled = false
	add_child(title)
	var settings := SettingsScreen.new()
	add_child(settings)
	var pause := PauseMenu.new()
	add_child(pause)
	await get_tree().process_frame
	title.skip_intro()

	var locale_choice := settings.choice_for(&"locale")
	ok(locale_choice != null, "SettingsScreen 画面页提供语言选择下拉框")
	if locale_choice != null:
		eq(locale_choice.selected, 0, "默认选中简体中文 (index 0)")
		locale_choice.select(1)
		locale_choice.item_selected.emit(1)
		await get_tree().process_frame
		eq(Settings.locale(), "en", "下拉框选择 English 后切换 Settings.locale()")
		eq(settings.tab_button(0).text, "AUDIO", "设置页标签实时切换为英文")
		eq(settings.back_button().text, "Back", "返回按钮实时切换为英文")
		var sub := title.find_child("Subtitle", true, false) as Label
		if sub != null:
			eq(sub.text, "RUSTGRAVE · EMBER KNIGHT", "标题屏副标题实时切换为英文")
		var arena_val := title.find_child("DossierArena", true, false) as Label
		if arena_val != null:
			eq(arena_val.text, "Forge Skirmish", "标题屏档案卡竞技场值实时切换为英文")
		var pause_items := pause.menu().items()
		if not pause_items.is_empty():
			var resume_lbl := (pause_items[0] as Control).find_child("*", true, false)
			ok(pause_items[0] is MenuItem, "暂停菜单首项存在")
		locale_choice.select(0)
		locale_choice.item_selected.emit(0)
		await get_tree().process_frame
		eq(Settings.locale(), "zh_CN", "切回简体中文")
		eq(settings.tab_button(0).text, "声 音", "设置页标签恢复中文")

	pause.queue_free()
	settings.queue_free()
	title.queue_free()
	await get_tree().process_frame
