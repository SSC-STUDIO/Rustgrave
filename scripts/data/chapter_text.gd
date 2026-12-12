class_name ChapterText
extends RefCounted
## 剧情内容暂时有意留空，等待新剧本；保留纯数据与静态查询接口。
## 旧关卡查询也保留入口，缺少条目时返回空值。

## 幕、说话人、章节、词条和演出文本由未来剧本提供。
const ACTS: Array[Dictionary] = []
const SPEAKERS: Array[String] = []
const CHAPTERS := {}
const LEGACY_CHAPTERS := {}
const TERMS := {}
const CAST := {}
const CAST_TRUTH := {}
const CAST_FIRST_CHAPTER := {}
const TERM_FIRST_CHAPTER := {}
const CORE_VOICE := {}
const FIRST_CORE_LINE := ""
const OPENING := {}
const TITLE_LINES: Array[String] = []
const ENDINGS := {}
const EVENTS := {}


static func has(id: String) -> bool:
	return CHAPTERS.has(id) or LEGACY_CHAPTERS.has(id)


static func _entry(id: String) -> Dictionary:
	if CHAPTERS.has(id):
		return CHAPTERS[id] as Dictionary
	if LEGACY_CHAPTERS.has(id):
		return LEGACY_CHAPTERS[id] as Dictionary
	return {}


## 战役顺序，与 GameContext.LEVEL_ORDER 一致。
static func order() -> Array[String]:
	var ids: Array[String] = []
	for id in GameContext.LEVEL_ORDER:
		if CHAPTERS.has(id):
			ids.append(id)
	return ids


static func index_of(id: String) -> int:
	return order().find(id)


static func acts() -> Array[Dictionary]:
	return ACTS.duplicate(true)


static func act_of(id: String) -> Dictionary:
	var entry := _entry(id)
	var act_id := entry.get("act", &"awake") as StringName
	for act in ACTS:
		if StringName(act["id"]) == act_id:
			return (act as Dictionary).duplicate(true)
	for act in ACTS:
		return (act as Dictionary).duplicate(true)
	return {}


static func _tr(raw: String) -> String:
	if raw.is_empty():
		return ""
	if not TranslationServer.get_locale().to_lower().begins_with("en"):
		return raw
	return String(TranslationServer.translate(StringName(raw)))


static func number_of(id: String) -> String:
	return _tr(String(_entry(id).get("number", "")))


static func name_of(id: String) -> String:
	return _tr(String(_entry(id).get("name", "")))


## "锈墓・<number> — <name>"。PauseMenu / MapScreen / ChapterLevel 统一认这个格式。
static func title_of(id: String) -> String:
	var entry := _entry(id)
	if entry.is_empty():
		return ""
	var num := number_of(id)
	var nm := name_of(id)
	if TranslationServer.get_locale().to_lower().begins_with("en"):
		return "Rustgrave · %s — %s" % [num, nm]
	return "锈墓・%s — %s" % [num, nm]


static func subtitle_of(id: String) -> String:
	var entry := _entry(id)
	if entry.is_empty():
		return ""
	var num := number_of(id)
	if TranslationServer.get_locale().to_lower().begins_with("en"):
		return "Rustgrave · %s" % num
	return "锈墓・%s" % num


static func wake_of(id: String) -> String:
	return _tr(String(_entry(id).get("wake", "")))


static func objective_of(id: String) -> String:
	return _tr(String(_entry(id).get("objective", "")))


static func exit_label_of(id: String) -> String:
	return _tr(String(_entry(id).get("exit_label", "")))


static func exit_captions_of(id: String) -> PackedStringArray:
	return PackedStringArray(_entry(id).get("exit_captions", []))


static func steles_of(id: String) -> Array:
	return (_entry(id).get("steles", []) as Array).duplicate(true)


static func stele_of(id: String, node_name: String) -> Dictionary:
	for entry in steles_of(id):
		if String(entry.get("node", "")) == node_name:
			return entry
	return {}


static func recap_of(id: String) -> String:
	return _tr(String(_entry(id).get("recap", "")))


static func boss_intro_of(id: String) -> String:
	return _tr(String(_entry(id).get("boss_intro", "")))


static func endings() -> Array[String]:
	var ids: Array[String] = []
	for kind in ENDINGS:
		ids.append(String(kind))
	ids.sort()
	return ids


