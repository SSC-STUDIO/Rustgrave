class_name PlaytestTelemetry
extends Node
## P1 真人试玩遥测记录器：在本地静默记录每章用时、死亡热区、Boss 尝试与流失点。
##
## 设计约束：
##   · 纯本地落盘（默认 `user://playtest_telemetry.jsonl`），绝不发起任何网络请求；
##   · 无头模式（headless 自动化测试）默认静默不落盘，除非测试显式调用
##     `set_enabled_for_test(true)`，从而不污染 1400+ 条现有回归用例；
##   · 死亡位置按 64×64 像素网格聚类生成 `death_hotspots`，方便直接定位卡关地形。

const DEFAULT_LOG_PATH := "user://playtest_telemetry.jsonl"
const HOTSPOT_GRID := 64.0
const MAX_EVENTS_IN_MEMORY := 512

var log_path: String = DEFAULT_LOG_PATH
var recording_enabled: bool = true
var _test_override_enabled: bool = false

var _session_start_msec: int = 0
var _current_chapter: String = ""
var _current_room: String = ""
var _chapter_enter_msec: int = 0
var _chapter_deaths: int = 0

var _active_boss: String = ""
var _boss_start_msec: int = 0
var _boss_max_hp: int = 0
var _boss_min_hp: int = 0
var _boss_max_phase: int = 1

## 汇总统计（内存实时维护，随时可由 summary() 导出）。
var events: Array[Dictionary] = []
var chapter_stats: Dictionary = {}   # level_id -> {enters, clears, total_sec, deaths}
var death_hotspots: Dictionary = {}  # "level_id@gx,gy" -> {level_id, room_id, cell_x, cell_y, count, last_pos}
var boss_attempts: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session_start_msec = Time.get_ticks_msec()
	GameEvents.chapter_started.connect(_on_chapter_started)
	GameEvents.room_entered.connect(_on_room_entered)
	GameEvents.player_died.connect(_on_player_died)
	GameEvents.boss_appeared.connect(_on_boss_appeared)
	GameEvents.boss_hp_changed.connect(_on_boss_hp_changed)
	GameEvents.boss_phase_changed.connect(_on_boss_phase_changed)
	GameEvents.boss_defeated.connect(_on_boss_defeated)
	GameEvents.ending_chosen.connect(_on_ending_chosen)
	GameEvents.disobedience_triggered.connect(_on_disobedience_triggered)
	GameEvents.truth_fragment_acquired.connect(_on_truth_fragment_acquired)


func reset_for_test(custom_path: String = "user://playtest_telemetry_test.jsonl") -> void:
	log_path = custom_path
	_test_override_enabled = false
	_session_start_msec = Time.get_ticks_msec()
	_current_chapter = ""
	_current_room = ""
	_chapter_enter_msec = 0
	_chapter_deaths = 0
	_active_boss = ""
	_boss_start_msec = 0
	_boss_max_hp = 0
	_boss_min_hp = 0
	_boss_max_phase = 1
	events.clear()
	chapter_stats.clear()
	death_hotspots.clear()
	boss_attempts.clear()
	if FileAccess.file_exists(log_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(log_path))


func set_enabled_for_test(enabled: bool) -> void:
	_test_override_enabled = enabled


func is_active() -> bool:
	if _test_override_enabled:
		return true
	return recording_enabled and DisplayServer.get_name() != "headless"


func _now_sec() -> float:
	return snappedf(float(Time.get_ticks_msec() - _session_start_msec) / 1000.0, 0.01)


func _chapter_elapsed_sec() -> float:
	if _chapter_enter_msec <= 0:
		return 0.0
	return snappedf(float(Time.get_ticks_msec() - _chapter_enter_msec) / 1000.0, 0.01)


func _ensure_chapter_stat(level_id: String) -> Dictionary:
	if not chapter_stats.has(level_id):
		chapter_stats[level_id] = {
			"enters": 0,
			"clears": 0,
			"total_sec": 0.0,
			"deaths": 0,
		}
	return chapter_stats[level_id] as Dictionary


