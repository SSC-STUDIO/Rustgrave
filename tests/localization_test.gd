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
	eq(Settings.locale(), "zh_CN")
	eq(KeyLabels.action_name(&"jump"), "跳跃")
	eq(KeyLabels.action_name(&"skill_2"), "主动技能 2")
	eq(ChapterText.title_of("stage01"), "", "no chapter title is configured")
	eq(LocaleCatalog.translate("✦ 收集物 %d / %d") % [0, 0], "✦ 收集物 0 / 0")


func test_switching_to_english_translates_actions_chapters_and_ui_and_persists() -> void:
	Settings.set_locale("en")
	eq(Settings.locale(), "en")
	ok(LocaleCatalog.is_english())
	for action in Settings.REBINDABLE:
		var label := KeyLabels.action_name(action)
		ok(not label.is_empty(), "%s has a label" % String(action))
		ok(label.to_ascii_buffer().get_string_from_ascii() == label, "%s is English" % String(action))
	eq(KeyLabels.action_name(&"attack"), "Attack")
	eq(KeyLabels.action_name(&"hookshot"), "Hookshot")
	eq(ChapterText.title_of("stage01"), "")
	eq(ChapterText.boss_intro_of("stage01"), "")
	ok(ChapterText.order().is_empty())
	ok(ChapterText.terms().is_empty())
	ok(ChapterText.cast_names().is_empty())
	ok(NarrativeCatalog.FRAGMENT_IDS.is_empty())
	eq(LocaleCatalog.translate("✦ 收集物 %d / %d") % [0, 0], "✦ Collectibles 0 / 0")
	eq(LocaleCatalog.translate("蓝方"), "Blue")
	eq(tr("点 燃 余 烬"), "KINDLE EMBER")
	eq(tr("主音量"), "Master")
	Settings.set_locale("zh_CN", false)
	ok(Settings.load_settings())
	eq(Settings.locale(), "en")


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
			var k := cols[0].replace("\\n", "\n")
			# CSV 单行约束：多行文案用字面量 \n 存一行，比较时还原成真实换行。
			var en_val := cols[2].trim_prefix("\"").trim_suffix("\"").replace("\\n", "\n")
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
			eq(arena_val.text, MobaRun.record_summary(), "标题屏档案卡使用当前竞技场记录")
			ok(not _has_cjk(arena_val.text), "标题屏竞技场记录实时切换为英文")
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


## 一处是不是 CJK 统一表意文字（英文模式下这些界面不应再出现中文）。
func _has_cjk(text: String) -> bool:
	for i in text.length():
		var code := text.unicode_at(i)
		if code >= 0x4E00 and code <= 0x9FFF:
			return true
	return false


