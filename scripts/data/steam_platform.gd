class_name SteamPlatform
extends Node
## P4 Steamworks 平台门面层（SteamPlatform）：
##   1. 成就系统：统一监听 `GameEvents` 信号（章节踏入、Boss 击杀、首次弹反、首次违抗、
##      收集物收集、四结局达成），落盘 `user://steam_achievements.cfg` 并在 GodotSteam
##      单例在场（或注入测试后端）时自动调用 `setAchievement` + `storeStats`；
##   2. Steam Overlay 焦点保护：唤出 Steam 社区覆盖层（Shift+Tab）时若游戏未处于暂停态，
##      自动挂起 `SceneTree.paused`，关闭覆盖层后仅恢复由覆盖层触发的暂停（不破坏玩家原有的暂停菜单状态）；
##   3. Steam Auto-Cloud 清单：提供标准云同步白名单文件列表，排除临时文件与机器本地遥测日志。
##
## 默认在 `--headless` 下保持静默（不写盘），单测可通过 `set_enabled_for_test(true)` 显式开启。

signal achievement_unlocked(achievement_id: StringName)
signal overlay_state_changed(active: bool)

const DEFAULT_STORE := "user://steam_achievements.cfg"

const ACH_CHAPTER_1 := &"ACH_CHAPTER_1"
const ACH_CHAPTER_2 := &"ACH_CHAPTER_2"
const ACH_CHAPTER_3 := &"ACH_CHAPTER_3"
const ACH_BOSS_EXECUTIONER := &"ACH_BOSS_EXECUTIONER"
const ACH_BOSS_WARDEN := &"ACH_BOSS_WARDEN"
const ACH_BOSS_CHOIR := &"ACH_BOSS_CHOIR"
const ACH_FIRST_PARRY := &"ACH_FIRST_PARRY"
const ACH_FIRST_DISOBEDIENCE := &"ACH_FIRST_DISOBEDIENCE"
const ACH_FIRST_FRAGMENT := &"ACH_FIRST_FRAGMENT"
const ACH_ALL_FRAGMENTS := &"ACH_ALL_FRAGMENTS"
const ACH_ENDING_GIVE := &"ACH_ENDING_GIVE"
const ACH_ENDING_KEEP := &"ACH_ENDING_KEEP"
const ACH_ENDING_SNUFF := &"ACH_ENDING_SNUFF"
const ACH_ENDING_TRUE_BREAK := &"ACH_ENDING_TRUE_BREAK"

const CATALOG := {
	ACH_CHAPTER_1: {
		"title_zh": "旅程开始",
		"title_en": "Journey Begins",
		"desc_zh": "进入第一个区域。",
		"desc_en": "Enter the first area.",
	},
	ACH_CHAPTER_2: {
		"title_zh": "继续探索",
		"title_en": "Explore Further",
		"desc_zh": "进入第二个区域。",
		"desc_en": "Enter the second area.",
	},
	ACH_CHAPTER_3: {
		"title_zh": "深入探索",
		"title_en": "Journey Deeper",
		"desc_zh": "进入第三个区域。",
		"desc_en": "Enter the third area.",
	},
	ACH_BOSS_EXECUTIONER: {
		"title_zh": "击败守门首领",
		"title_en": "Gate Boss Defeated",
		"desc_zh": "击败守门首领。",
		"desc_en": "Defeat the gate boss.",
	},
	ACH_BOSS_WARDEN: {
		"title_zh": "击败绞盘首领",
		"title_en": "Winch Boss Defeated",
		"desc_zh": "击败绞盘首领。",
		"desc_en": "Defeat the winch boss.",
	},
	ACH_BOSS_CHOIR: {
		"title_zh": "击败浮空首领",
		"title_en": "Floating Boss Defeated",
		"desc_zh": "击败浮空首领。",
		"desc_en": "Defeat the floating boss.",
	},
	ACH_FIRST_PARRY: {
		"title_zh": "火星迸溅",
		"title_en": "Sparks on Iron",
		"desc_zh": "首次用挥砍弹反敌方投射物。",
		"desc_en": "Parry an enemy projectile for the first time.",
	},
	ACH_FIRST_DISOBEDIENCE: {
		"title_zh": "偏离动线",
		"title_en": "Off the Prescribed Route",
		"desc_zh": "首次触发路线偏离。",
		"desc_en": "Trigger a route deviation for the first time.",
	},
	ACH_FIRST_FRAGMENT: {
		"title_zh": "首次收集",
		"title_en": "First Collection",
		"desc_zh": "拾得第一个收集物。",
		"desc_en": "Collect your first item.",
	},
	ACH_ALL_FRAGMENTS: {
		"title_zh": "收集完成",
		"title_en": "Collection Complete",
		"desc_zh": "集齐所需收集物。",
		"desc_en": "Collect the required items.",
	},
	ACH_ENDING_GIVE: {
		"title_zh": "结局一",
		"title_en": "Ending One",
		"desc_zh": "达成第一个结局。",
		"desc_en": "Reach the first ending.",
	},
	ACH_ENDING_KEEP: {
		"title_zh": "结局二",
		"title_en": "Ending Two",
		"desc_zh": "达成第二个结局。",
		"desc_en": "Reach the second ending.",
	},
	ACH_ENDING_SNUFF: {
		"title_zh": "结局三",
		"title_en": "Ending Three",
		"desc_zh": "达成第三个结局。",
		"desc_en": "Reach the third ending.",
	},
	ACH_ENDING_TRUE_BREAK: {
		"title_zh": "特别结局",
		"title_en": "Special Ending",
		"desc_zh": "满足条件并达成特别结局。",
		"desc_en": "Meet the requirements and reach the special ending.",
	},
}