func _on_chapter_started(level_id: String) -> void:
	if not is_active():
		return
	var clean_id := String(level_id)
	if _current_chapter != "" and _current_chapter != clean_id:
		var elapsed := _chapter_elapsed_sec()
		var prev_stat := _ensure_chapter_stat(_current_chapter)
		prev_stat["clears"] = int(prev_stat["clears"]) + 1
		prev_stat["total_sec"] = snappedf(float(prev_stat["total_sec"]) + elapsed, 0.01)
		_record({
			"type": "chapter_cleared",
			"level_id": _current_chapter,
			"duration_sec": elapsed,
			"deaths": _chapter_deaths,
		})
	_current_chapter = clean_id
	_current_room = ""
	_chapter_enter_msec = Time.get_ticks_msec()
	_chapter_deaths = 0
	if clean_id != "":
		var stat := _ensure_chapter_stat(clean_id)
		stat["enters"] = int(stat["enters"]) + 1
		_record({
			"type": "chapter_started",
			"level_id": clean_id,
		})


func _on_room_entered(stage_id: String, room_id: String) -> void:
	if not is_active():
		return
	if stage_id != "" and _current_chapter == "":
		_current_chapter = stage_id
		_chapter_enter_msec = Time.get_ticks_msec()
		_ensure_chapter_stat(_current_chapter)["enters"] = 1
	_current_room = room_id
	_record({
		"type": "room_entered",
		"level_id": _current_chapter if _current_chapter != "" else stage_id,
		"room_id": room_id,
	})


func _on_player_died() -> void:
	if not is_active():
		return
	var pos := _find_player_position()
	record_death_at(pos, _current_chapter, _current_room)


## 可直接供测试或外部调用，传入确定坐标验证热区聚类与 Boss 失败结算。
func record_death_at(pos: Vector2, level_id: String = "", room_id: String = "") -> Dictionary:
	if not is_active():
		return {}
	var cid := level_id if level_id != "" else _current_chapter
	var rid := room_id if room_id != "" else _current_room
	_chapter_deaths += 1
	if cid != "":
		var stat := _ensure_chapter_stat(cid)
		stat["deaths"] = int(stat["deaths"]) + 1
		stat["total_sec"] = snappedf(float(stat["total_sec"]) + _chapter_elapsed_sec(), 0.01)
	var cell_x := int(floor(pos.x / HOTSPOT_GRID))
	var cell_y := int(floor(pos.y / HOTSPOT_GRID))
	var key := "%s@%d,%d" % [cid if cid != "" else "unknown", cell_x, cell_y]
	if not death_hotspots.has(key):
		death_hotspots[key] = {
			"level_id": cid,
			"room_id": rid,
			"cell_x": cell_x,
			"cell_y": cell_y,
			"count": 0,
			"last_pos": [roundi(pos.x), roundi(pos.y)],
		}
	var spot: Dictionary = death_hotspots[key]
	spot["count"] = int(spot["count"]) + 1
	spot["last_pos"] = [roundi(pos.x), roundi(pos.y)]
	if rid != "":
		spot["room_id"] = rid

	if _active_boss != "":
		_finish_boss_attempt("player_died")

	var ev := {
		"type": "player_died",
		"level_id": cid,
		"room_id": rid,
		"pos": [roundi(pos.x), roundi(pos.y)],
		"hotspot_key": key,
		"chapter_elapsed_sec": _chapter_elapsed_sec(),
	}
	_record(ev)
	return ev


func _on_boss_appeared(boss_name: String, current_hp: int, max_hp: int) -> void:
	if not is_active():
		return
	_active_boss = boss_name
	_boss_start_msec = Time.get_ticks_msec()
	_boss_max_hp = maxi(max_hp, 1)
	_boss_min_hp = clampi(current_hp, 0, _boss_max_hp)
	_boss_max_phase = 1
	_record({
		"type": "boss_appeared",
		"boss_name": boss_name,
		"level_id": _current_chapter,
		"max_hp": _boss_max_hp,
	})


