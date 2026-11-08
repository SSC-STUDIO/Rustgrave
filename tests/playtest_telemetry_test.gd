extends TestCase
## P1 真人试玩遥测记录器测试：验证无头默认静音、章节耗时、死亡 64x64 热区聚类、Boss 尝试与 JSONL 落盘。

const TEST_LOG := "user://playtest_telemetry_case.jsonl"


func setup() -> void:
	if EmberSigils.telemetry != null:
		EmberSigils.telemetry.reset_for_test(TEST_LOG)


func teardown() -> void:
	if EmberSigils.telemetry != null:
		EmberSigils.telemetry.reset_for_test(TEST_LOG)


func test_headless_stays_silent_unless_enabled_for_test() -> void:
	var tel := EmberSigils.telemetry
	ok(tel != null, "EmberSigils 挂载了 PlaytestTelemetry 子节点")
	ok(not tel.is_active(), "headless 默认不记录，避免污染自动化套件")
	GameEvents.chapter_started.emit("stage01")
	GameEvents.player_died.emit()
	eq(tel.events.size(), 0, "未显式开启时不产生遥测事件")
	ok(not FileAccess.file_exists(TEST_LOG), "未显式开启时不写 JSONL 文件")


func test_chapter_flow_death_hotspots_and_jsonl_persistence() -> void:
	var tel := EmberSigils.telemetry
	tel.set_enabled_for_test(true)
	ok(tel.is_active(), "显式开启后进入记录状态")

	GameEvents.chapter_started.emit("stage01")
	GameEvents.room_entered.emit("stage01", "room_a")
	# 同一 64x64 网格内连续死亡两次，应聚类为同一个热区（count = 2），另一处死亡 count = 1。
	tel.record_death_at(Vector2(140.0, 210.0))
	tel.record_death_at(Vector2(175.0, 240.0))
	tel.record_death_at(Vector2(620.0, 180.0))

	GameEvents.chapter_started.emit("stage02")
	var rep := tel.summary()
	eq(String(rep.get("last_active_chapter", "")), "stage02", "记录当前最后活跃章节（流失点定位）")
	var chapters: Dictionary = rep.get("chapters", {})
	ok(chapters.has("stage01") and chapters.has("stage02"), "两章均有统计")
	var s1: Dictionary = chapters.get("stage01", {})
	eq(int(s1.get("enters", 0)), 1, "stage01 进入 1 次")
	eq(int(s1.get("clears", 0)), 1, "切到 stage02 时自动记 stage01 通关 1 次")
	eq(int(s1.get("deaths", 0)), 3, "stage01 累计 3 次死亡")

	var spots: Array = rep.get("death_hotspots", [])
	eq(spots.size(), 2, "3 次死亡按 64x64 网格聚成 2 个热区")
	if spots.size() >= 2:
		eq(int((spots[0] as Dictionary).get("count", 0)), 2, "Top 1 热区按死亡次数降序排列 (count=2)")
		eq(int((spots[1] as Dictionary).get("count", 0)), 1, "Top 2 热区 count=1")

	ok(FileAccess.file_exists(TEST_LOG), "遥测事件实时追加写入 JSONL 文件")
	var raw := FileAccess.get_file_as_string(TEST_LOG).strip_edges()
	var lines := raw.split("\n", false)
	eq(lines.size(), tel.events.size(), "JSONL 行数与内存事件数一致")
	var first_parsed: Variant = JSON.parse_string(lines[0])
	ok(first_parsed is Dictionary and String((first_parsed as Dictionary).get("type", "")) == "chapter_started",
			"JSONL 首行可解析为合法的 chapter_started 事件")


func test_boss_attempts_track_min_hp_ratio_phase_and_outcome() -> void:
	var tel := EmberSigils.telemetry
	tel.set_enabled_for_test(true)
	GameEvents.chapter_started.emit("stage01")

	# 第 1 次尝试：把 Boss 打进二阶段、压到 20% 血时玩家惜败。
	GameEvents.boss_appeared.emit("守座的刽子手", 100, 100)
	GameEvents.boss_hp_changed.emit(60, 100)
	GameEvents.boss_phase_changed.emit("守座的刽子手", 2)
	GameEvents.boss_hp_changed.emit(20, 100)
	tel.record_death_at(Vector2(400.0, 256.0))

	# 第 2 次尝试：顺利击杀 Boss。
	GameEvents.boss_appeared.emit("守座的刽子手", 100, 100)
	GameEvents.boss_hp_changed.emit(45, 100)
	GameEvents.boss_phase_changed.emit("守座的刽子手", 2)
	GameEvents.boss_defeated.emit()

	eq(tel.boss_attempts.size(), 2, "记录两次独立的 Boss 战尝试")
	if tel.boss_attempts.size() == 2:
		var a1: Dictionary = tel.boss_attempts[0]
		eq(String(a1.get("outcome", "")), "player_died", "第一次尝试结果为玩家阵亡")
		almost(float(a1.get("min_hp_ratio", 1.0)), 0.20, 0.01, "记录惜败时 Boss 最低剩余血量比 (20%)")
		eq(int(a1.get("max_phase", 0)), 2, "记录打到的最高阶段 (P2)")

		var a2: Dictionary = tel.boss_attempts[1]
		eq(String(a2.get("outcome", "")), "defeated", "第二次尝试结果为击败 Boss")
		almost(float(a2.get("min_hp_ratio", 1.0)), 0.0, 0.01, "击败时最低血量归零")
