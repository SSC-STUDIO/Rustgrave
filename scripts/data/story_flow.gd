class_name StoryFlow
extends RefCounted
## 剧情内容暂时有意留空，等待新剧本；保留节点进度、结局衔接与前情查询接口。
## 完成旗标兼容旧存档。

const SPECIALS := {}

## 完成旗标保留以兼容存档和关卡流程。
const DONE_FLAGS := {
	## 当前唯一的战役关卡（GameContext.LEVEL_ORDER）。
	"gauntlet": "gauntlet_cleared",
	"stage01": "stage01_done",
	"branch01": "branch01_done",
	"stage02": "stage02_done",
	"branch02": "branch02_done",
	"stage03": "stage03_done",
	"branch03": "branch03_done",
	"stage04": "stage04_done",
	"stage04b": "stage04b_done",
	"stage05": "stage05_done",
	"branch04": "branch04_done",
	"stage06": "stage06_done",
	"branch05": "branch05_done",
	"stage07": "stage07_done",
	"stage08_true": "true_ending_done",
}

const LEGACY_DONE_FLAGS := {
	"level01": "boss_dead",
	"level02": "undercroft_done",
	"level02b": "level02b_done",
	"level03": "level03_done",
	"level04": "level04_done",
	"level04b": "level04b_done",
	"level05": "level05_done",
	"level06": "level06_done",
	"level07": "level07_done",
	"level07b": "level07b_done",
	"level08": "level08_done",
	"level09": "level09_done",
	"level09b": "level09b_done",
	"level10": "game_complete",
}

const RECAP_FALLBACK := ""
const BOARD_FLAG_PREFIX := "board_seen_"


## 仅在结局文本已配置时生成结局和字幕步骤。
static func ending_steps(kind: String) -> Array:
	if ChapterText.ending_lines_of(kind).is_empty():
		return []
	return [
		{"kind": "board", "id": "ending_%s" % kind, "skip_all": false},
		{"kind": "board", "id": "credits", "skip_all": false},
	]


static func post_ending_line(kind: String) -> String:
	return String((SPECIALS.get("post_ending", {}) as Dictionary).get(kind, ""))


static func post_ending_steps(kind: String) -> Array:
	var lines := ChapterText.ending_lines_of(kind)
	if lines.is_empty():
		return []
	var steps: Array = [{"kind": "lock"}]
	for line in lines:
		steps.append({"kind": "caption", "text": String(line), "hold": 2.2})
	var closing := post_ending_line(kind)
	if closing != "":
		steps.append({"kind": "caption", "text": closing, "hold": 2.4})
	steps.append({"kind": "unlock"})
	return steps


static func done_flag(level_id: String) -> String:
	if DONE_FLAGS.has(level_id):
		return String(DONE_FLAGS[level_id])
	return String(LEGACY_DONE_FLAGS.get(level_id, ""))


static func cleared_chapters() -> Array[String]:
	var cleared: Array[String] = []
	for id in ChapterText.order():
		if NarrativeCatalog.is_node_cleared(id, SaveData.flags):
			cleared.append(id)
	return cleared


static func recap_text() -> String:
	var cleared := cleared_chapters()
	if cleared.is_empty():
		return RECAP_FALLBACK
	var recent: Array = []
	for i in range(maxi(cleared.size() - 2, 0), cleared.size()):
		recent.append(cleared[i])
	var lines := ChapterText.recap_lines_for(recent)
	if lines.is_empty():
		return RECAP_FALLBACK
	return "  ".join(lines)


static func cleared_count(flags: Variant) -> int:
	if flags == null:
		return 0
	var n := 0
	for id in ChapterText.order():
		if NarrativeCatalog.is_node_cleared(id, flags):
			n += 1
	return n