static func ending_lines_of(kind: String) -> PackedStringArray:
	var entry := ENDINGS.get(kind, {}) as Dictionary
	return PackedStringArray(entry.get("lines", []) as Array)


static func ending_summary_of(kind: String) -> String:
	return _tr(String(ENDINGS.get(kind, {}).get("summary", "")))


static func terms() -> Array[String]:
	var names: Array[String] = []
	for term in TERMS:
		names.append(String(term))
	names.sort()
	return names


static func term_of(term: String) -> String:
	return _tr(String(TERMS.get(term, "")))


static func cast_names() -> Array[String]:
	var names: Array[String] = []
	for who in CAST:
		names.append(String(who))
	names.sort()
	return names


static func cast_of(who: String) -> String:
	return _tr(String(CAST.get(who, "")))


## 按收集状态选择人物说明（JournalScreen 实时调用）。
static func cast_of_with_flags(who: String, flags: Variant) -> String:
	if flags != null and CAST_TRUTH.has(who):
		var truth_entry: Dictionary = CAST_TRUTH[who]
		var req_flag := String(truth_entry.get("flag", ""))
		if (req_flag != "" and flags.has(req_flag)) or NarrativeCatalog.all_fragments_collected(flags):
			return _tr(String(truth_entry.get("text", CAST.get(who, ""))))
	return cast_of(who)


static func cast_first_chapter(who: String) -> String:
	return String(CAST_FIRST_CHAPTER.get(who, ""))


static func term_first_chapter(term: String) -> String:
	return String(TERM_FIRST_CHAPTER.get(term, ""))


static func progress_index(current_id: String, flags: Variant) -> int:
	var ids := order()
	var best := ids.find(current_id)
	if flags == null:
		return best
	for i in ids.size():
		var flag := StoryFlow.done_flag(String(ids[i]))
		if flag != "" and flags.has(flag):
			best = maxi(best, i)
	return best


static func is_revealed(first_chapter: String, progress: int) -> bool:
	if first_chapter == "":
		return true
	var need := order().find(first_chapter)
	if need < 0:
		return false
	return progress >= need


static func revealed_cast(progress: int) -> Array[String]:
	return _revealed(CAST, CAST_FIRST_CHAPTER, progress)


static func revealed_terms(progress: int) -> Array[String]:
	return _revealed(TERMS, TERM_FIRST_CHAPTER, progress)


static func _revealed(entries: Dictionary, firsts: Dictionary, progress: int) -> Array[String]:
	var out: Array[String] = []
	for key in entries:
		var who := String(key)
		if is_revealed(String(firsts.get(who, "")), progress):
			out.append(who)
	return out


static func opening_lines() -> Array[String]:
	var out: Array[String] = []
	for key in ["situation", "sword", "echo", "anomaly", "goal", "route", "obstacle"]:
		var line := String(OPENING.get(key, ""))
		if not line.is_empty():
			out.append(line)
	return out


static func event_line(key: String) -> String:
	return String(EVENTS.get(key, ""))


## 把「说话人：内容」拆开；仅识别 SPEAKERS 中最长 6 字的名牌。
static func split_speaker(text: String) -> PackedStringArray:
	var cut := text.find("：")
	if cut > 0 and cut <= 6:
		var who := text.substr(0, cut)
		if SPEAKERS.has(who):
			return PackedStringArray([who, text.substr(cut + 1)])
	return PackedStringArray(["", text])


static func recap_lines_for(cleared_ids: Array) -> Array[String]:
	var out: Array[String] = []
	for raw in cleared_ids:
		var line := recap_of(String(raw))
		if line != "" and not out.has(line):
			out.append(line)
	return out


static func all_prose() -> Array[String]:
	var out: Array[String] = []
	for id in order():
		out.append(wake_of(id))
		out.append(objective_of(id))
		out.append(recap_of(id))
		for caption in exit_captions_of(id):
			out.append(String(caption))
	for term in TERMS:
		out.append(String(TERMS[term]))
	for who in CAST:
		out.append(String(CAST[who]))
	for who in CAST_TRUTH:
		out.append(String((CAST_TRUTH[who] as Dictionary).get("text", "")))
	for line in opening_lines():
		out.append(line)
	for line in TITLE_LINES:
		out.append(line)
	for kind in ENDINGS:
		for line in ending_lines_of(String(kind)):
			out.append(String(line))
	return out
