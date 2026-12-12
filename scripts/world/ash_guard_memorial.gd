class_name AshGuardMemorial
extends Node2D
## Stage 06/S3 静默岗哨的演出物：持断剑的守墙骑士石像（静默守卫）。
##
## 旧实现用 `res://assets/env/statue_keeper.png`（墓园守墓石像）当占位，和「停机待命的
## 旧同伴」的叙事对不上。这里改用 `assets/env/authored/statue_warden_hd.png`
## （overhaul-master-plan 指定给 Stage06 S3 静默守卫的持断剑灰石氧化铁守墙骑士石像），
## 并给石像加一盏余烬呼吸灯与极轻的明暗脉动，让它读成「还在待命的守卫」而不是一块墓碑。
##
## 接地语义：节点原点 = 脚底中点（底边中点在 FLOOR_Y 上）；AABB 由内部 Sprite2D 决定，
## 因此 SpriteAudit 会把整座石像当成一个接地装饰单元审计（z=-1，位于 Decor 层下）。

const STATUE_PATH := "res://assets/env/authored/statue_warden_hd.png"
## 石像整体染灰蓝铁色；不动贴图本身的氧化铁质感。
const STONE_TINT := Color(0.76, 0.80, 0.86)
const LIGHT_TINT := Color(0.62, 0.72, 0.94)
const LIGHT_RADIUS := 52.0
const LIGHT_ENERGY := 0.72

var _sprite: Sprite2D
var _light: WorldLight
var _t: float = 0.0


func _ready() -> void:
	z_index = -1
	if not _build_statue():
		_build_fallback_silhouette()
	_build_ember_light()


## 返回 true = 用到了真实 HD 石像贴图（否则走程序化剪影兜底）。
func _build_statue() -> bool:
	if not DensityTextures.image_exists(STATUE_PATH):
		return false
	var tex := DensityTextures.load_texture(STATUE_PATH)
	if tex == null:
		return false
	var spr := Sprite2D.new()
	spr.name = "Fill"
	spr.texture = tex
	spr.centered = false
	spr.texture_filter = DensityTextures.preferred_canvas_filter()
	# 底边中点落在节点原点。HD 逻辑尺寸（56×96）由 DensityTextures 的
	# size_override 保证，不依赖物理像素尺寸。
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	spr.position = Vector2(-roundf(w * 0.5), -roundf(h))
	spr.modulate = STONE_TINT
	add_child(spr)
	_sprite = spr
	return true


## 贴图缺失时的守卫剪影：残破斗篷 + 斜插断剑 + 铁盔，纯几何，保证 headless/离线可读。
func _build_fallback_silhouette() -> void:
	var body := Polygon2D.new()
	body.name = "FallbackSilhouette"
	body.color = Color(0.20, 0.23, 0.29, 0.95)
	body.polygon = PackedVector2Array([
		Vector2(-14, 0), Vector2(14, 0), Vector2(20, -36), Vector2(12, -62),
		Vector2(6, -78), Vector2(-6, -78), Vector2(-12, -62), Vector2(-20, -36),
	])
	add_child(body)
	var sword := Polygon2D.new()
	sword.name = "BrokenSword"
	sword.color = Color(0.42, 0.46, 0.54, 0.95)
	sword.polygon = PackedVector2Array([
		Vector2(18, -18), Vector2(22, -18), Vector2(22, -70), Vector2(18, -70),
	])
	add_child(sword)


## 余烬呼吸灯：README「冷环境 + 暖光源」——守卫不挥剑，但胸腔里那点余烬还没熄。
func _build_ember_light() -> void:
	_light = WorldLight.new()
	_light.name = "AshHeartLight"
	_light.follow = &"authored"
	_light.lit = true
	_light.flicker = true
	_light.color = LIGHT_TINT
	_light.authored_radius = LIGHT_RADIUS
	_light.radius_cap = LIGHT_RADIUS
	_light.energy = LIGHT_ENERGY
	_light.position = Vector2(0.0, -48.0)
	add_child(_light)


func _process(delta: float) -> void:
	if _light == null:
		return
	# 8 帧循环和 TorchLight/EmberNest 的 flicker 同拍，光池轻微明暗，不额外闪。
	_t += delta
	_light.set_flame_frame(int(_t * 8.0))
