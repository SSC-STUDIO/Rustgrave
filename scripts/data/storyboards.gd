extends RefCounted
## 剧情分镜内容暂时有意留空，等待新剧本；保留纯数据与静态函数接口。

const PROLOGUE := "prologue"
const PRIMER := "primer"
const CREDITS := "credits"
const ART_DIR := "res://assets/story/"
const CHARS_PER_SEC := 22.0
const LINE_HOLD := 1.3
const SHOT_FADE := 0.5

const ENDING_VISUALS := {}
const CREDITS_LINES: Array[String] = []
const CREDITS_SECONDS := 15.0


static func shots(id: String) -> Array:
	if id == PRIMER:
		return _primer()
	if id == PROLOGUE:
		return _prologue()
	if id == CREDITS:
		return _credits()
	if id.begins_with("ending_"):
		return _ending(id.trim_prefix("ending_"))
	return []


static func has(id: String) -> bool:
	return not shots(id).is_empty()


static func ending_id(kind: String) -> String:
	return "ending_%s" % kind


static func lines_of(id: String) -> Array[String]:
	var out: Array[String] = []
	for shot in shots(id):
		for line in (shot as Dictionary).get("lines", []):
			out.append(String(line))
	return out


static func shot_seconds(shot: Dictionary) -> float:
	var total := SHOT_FADE + float(shot.get("seconds", 0.0))
	for line in shot.get("lines", []):
		total += float(String(line).length()) / CHARS_PER_SEC + LINE_HOLD
	return total


static func seconds_of(id: String) -> float:
	var total := 0.0
	for shot in shots(id):
		total += shot_seconds(shot as Dictionary)
	return total


static func _tr(raw: String) -> String:
	if raw.is_empty():
		return ""
	if not TranslationServer.get_locale().to_lower().begins_with("en"):
		return raw
	return String(TranslationServer.translate(StringName(raw)))


static func title_of(id: String) -> String:
	if not has(id):
		return ""
	if id.begins_with("ending_"):
		return ending_name(id.trim_prefix("ending_"))
	return id


static func ending_name(kind: String) -> String:
	return kind


static func seen_flag(id: String) -> String:
	return "%s%s" % [StoryFlow.BOARD_FLAG_PREFIX, id]


## 故事页只列已观看且当前仍存在的分镜。
static func replay_list(flags: Variant) -> Array[String]:
	var out: Array[String] = []
	if flags == null:
		return out
	if has(PROLOGUE) and (flags.has(seen_flag(PROLOGUE)) or flags.has("opening_seen")):
		out.append(PROLOGUE)
	for kind in ChapterText.endings():
		var id := ending_id(kind)
		if has(id) and flags.has(seen_flag(id)):
			out.append(id)
	if has(CREDITS) and flags.has(seen_flag(CREDITS)):
		out.append(CREDITS)
	return out


static func _shot(set_id: String, actors: Array, cam: String, fx: String, lines: Array,
		art: String = "", video: String = "") -> Dictionary:
	return {"set": set_id, "actors": actors, "cam": cam, "fx": fx, "lines": lines,
			"art": art, "video": video}


static func _from_visual(visual: Array, lines: Array, art: String = "") -> Dictionary:
	if visual.size() < 4:
		return {}
	return _shot(String(visual[0]), visual[1] as Array, String(visual[2]), String(visual[3]), lines, art)


## 分镜构建入口，留待新剧本填写。
static func _primer() -> Array:
	return []


static func _prologue() -> Array:
	return []


@warning_ignore("unused_parameter")
static func _ending(kind: String) -> Array:
	return []


@warning_ignore("unused_parameter")
static func _ending_line_wants_art(kind: String, line: String) -> bool:
	return false


static func _credits() -> Array:
	if CREDITS_LINES.is_empty():
		return []
	var lines := CREDITS_LINES.duplicate()
	lines.append_array(CreditsRoster.credit_lines())
	return [{"set": "dark", "actors": [], "cam": "still", "fx": "embers", "lines": [], "art": "",
			"scroll": lines, "seconds": CREDITS_SECONDS}]
