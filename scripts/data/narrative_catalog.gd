class_name NarrativeCatalog
extends RefCounted
## 剧情内容暂时有意留空，等待新剧本；保留节点、残片和语音查询接口。
## 纯常量 + 纯静态查询叶子脚本，供叙事调度、地图和日志共用。

## 声线标识是框架协议；人物、节点、残片和台词由新剧本填写。
const TONE_GUIDE := &"guide"
const TONE_DOUBT := &"doubt"
const TONE_GLITCH := &"glitch"
const TONE_TRUE := &"true_yir"
const TONE_BOSS := &"boss"
const SPEAKER_BY_TONE := {}
const NODE_ORDER: Array[String] = []
const MAIN_SPINE: Array[String] = []
const BRANCH_IDS: Array[String] = []
const FRAGMENT_IDS: Array[String] = []
const STAGE_NODES := {}
const TRUTH_FRAGMENTS := {}
const VOICE_CLIPS := {}


static func has_node_id(node_id: String) -> bool:
	return STAGE_NODES.has(node_id)


static func node_spec(node_id: String) -> Dictionary:
	return (STAGE_NODES.get(node_id, {}) as Dictionary).duplicate(true)


static func clip_spec(clip_id: String) -> Dictionary:
	return (VOICE_CLIPS.get(clip_id, {}) as Dictionary).duplicate(true)


static func speaker_of_clip(clip_id: String) -> String:
	var spec: Dictionary = VOICE_CLIPS.get(clip_id, {})
	if spec.is_empty():
		return ""
	var override_who := String(spec.get("speaker", ""))
	if override_who != "":
		return override_who
	var tone: StringName = spec.get("tone", TONE_GUIDE)
	return String(SPEAKER_BY_TONE.get(tone, ""))


static func _tr(raw: String) -> String:
	if raw.is_empty():
		return ""
	if not TranslationServer.get_locale().to_lower().begins_with("en"):
		return raw
	return String(TranslationServer.translate(StringName(raw)))


static func fragment_spec(fragment_id: String) -> Dictionary:
	var out := (TRUTH_FRAGMENTS.get(fragment_id, {}) as Dictionary).duplicate(true)
	if out.is_empty():
		return out
	if TranslationServer.get_locale().to_lower().begins_with("en"):
		out["title"] = _tr(String(out.get("title", "")))
		out["summary"] = _tr(String(out.get("summary", "")))
		out["line"] = _tr(String(out.get("line", "")))
	return out


static func fragment_count(flags: Variant) -> int:
	if flags == null:
		return 0
	var count := 0
	for fid in FRAGMENT_IDS:
		if flags.has(fid):
			count += 1
	return count


static func all_fragments_collected(flags: Variant) -> bool:
	return not FRAGMENT_IDS.is_empty() and fragment_count(flags) >= FRAGMENT_IDS.size()


static func is_node_unlocked(node_id: String, flags: Variant) -> bool:
	if not STAGE_NODES.has(node_id):
		return false
	if node_id == "stage01":
		return true
	if flags == null:
		return false
	var spec: Dictionary = STAGE_NODES[node_id]
	if node_id == "stage08_true":
		return flags.has("true_ending_unlocked") or all_fragments_collected(flags)
	var uflag := String(spec.get("unlock_flag", ""))
	if uflag != "" and flags.has(uflag):
		return true
	var dflag := String(spec.get("done_flag", ""))
	if dflag != "" and flags.has(dflag):
		return true
	var leg := String(spec.get("legacy_done_flag", ""))
	if leg != "" and flags.has(leg):
		return true
	# 主线节点在其前驱主线节点已通关时也自动视为解锁（兼容旧档与跳关存档）。
	if spec.get("kind", &"") == &"main":
		for parent_id in (spec.get("parents", []) as Array):
			if is_node_cleared(String(parent_id), flags):
				return true
	return false


static func is_node_cleared(node_id: String, flags: Variant) -> bool:
	if not STAGE_NODES.has(node_id) or flags == null:
		return false
	var spec: Dictionary = STAGE_NODES[node_id]
	var dflag := String(spec.get("done_flag", ""))
	if dflag != "" and flags.has(dflag):
		return true
	var leg := String(spec.get("legacy_done_flag", ""))
	if leg != "" and flags.has(leg):
		return true
	var fid := String(spec.get("fragment_id", ""))
	if fid != "" and flags.has(fid):
		return true
	return false
