class_name BowingNightmare
extends Node2D
## Stage 08_true/T2 的非敌对战马演出物。
##
## 旧实现取 `original_nightmare/idle` 的第 0 帧当静态 Sprite2D（站姿），读不出「伏拜」。
## 这里改用 `original_nightmare/rest` 的整组 6 帧做慢速循环（3.5fps，非战斗节奏），
## 底边中点接地；缺帧时退回 idle 首帧静态剪影，绝不留空节点。
##
## 演出语义：非敌对、不判定、不阻挡；只作为 T2 安全巢旁的情感闭环锚点。

const CHAR_ID := "original_nightmare"
const REST_ACTION := "rest"
const FALLBACK_ACTION := "idle"
const FRAME_FPS := 3.5
const MERCY_TINT := Color(0.82, 0.92, 1.0, 0.95)
const LIGHT_TINT := Color(0.70, 0.84, 1.0)
const LIGHT_RADIUS := 58.0

var _sprite: Sprite2D
var _light: WorldLight
var _frames: Array[Texture2D] = []
var _frame_t: float = 0.0
var _index: int = 0


func _ready() -> void:
	z_index = -1
	_frames = CharFrames.anim(CHAR_ID, REST_ACTION)
	if _frames.is_empty():
		_frames = CharFrames.anim(CHAR_ID, FALLBACK_ACTION)
	if not _frames.is_empty():
		_build_sprite(_frames[0])
		_build_mercy_light()
	set_process(not _frames.is_empty())


func _build_sprite(tex: Texture2D) -> void:
	var spr := Sprite2D.new()
	spr.name = "Fill"
	spr.texture = tex
	spr.centered = false
	spr.texture_filter = DensityTextures.preferred_canvas_filter()
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	# 底边中点落在节点原点（T2 的台面 y），AABB 于是天然接地。
	spr.position = Vector2(-roundf(w * 0.5), -roundf(h))
	spr.modulate = MERCY_TINT
	add_child(spr)
	_sprite = spr


func _build_mercy_light() -> void:
	_light = WorldLight.new()
	_light.name = "MercyLight"
	_light.follow = &"authored"
	_light.lit = true
	_light.color = LIGHT_TINT
	_light.authored_radius = LIGHT_RADIUS
	_light.radius_cap = LIGHT_RADIUS
	_light.energy = 0.55
	_light.position = Vector2(0.0, -52.0)
	add_child(_light)


func _process(delta: float) -> void:
	_frame_t += delta
	var step := 1.0 / FRAME_FPS
	while _frame_t >= step:
		_frame_t -= step
		_index = (_index + 1) % _frames.size()
		if _sprite != null and is_instance_valid(_sprite):
			_sprite.texture = _frames[_index]
