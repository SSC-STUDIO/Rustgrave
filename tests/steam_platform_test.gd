extends TestCase
## P4 SteamPlatform 单元测试：验证成就自动解锁与落盘、GodotSteam 后端转发、
## Steam Overlay 焦点暂停保护（不破坏已有暂停态）及 Auto-Cloud 白名单。

const TEST_STORE := "user://test_steam_achievements.cfg"
var _old_store := ""


class MockSteamBackend extends RefCounted:
	var unlocked: Array[String] = []
	var store_calls := 0
	var rich_presence: Dictionary = {}

	func setAchievement(id: String) -> void:
		unlocked.append(id)

	func storeStats() -> void:
		store_calls += 1

	func setRichPresence(key: String, value: String) -> void:
		rich_presence[key] = value


func setup() -> void:
	var s := EmberSigils.steam
	_old_store = s.store_path
	s.store_path = TEST_STORE
	s.reset_state(true)
	s.set_enabled_for_test(null)
	s.set_steam_backend_for_test(null)
	if get_tree().paused:
		get_tree().paused = false


func teardown() -> void:
	var s := EmberSigils.steam
	if get_tree().paused:
		get_tree().paused = false
	s.reset_state(true)
	s.store_path = _old_store
	s.set_enabled_for_test(null)
	s.set_steam_backend_for_test(null)
	s.load_store()


func test_headless_stays_silent_until_enabled() -> void:
	var s := EmberSigils.steam
	ok(s != null, "EmberSigils.steam 已挂载")
	ok(not s.is_enabled(), "headless 下默认不写盘")
	GameEvents.chapter_started.emit("stage01")
	ok(not s.is_unlocked(SteamPlatform.ACH_CHAPTER_1), "禁用态不记录成就")
	ok(not FileAccess.file_exists(TEST_STORE), "禁用态不创建成就文件")


func test_game_events_unlock_achievements_persist_and_forward_to_steam() -> void:
	var s := EmberSigils.steam
	var backend := MockSteamBackend.new()
	s.set_enabled_for_test(true)
	s.set_steam_backend_for_test(backend)

	# 1. 章节踏入与幂等不重复触发 + Rich Presence 状态同步
	GameEvents.chapter_started.emit("stage01")
	GameEvents.chapter_started.emit("stage01")
	ok(s.is_unlocked(SteamPlatform.ACH_CHAPTER_1), "踏入腐液墓园解锁 ACH_CHAPTER_1")
	eq(backend.unlocked.count("ACH_CHAPTER_1"), 1, "同一成就只向 Steam 后端上报一次")
	eq(s.rich_presence_status(), ChapterText.title_of("stage01"), "踏入章节自动更新 Rich Presence")
	eq(String(backend.rich_presence.get("status", "")), ChapterText.title_of("stage01"))

	# 2. Boss 击杀（中文与英文名均可匹配）+ Rich Presence 切换与恢复
	GameEvents.boss_intro_started.emit("守 座 的 刽 子 手")
	eq(s.rich_presence_status(), "Boss · 守座的刽子手", "Boss 战期间 Rich Presence 显示当前 Boss")
	GameEvents.boss_defeated.emit()
	ok(s.is_unlocked(SteamPlatform.ACH_BOSS_EXECUTIONER), "击败刽子手解锁 ACH_BOSS_EXECUTIONER")
	eq(s.rich_presence_status(), ChapterText.title_of("stage01"), "击败 Boss 后 Rich Presence 恢复为当前章节")

	GameEvents.boss_intro_started.emit("THE SILENT CHOIR")
	GameEvents.boss_defeated.emit()
	ok(s.is_unlocked(SteamPlatform.ACH_BOSS_CHOIR), "英文名下击败唱诗班解锁 ACH_BOSS_CHOIR")

	# 3. 首次弹反、首次违抗与真名残片收集
	GameEvents.parried.emit(null, null)
	ok(s.is_unlocked(SteamPlatform.ACH_FIRST_PARRY), "首次弹反解锁 ACH_FIRST_PARRY")

	GameEvents.disobedience_triggered.emit("branch01", 1)
	ok(s.is_unlocked(SteamPlatform.ACH_FIRST_DISOBEDIENCE), "首次违抗解锁 ACH_FIRST_DISOBEDIENCE")

	GameEvents.truth_fragment_acquired.emit("frag_01")
	ok(s.is_unlocked(SteamPlatform.ACH_FIRST_FRAGMENT), "首枚残片解锁 ACH_FIRST_FRAGMENT")
	ok(not s.is_unlocked(SteamPlatform.ACH_ALL_FRAGMENTS), "1/3 残片时尚未解锁全收集")

	GameEvents.truth_fragment_acquired.emit("frag_02")
	GameEvents.truth_fragment_acquired.emit("frag_03")
	ok(s.is_unlocked(SteamPlatform.ACH_ALL_FRAGMENTS), "集齐 3 枚残片解锁 ACH_ALL_FRAGMENTS")

	# 4. 结局成就与持久化重载
	GameEvents.ending_chosen.emit(&"true_break")
	ok(s.is_unlocked(SteamPlatform.ACH_ENDING_TRUE_BREAK), "真结局解锁 ACH_ENDING_TRUE_BREAK")
	ok(backend.store_calls >= 7, "每次新成就均调用 Steam.storeStats()")

	s.reset_state(false)
	ok(not s.is_unlocked(SteamPlatform.ACH_CHAPTER_1), "内存重置后清空")
	s.load_store()
	ok(s.is_unlocked(SteamPlatform.ACH_CHAPTER_1), "从磁盘重载后恢复 ACH_CHAPTER_1")
	ok(s.is_unlocked(SteamPlatform.ACH_ALL_FRAGMENTS), "从磁盘重载后恢复 ACH_ALL_FRAGMENTS")
	ok(s.is_unlocked(SteamPlatform.ACH_ENDING_TRUE_BREAK), "从磁盘重载后恢复 ACH_ENDING_TRUE_BREAK")