## R4 模式与界面英文补全：试炼数据 / 竞技场 HUD / 地图页 / 暂停卷宗。
func test_english_covers_trials_arena_map_and_pause_dossier() -> void:
	Settings.set_locale("en")
	var Catalog := preload("res://scripts/data/trial_catalog.gd")
	var ArenaHud := preload("res://scripts/moba/present/moba_hud.gd")

	# 1) TrialCatalog：赛道名 / 规则 / 解锁门 / 目标 / 固定装载。
	eq(Catalog.track_name(Catalog.Track.BOSS_RUSH), "Boss Rush")
	eq(Catalog.track_name(Catalog.Track.TIME_ATTACK), "Time Attack")
	eq(Catalog.track_name(Catalog.Track.BARE_STEEL), "Bare Steel")
	for line in Catalog.track_rules(Catalog.Track.TIME_ATTACK):
		ok(not _has_cjk(String(line)), "trial rule is English: %s" % line)
	for rule_line in Catalog.track_rule_lines():
		ok(not _has_cjk(rule_line), "track summary line is English: %s" % rule_line)
	ok(not _has_cjk(Catalog.unlock_requirement()), "unlock requirement is English")
	ok(not Catalog.unlock_chapter_label().is_empty(), "unlock label is safe with no chapter")
	eq(Catalog.target_title(Catalog.Track.BOSS_RUSH, Catalog.ALL_BOSSES_ID), "ALL BOSSES")
	ok(Catalog.loadout_summary(Catalog.Track.BARE_STEEL).contains("No Cores"),
			"loadout summary is English: %s" % Catalog.loadout_summary(Catalog.Track.BARE_STEEL))
	ok(not _has_cjk(Catalog.loadout_summary(Catalog.Track.TIME_ATTACK)))

	# 2) MobaHud 数据格式化（HUD 与模型解耦，纯静态可测）。
	eq(ArenaHud.hero_text({"hp": 5, "max_hp": 5}), "Ember Knight 5 / 5")
	eq(ArenaHud.enemy_text({"hp": 3, "max_hp": 5}), "Rust-Oath Knight 3 / 5")
	eq(ArenaHud.crystal_text({"crystal_hp": 1200.0, "crystal_max": 2400.0}, 0),
			"Blue Crystal 1200 / 2400")
	eq(ArenaHud.tower_text({"tower_hp": 600.0, "tower_max": 1200.0}, 1),
			"Rust-Oath Tower 600 / 1200")
	eq(ArenaHud.tower_text({"tower_alive": false}, 1), "Rust-Oath Tower destroyed")
	eq(ArenaHud.wave_text(2, 5000), "Wave 2 · next 5.0s")
	eq(ArenaHud.wave_text(0, 3000), "First wave 3.0s")
	eq(ArenaHud.result_text(&"blue"), "Blue destroyed the Rust-Oath crystal")
	ok(not _has_cjk(ArenaHud.respawn_text({"respawn_ms": 3200})),
			"respawn readout is English: %s" % ArenaHud.respawn_text({"respawn_ms": 3200}))
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var arena_hud := ArenaHud.new()
	overlay.add_child(arena_hud)
	arena_hud.build(overlay)
	eq(arena_hud.result_hint.text, "R Rematch · Esc Pause", "arena result hint is English")
	eq(arena_hud.wave_label.text, "Waiting for sim core", "arena idle clock is English")
	overlay.queue_free()
	await flush(1)

	# 3) MapScreen：题头 / 残片计数 / 图例 / 按钮文案。
	var map := MapScreen.new()
	add_child(map)
	await flush(2)
	map.open()
	await flush(3)
	eq(map.truth_count_text(), "✦ Collectibles 0 / 0", "map shard counter is English")
	var map_title := map.find_child("Title", true, false) as Label
	ok(map_title != null and map_title.text == "MAP", "map title is English: %s"
			% (map_title.text if map_title != null else "<none>"))
	var back_btn := map.find_child("MapBackButton", true, false) as Button
	ok(back_btn != null and back_btn.text == "BACK [Esc / M]", "map back button is English")
	var legend: Array = []
	_collect_labels(map, legend)
	for label in legend:
		if String(label.text).strip_edges() in ["已通关", "当前节点", "可跃迁", "未解锁", "余烬巢", "房间门"]:
			ok(false, "map legend still has Chinese: %s" % label.text)
	map.close()
	await flush(2)
	map.queue_free()
	await flush(1)

	# 4) PauseMenu 卷宗：分组题头 / 读数键名 / 剑核摘要 / 巢计数。
	var pause := PauseMenu.new()
	add_child(pause)
	await flush(2)
	pause.open()
	await flush(3)
	var head := pause.find_child("Head_现况", true, false) as Control
	ok(head != null, "dossier status group exists")
	if head != null:
		var head_label := head.get_child(0) as Label
		ok(head_label != null and head_label.text == "STATUS",
				"dossier group head is English: %s" % (head_label.text if head_label != null else "<none>"))
	var cores_row := pause.find_child("Row_cores", true, false) as Control
	ok(cores_row != null, "cores readout row exists")
	if cores_row != null:
		var key_label := cores_row.get_child(1) as Label
		ok(key_label != null and not _has_cjk(key_label.text),
				"dossier key label is English: %s" % (key_label.text if key_label != null else "<none>"))
	var cores_value := pause.dossier_label("cores")
	ok(cores_value != null and not _has_cjk(cores_value.text),
			"blade/bag summary is English: %s" % (cores_value.text if cores_value != null else "<none>"))
	var trial_heading := pause.find_child("Head_现况", true, false)
	ok(trial_heading != null, "dossier status head is still mounted")
	pause.close()
	await flush(2)
	pause.queue_free()
	await flush(1)


func _collect_labels(node: Node, out: Array) -> void:
	if node is Label:
		out.append(node)
	for child in node.get_children():
		_collect_labels(child, out)
