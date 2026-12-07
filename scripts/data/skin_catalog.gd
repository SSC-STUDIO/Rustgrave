class_name SkinCatalog
extends RefCounted
## 唯一余烬骑士使用本地手绘 canonical 动画；旧外观 ID 保留存档兼容，
## 缺动作时回退到默认骑士素材，保证任何关卡动作都不缺帧。
##
## 画布几何：帧是 centered Sprite，pos = (canvas_w/2 - 身体中心x, canvas_h/2 - 不透明底边y)，
## 这样脚底落在节点原点、身体对准碰撞体中轴（数值由 tools 里量像素得出，见每套的 offset）。

const DEFAULT_SKIN := &"skin_fantasy_knight"
const FRAME_FOLDER := "player_ember_knight"
const FRAME_OFFSET := Vector2(0.0, -40.0)

## 所有兼容 ID 共用骑士的 11 个动作。
const LOGICAL_ACTIONS: Array[StringName] = [
	&"idle", &"run", &"jump", &"fall", &"dash", &"hurt",
	&"death", &"turn", &"attack1", &"attack2", &"attack_combo",
]

const SKINS := {
	&"skin_fantasy_knight": {
		"name": "余烬骑士",
		"desc": "锈墓里醒来的骑士，残甲与巨剑一起烧着。",
		"tint": Color.WHITE,
		"origin": &"ember_vanguard",
		"unlock": "start",
	},
	&"skin_ash_runner": {
		"name": "灰行客",
		"desc": "在灰烬里跑得比火还快，一身冷灰的拾荒者装束。",
		"tint": Color(0.78, 0.90, 1.05, 1.0),
		"origin": &"scrap_scavenger",
		"unlock": "skin_ash_runner",
	},
	&"skin_cemetery_hero": {
		"name": "墓园行客",
		"desc": "从墓园另一头走来的旧日英雄，动作更轻、更短。",
		"tint": Color.WHITE,
		"origin": &"rust_automaton",
		"unlock": "skin_cemetery_hero",
	},
	&"skin_gothic_hero": {
		"name": "哥特猎手",
		"desc": "窄肩长刃、动作利落，像从教堂彩窗里走下来的猎人。",
		"tint": Color.WHITE,
		"origin": &"",
		"unlock": "skin_gothic_hero",
	},
}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in SKINS:
		out.append(StringName(id))
	return out


static func has(id: StringName) -> bool:
	return SKINS.has(id)


static func def(id: StringName) -> Dictionary:
	if SKINS.has(id):
		return SKINS[id]
	return SKINS[DEFAULT_SKIN]


static func name_of(id: StringName) -> String:
	return String(def(id).get("name", ""))


static func desc_of(id: StringName) -> String:
	return String(def(id).get("desc", ""))


static func folder_of(_id: StringName) -> String:
	return FRAME_FOLDER


static func tint_of(id: StringName) -> Color:
	return def(id).get("tint", Color.WHITE)


static func offset_for(_id: StringName, _action: StringName) -> Vector2:
	return FRAME_OFFSET


static func default_for_origin(origin_id: StringName) -> StringName:
	for id in SKINS:
		if StringName(SKINS[id].get("origin", &"")) == origin_id and origin_id != &"":
			return StringName(id)
	return DEFAULT_SKIN


static func frames_for(_skin_id: StringName, action: StringName) -> Array[Texture2D]:
	if not LOGICAL_ACTIONS.has(action):
		return []
	return CharFrames.anim(FRAME_FOLDER, String(action)).duplicate()


## 某个皮肤的动作表（给测试/面板显示，返回 {action: frame_count}）。
static func action_frame_counts(skin_id: StringName) -> Dictionary:
	var out := {}
	for action in LOGICAL_ACTIONS:
		out[action] = frames_for(skin_id, action).size()
	return out