var store_path := DEFAULT_STORE
var _test_override := -1
var _unlocked: Dictionary = {}      # StringName -> int (unix timestamp)
var _fragments: Dictionary = {}     # String -> true
var _active_boss_name := ""
var _active_level_id := ""
var _rich_presence := ""
var _overlay_active := false
var _paused_by_overlay := false
var _steam_backend: Object = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_store()
	_bind_steam_singleton()
	GameEvents.chapter_started.connect(_on_chapter_started)
	GameEvents.boss_appeared.connect(_on_boss_appeared)
	GameEvents.boss_intro_started.connect(_on_boss_intro_started)
	GameEvents.boss_defeated.connect(_on_boss_defeated)
	GameEvents.parried.connect(_on_parried)
	GameEvents.disobedience_triggered.connect(_on_disobedience_triggered)
	GameEvents.truth_fragment_acquired.connect(_on_truth_fragment_acquired)
	GameEvents.ending_chosen.connect(_on_ending_chosen)


func is_enabled() -> bool:
	if _test_override >= 0:
		return _test_override == 1
	return DisplayServer.get_name() != "headless"


func set_enabled_for_test(enabled: Variant) -> void:
	if enabled == null:
		_test_override = -1
	else:
		_test_override = 1 if bool(enabled) else 0


func set_steam_backend_for_test(backend: Object) -> void:
	_steam_backend = backend


func reset_state(clear_disk: bool = false) -> void:
	_unlocked.clear()
	_fragments.clear()
	_active_boss_name = ""
	_active_level_id = ""
	_rich_presence = ""
	_overlay_active = false
	_paused_by_overlay = false
	if clear_disk and FileAccess.file_exists(store_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))


func rich_presence_status() -> String:
	return _rich_presence


func set_rich_presence(status_text: String) -> void:
	if not is_enabled():
		return
	_rich_presence = status_text
	if _steam_backend != null and _steam_backend.has_method("setRichPresence"):
		_steam_backend.call("setRichPresence", "status", status_text)
		_steam_backend.call("setRichPresence", "steam_display", "#StatusFull")


func is_unlocked(id: StringName) -> bool:
	return _unlocked.has(id)


func unlocked_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _unlocked:
		out.append(StringName(k))
	return out


func unlock(id: StringName) -> bool:
	if not is_enabled() or not CATALOG.has(id):
		return false
	if _unlocked.has(id):
		return false
	_unlocked[id] = int(Time.get_unix_time_from_system())
	save_store()
	_push_to_steam(id)
	achievement_unlocked.emit(id)
	return true


func on_steam_overlay_toggled(active: bool) -> void:
	if not is_enabled():
		return
	_overlay_active = active
	var tree := get_tree()
	if tree != null:
		if active:
			if not tree.paused:
				_paused_by_overlay = true
				tree.paused = true
		else:
			if _paused_by_overlay:
				_paused_by_overlay = false
				tree.paused = false
	overlay_state_changed.emit(active)


func is_overlay_active() -> bool:
	return _overlay_active


func is_paused_by_overlay() -> bool:
	return _paused_by_overlay


## Steam Auto-Cloud 标准同步白名单（仅同步正式配置与进度，排除 .tmp / .bak 与本地遥测 JSONL）。
static func cloud_save_files() -> PackedStringArray:
	return PackedStringArray([
		"user://savegame.dat",
		"user://settings.cfg",
		"user://rustgrave_sigils.cfg",
		"user://trial_records.cfg",
		DEFAULT_STORE,
	])


