extends Object
## 回火试炼（Tempering Trials）的静态数据源（v4 树状节点战役适配版）。
##
## 文件不带 class_name：所有使用方统一用 `const Catalog := preload("res://scripts/data/trial_catalog.gd")` 引用。
## 试炼只读战役旗标，绝不写回战役档；记录独立保存在 `user://rustgrave_trials.cfg`。

enum Track { BOSS_RUSH, TIME_ATTACK, BARE_STEEL }

const TRACKS: Array[int] = [Track.BOSS_RUSH, Track.TIME_ATTACK, Track.BARE_STEEL]

const TRACK_IDS := {
	Track.BOSS_RUSH: &"boss_rush",
	Track.TIME_ATTACK: &"time_attack",
	Track.BARE_STEEL: &"bare_steel",
}
const TRACK_NAMES := {
	Track.BOSS_RUSH: "Boss 连战",
	Track.TIME_ATTACK: "限时疾行",
	Track.BARE_STEEL: "禁核锈行",
}
const TRACK_TAGLINES := {
	Track.BOSS_RUSH: "按已通关顺序，一场接一场",
	Track.TIME_ATTACK: "满编锈核，抢在时限内跑到出口",
	Track.BARE_STEEL: "不带锈核与补给，只剩一把锈剑",
}
const TRACK_RULES := {
	Track.BOSS_RUSH: ["只打已通关的 Boss，一场接一场", "每胜一场回复 1 点生命，不补满",
			"战败重试当前首领，每次死亡罚时 45 秒"],
	Track.TIME_ATTACK: ["在已通关的节点里任选一章", "计时从落地说起，到推开终房出口为止",
			"热锻与钩锁已装配，余烬核在袋中，沿途无补给"],
	Track.BARE_STEEL: ["在已通关的节点里任选一章", "剑鞘空着：没有锈核能力，也没有补给",
			"计时与限时疾行同口径，评级更苛刻"],
}

## 解锁门（契约 §5）：通关铸钟井（stage05，陆章）或任一结局后开放；兼容旧档 level07_done。
const UNLOCK_FLAG := "trial_unlocked"
const UNLOCK_CHAPTER := "stage05"

const RECORDS_VERSION := 1

const BASE_MAX_HP := 5
const EQUIPMENT := {
	"weapon": "broken_sword",
	"armor": "broken_armor",
	"trinket": "broken_pendant",
	"bag": [],
}
const LOADOUTS := {
	Track.BOSS_RUSH: {"hp": 5, "sockets": [], "pouch": []},
	Track.TIME_ATTACK: {"hp": 5, "sockets": [&"kiln_core", &"tether_core"],
			"pouch": [&"ember_core"]},
	Track.BARE_STEEL: {"hp": 5, "sockets": [], "pouch": []},
}

const DEATH_PENALTY_MS := {
	Track.BOSS_RUSH: 45000,
	Track.TIME_ATTACK: 20000,
	Track.BARE_STEEL: 30000,
}
const PAR_CHAPTER_MS := 120000
const PAR_BOSS_MS := 150000
const RANK_BOUNDS := [["S", 1.0], ["A", 1.35], ["B", 1.9]]
const RANKS: Array[StringName] = [&"S", &"A", &"B"]

