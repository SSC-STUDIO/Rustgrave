class_name CreditsRoster
extends RefCounted
## 制作成员名录：标题屏「制作成员」页（CreditsPanel）与结局滚动字幕（Storyboards.CREDITS）共用这一份。
##
## 加人只改 MEMBERS：
##   name_zh : 中文名（必填）
##   name_en : 英文名（可空；空时卡片上只写中文名）
##   school  : 学校 / 单位（可空）
##   role    : 分工（可空；空时写 DEFAULT_ROLE）
##   photo   : 照片路径（可空；空或读不到时画一块带姓氏首字的铁牌占位）
## 照片建议裁成 4:5 竖图（400x500 左右），放在 assets/credits/。

const DEFAULT_ROLE := "开发成员"

const MEMBERS: Array[Dictionary] = [
	{
		"id": "chen_runsen",
		"name_zh": "陈润森",
		"name_en": "Chen Runsen",
		"school": "杨思高级中学",
		"role": "",
		"photo": "res://assets/credits/chen_runsen.jpg",
	},
	{
		"id": "wang_zanyuan",
		"name_zh": "王赞媛",
		"name_en": "",
		"school": "杨思高级中学",
		"role": "",
		"photo": "res://assets/credits/wang_zanyuan.jpg",
	},
]


static func members() -> Array[Dictionary]:
	return MEMBERS


static func role_of(member: Dictionary) -> String:
	var role := String(member.get("role", "")).strip_edges()
	return role if role != "" else DEFAULT_ROLE


static func school_of(member: Dictionary) -> String:
	return String(member.get("school", "")).strip_edges()


## 卡片 / 字幕上显示的名字：英文界面优先英文名，中文界面优先中文名；缺哪个用另一个。
static func display_name(member: Dictionary, english: bool) -> String:
	var zh := String(member.get("name_zh", "")).strip_edges()
	var en := String(member.get("name_en", "")).strip_edges()
	if english:
		return en if en != "" else zh
	return zh if zh != "" else en


## 名字下面那一行小字：另一种语言的名字（没有就空）。
static func secondary_name(member: Dictionary, english: bool) -> String:
	var zh := String(member.get("name_zh", "")).strip_edges()
	var en := String(member.get("name_en", "")).strip_edges()
	if english:
		return zh if en != "" else ""
	return en


## 滚动字幕用的几行：「制 作 成 员」+ 每人一行「名字 · 英文名 · 学校」。
static func credit_lines() -> Array[String]:
	var out: Array[String] = []
	if MEMBERS.is_empty():
		return out
	out.append("制 作 成 员")
	for member in MEMBERS:
		var zh := String(member.get("name_zh", "")).strip_edges()
		var en := String(member.get("name_en", "")).strip_edges()
		var line := "%s  ·  %s" % [zh, en] if zh != "" and en != "" else (zh if zh != "" else en)
		var school := school_of(member)
		if school != "":
			line = "%s  ·  %s" % [line, school]
		out.append(line)
	return out