func save_store() -> void:
	if not is_enabled():
		return
	var cfg := ConfigFile.new()
	for id in _unlocked:
		cfg.set_value("achievements", String(id), int(_unlocked[id]))
	for frag in _fragments:
		cfg.set_value("fragments", String(frag), true)
	cfg.save(store_path)


func load_store() -> void:
	_unlocked.clear()
	_fragments.clear()
	if not FileAccess.file_exists(store_path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(store_path) != OK:
		return
	if cfg.has_section("achievements"):
		for key in cfg.get_section_keys("achievements"):
			var id := StringName(key)
			if CATALOG.has(id):
				_unlocked[id] = int(cfg.get_value("achievements", key, 0))
	if cfg.has_section("fragments"):
		for key in cfg.get_section_keys("fragments"):
			if bool(cfg.get_value("fragments", key, false)):
				_fragments[String(key)] = true


func _bind_steam_singleton() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var steam_singleton := Engine.get_singleton("Steam")
	if steam_singleton == null:
		return
	_steam_backend = steam_singleton
	if steam_singleton.has_signal("overlay_toggled") \
			and not steam_singleton.is_connected("overlay_toggled", _on_native_overlay_toggled):
		steam_singleton.connect("overlay_toggled", _on_native_overlay_toggled)


func _on_native_overlay_toggled(active: bool, _user_initiated: bool = false) -> void:
	on_steam_overlay_toggled(active)


func _push_to_steam(id: StringName) -> void:
	if _steam_backend == null:
		return
	if _steam_backend.has_method("setAchievement"):
		_steam_backend.call("setAchievement", String(id))
	if _steam_backend.has_method("storeStats"):
		_steam_backend.call("storeStats")


func _on_chapter_started(level_id: String) -> void:
	_active_level_id = level_id
	var ch_title := ChapterText.title_of(level_id)
	if not ch_title.is_empty():
		set_rich_presence(ch_title)
	match level_id:
		"stage01", "level01":
			unlock(ACH_CHAPTER_1)
		"stage02", "level02":
			unlock(ACH_CHAPTER_2)
		"stage03", "level03":
			unlock(ACH_CHAPTER_3)


func _on_boss_appeared(boss_name: String, _current_hp: int, _max_hp: int) -> void:
	_active_boss_name = boss_name.replace(" ", "")
	set_rich_presence("Boss · %s" % _active_boss_name)


func _on_boss_intro_started(boss_name: String) -> void:
	_active_boss_name = boss_name.replace(" ", "")
	set_rich_presence("Boss · %s" % _active_boss_name)


func _on_boss_defeated() -> void:
	var clean := _active_boss_name.replace(" ", "").to_upper()
	if clean.contains("守门首领") or clean.contains("GATEBOSS") or clean.contains("EXECUTIONER"):
		unlock(ACH_BOSS_EXECUTIONER)
	elif clean.contains("绞盘首领") or clean.contains("WINCHBOSS") or clean.contains("WARDEN"):
		unlock(ACH_BOSS_WARDEN)
	elif clean.contains("浮空首领") or clean.contains("FLOATINGBOSS") or clean.contains("CHOIR"):
		unlock(ACH_BOSS_CHOIR)
	if not _active_level_id.is_empty():
		var ch_title := ChapterText.title_of(_active_level_id)
		set_rich_presence(ch_title)


func _on_parried(_projectile: Node, _by_actor: Node) -> void:
	unlock(ACH_FIRST_PARRY)


func _on_disobedience_triggered(_branch_id: String, _step: int) -> void:
	unlock(ACH_FIRST_DISOBEDIENCE)


func _on_truth_fragment_acquired(fragment_id: String) -> void:
	if not is_enabled():
		return
	if not fragment_id.is_empty():
		_fragments[fragment_id] = true
	unlock(ACH_FIRST_FRAGMENT)
	if _fragments.size() >= 3:
		unlock(ACH_ALL_FRAGMENTS)
	else:
		save_store()


func _on_ending_chosen(kind: StringName) -> void:
	match String(kind):
		"give":
			unlock(ACH_ENDING_GIVE)
		"keep":
			unlock(ACH_ENDING_KEEP)
		"snuff":
			unlock(ACH_ENDING_SNUFF)
		"true_break":
			unlock(ACH_ENDING_TRUE_BREAK)
