class_name MobaRun
extends RefCounted
## The 3D arena has its own viewport and session. It never starts the retired
## 2.5D match or loads through GamePresentation's 2D world viewport.

const SCENE := "res://scenes/moba/RenderSpike.tscn"
const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
const RECORDS_PATH := "user://rustgrave_moba_records.cfg"
const RECORDS_VERSION := 1

static var _active := false
static var _leaving := false
static var _owner: Node = null
static var _saved_menu_hold := false
static var _records_path := RECORDS_PATH


static func active() -> bool:
	return _active


static func start(change_scene: Callable = Callable()) -> bool:
	if _active or GameContext.tree() == null or not ResourceLoader.exists(SCENE):
		return false
	_begin()
	_release_input()
	if not _request_scene(SCENE, 0.45, change_scene):
		abandon()
		return false
	return true


## Also supports opening the standalone 3D scene directly in the editor.
static func attach(owner: Node) -> void:
	if not _active:
		_begin()
	_owner = owner
	# TitleScreen releases its clock hold when it leaves the tree. Reassert the
	# arena's hold after that exit without changing the campaign time/weather.
	WorldClock.menu_hold = true


static func detach(owner: Node) -> void:
	if owner != _owner:
		return
	abandon()


static func exit_to_title(change_scene: Callable = Callable()) -> bool:
	if not _active or _leaving:
		return false
	_leaving = true
	_release_input()
	if not _request_scene(TITLE_SCENE, 0.35, change_scene):
		_leaving = false
		return false
	# Keep the save guard until the 3D scene actually leaves the tree.
	return true


static func abandon() -> void:
	if _active:
		WorldClock.menu_hold = _saved_menu_hold
	_active = false
	_leaving = false
	_owner = null


static func _begin() -> void:
	_saved_menu_hold = WorldClock.menu_hold
	_active = true
	_leaving = false
	WorldClock.menu_hold = true


static func _release_input() -> void:
	var tree := GameContext.tree()
	if tree != null:
		tree.paused = false
	Director.choice_hold = false
	Director.resume()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


static func _request_scene(path: String, duration: float, change_scene: Callable) -> bool:
	if change_scene.is_valid():
		var result: Variant = change_scene.call(path, duration)
		if result is bool:
			return result
		if result is int:
			return result == OK
		return result == null
	Director.fade_to(path, duration)
	return true


# --- 对战记录（Title / Recap 展示） --------------------------------------------
# 只写独立记录文件，绝不碰 SaveData / 战役档 / WorldClock。

static func use_records_file(path: String) -> void:
	_records_path = path if path != "" else RECORDS_PATH


static func records_file() -> String:
	return _records_path


static func delete_records() -> void:
	if FileAccess.file_exists(_records_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_records_path))


## 空记录；字段契约：matches / wins / losses / streak / best_streak /
## fastest_win_ms / last_outcome / last_time_ms / version。
static func empty_records() -> Dictionary:
	return {
		"version": RECORDS_VERSION,
		"matches": 0,
		"wins": 0,
		"losses": 0,
		"streak": 0,
		"best_streak": 0,
		"fastest_win_ms": 0,
		"last_outcome": "",
		"last_time_ms": 0,
	}


static func read_records() -> Dictionary:
	var records := empty_records()
	if not FileAccess.file_exists(_records_path):
		return records
	var cfg := ConfigFile.new()
	if cfg.load(_records_path) != OK:
		return records
	for key in records.keys():
		if key == "version":
			continue
		records[key] = cfg.get_value("moba", key, records[key])
	records["version"] = int(cfg.get_value("moba", "version", RECORDS_VERSION))
	return records


## 一局结束落账：胜/负、连胜、最快胜利、最后一局结果。outcome = &"blue"/&"red"。
static func record_match(outcome: StringName, elapsed_ms: int) -> void:
	var records := read_records()
	var won := String(outcome) == "blue"
	records["matches"] = int(records["matches"]) + 1
	records["last_outcome"] = String(outcome)
	records["last_time_ms"] = maxi(0, elapsed_ms)
	if won:
		records["wins"] = int(records["wins"]) + 1
		records["streak"] = int(records["streak"]) + 1
		records["best_streak"] = maxi(int(records["best_streak"]), int(records["streak"]))
		var fastest := int(records["fastest_win_ms"])
		if fastest <= 0 or elapsed_ms < fastest:
			records["fastest_win_ms"] = maxi(0, elapsed_ms)
	else:
		records["losses"] = int(records["losses"]) + 1
		records["streak"] = 0
	_save_records(records)


static func _save_records(records: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("moba", "version", RECORDS_VERSION)
	for key in records.keys():
		if key == "version":
			continue
		cfg.set_value("moba", key, records[key])
	cfg.save(_records_path)


## Title / Recap 的竞技场档案行；没有记录时回落到"炉前演武"。
static func record_summary() -> String:
	var records := read_records()
	if int(records["matches"]) <= 0:
		return LocaleCatalog.translate("炉前演武")
	var line := LocaleCatalog.translate("胜 %d · 负 %d") % [
			int(records["wins"]), int(records["losses"])]
	if int(records["best_streak"]) > 1:
		line += " · " + LocaleCatalog.translate("连胜 %d") % int(records["best_streak"])
	var fastest := int(records["fastest_win_ms"])
	if fastest > 0:
		line += " · " + LocaleCatalog.translate("最快 %s") % format_ms(fastest)
	return line


static func format_ms(ms: int) -> String:
	var seconds := maxf(float(ms) / 1000.0, 0.0)
	var minutes := int(seconds) / 60
	var rest := seconds - float(minutes * 60)
	if minutes > 0:
		return "%d:%04.1f" % [minutes, rest]
	return "%.1fs" % rest