## Boss 连战的 8 位首领沿用现有兼容顺序。
## room 指定 StageLevel 直接载入的首领房间，spawn 为竞技场封门线左侧的安全接地坐标。
const BOSS_TABLE := [
	{
		"kind": "executioner",
		"level_id": "stage01",
		"room": "S5",
		"flag": "boss_dead",
		"title": "守门首领 · 铸铁巨像",
		"scene": "res://scenes/enemies/ExecutionerBoss.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "hollow_bell",
		"level_id": "stage02",
		"room": "S3",
		"flag": "hollow_bell_dead",
		"title": "钟形首领 · 钟鸣",
		"scene": "res://scenes/enemies/HollowBell.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "capstan_warden",
		"level_id": "stage02",
		"room": "S6",
		"flag": "capstan_dead",
		"title": "绞盘首领",
		"scene": "res://scenes/enemies/CapstanWarden.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "silent_choir",
		"level_id": "stage03",
		"room": "S5",
		"flag": "choir_dead",
		"title": "浮空首领",
		"scene": "res://scenes/enemies/SilentChoir.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "bell_founder",
		"level_id": "stage05",
		"room": "S4",
		"flag": "founder_dead",
		"title": "重锤首领",
		"scene": "res://scenes/enemies/BellFounder.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "emberwind_herald",
		"level_id": "stage06",
		"room": "S5",
		"flag": "herald_dead",
		"title": "飞行首领",
		"scene": "res://scenes/enemies/EmberwindHerald.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "nightmare_boss",
		"level_id": "stage07",
		"room": "S2",
		"flag": "nightmare_dead",
		"title": "战马首领",
		"scene": "res://scenes/enemies/NightmareBoss.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
	{
		"kind": "furnace_mother",
		"level_id": "stage08_true",
		"room": "T4",
		"flag": "furnace_mother_dead",
		"title": "机械首领",
		"scene": "res://scenes/enemies/FurnaceMotherBoss.tscn",
		"spawn": Vector2(96.0, 324.0),
	},
]


static func boss_spawn(row: Dictionary) -> Vector2:
	return row.get("spawn", Vector2(96.0, 324.0))


const ALL_BOSSES_ID := "all"
const Route := preload("res://scripts/data/campaign_route.gd")
const CAMPAIGN_RUSH := "gauntlet_six"


static func campaign_target(id: String) -> bool:
	return id == CAMPAIGN_RUSH or id.begins_with("practice_A")


static func campaign_fights(id: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not SaveData.has_flag("gauntlet_cleared"):
		return entries
	for n in Route.BOSS_ROOMS:
		var room := "A%d" % n
		if id != CAMPAIGN_RUSH and id != "practice_" + room:
			continue
		entries.append({"level_id": "gauntlet", "room": room, "scene": GameContext.WORLD_PATH,
				"spawn": Vector2.INF, "spawn_tag": "west", "death_flag": "a%d_boss_dead" % n,
				"boss_kind": Route.BOSSES[n][3], "title": Route.boss(n)})
	return entries


# --- 赛道 ---------------------------------------------------------------------

static func track_id(track: int) -> StringName:
	return TRACK_IDS.get(track, &"boss_rush")


static func track_name(track: int) -> String:
	return LocaleCatalog.translate(String(TRACK_NAMES.get(track, "试炼")))


static func track_tagline(track: int) -> String:
	return LocaleCatalog.translate(String(TRACK_TAGLINES.get(track, "")))


## 规则行是界面文案：切英文时逐行翻译（LocaleCatalog 未收录的短句原样返回）。
static func track_rules(track: int, target: String = "") -> Array:
	var en := LocaleCatalog.is_english()
	if track == Track.BOSS_RUSH and target.begins_with("practice_"):
		return ["One guardian", "Retry the fight on death (+45s)"] if en else ["单独练习一位首领", "死亡后重试当前场次，罚时 45 秒"]
	if track == Track.BOSS_RUSH:
		return ["Fight in sequence", "Recover 1 HP after each win", "Retry the current fight on death (+45s)"] if en else TRACK_RULES[track].duplicate()
	if not TRACK_RULES.has(track):
		return []
	var route := "A1–A25" if target == "gauntlet" else ("Select a cleared stage" if en else "选择已通关的区域")
	var gear := "Heat Forge and Tether equipped, Ember in pouch" if en else "热锻与钩锁已装配，余烬核在袋中"
	if track == Track.BARE_STEEL:
		gear = "No cores" if en else "禁用锈核"
	var penalty := int(death_penalty_ms(track) / 1000)
	return [route + (" · No supplies" if en else " · 沿途无补给"), gear,
			("Retry on death (+%ds)" if en else "死亡后重试，罚时 %d 秒") % penalty]


static func loadout_summary(track: int) -> String:
	var loadout: Dictionary = LOADOUTS.get(track, LOADOUTS[Track.BOSS_RUSH])
	var parts := [LocaleCatalog.translate("生命 %d") % int(loadout.get("hp", BASE_MAX_HP))]
	var sockets: Array = loadout.get("sockets", [])
	var names := PackedStringArray()
	for core_id in sockets:
		var core := AbilityCatalog.for_id(StringName(core_id))
		names.append(LocaleCatalog.translate(core.display_name if core != null else String(core_id)))
	for core_id in loadout.get("pouch", []):
		var core := AbilityCatalog.for_id(StringName(core_id))
		names.append(LocaleCatalog.translate("袋:%s") % LocaleCatalog.translate(
				core.display_name if core != null else String(core_id)))
	if names.is_empty():
		parts.append(LocaleCatalog.translate("无锈核"))
	else:
		parts.append(LocaleCatalog.translate("锈核 %s") % " · ".join(names))
	if track == Track.BOSS_RUSH:
		parts.append(LocaleCatalog.translate("每场回复 1 HP"))
	else:
		parts.append(LocaleCatalog.translate("计时到出口"))
	return " · ".join(parts)


static func is_valid_track(track: int) -> bool:
	return TRACKS.has(track)


# --- 解锁门 -------------------------------------------------------------------

static func unlocked() -> bool:
	return unlocked_from(SaveData.flags, SaveData.ending) or SaveData.peek_ending() != ""


static func unlocked_from(flags: PackedStringArray, ending: String = "") -> bool:
	return ending != "" or flags.has(UNLOCK_FLAG) or flags.has(chapter_flag("gauntlet")) \
			or NarrativeCatalog.is_node_cleared(UNLOCK_CHAPTER, flags) \
			or flags.has(chapter_flag(UNLOCK_CHAPTER)) or flags.has("level07_done") \
			or flags.has("game_complete") or flags.has("true_ending_done")


static func unlock_chapter_label() -> String:
	return "Gauntlet"


static func unlock_requirement() -> String:
	return LocaleCatalog.translate("通关%s，或走完任一结局后解锁") % unlock_chapter_label()


static func chapter_flag(level_id: String) -> String:
	var flag := StoryFlow.done_flag(level_id)
	if flag != "":
		return flag
	return level_id + "_done"


static func _chapter_done(level_id: String) -> bool:
	if level_id == "":
		return false
	if NarrativeCatalog.STAGE_NODES.has(level_id):
		return NarrativeCatalog.is_node_cleared(level_id, SaveData.flags)
	return SaveData.has_flag(chapter_flag(level_id))


# --- 目标（章节 / Boss） -------------------------------------------------------

static func cleared_chapters() -> Array[Dictionary]:
	return all_chapters().filter(func(entry: Dictionary) -> bool: return entry["done"])


static func all_chapters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for level_id in GameContext.LEVELS:
		out.append(_chapter_entry(level_id))
	return out


static func _chapter_entry(level_id: String) -> Dictionary:
	var title := ChapterText.title_of(level_id)
	if level_id == "gauntlet":
		title = "Five regions · 25 rooms" if LocaleCatalog.is_english() else "锈墓全程 · 五区 25 房"
	if title == "":
		title = level_id
	return {
		"id": level_id,
		"title": title,
		"subtitle": ChapterText.subtitle_of(level_id),
		"flag": chapter_flag(level_id),
		"done": _chapter_done(level_id),
	}


static func available_bosses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in BOSS_TABLE:
		var row: Dictionary = entry
		if not _boss_ready(row):
			continue
		out.append((row as Dictionary).duplicate(true))
	return out


static func _boss_ready(row: Dictionary) -> bool:
	var scene := String(row.get("scene", ""))
	if scene == "" or not ResourceLoader.exists(scene):
		return false
	var flag := String(row.get("flag", ""))
	if flag != "" and SaveData.has_flag(flag):
		return true
	var level_id := String(row.get("level_id", ""))
	return _chapter_done(level_id)


static func targets_for(track: int) -> Array[Dictionary]:
	if track == Track.BOSS_RUSH:
		var targets: Array[Dictionary] = []
		if SaveData.has_flag("gauntlet_cleared"):
			var ids := [CAMPAIGN_RUSH]
			for n in Route.BOSS_ROOMS:
				ids.append("practice_A%d" % n)
			for id in ids:
				targets.append({"id": id, "title": target_title(track, id), "subtitle": target_subtitle(track, id), "done": true})
		if not available_bosses().is_empty() and (targets.is_empty() or _has_legacy_progress()):
			targets.append({"id": ALL_BOSSES_ID, "title": target_title(track, ALL_BOSSES_ID),
					"subtitle": target_subtitle(track, ALL_BOSSES_ID), "done": true})
		return targets
	var out: Array[Dictionary] = []
	for entry in cleared_chapters():
		out.append((entry as Dictionary).duplicate(true))
	return out


static func _has_legacy_progress() -> bool:
	for row in BOSS_TABLE:
		if _chapter_done(row.level_id):
			return true
	return SaveData.has_flag("hollow_bell_dead") or SaveData.has_flag("herald_dead")


static func target_title(track: int, target_id: String) -> String:
	if track == Track.BOSS_RUSH and campaign_target(target_id):
		if target_id == CAMPAIGN_RUSH:
			return "Six guardians" if LocaleCatalog.is_english() else "六首领连战"
		var room := target_id.trim_prefix("practice_")
		return room + " · " + Route.boss(Route.number(room))
	if track == Track.BOSS_RUSH:
		for row in BOSS_TABLE:
			if String(row["kind"]) == target_id:
				return LocaleCatalog.translate(String(row["title"]))
		return LocaleCatalog.translate("全 部 Boss")
	for entry in all_chapters():
		if String(entry.get("id", "")) == target_id:
			return String(entry.get("title", target_id))
	return LocaleCatalog.translate(target_id)


static func target_subtitle(track: int, target_id: String) -> String:
	if track == Track.BOSS_RUSH and campaign_target(target_id):
		if target_id == CAMPAIGN_RUSH:
			return "6 fights" if LocaleCatalog.is_english() else "6 场连战"
		return "Practice" if LocaleCatalog.is_english() else "单独练习"
	if track == Track.BOSS_RUSH:
		return LocaleCatalog.translate("%d 场连战") % available_bosses().size()
	for entry in all_chapters():
		if String(entry.get("id", "")) == target_id:
			return String(entry.get("subtitle", ""))
	return ""


# --- 场次（实际加载哪一关） -----------------------------------------------------

static func stages_for(track: int, target_id: String) -> Array[Dictionary]:
	if track == Track.BOSS_RUSH and campaign_target(target_id):
		return campaign_fights(target_id)
	var out: Array[Dictionary] = []
	if track == Track.BOSS_RUSH:
		for row in available_bosses():
			if target_id != ALL_BOSSES_ID and target_id != String(row.get("kind", "")):
				continue
			var level_id := String(row.get("level_id", ""))
			var scene := String(GameContext.LEVELS.get(level_id, ""))
			if scene == "":
				continue
			out.append({
				"level_id": level_id,
				"room": String(row.get("room", "")),
				"scene": scene,
				"spawn": boss_spawn(row),
				"death_flag": String(row.get("flag", "")),
				"boss_kind": String(row.get("kind", "")),
				"title": LocaleCatalog.translate(String(row.get("title", ""))),
			})
		return out
	var scene := String(GameContext.LEVELS.get(target_id, ""))
	if scene == "" or not _chapter_done(target_id):
		return out
	out.append({
		"level_id": target_id,
		"room": "",
		"scene": scene,
		"spawn": Vector2.INF,
		"boss_kind": "",
		"title": target_title(track, target_id),
	})
	return out


# --- 固定装载 / 评级 ------------------------------------------------------------

static func loadout_for(track: int) -> Dictionary:
	var row: Dictionary = LOADOUTS.get(track, LOADOUTS[Track.BOSS_RUSH])
	return (row as Dictionary).duplicate(true)


static func par_ms(track: int, stage_count: int = 1) -> int:
	if track == Track.BOSS_RUSH:
		return PAR_BOSS_MS * maxi(1, stage_count)
	return PAR_CHAPTER_MS


static func death_penalty_ms(track: int) -> int:
	return int(DEATH_PENALTY_MS.get(track, 20000))


static func score_ms(track: int, elapsed_ms: int, deaths: int) -> int:
	return maxi(0, elapsed_ms) + maxi(0, deaths) * death_penalty_ms(track)


static func rank_for(track: int, elapsed_ms: int, deaths: int,
		stage_count: int = 1) -> StringName:
	var score := score_ms(track, elapsed_ms, deaths)
	var par := par_ms(track, stage_count)
	for entry in RANK_BOUNDS:
		if float(score) <= float(par) * float(entry[1]):
			return StringName(entry[0])
	return &"B"


static func rank_color(rank: StringName) -> Color:
	match rank:
		&"S":
			return UiKit.EMBER
		&"A":
			return UiKit.RUST_MID
		_:
			return UiKit.ASH


static func track_rule_lines() -> Array[String]:
	var out: Array[String] = []
	for track in TRACKS:
		out.append("%s —— %s" % [track_name(track), track_tagline(track)])
	return out