func test_steam_overlay_auto_pauses_without_clobbering_manual_pause() -> void:
	var s := EmberSigils.steam
	s.set_enabled_for_test(true)

	# 场景 A：正常游玩中呼出 Shift+Tab -> 自动暂停 -> 关闭后恢复运行
	ok(not get_tree().paused, "初始未暂停")
	s.on_steam_overlay_toggled(true)
	ok(get_tree().paused, "Steam Overlay 呼出后自动暂停游戏")
	ok(s.is_paused_by_overlay(), "标记为由 Overlay 触发的暂停")
	s.on_steam_overlay_toggled(false)
	ok(not get_tree().paused, "Steam Overlay 关闭后自动恢复游戏")
	ok(not s.is_paused_by_overlay(), "Overlay 暂停标记清除")

	# 场景 B：玩家已打开暂停菜单 (tree.paused == true) 时呼出 Shift+Tab -> 关闭 Overlay 后保持暂停
	get_tree().paused = true
	s.on_steam_overlay_toggled(true)
	ok(get_tree().paused, "Overlay 打开期间保持暂停")
	ok(not s.is_paused_by_overlay(), "不抢占玩家已有的暂停所有权")
	s.on_steam_overlay_toggled(false)
	ok(get_tree().paused, "关闭 Overlay 后不会错误解除玩家的暂停菜单")
	get_tree().paused = false


func test_cloud_save_whitelist_excludes_telemetry_and_temp_files() -> void:
	var files := SteamPlatform.cloud_save_files()
	ok(files.has("user://savegame.dat"), "云存档包含主存档")
	ok(files.has("user://settings.cfg"), "云存档包含设置")
	ok(files.has("user://rustgrave_sigils.cfg"), "云存档包含余烬印记")
	ok(files.has("user://steam_achievements.cfg"), "云存档包含成就文件")
	for f in files:
		ok(not f.ends_with(".jsonl"), "云存档不包含本地遥测日志: %s" % f)
		ok(not f.ends_with(".tmp") and not f.ends_with(".bak"), "云存档不包含临时或备份文件: %s" % f)


func test_steam_deck_1280x800_viewport_and_gamepad_cursor_autohide() -> void:
	# 1. Steam Deck 1280x800 (16:10) 视口整数居中和预设分辨率支持
	ok(DisplayFit.PRESET_RESOLUTIONS.has(Vector2i(1280, 800)), "支持 Steam Deck 1280x800 预设分辨率")
	var deck_metrics := PresentationMetrics.calculate(Vector2i(1280, 800))
	var phys_rect: Rect2 = deck_metrics["physical_rect"]
	eq(phys_rect.size, Vector2(1280.0, 720.0), "1280x800 下 16:9 画布保持 1280x720 整数像素不拉伸")
	eq(phys_rect.position, Vector2(0.0, 40.0), "1280x800 下上下各留 40px 对称黑边")

	# 2. 手柄输入时隐藏鼠标光标，移动鼠标时恢复显示
	KeyLabels.set_device(KeyLabels.DEVICE_KEYBOARD)
	ok(not KeyLabels.should_hide_mouse_cursor(), "键鼠模式下显示鼠标光标")

	var pad_btn := InputEventJoypadButton.new()
	pad_btn.button_index = JOY_BUTTON_A
	pad_btn.pressed = true
	KeyLabels.notify_input(pad_btn)
	eq(KeyLabels.device(), KeyLabels.DEVICE_GAMEPAD, "手柄按键切换为手柄模式")
	ok(KeyLabels.should_hide_mouse_cursor(), "手柄模式下自动隐藏鼠标光标")

	var mouse_move := InputEventMouseMotion.new()
	mouse_move.relative = Vector2(6.0, 0.0)
	KeyLabels.notify_input(mouse_move)
	eq(KeyLabels.device(), KeyLabels.DEVICE_KEYBOARD, "移动鼠标立即切回键鼠模式")
	ok(not KeyLabels.should_hide_mouse_cursor(), "移动鼠标后恢复显示光标")


func test_steam_auto_cloud_user_dir_and_steampipe_templates() -> void:
	# 1. project.godot 开启固定自定义存档目录，保证 Steam Auto-Cloud 跨版本路径稳定
	ok(bool(ProjectSettings.get_setting("application/config/use_custom_user_dir", false)),
			"开启 application/config/use_custom_user_dir")
	eq(String(ProjectSettings.get_setting("application/config/custom_user_dir_name", "")),
			"Rustgrave", "固定用户存档目录名为 Rustgrave")

	# 2. SteamPipe 构建模板与导出预设完整性
	ok(FileAccess.file_exists("res://tools/build_steam_release.sh"), "存在一键 Steam 发行构建脚本")
	ok(FileAccess.file_exists("res://tools/steampipe/app_build_template.vdf"), "存在 SteamPipe AppBuild 模板")
	ok(FileAccess.file_exists("res://tools/steampipe/depot_windows_template.vdf"), "存在 Windows Depot 模板")
	ok(FileAccess.file_exists("res://tools/steampipe/depot_linux_template.vdf"), "存在 Linux Depot 模板")
	var app_vdf := FileAccess.get_file_as_string("res://tools/steampipe/app_build_template.vdf")
	ok(app_vdf.contains("\"AppBuild\"") and app_vdf.contains("\"Depots\""), "AppBuild VDF 结构合法")