func _on_boss_hp_changed(current_hp: int, max_hp: int) -> void:
	if not is_active() or _active_boss == "":
		return
	if max_hp > 0:
		_boss_max_hp = max_hp
	_boss_min_hp = mini(_boss_min_hp, maxi(current_hp, 0))


func _on_boss_phase_changed(boss_name: String, phase: int) -> void:
	if not is_active():
		return
	if _active_boss == "" and boss_name != "":
		_active_boss = boss_name
		_boss_start_msec = Time.get_ticks_msec()
	_boss_max_phase = maxi(_boss_max_phase, phase)


func _on_boss_defeated() -> void:
	if not is_active() or _active_boss == "":
		return
	_boss_min_hp = 0
	_finish_boss_attempt("defeated")


func _finish_boss_attempt(outcome: String) -> void:
	var duration := 0.0
	if _boss_start_msec > 0:
		duration = snappedf(float(Time.get_ticks_msec() - _boss_start_msec) / 1000.0, 0.01)
	var min_ratio := 0.0
	if _boss_max_hp > 0:
		min_ratio = snappedf(float(_boss_min_hp) / float(_boss_max_hp), 0.01)
	var attempt := {
		"boss_name": _active_boss,
		"level_id": _current_chapter,
		"outcome": outcome,
		"duration_sec": duration,
		"min_hp_ratio": min_ratio,
		"max_phase": _boss_max_phase,
	}
	boss_attempts.append(attempt)
	_record({
		"type": "boss_attempt_finished",
		"boss_name": _active_boss,
		"level_id": _current_chapter,
		"outcome": outcome,
		"duration_sec": duration,
		"min_hp_ratio": min_ratio,
		"max_phase": _boss_max_phase,
	})
	_active_boss = ""
	_boss_start_msec = 0


func _on_ending_chosen(kind: StringName) -> void:
	if not is_active():
		return
	_record({
		"type": "ending_chosen",
		"ending": String(kind),
		"level_id": _current_chapter,
	})


func _on_disobedience_triggered(branch_id: String, step: int) -> void:
	if not is_active():
		return
	_record({
		"type": "disobedience_triggered",
		"branch_id": branch_id,
		"step": step,
	})


func _on_truth_fragment_acquired(fragment_id: String) -> void:
	if not is_active():
		return
	_record({
		"type": "truth_fragment_acquired",
		"fragment_id": fragment_id,
	})


func _find_player_position() -> Vector2:
	var tree := get_tree()
	if tree == null:
		return Vector2.ZERO
	var p := tree.get_first_node_in_group("player") as Node2D
	if p != null:
		return p.global_position
	if tree.current_scene != null:
		var by_name := tree.current_scene.find_child("Player", true, false) as Node2D
		if by_name != null:
			return by_name.global_position
	return Vector2.ZERO


func _record(payload: Dictionary) -> void:
	var entry := payload.duplicate(true)
	entry["t_sec"] = _now_sec()
	events.append(entry)
	while events.size() > MAX_EVENTS_IN_MEMORY:
		events.pop_front()
	_append_jsonl(entry)


func _append_jsonl(entry: Dictionary) -> void:
	if log_path.is_empty():
		return
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(log_path) else FileAccess.WRITE
	var f := FileAccess.open(log_path, mode)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify(entry))
	f.close()


## 生成供开发者分析第 1-3 章难度的结构化摘要（含每章用时、死亡热区 Top 列表、Boss 战尝试与最后停留点）。
func summary() -> Dictionary:
	var hotspots_sorted: Array[Dictionary] = []
	for k in death_hotspots:
		hotspots_sorted.append((death_hotspots[k] as Dictionary).duplicate(true))
	hotspots_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("count", 0)) > int(b.get("count", 0))
	)
	return {
		"session_sec": _now_sec(),
		"last_active_chapter": _current_chapter,
		"last_active_room": _current_room,
		"chapters": chapter_stats.duplicate(true),
		"death_hotspots": hotspots_sorted,
		"boss_attempts": boss_attempts.duplicate(true),
		"event_count": events.size(),
	}
