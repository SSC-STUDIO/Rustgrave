class_name TitleWorld
extends Node2D
## The title screen's live, lit pixel scene (640x360, rendered in a SubViewport by
## TitleScreen and shown through the `Keyart` TextureRect).
##
## The Ember Knight (current skin) stands on a long iron bridge in a vast forge hall:
## a light shaft from the torn roof, huge slow gears on pre-rendered rotation frames,
## fourteen swaying lanterns (five pooled point lights), a glowing furnace pit/door
## below and beside him, embers / ash / steam. The camera breathes and follows the
## pointer by WHOLE pixels, layer by layer (orbit parallax around the knight plane).
##
## The scene also tells the player's story at a glance (configure / state_from_save):
##
##   cold     no save: a cold forge, rusty and unlit, the ember almost out
##   journey  in progress: colour grade by act, lit lanterns = cleared chapters / 14
##   give     the knight is gone, only the planted greatsword; warm and steady
##   keep     the knight sits at the forge end looking into the fire; nest lit
##   snuff    lanterns dark, one dying red glow where he stood
##
## Living details (docs/title-live-scene.md §4–§6; each is 1-3 nodes, whole-pixel, additive
## light only — the light budget is full, so none of them adds a PointLight2D):
##
##   far haze     cooler air, a second dust shaft and a few flickering windows behind the hall
##   crucible     a ladle on an overhead rail walks over the pit, tips and pours molten iron
##   hammer       a far trip-hammer strikes a white-hot billet, sparks
##   sword chain  named greatswords ride a chain into the furnace housing (the oath, drawn);
##                the 'give' ending leaves the chain empty and lets the souls rise instead
##   souls        pale-blue lights rising off the molten river
##   banners      two torn banners swaying in the pit's updraft
##   braziers     two fires at the bridge head, lit by progress
##   cloud shade  the light shaft breathes (cloud shadows drifting over the roof gap)
##   ghosts       far lantern-bearing silhouettes walking toward the furnace
##   knight       now and then turns to look at the furnace
##
## `react_to(menu_id)` gives every title menu row its own reaction (see REACTIONS), and
## `prop_plan(state)` is the pure, testable half of "which of these show up in which variant".
##
## Budgets (tests/title_world_test.gd, tests/title_elements_test.gd): <= 8 lights, <= 250
## nodes, no per-frame allocation in the hot paths. Everything is NEAREST and whole-pixel placed.

const FarVaultScript := preload("res://scripts/ui/title_far_vault.gd")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const CrucibleScript := preload("res://scripts/ui/title_crucible.gd")
const FarHazeScript := preload("res://scripts/ui/title_far_haze.gd")
const HammerScript := preload("res://scripts/ui/title_hammer.gd")
const SwordChainScript := preload("res://scripts/ui/title_sword_chain.gd")
const BannerScript := preload("res://scripts/ui/title_banner.gd")
const BrazierScript := preload("res://scripts/ui/title_braziers.gd")
const FlameScript := preload("res://scripts/ui/title_flame.gd")
const GhostScript := preload("res://scripts/ui/title_ghosts.gd")
const FarBackdropScript := preload("res://scripts/ui/title_far_backdrop.gd")
const FlueCouplingScript := preload("res://scripts/ui/title_flue_coupling.gd")
const SoulScript := preload("res://scripts/ui/title_souls.gd")
const MachineStationScript := preload("res://scripts/ui/title_machine_station.gd")
const ControlRoomStageScript := preload("res://scripts/ui/title_control_room_stage.gd")
const SignboardScript := preload("res://scripts/ui/title_signboard.gd")
const BridgeDecalsScript := preload("res://scripts/ui/title_bridge_decals.gd")

const WORLD := Vector2(640.0, 360.0)
const CENTER := Vector2(320.0, 180.0)
const DIR := "res://assets/title/"
## 3 ambient + 5 lantern pools + the service board lamp = 9. The board lamp is the only
## new light and the only one whose shadows are on the board itself (blocky, pixel-art).
const MAX_LIGHTS := 9
const Route := preload("res://scripts/data/campaign_route.gd")
const LANTERN_COUNT := 14
const CHAPTERS := 14
const LIGHT_POOL_FIXTURES := [1, 4, 7, 10, 13]

const DECK_Y := 266.0
const KNIGHT_X := 326.0
## 'keep': a seated knight beside the furnace, clear of the foreground housing & right brazier.
const KEEP_X := 368.0
const FEET := Vector2(KNIGHT_X, DECK_Y)
const BRIDGE_POS := Vector2(24.0, DECK_Y - 29.0)
const MASS_LEFT_POS := Vector2(-16.0, -8.0)
const MASS_RIGHT_POS := Vector2(400.0, -8.0)
const MOUTH_IN_MASS := Vector2(50.0, 210.0)
## 熔河贴图（pit_river.png，逻辑 704x40）左上角的世界 y。
## 河面高度是全项目的公共基准：坩埚倒料落点（title_crucible.gd RIVER_Y := 336）、
## 魂光升起带（title_souls.gd RIVER_Y0/Y1 := 334/352）、远景暖反光下沿
## （title_far_haze.gd BOUNCE_BOTTOM_Y := 340）都按河面在 y≈336 设计。改这个值必须同步改那三处。
const RIVER_Y := 310.0
## pit_river.png / river_current.png 的逻辑高度。
const RIVER_TEX_H := 40.0
## 熔河带的纵向铺放倍率。贴图 40 逻辑行 × 1.38 = 55 行，铺在世界 y 310..365：
## 底边越过画面下沿（360）5 行，hall_far 底部的熔岩坑暗红竖条被整条盖住，
## 不会在熔岩带下面再露一条。1.38 是原设计值：贴图顶部 12 行是 alpha 0→1 的
## 抖动软边、亮纹集中在第 20-27 行，乘 1.38 后亮带中心落在 y≈343，与上面的 336 基准同档。
const RIVER_SCALE_Y := 1.38
## 熔河带铺放后的世界高度（RIVER_TEX_H * RIVER_SCALE_Y）。
const RIVER_BAND_H := RIVER_TEX_H * RIVER_SCALE_Y
const BEAM_POS := Vector2(146.0, 16.0)
## The furnace mouth is one pre-rendered strip: `forge_mouth.png` holds MOUTH_FRAMES whole
## frames (`hframes`), stepped at MOUTH_FPS without sub-frame crop interpolation.
const MOUTH_FRAMES := 16
const MOUTH_FPS := 12.0
## Forge heat at or below this is a cold / snuffed hall: the mouth stops stepping instead of
## flickering. The coldest burning grade is 0.25, the cold (no save) grade 0.16.
const MOUTH_FORGE_MIN := 0.2
## 冷厅的主光下限：老版本里铁水一直在倒，熔池是画面唯一的主光。这里只把「主光热量」
## 抬到这个值，炉门 / 熔河的温度仍按 cold 调色走（冷炉门、暗红熔河）。
const COLD_MAIN_HEAT := 0.38

const VARIANT_COLD := &"cold"
const VARIANT_JOURNEY := &"journey"
const VARIANT_GIVE := &"give"
const VARIANT_KEEP := &"keep"
const VARIANT_SNUFF := &"snuff"
const VARIANT_TRUE_BREAK := &"true_break"
const VARIANTS: Array[StringName] = [VARIANT_COLD, VARIANT_JOURNEY, VARIANT_GIVE, VARIANT_KEEP, VARIANT_SNUFF, VARIANT_TRUE_BREAK]

## --- living details (see the header) ---
## 对岸细栈桥的桥面高度。比近桥栏杆顶（y≈249）高出一截，才不会被近景的桥面、栏杆和火盆挡住。
## 锻锤的垫墩和亡魂的脚线都站在这一高度上（亡魂见 title_ghosts.gd 的 FLOOR_Y，需同步）。
## 对岸细栈桥的桥面高度。上一版 215：比近桥高 51px，透视上偏「悬」了一点
## （用户反馈第二座吊桥偏高），压到 222，仍高于近桥但不飘。
const FAR_DECK_Y := 230.0
## Where the far trip-hammer stands (its anvil sits on the far catwalk).
const HAMMER_POS := Vector2(366.0, FAR_DECK_Y)
const BANNER_XS: Array[float] = [148.0, 508.0]
const BANNER_TOP := 52.0
## The light shaft is shaded by up to this much while a "cloud" passes (0..1) ...
const CLOUD_DEPTH := 0.30
## ... one slow breath every this many seconds; the 'settings' row slows it to CLOUD_SLOW.
const CLOUD_PERIOD := 11.0
const CLOUD_SLOW := 0.3
## The knight rests facing away from the furnace and turns to look at it now and then
## (the first time after GAZE_FIRST seconds, then every GAZE_PERIOD, for GAZE_HOLD).
const GAZE_FIRST := 7.0
const GAZE_PERIOD := 19.0
const GAZE_HOLD := 4.6
## Chapters cleared before the first / the second bridge-head brazier is lit.
const BRAZIER_FIRST_AT := 1
const BRAZIER_SECOND_AT := 7
## The menu rows that react when focused (ids are TitleScreen.ID_*).
const REACTIONS: Array[StringName] = [&"new", &"continue", &"trial", &"arena", &"settings",
		&"controls", &"quit"]

## Orbit parallax: pointer shift in px at depth 1.0 (masses), half as much vertically.
const PARALLAX := Vector2(9.0, 4.5)
const DOLLY_FROM := Vector2(0.0, -26.0)
const DOLLY_TIME := 1.6
const BREATH_PERIOD := 7.0
const POINTER_EASE := 3.2
const HALL_MID_SHADER := """shader_type canvas_item;
uniform float heat_level = 0.75;
uniform vec3 ember_tint : source_color = vec3(1.0, 0.40, 0.14);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Warm magma bounce subtly licking the lower outer cathedral piers near the chasm flanks
	float pit_flank = smoothstep(0.68, 0.98, UV.y);
	float bottom_fade = 1.0 - smoothstep(0.955, 1.0, UV.y);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 bounce = ember_tint * mix(0.06, 0.34, clamp(heat_level, 0.0, 1.2)) * (0.45 + 0.55 * smoothstep(0.06, 0.35, luma));
	vec3 col = tex.rgb + bounce * pit_flank;
	COLOR = vec4(col, tex.a * bottom_fade);
}
"""
static var _hall_mid_shader: Shader

## Look per variant / act. ambient multiplies the whole lit canvas; the rest tune the
## furnace, the shaft, the particles and the machines.
const GRADES := {
	&"cold": {
		"ambient": Color(0.70, 0.67, 0.75), "furnace": 0.16, "furnace_color": Color(1.0, 0.30, 0.12),
		"forge": 0.16, "shaft": 0.55, "shaft_color": Color(0.40, 0.56, 0.66), "embers": 0.18, "ash": 0.45,
		"steam": 0.0, "gears": 0.12, "lantern": Color(1.0, 0.62, 0.30), "flicker": 1.0,
	},
	&"act1": {
		"ambient": Color(0.69, 0.66, 0.73), "furnace": 0.40, "furnace_color": Color(1.0, 0.36, 0.14),
		"forge": 0.50, "shaft": 0.95, "shaft_color": Color(0.42, 0.60, 0.70), "embers": 0.45, "ash": 0.5,
		"steam": 0.3, "gears": 0.45, "lantern": Color(1.0, 0.66, 0.34), "flicker": 1.0,
	},
	&"act2": {
		"ambient": Color(0.72, 0.66, 0.65), "furnace": 0.62, "furnace_color": Color(1.0, 0.40, 0.14),
		"forge": 0.75, "shaft": 0.85, "shaft_color": Color(0.50, 0.60, 0.66), "embers": 0.7, "ash": 0.5,
		"steam": 0.55, "gears": 0.75, "lantern": Color(1.0, 0.64, 0.30), "flicker": 1.0,
	},
	&"act3": {
		"ambient": Color(0.74, 0.64, 0.57), "furnace": 0.86, "furnace_color": Color(1.0, 0.44, 0.14),
		"forge": 1.0, "shaft": 0.7, "shaft_color": Color(0.64, 0.60, 0.56), "embers": 1.0, "ash": 0.4,
		"steam": 0.8, "gears": 1.0, "lantern": Color(1.0, 0.60, 0.26), "flicker": 1.0,
	},
	&"act4": {
		"ambient": Color(0.76, 0.58, 0.53), "furnace": 1.1, "furnace_color": Color(1.0, 0.34, 0.12),
		"forge": 1.25, "shaft": 0.5, "shaft_color": Color(0.74, 0.50, 0.44), "embers": 1.35, "ash": 0.3,
		"steam": 1.0, "gears": 1.3, "lantern": Color(1.0, 0.52, 0.22), "flicker": 1.2,
	},
	&"give": {
		"ambient": Color(0.77, 0.67, 0.59), "furnace": 0.95, "furnace_color": Color(1.0, 0.48, 0.18),
		"forge": 1.0, "shaft": 0.8, "shaft_color": Color(0.74, 0.68, 0.58), "embers": 0.55, "ash": 0.25,
		"steam": 0.5, "gears": 0.8, "lantern": Color(1.0, 0.70, 0.38), "flicker": 0.15,
	},
	&"keep": {
		"ambient": Color(0.77, 0.62, 0.54), "furnace": 1.2, "furnace_color": Color(1.0, 0.40, 0.14),
		"forge": 1.3, "shaft": 0.45, "shaft_color": Color(0.72, 0.52, 0.42), "embers": 1.1, "ash": 0.3,
		"steam": 0.7, "gears": 1.0, "lantern": Color(1.0, 0.58, 0.26), "flicker": 1.0,
	},
	&"snuff": {
		"ambient": Color(0.48, 0.45, 0.54), "furnace": 0.05, "furnace_color": Color(0.9, 0.2, 0.1),
		"forge": 0.0, "shaft": 0.28, "shaft_color": Color(0.36, 0.46, 0.54), "embers": 0.0, "ash": 0.6,
		"steam": 0.0, "gears": 0.0, "lantern": Color(1.0, 0.5, 0.25), "flicker": 1.0,
	},
	&"true_break": {
		"ambient": Color(0.71, 0.75, 0.81), "furnace": 0.22, "furnace_color": Color(0.45, 0.82, 0.96),
		"forge": 0.25, "shaft": 1.15, "shaft_color": Color(0.62, 0.86, 0.96), "embers": 0.35, "ash": 0.20,
		"steam": 0.25, "gears": 0.0, "lantern": Color(0.75, 0.92, 1.0), "flicker": 0.12,
	},
}

## Forced state for capture tools / tests (set before the title is created).
static var forced_state: Dictionary = {}

## The current look (see state_from_save). Set before add_child, or call configure().
var state: Dictionary = {}

var _built := false
var _t := 0.0
var _camera: Camera2D
var _ambient: CanvasModulate
var _glow_layer: CanvasLayer
var _sparks: TitleSparks
var _motes: TitleSparks
var _vignette: Sprite2D
var _flash: Polygon2D
var _beam: Sprite2D
var _beam_mat: ShaderMaterial
var _river: Sprite2D
var _pool_mat: ShaderMaterial
## 熔河流动亮纹叠加层（river_current.png，加法混合，随流速滚动）。
var _river_current: Sprite2D
var _current_mat: ShaderMaterial
var _river_scroll := 0.0
var _hall_mid_mat: ShaderMaterial
var _bridge_lit_mat: ShaderMaterial
var _far_haze: Node2D
var _magma_time := 0.0
## 当前流速（px/s，炉温驱动；0 = 冷死不动）。
var _river_flow := 0.0
var _pit_glow: Sprite2D
var _mouth: Sprite2D
var _mouth_mat: ShaderMaterial
var _heat_haze: Polygon2D
var _heat_haze_mat: ShaderMaterial
var _knight_rim_mat: ShaderMaterial
var _knight_foot_shadow: Sprite2D
var _standing_shadow_tex: Texture2D
var _seated_shadow_tex: Texture2D
var _nest_shadow_tex: Texture2D
var _planted_shadow_tex: Texture2D
var _stage: Node2D
var _knight: Node2D
var _knight_visual: Node2D
var _knight_home_x := 0.0
var _knight_walk: Tween
var _knight_anim: FrameAnimSprite
## 走路帧（ember_doll_knight/walk），菜单左/右走时播放，结束后回 idle。
var _knight_walk_frames: Array[Texture2D] = []
var _knight_run_offset := Vector2.ZERO
var _knight_breath_t := 0.0
var _planted: Sprite2D
var _nest: Node2D
## 巢火（title_flame.gd，粒子火焰道具；无 class_name，按鸭子类型用）。
var _nest_flame
var _quit_sword: Sprite2D
var _gears: Array[TitleGear] = []
var _lanterns: Array[TitleLantern] = []
var _chains: Array[TitleChain] = []
var _pit_light: PointLight2D
var _shaft_light: PointLight2D
var _forge_light: PointLight2D
## Additive spill onto the bridge deck and the knight. Not lights — the budget is full.
var _wash: Sprite2D
var _grade: Dictionary = {}
## 主光热量：铁水柱 + 熔池是画面唯一的主光。冷厅也保留低速倾倒（老版本观感），
## 所以主光有一个下限；热厅跟随炉温。只用它驱动暖色梯度，不额外增加 PointLight2D。
var _main_heat := 0.0
## 亮灯把头顶桁架 / 吊链烤暖的强度（0 = 全暗，1 = 十四盏全亮），平滑追赶、不逐帧分配。
var _lantern_warm := 0.0
## 近景铁件山体的掠射暖光材质（MassLeft / MassRight；材质挂在既有图层上，不加节点）。
var _mass_left_mat: ShaderMaterial
var _mass_right_mat: ShaderMaterial

# parallel arrays for the parallax registry (no per-frame allocation)
var _px_nodes: Array[Node2D] = []
var _px_base := PackedVector2Array()
var _px_depth := PackedFloat32Array()
var _px_dir := PackedVector2Array()

var _pointer := Vector2.ZERO          # target, -1..1
var _shift := Vector2.ZERO            # eased pointer shift in px at depth 1
var _dolly := Vector2.ZERO
var _control_room_open := false
var _control_room_mode: StringName = &""
var _control_room_shift := Vector2.ZERO
var _walking_to_control_room := false
var _walk_room_seq := 0
var _corridor_dir := 1
var _push := 0.0                      # px, outward from the knight (zoom-like)
var _push_kick := 0.0
var _intro_level := 1.0
var _quit_level := 1.0
var _flare := 0.0
var _flash_amount := 0.0
var _breath := 0.0
var _intro_tween: Tween
var _quit_tween: Tween
var _push_tween: Tween
var _frozen_breath := false

# living details (none of these scripts has a class_name: untyped on purpose)
var _far: Node2D
var _far_vault: Node2D
var _crucible
var _hammer
var _ghosts
var _sword_chain
var _banner_host: Node2D
var _banners: Array = []
var _braziers
var _station
var _control_room_stage: Node2D
var _sign: TitleSignboard
var _sign_base := Vector2(123.0, 23.0)
## 吊牌开屏垂降：负值 = 还在上面。字标和铁架一起移动。
var _sign_drop := 0.0:
	set(value):
		_sign_drop = value
		if _sign != null:
			_sign.drop = value
var _sign_tween: Tween
var _souls
## Everything that wants the furnace heat + the ambient lift pushed in every frame.
var _heat_props: Array = []
var _plan: Dictionary = {}
var _beam_alpha := 0.0
var _cloud := 1.0
var _cloud_phase := 0.0
var _cloud_speed := 1.0
var _cloud_target := 1.0
# menu reactions (react_to) — each decays on its own
var _surge := 0.0
var _brazier_boost := 0.0
var _gust := 0.0
var _soul_boost := 0.0
var _wave := -1.0
var _wave_next := 0
var _last_reaction: StringName = &""
var _reaction_count := 0
# the knight's occasional look at the furnace
var _gaze_wait := GAZE_FIRST
var _gaze_hold := 0.0
var _gaze_enabled := false


func _ready() -> void:
	if state.is_empty():
		state = state_from_save()
	_build()
	_built = true
	_apply_state()
	_apply_parallax(true)
	set_process(true)


# ---------------------------------------------------------------- state -------

## The pure, unit-testable half of the mapping: everything the scene needs, from a
## plain `peek` dictionary {has_save, scene, ending, flags, skin, origin, rank}.
static func build_state(peek: Dictionary) -> Dictionary:
	var order := GameContext.LEVEL_ORDER
	var scene := String(peek.get("scene", ""))
	var chapter_id := GameContext.level_id(scene)
	var chapter_index := order.find(chapter_id)
	var flags: PackedStringArray = peek.get("flags", PackedStringArray())
	var ending := String(peek.get("ending", ""))
	var has_save := bool(peek.get("has_save", false))
	var variant := VARIANT_COLD
	if ending != "":
		variant = StringName(ending) if (ending == "give" or ending == "keep" or ending == "snuff" or ending == "true_break") \
				else VARIANT_GIVE
	elif has_save:
		variant = VARIANT_JOURNEY
	var done: Array[bool] = []
	var cleared := 0
	for i in order.size():
		var id := String(order[i])
		var flag := String(StoryFlow.DONE_FLAGS.get(id, id + "_done"))
		var is_done := false
		if variant == VARIANT_JOURNEY:
			is_done = flags.has(flag) or i < chapter_index
		elif variant != VARIANT_COLD:
			is_done = true           # any ending: the whole road is behind him
		done.append(is_done)
		if is_done:
			cleared += 1
	var act_index := chapter_index
	if act_index < 0:
		act_index = mini(cleared, order.size() - 1)
	if ending != "":
		act_index = order.size() - 1
	var act := act_of_index(act_index) if variant != VARIANT_COLD else 0
	var skin := StringName(String(peek.get("skin", "")))
	if not SkinCatalog.has(skin):
		skin = SkinCatalog.default_for_origin(StringName(String(peek.get("origin", ""))))
	var lit := 0
	match variant:
		VARIANT_JOURNEY:
			lit = lit_lantern_count(cleared)
		VARIANT_GIVE, VARIANT_KEEP, VARIANT_TRUE_BREAK:
			lit = LANTERN_COUNT
	var route: Dictionary = {}
	if variant == VARIANT_JOURNEY and chapter_id == "gauntlet" and peek.has("lit_nests"):
		route = Route.snapshot(flags, peek.lit_nests, peek.get("extras", {}), int(peek.get("rank", 1)))
		lit = route.lit
		act = mini(4, 1 + route.restored.count(true))
	return {
		"route": route,
		"variant": variant,
		"has_save": has_save,
		"ending": ending,
		"chapter_id": chapter_id,
		"chapter_index": chapter_index,
		"done": done,
		"cleared": cleared,
		"act": act,
		"lit": lit,
		"skin": skin,
		"rank": int(peek.get("rank", 1)),
		"points": int(peek.get("points", 0)),
	}


## One visible hanging fixture per cleared chapter; physical light pools are shared.
static func lit_lantern_count(cleared: int) -> int:
	return clampi(cleared, 0, LANTERN_COUNT)


## Acts by chapter index in GameContext.LEVEL_ORDER: 1-3, 4-7, 8-11, 12-14 -> 1..4.
static func act_of_index(index: int) -> int:
	if index <= 2:
		return 1
	if index <= 6:
		return 2
	if index <= 10:
		return 3
	return 4


## Key into GRADES for a state.
static func grade_id(s: Dictionary) -> StringName:
	var variant: StringName = s.get("variant", VARIANT_COLD)
	if variant == VARIANT_JOURNEY:
		return StringName("act%d" % clampi(int(s.get("act", 1)), 1, 4))
	return variant


## +1 = facing the furnace (right), -1 = facing away (left). The knight rests facing away and turns
## to the furnace now and then; at the forge end ('keep') he is always looking into the fire.
static func rest_facing_for(variant_id: StringName) -> int:
	return 1 if variant_id == VARIANT_KEEP else -1


## Which living details show up, and how, for a state: the pure half of the props (the scene
## reads it in _apply_props, tests read it directly).
##   chain_mode    SwordChainScript.MODE_RUN / MODE_EMPTY / MODE_STILL
##   ghosts        lantern-bearing silhouettes on the far catwalk (0..3)
##   souls_rate    0..1 share of the soul pool; souls_escape = they leave through the roof gap
##   braziers      [first, second] brightness (0 = cold, 1 = lit, > 1 = brightest)
##   knight_turns  whether the knight looks at the furnace now and then
static func prop_plan(s: Dictionary) -> Dictionary:
	var variant: StringName = s.get("variant", VARIANT_COLD)
	var cleared := int(s.get("cleared", 0))
	var act := clampi(int(s.get("act", 1)), 1, 4)
	var plan := {
		"chain_mode": SwordChainScript.MODE_RUN,
		"ghosts": 1,
		"souls_rate": 0.40,
		"souls_escape": false,
		"braziers": [0.0, 0.0],
		"knight_turns": true,
	}
	match variant:
		VARIANT_JOURNEY:
			# brighter with the act; the first brazier at the first cleared chapter, the second at the seventh
			var level := lerpf(0.6, 1.0, float(act - 1) / 3.0)
			plan["ghosts"] = clampi(act, 1, 3)
			plan["souls_rate"] = clampf(0.48 + 0.018 * float(cleared), 0.48, 0.75)
			plan["braziers"] = [level if cleared >= BRAZIER_FIRST_AT else 0.0,
					level if cleared >= BRAZIER_SECOND_AT else 0.0]
		VARIANT_GIVE:
			# the sword is gone: the chain hangs empty and the souls leave through the roof
			plan["chain_mode"] = SwordChainScript.MODE_EMPTY
			plan["ghosts"] = 0
			plan["souls_rate"] = 1.0
			plan["souls_escape"] = true
			plan["braziers"] = [0.9, 0.9]
			plan["knight_turns"] = false
		VARIANT_KEEP:
			# the fire stays lit and so do the oaths: ghosts still queue, braziers burn brightest
			plan["ghosts"] = 3
			plan["souls_rate"] = 0.55
			plan["braziers"] = [1.3, 1.3]
			plan["knight_turns"] = false
		VARIANT_TRUE_BREAK:
			plan["chain_mode"] = SwordChainScript.MODE_EMPTY
			plan["ghosts"] = 0
			plan["souls_rate"] = 1.0
			plan["souls_escape"] = true
			plan["braziers"] = [0.6, 0.6]
			plan["knight_turns"] = false
		VARIANT_SNUFF:
			plan["chain_mode"] = SwordChainScript.MODE_STILL
			plan["ghosts"] = 0
			plan["souls_rate"] = 0.0
			plan["braziers"] = [0.0, 0.0]
			plan["knight_turns"] = false
	return plan


## What the title reads from the player's save without loading it (a fresh launch
## has not called SaveData.load_game yet): in-memory state wins when a game is
## loaded, otherwise the file on disk is peeked read-only.
static func peek_save() -> Dictionary:
	var in_memory := not SaveData.data.is_empty()
	# Profile fields (skin / rank / points) are only trusted from memory while a game is
	# loaded in it: a fresh launch (nothing loaded yet) shows what the file says.
	var out := {
		"has_save": SaveData.has_save(), "scene": "", "ending": SaveData.peek_ending(),
		"flags": SaveData.flags.duplicate(), "skin": SaveData.skin_id if in_memory else "", "origin": "",
		"rank": SaveData.ember_rank if in_memory else 1,
		"points": SaveData.attribute_points if in_memory else 0,
	}
	out["lit_nests"] = SaveData.lit_nests.duplicate() if in_memory else []
	out["extras"] = SaveData.extras.duplicate(true) if in_memory else {}
	if in_memory:
		out["scene"] = String((SaveData.data.get("meta", {}) as Dictionary).get("scene", ""))
		var pl: Variant = SaveData.data.get("player", {})
		if pl is Dictionary:
			out["origin"] = String((pl as Dictionary).get("origin", ""))
	if bool(out["has_save"]):
		var cfg := _read_cfg(SaveData.save_path)
		if cfg == null:
			cfg = _read_cfg(SaveData.save_path + ".bak")
		if cfg != null:
			if String(out["scene"]) == "":
				out["scene"] = String(cfg.get_value("meta", "scene", ""))
			if String(out["origin"]) == "":
				out["origin"] = String(cfg.get_value("player", "origin", ""))
			var merged: PackedStringArray = out["flags"]
			for f in cfg.get_value("story", "flags", []):
				if not merged.has(String(f)):
					merged.append(String(f))
			out["flags"] = merged
			if String(out["skin"]) == "":
				out["skin"] = String(cfg.get_value("profile", "skin_id", ""))
			if not in_memory:
				out["lit_nests"] = cfg.get_value("lit_nests", "paths", [])
				out["extras"] = cfg.get_value("profile", "extras", {})
				out["rank"] = clampi(int(cfg.get_value("profile", "ember_rank", 1)), 1, 10)
				out["points"] = maxi(0, int(cfg.get_value("profile", "attribute_points", 0)))
	return out


static func _read_cfg(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var cfg := ConfigFile.new()
	return cfg if cfg.load(path) == OK else null


static func state_from_save() -> Dictionary:
	if not forced_state.is_empty():
		return forced_state.duplicate(true)
	return build_state(peek_save())


## Switch the look (also callable after the scene is built).
func configure(new_state: Dictionary) -> void:
	state = new_state
	if _built:
		_apply_state()


func variant() -> StringName:
	return state.get("variant", VARIANT_COLD)


# ----------------------------------------------------------------- build -------

func _tex(file: String) -> Texture2D:
	return TitleSignboard.load_cached_tex(DIR + file)


func _build() -> void:
	texture_filter = DensityTextures.preferred_canvas_filter()
	_ambient = CanvasModulate.new()
	_ambient.name = "Ambient"
	add_child(_ambient)

	var void_rect := Polygon2D.new()          # not a Control: nothing UI-ish lives in the world
	void_rect.name = "Void"
	void_rect.color = Color(0.04, 0.03, 0.06)
	void_rect.polygon = _rect_polygon(Rect2(Vector2(-48.0, -40.0), WORLD + Vector2(96.0, 80.0)))
	add_child(void_rect)

	# 最深层远景冷雾深渊（-0.50）：透过天窗与中心主拱深处呈现开阔澄澈的冷青雾天与遥远炼炉朦胧雾影
	var hall_sky := _layer("HallSkyDeep", "hall_far_sky.png", Vector2(-32.0, -4.0), -0.50, 0, self)
	hall_sky.modulate = Color(0.84, 0.88, 0.97, 1.0)
	# 远厅纵深层（FarVault）：更远的拱顶骨架剪影、远烟囱与高窗光柱，空气透视偏冷蓝灰，深度 -0.45
	var far_vault := FarVaultScript.new()
	far_vault.name = "FarVault"
	far_vault.z_index = 0
	add_child(far_vault)
	_far_vault = far_vault
	_register(far_vault, Vector2.ZERO, -0.45, CENTER)
	# Keep the side walls in front of the recessed windows as the camera moves.
	var wall := _layer("HallFar", "hall_far.png", Vector2(-32.0, -4.0), -0.30, 0, self)
	var opening := ShaderMaterial.new()
	opening.shader = preload("res://assets/shaders/title_vault_opening.gdshader")
	wall.material = opening
	var soft_glow := FxParticles.soft_glow()
	var base_glow := _tex("glow.png")
	var glow_tex: Texture2D = soft_glow if soft_glow != null else base_glow
	var glow_scale := float(base_glow.get_width()) / float(maxf(float(glow_tex.get_width()), 1.0)) if (base_glow != null and glow_tex != null) else 1.0
	# Warm air above the pit drifts across the base of the distant hall.
	var haze := FarHazeScript.new()
	haze.name = "FarHaze"
	haze.z_index = 1
	add_child(haze)
	_far_haze = haze
	_register(haze, Vector2.ZERO, -0.42, CENTER)
	# 河床与倒料共用视差中心；只有熔面细流横向推进。
	_river = Sprite2D.new()
	_river.name = "PitRiver"
	_river.texture = _tex("pit_river.png")
	_river.centered = false
	_river.position = Vector2(-32.0, RIVER_Y)
	_river.scale = Vector2(1.0, RIVER_SCALE_Y)
	_river.texture_filter = DensityTextures.preferred_canvas_filter()
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = preload("res://assets/shaders/title_molten_pool.gdshader")
	_pool_mat.set_shader_parameter("slag", preload("res://assets/hd/title/molten_pool.png"))
	_river.material = _pool_mat
	add_child(_river)
	_register(_river, _river.position, -0.30, CENTER)
	_river_current = Sprite2D.new()
	_river_current.name = "PitRiverCurrent"
	_river_current.texture = _tex("river_current.png")
	_river_current.centered = false
	_current_mat = ShaderMaterial.new()
	_current_mat.shader = preload("res://assets/shaders/river_flow.gdshader")
	_river_current.material = _current_mat
	_river.add_child(_river_current)
	_beam = _layer("Beam", "beam.png", BEAM_POS, -0.20, 0, self)
	_beam.scale = Vector2(2.02, 1.08)
	var beam_mat := CanvasItemMaterial.new()
	beam_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if ResourceLoader.exists("res://assets/shaders/title_volumetric_beam.gdshader"):
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = load("res://assets/shaders/title_volumetric_beam.gdshader") as Shader
		_beam.material = _beam_mat
	else:
		_beam.material = beam_mat
	var hall_mid := _layer("HallMid", "hall_mid.png", Vector2(-32.0, -4.0), -0.55, 1, self)
	if _hall_mid_shader == null:
		_hall_mid_shader = Shader.new()
		_hall_mid_shader.code = HALL_MID_SHADER
	_hall_mid_mat = ShaderMaterial.new()
	_hall_mid_mat.shader = _hall_mid_shader
	hall_mid.material = _hall_mid_mat
	# 辉光中心对齐熔河亮带（贴图第 20-27 行 × 1.38 → 世界 y≈343），纵向压在带内并取整像素。
	_pit_glow = _layer("PitGlow", "glow.png", Vector2(320.0, roundf(RIVER_Y + RIVER_BAND_H * 0.6)), -0.1, 2, self)
	_pit_glow.texture = glow_tex
	_pit_glow.centered = true
	_pit_glow.scale = Vector2(2.6, 0.55) * glow_scale
	_pit_glow.material = beam_mat
	_pit_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	_build_gears()
	_build_far_props()

	_stage = Node2D.new()
	_stage.name = "Stage"
	_stage.z_index = 10
	add_child(_stage)
	# Both abutments, the bridge and its occupants share the same camera displacement.
	_register(_stage, Vector2.ZERO, 1.0, CENTER)
	if ResourceLoader.exists("res://assets/shaders/title_bridge_lit.gdshader"):
		_bridge_lit_mat = ShaderMaterial.new()
		_bridge_lit_mat.shader = load("res://assets/shaders/title_bridge_lit.gdshader") as Shader
	else:
		_bridge_lit_mat = null
	# 精确按铆接立柱中心线（288 接 64）无缝拼接前后台阶与栏杆，保证中央 X 桁架完整且栏柱间距均匀。
	var bridge := Sprite2D.new()
	bridge.name = "Bridge"
	bridge.texture = _tex("bridge.png")
	bridge.centered = false
	bridge.position = BRIDGE_POS
	bridge.region_enabled = true
	bridge.region_rect = Rect2(0.0, 0.0, 288.0, 76.0)
	bridge.z_index = -5
	bridge.texture_filter = DensityTextures.preferred_canvas_filter()
	if _bridge_lit_mat != null:
		bridge.material = _bridge_lit_mat
	_stage.add_child(bridge)
	var bridge_ext := Sprite2D.new()
	bridge_ext.name = "BridgeExt"
	bridge_ext.texture = bridge.texture
	bridge_ext.centered = false
	bridge_ext.position = Vector2(288.0, 0.0)
	bridge_ext.region_enabled = true
	bridge_ext.region_rect = Rect2(64.0, 0.0, 148.0, 76.0)
	bridge_ext.texture_filter = bridge.texture_filter
	if _bridge_lit_mat != null:
		bridge_ext.material = _bridge_lit_mat
	bridge.add_child(bridge_ext)
	# 桥面铁件：铆钉/锈水/拼板缝，叠在桥图之上、演员之下（stage z 10 + (-4)）。
	var decals := BridgeDecalsScript.new()
	decals.z_index = -4
	_stage.add_child(decals)
	_occluder(_stage, "BridgeShadow", Rect2(24, DECK_Y + 2, 428, 9))
	# 近侧栏杆单独一层画在演员和火盆前面（z_index 5），与 Bridge 同用 288 <- 64 拼接，避免错位重柱。
	var rail := Sprite2D.new()
	rail.name = "BridgeFront"
	rail.texture = _tex("bridge_front.png")
	rail.centered = false
	rail.position = BRIDGE_POS + Vector2(0.0, 8.0)
	rail.region_enabled = true
	rail.region_rect = Rect2(0.0, 0.0, 288.0, 76.0)
	rail.z_index = 5
	rail.texture_filter = DensityTextures.preferred_canvas_filter()
	_stage.add_child(rail)
	var rail_ext := Sprite2D.new()
	rail_ext.name = "BridgeFrontExt"
	rail_ext.texture = rail.texture
	rail_ext.centered = false
	rail_ext.position = Vector2(288.0, 0.0)
	rail_ext.region_enabled = true
	rail_ext.region_rect = Rect2(64.0, 0.0, 148.0, 76.0)
	rail_ext.texture_filter = rail.texture_filter
	rail.add_child(rail_ext)
	_build_braziers()
	_build_spill()

	_build_chains()
	_build_overhead_props()

	# 字标与铁架统一为世界内的重铸锈铁悬牌（共享视差、微摆与炉火/天光着色器）。
	_sign = SignboardScript.new()
	_sign.name = "TitleSign"
	_sign.position = _sign_base
	_sign.z_index = 46
	# 招牌不是光源：整块钢牌压回老版本亮度，把画面最亮的位置让给铁水 / 熔池。
	_sign.modulate = Color(0.85, 0.81, 0.77)
	add_child(_sign)
	_register(_sign, _sign_base, 0.22, _sign_base + SignboardScript.SIZE * 0.5)

	var mass_left := _layer("MassLeft", "mass_left.png", MASS_LEFT_POS, 1.0, 40, self, CENTER)
	# 左菜单背后的暖反光：主光从左/下掠射到铁件上（旧版 warm_frac 11%，不能丢）。
	if ResourceLoader.exists("res://assets/shaders/title_surface_warmth.gdshader"):
		_mass_left_mat = ShaderMaterial.new()
		_mass_left_mat.shader = load("res://assets/shaders/title_surface_warmth.gdshader") as Shader
		_mass_left_mat.set_shader_parameter("light_on_right", 1.0)
		mass_left.material = _mass_left_mat
	# 机务台脚座贴合桥面，随桥头一起视差移动。
	_station = MachineStationScript.new()
	_station.name = "ServiceBoard"
	_station.position = Vector2(175.0, DECK_Y - MachineStationScript.BASE_Y) - MASS_LEFT_POS
	mass_left.add_child(_station)
	_add_bridge_abutment_left(mass_left)
	var mass_right := _layer("MassRight", "mass_right.png", MASS_RIGHT_POS, 1.0, 40, self, CENTER)
	# 右墙同理：炉门在它左侧，暖光从左边/炉门那边掠射过来。
	if ResourceLoader.exists("res://assets/shaders/title_surface_warmth.gdshader"):
		_mass_right_mat = ShaderMaterial.new()
		_mass_right_mat.shader = _mass_left_mat.shader if _mass_left_mat != null \
				else load("res://assets/shaders/title_surface_warmth.gdshader") as Shader
		_mass_right_mat.set_shader_parameter("light_on_right", 0.0)
		mass_right.material = _mass_right_mat
	_add_bridge_abutment_right(mass_right)
	_mouth = Sprite2D.new()
	_mouth.name = "ForgeMouth"
	_mouth.texture = _tex("forge_mouth.png")
	_mouth.hframes = MOUTH_FRAMES
	_mouth.centered = false
	_mouth.position = MOUTH_IN_MASS
	_mouth.show_behind_parent = true
	_mouth.texture_filter = DensityTextures.preferred_canvas_filter()
	# the furnace door is a light source itself: roaring plasma shader with crisp iron grate bars
	if ResourceLoader.exists("res://assets/shaders/title_furnace_mouth.gdshader"):
		_mouth_mat = ShaderMaterial.new()
		_mouth_mat.shader = load("res://assets/shaders/title_furnace_mouth.gdshader") as Shader
		_mouth.material = _mouth_mat
	else:
		var mouth_mat := CanvasItemMaterial.new()
		mouth_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_mouth.material = mouth_mat
	mass_right.add_child(_mouth)
	_front_gear(mass_right)
	# 遮挡体贴合炉门右侧墩脚内侧，避免在上方炉壁与「旅程」栏中间切出竖直硬黑线。
	_occluder(mass_right, "FurnacePierShadow", Rect2(34, 198, 12, 62))
	# 屏幕空间热浪折射层：仅作用于炉口、中央熔岩深渊与点亮的桥头火盆上方。
	if ResourceLoader.exists("res://assets/shaders/title_heat_haze.gdshader"):
		_heat_haze = Polygon2D.new()
		_heat_haze.name = "HeatHaze"
		_heat_haze.z_index = 42
		_heat_haze.polygon = _rect_polygon(Rect2(Vector2(-32.0, -24.0), WORLD + Vector2(64.0, 48.0)))
		_heat_haze_mat = ShaderMaterial.new()
		_heat_haze_mat.shader = load("res://assets/shaders/title_heat_haze.gdshader") as Shader
		_heat_haze.material = _heat_haze_mat
		add_child(_heat_haze)
	_control_room_stage = ControlRoomStageScript.new()
	add_child(_control_room_stage)

	_build_lights()
	_build_glow_layer()


static func _rect_polygon(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Adds a textured layer and registers it in the parallax list.
func _layer(node_name: String, file: String, pos: Vector2, depth: float, z: int, parent: Node,
		parallax_center := Vector2.INF) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = node_name
	spr.texture = _tex(file)
	spr.centered = false
	spr.position = pos
	spr.z_index = z
	spr.texture_filter = DensityTextures.preferred_canvas_filter()
	parent.add_child(spr)
	if parallax_center == Vector2.INF:
		parallax_center = pos + (spr.texture.get_size() * 0.5 if spr.texture != null else Vector2.ZERO)
	_register(spr, pos, depth, parallax_center)
	return spr


class _AbutmentDraw:
	extends Node2D
	var is_right := false

	func _draw() -> void:
		var ink := Color(0.055, 0.044, 0.048, 0.96)
		var steel := Color(0.155, 0.130, 0.120, 0.96)
		var web := Color(0.105, 0.088, 0.084, 0.96)
		var rim := Color(0.32, 0.17, 0.09, 0.72)
		var rivet := Color(0.24, 0.19, 0.16, 0.92)
		if not is_right:
			FlueCouplingScript.draw_into(self)
			# 左侧铸铁弧形牛腿（世界 x=77..118，稳固兜住钢桥左侧底梁）
			var arch := PackedVector2Array([
				Vector2(90.0, 319.5), Vector2(130.0, 319.5), Vector2(130.0, 323.0),
				Vector2(118.0, 325.0), Vector2(107.0, 331.0), Vector2(99.5, 342.0),
				Vector2(96.5, 356.0), Vector2(90.0, 356.0),
			])
			draw_colored_polygon(arch, ink)
			draw_colored_polygon(PackedVector2Array([
				Vector2(92.0, 320.5), Vector2(128.0, 320.5), Vector2(116.0, 324.0),
				Vector2(105.5, 330.0), Vector2(98.5, 341.0), Vector2(95.5, 353.0), Vector2(92.0, 353.0),
			]), web)
			# 上支座压板与弧底炉火反光边缘
			draw_rect(Rect2(92.0, 320.0, 36.0, 3.0), steel)
			draw_polyline(PackedVector2Array([
				Vector2(128.0, 323.0), Vector2(117.0, 324.8), Vector2(106.5, 330.6),
				Vector2(99.2, 341.5), Vector2(96.2, 354.0),
			]), rim, 1.0, true)
			for rv in [Vector2(96.0, 321.5), Vector2(107.0, 321.5), Vector2(118.0, 321.5)]:
				draw_circle(rv, 0.8, rivet)
		else:
			# 右侧铸铁弧形牛腿 + 墙面接触暗缝（局部 x=19 为右炉塔实体墙面）
			var arch_r := PackedVector2Array([
				Vector2(-20.0, 319.5), Vector2(21.0, 319.5), Vector2(21.0, 362.0),
				Vector2(12.5, 362.0), Vector2(10.0, 344.0), Vector2(3.0, 332.0),
				Vector2(-7.5, 325.0), Vector2(-20.0, 323.0),
			])
			draw_colored_polygon(arch_r, ink)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-18.0, 320.5), Vector2(18.5, 320.5), Vector2(18.5, 359.0),
				Vector2(13.5, 359.0), Vector2(11.0, 343.0), Vector2(4.0, 331.0),
				Vector2(-6.5, 324.2), Vector2(-18.0, 322.2),
			]), web)
			draw_rect(Rect2(-18.0, 320.0, 36.5, 3.0), steel)
			draw_polyline(PackedVector2Array([
				Vector2(-18.5, 322.8), Vector2(-7.0, 324.8), Vector2(3.2, 331.6),
				Vector2(10.2, 343.6), Vector2(12.8, 360.0),
			]), rim, 1.0, true)
			for rv in [Vector2(-11.0, 321.5), Vector2(0.0, 321.5), Vector2(11.0, 321.5)]:
				draw_circle(rv, 0.8, rivet)
			# 桥身插入右墙接缝处的柔和环境光遮蔽暗角（跟随 MassRight 视差移动，始终咬合墙缘 x=19）。
			draw_polygon(
				PackedVector2Array([Vector2(7.0, 250.0), Vector2(20.0, 250.0), Vector2(20.0, 321.0), Vector2(7.0, 321.0)]),
				PackedColorArray([
					Color(0.02, 0.015, 0.02, 0.0),
					Color(0.02, 0.015, 0.02, 0.54),
					Color(0.02, 0.015, 0.02, 0.62),
					Color(0.02, 0.015, 0.02, 0.0),
				])
			)


class _NestAnchor:
	extends Node2D
	var shadow_tex: Texture2D

	func _draw() -> void:
		if shadow_tex != null:
			draw_texture_rect(shadow_tex, Rect2(-16.0, 11.2, 32.0, 6.2), false)


## 左侧桥头铆接铸铁牛腿斜撑：把钢桥底梁稳固支进 MassLeft 砖石桥台与楼梯钢梁之间（留出左侧机务牌空间）。
func _add_bridge_abutment_left(mass_left: Node2D) -> void:
	var gusset := _AbutmentDraw.new()
	gusset.name = "BridgeAbutmentLeft"
	gusset.is_right = false
	gusset.z_index = 1
	gusset.show_behind_parent = true
	mass_left.add_child(gusset)


## 右侧桥头铸铁牛腿斜撑 + 墙面接触咬合阴影：让主桥右侧真正插进并承托在 MassRight 炉壁桥台上。
func _add_bridge_abutment_right(mass_right: Node2D) -> void:
	var gusset := _AbutmentDraw.new()
	gusset.name = "BridgeAbutmentRight"
	gusset.is_right = true
	mass_right.add_child(gusset)


func _register(node: Node2D, base: Vector2, depth: float, centre: Vector2) -> void:
	_px_nodes.append(node)
	_px_base.append(base)
	_px_depth.append(depth)
	var dir := (centre - FEET)
	_px_dir.append(dir.normalized() if dir.length() > 1.0 else Vector2.UP)


func _build_gears() -> void:
	var gears := Node2D.new()
	gears.name = "Gears"
	gears.z_index = 2
	add_child(gears)
	# Both HD sheets depict 28 teeth. A reduced copy has a different tooth pitch
	# and cuts into the driver. Use two wheels of the same module on fixed axles.
	var driver_at := Vector2(80.0, 98.0)
	var axle_offset := Vector2(97.0, 40.0)
	_register(gears, Vector2.ZERO, 0.55, driver_at + axle_offset * 0.5)
	for driven: bool in [false, true]:
		var gear := TitleGear.new()
		gear.name = "GearSmall" if driven else "GearBig"
		gear.position = driver_at + axle_offset if driven else driver_at
		gear.flip_h = driven
		# Reflect about the contact normal, then turn half a tooth into the gap.
		var start := -rad_to_deg(2.0 * axle_offset.angle() + PI / 28.0) if driven else 0.0
		gear.setup(DIR + "gear_big.png", 8, 4, 1, 360.0, 4.5, start)
		# Tip and root radii are 66 and 59. The broad tooth shoulders need 2.25 px clearance.
		gear.scale = Vector2.ONE * (axle_offset.length() / 127.25)
		gears.add_child(gear)
		_gears.append(gear)



func _front_gear(mass_right: Node2D) -> void:
	var gear := TitleGear.new()
	gear.name = "GearFront"
	gear.setup(DIR + "gear_mid.png", 8, 4, 32, 45.0, 3.4, 10.0)
	gear.position = Vector2(214.0, 300.0)
	mass_right.add_child(gear)
	_gears.append(gear)


func _build_chains() -> void:
	var host := Node2D.new()
	host.name = "Chains"
	host.z_index = 20
	add_child(host)
	# plain chains: [x, old_top, length, depth, amp, period, phase]
	# Origin is the ceiling (y = 0). old_top is folded into the length so the
	# lower end stays where it was and the line runs straight up to the top.
	for spec in [
		[66.0, 40.0, 70.0, 0.35, 1.5, 7.0, 0.4], [186.0, 44.0, 58.0, 0.1, 1.5, 6.4, 2.1],
		[286.0, 44.0, 104.0, -0.1, 2.0, 7.6, 3.3], [372.0, 44.0, 84.0, 0.0, 2.0, 6.8, 4.8],
		[462.0, 42.0, 120.0, 0.3, 1.5, 8.0, 1.2], [578.0, 40.0, 92.0, 0.7, 2.0, 7.2, 5.5],
	]:
		var c := TitleChain.new()
		c.name = "Chain%d" % _chains.size()
		c.length = float(spec[2]) + float(spec[1])
		c.swing_amp = float(spec[4])
		c.swing_period = float(spec[5])
		c.swing_phase = float(spec[6])
		c.position = Vector2(float(spec[0]), 0.0)
		host.add_child(c)
		_chains.append(c)
		_register(c, c.position, float(spec[3]), c.position + Vector2(0.0, c.length * 0.5))
	# All fourteen chapter lamps hang in a cathedral-vault arch contour cleanly below the signboard.
	for i in LANTERN_COUNT:
		var lantern := TitleLantern.new()
		lantern.name = "Lantern%d" % _lanterns.size()
		# The fourteen progress cages must remain in front of the side machinery.
		lantern.z_index = 25
		# Arch contour: higher across the central skylight nave, stepping lower along the outer buttresses.
		var arch_u := absf((float(i) - 6.5) / 6.5)
		var hang := 70.0 + arch_u * arch_u * 22.0 + float((i * 5) % 3) * 3.0
		lantern.length = hang + 38.0
		lantern.swing_amp = 1.15
		lantern.swing_period = 6.2 + float(i % 4) * 0.4
		lantern.swing_phase = float(i) * 0.7
		lantern.emits_light = LIGHT_POOL_FIXTURES.has(i)
		lantern.casts_shadows = i in [4, 10]
		lantern.position = Vector2(80.0 + float(i) * 31.0, 0.0)
		host.add_child(lantern)
		_lanterns.append(lantern)
		_register(lantern, lantern.position, 0.15, lantern.position + Vector2(0.0, lantern.length * 0.5))


## The far hall: the crucible's rail, the trip-hammer and the lantern procession. Same depth as
## HallFar / the pit (-0.30), above HallMid, below the stage (so the bridge and the knight
## stand in front, and the masses at the ends swallow whatever walks behind them).
func _build_far_props() -> void:
	_far = Node2D.new()
	_far.name = "FarProps"
	_far.z_index = 2
	add_child(_far)
	# 栈桥后面的远景：立柱、横梁、吊链与远处炉门暖光（先加，垫在栈桥后面）。
	var far_bg := FarBackdropScript.new()
	far_bg.name = "FarBackdrop"
	_far.add_child(far_bg)
	# 吊运坩埚位于远景栈桥之后：铁水倾泻穿过桥后深渊，不再横切栈桥实体或亡魂。
	_crucible = CrucibleScript.new()
	_crucible.name = "Crucible"
	_far.add_child(_crucible)
	_crucible.poured.connect(_on_crucible_poured)
	_crucible.splashed.connect(_on_crucible_splash)
	# 对岸细栈桥（tools/gen_far_walkway.py）：锻锤的垫墩顶面与亡魂的脚线都站在 FAR_DECK_Y 上，
	# 没有这条桥它们全是悬空的。盖在坩埚倾泻铁水之前，物理遮挡铁水柱中段。
	var walkway := Sprite2D.new()
	walkway.name = "FarWalkway"
	walkway.texture = _tex("far_walkway.png")
	walkway.centered = false
	walkway.position = Vector2(156.0, FAR_DECK_Y - 5.0)
	walkway.texture_filter = DensityTextures.preferred_canvas_filter()
	_far.add_child(walkway)
	# 亡魂画在锻锤后面：巡行路线会路过锤位，从锤后面走过去才不像穿模。
	_ghosts = GhostScript.new()
	_ghosts.name = "Ghosts"
	_far.add_child(_ghosts)
	_hammer = HammerScript.new()
	_hammer.name = "Hammer"
	_hammer.position = HAMMER_POS
	# 原寸贴合远景栈桥（38px 宽锻锤站位，底座压平栈桥面 FAR_DECK_Y=230，不遮挡骑士或火盆）。
	_hammer.scale = Vector2(1.0, 1.0)
	_far.add_child(_hammer)
	_hammer.struck.connect(_on_hammer_struck)
	_register(_far, Vector2.ZERO, -0.30, CENTER)
	_heat_props.append(_crucible)
	_heat_props.append(_hammer)
	_heat_props.append(_ghosts)


## Furnace light spilled onto the planks, without adding another PointLight2D.
func _build_spill() -> void:
	var base_glow := _tex("glow.png")
	var soft_glow := FxParticles.soft_glow()
	var glow: Texture2D = soft_glow if soft_glow != null else base_glow
	var gs := float(base_glow.get_width()) / float(maxf(float(glow.get_width()), 1.0)) if (base_glow != null and glow != null) else 1.0
	_wash = Sprite2D.new()
	_wash.name = "BridgeWash"
	_wash.texture = glow
	_wash.centered = true
	# 主光落在桥面的暖反光：对着铁水落点（x≈296）与骑士（x=326）之间铺开，
	# 恢复老版本的宽度（光斑自己衰减，边缘不切硬边）。
	_wash.position = Vector2(332.0, DECK_Y - 1.0)
	_wash.scale = Vector2(1.65, 0.24) * gs
	_wash.z_index = -4
	_wash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_wash.material = Fx.additive_mat()
	_stage.add_child(_wash)


## Two braziers at the bridge head, on the stage just above the bridge sprite and below the actors.
func _build_braziers() -> void:
	_braziers = BrazierScript.new()
	_braziers.name = "Braziers"
	_braziers.z_index = -1
	_stage.add_child(_braziers)
	_heat_props.append(_braziers)


## Hanging from the roof truss: the sword chain (rides with the roof, depth 0.5, behind the roof
## itself and the furnace housing) and two torn banners (depth 0.3).
func _build_overhead_props() -> void:
	_sword_chain = SwordChainScript.new()
	_sword_chain.name = "SwordChain"
	# 传送带走向炉房外墙后，在完全遮挡处复位。
	_sword_chain.z_index = 29
	add_child(_sword_chain)
	_sword_chain.delivered.connect(_on_sword_delivered)
	_register(_sword_chain, Vector2.ZERO, 0.5, CENTER)
	_banner_host = Node2D.new()
	_banner_host.name = "Banners"
	_banner_host.z_index = 15
	add_child(_banner_host)
	for i in BANNER_XS.size():
		var banner = BannerScript.new()
		banner.name = "Banner%d" % i
		banner.position = Vector2(BANNER_XS[i], BANNER_TOP)
		banner.phase = float(i) * 2.1
		_banner_host.add_child(banner)
		_banners.append(banner)
		_heat_props.append(banner)
	_register(_banner_host, Vector2.ZERO, 0.5, CENTER)
	_heat_props.append(_sword_chain)


func _make_light(node_name: String, pos: Vector2, radius: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.name = node_name
	var glow := FxParticles.soft_glow()
	if glow == null:
		glow = _tex("glow.png")
	l.texture = glow
	var base_w := maxf(float(glow.get_width()), 1.0) if glow != null else 128.0
	l.texture_scale = radius * 2.0 / base_w
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	l.position = pos
	l.shadow_enabled = false
	l.energy = 0.0
	add_child(l)
	return l


func _build_lights() -> void:
	_pit_light = _make_light("PitLight", Vector2(345.0, 336.0), 200.0)
	_shaft_light = _make_light("ShaftLight", Vector2(292.0, 150.0), 220.0)
	_forge_light = _make_light("ForgeLight", Vector2(486.0, 246.0), 165.0)
	_shaft_light.shadow_enabled = true
	_shaft_light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF13
	_shaft_light.shadow_filter_smooth = 6.5
	_forge_light.shadow_enabled = true
	_forge_light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF13
	_forge_light.shadow_filter_smooth = 6.5


func _occluder(parent: Node, node_name: String, rect: Rect2) -> void:
	var blocker := LightOccluder2D.new()
	blocker.name = node_name
	blocker.occluder = OccluderPolygon2D.new()
	blocker.occluder.polygon = _rect_polygon(rect)
	parent.add_child(blocker)


func _build_glow_layer() -> void:
	_glow_layer = CanvasLayer.new()
	_glow_layer.name = "Glow"
	_glow_layer.layer = 1
	add_child(_glow_layer)
	_motes = TitleSparks.new()
	_motes.name = "Motes"
	_motes.beam_origin = BEAM_POS
	_motes.z_index = 1
	add_child(_motes)
	_register(_motes, Vector2.ZERO, -0.2, CENTER)
	_sparks = TitleSparks.new()
	_sparks.name = "Sparks"
	_sparks.speck_center = FEET + Vector2(0.0, -34.0)
	_glow_layer.add_child(_sparks)
	_register(_sparks, Vector2.ZERO, 0.45, CENTER)
	_souls = SoulScript.new()
	_souls.name = "Souls"
	_souls.z_index = 3
	add_child(_souls)
	_register(_souls, Vector2.ZERO, -0.30, CENTER)
	_vignette = Sprite2D.new()
	_vignette.name = "Vignette"
	_vignette.texture = _tex("vignette.png")
	_vignette.centered = false
	_vignette.self_modulate.a = 0.45
	_vignette.texture_filter = DensityTextures.preferred_canvas_filter()
	_glow_layer.add_child(_vignette)
	_flash = Polygon2D.new()
	_flash.name = "Flash"
	_flash.color = Color(1.0, 0.86, 0.6, 0.0)
	_flash.polygon = _rect_polygon(Rect2(Vector2.ZERO, WORLD))
	_glow_layer.add_child(_flash)
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_camera.position = CENTER
	add_child(_camera)


# ----------------------------------------------------------------- apply -------

## The hanging lamps and the journey rail both represent the same nest positions.
## Older saves and endings supply just a count, including zero for snuff.
static func lantern_mask(look: Dictionary) -> Array[bool]:
	var nests: Array = look.get("route", {}).get("lamps", [])
	var lit := int(look.get("lit", 0))
	var mask: Array[bool] = []
	for i in LANTERN_COUNT:
		mask.append(nests[i] if i < nests.size() else i < lit)
	return mask


func _apply_state() -> void:
	if _station != null and is_instance_valid(_station):
		_station.apply_state(state)
	var gid := grade_id(state)
	_grade = GRADES[gid].duplicate()
	var route: Dictionary = state.get("route", {})
	if not route.is_empty():
		var repaired: Array = route.restored
		_grade.gears = 0.76 if repaired[0] else 0.32
		_grade.steam = 0.72 if repaired[1] else 0.18
		_grade.shaft = 0.82 if repaired[2] else 0.38
		_grade.embers = 0.83 if repaired[3] else 0.48
		if repaired[4]:
			_grade.flicker = 0.22
	var var_id := variant()
	_crucible.set_pouring_enabled(var_id != VARIANT_SNUFF)
	# who stands on the bridge
	_clear_actors()
	var skin := StringName(String(state.get("skin", SkinCatalog.DEFAULT_SKIN)))
	match var_id:
		VARIANT_GIVE:
			_place_planted()
		VARIANT_SNUFF:
			pass
		VARIANT_KEEP:
			_place_knight(skin, KEEP_X, true)
			_place_nest(KEEP_X - 48.0)
		_:
			_place_knight(skin, KNIGHT_X)
	# lanterns
	var lamps := lantern_mask(state)
	for i in _lanterns.size():
		var lantern := _lanterns[i]
		lantern.tint = _grade["lantern"]
		lantern.flicker = float(_grade["flicker"])
		lantern.set_lit(lamps[i], _intro_level >= 1.0)
	# machines + particles
	for g in _gears:
		g.speed_mult = float(_grade["gears"])
	var embers := clampf(float(_grade["embers"]), 0.0, 1.0) * 0.58
	_sparks.set_rates(embers, float(_grade["ash"]), 0.0, 1.0 if (var_id == VARIANT_GIVE or var_id == VARIANT_TRUE_BREAK) else 0.0)
	_motes.set_rates(0.0, 0.0, clampf(float(_grade["shaft"]), 0.0, 1.0) * 0.78, 0.0)
	_sparks.set_vents(PackedVector2Array([Vector2(194.0, 244.0), Vector2(172.0, 204.0), Vector2(470.0, 150.0)]),
			float(_grade["steam"]))
	_apply_props()
	_refresh_grade()


## The living details for the current state (prop_plan): who is lit, who walks, who is gone.
func _apply_props() -> void:
	_plan = prop_plan(state)
	_sword_chain.set_mode(int(_plan["chain_mode"]))
	_ghosts.set_count(int(_plan["ghosts"]))
	var brazier_levels: Array = _plan["braziers"]
	_braziers.pilot_lit = variant() == VARIANT_COLD
	_braziers.set_levels(float(brazier_levels[0]), float(brazier_levels[1]))
	_souls.set_flow(float(_plan["souls_rate"]), bool(_plan["souls_escape"]))
	_gaze_enabled = bool(_plan["knight_turns"]) and knight() != null
	_gaze_wait = GAZE_FIRST
	_gaze_hold = 0.0


func _clear_actors() -> void:
	for n in [_knight, _planted, _nest]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_knight = null
	_knight_visual = null
	_knight_anim = null
	_knight_rim_mat = null
	_knight_foot_shadow = null
	_planted = null
	_nest = null
	_nest_flame = null
	_gaze_enabled = false
	_gaze_hold = 0.0


func _place_knight(skin: StringName, x: float, seated: bool = false) -> void:
	_knight = Node2D.new()
	_knight.name = "Knight"
	_knight.position = Vector2(x, DECK_Y)
	_stage.add_child(_knight)
	var visual := Node2D.new()
	visual.name = "Visual"
	_knight.add_child(visual)
	_knight_visual = visual
	_knight_home_x = visual.position.x
	# rests facing away from the furnace; looks at it now and then (_update_gaze)
	visual.scale.x = float(rest_facing_for(variant()))
	var anim := FrameAnimSprite.new()
	anim.name = "KnightSprite"
	# Title-only frames share the same foot anchor across idle, walk and seated poses.
	var stand_at := Vector2(0, -40)
	if seated:
		var seated_frames := CharFrames.anim("ember_doll_knight", "seated")
		if not seated_frames.is_empty():
			anim.register("seated", seated_frames, 4.0, true, stand_at)
			anim.play("seated")
			_occluder(visual, "KnightShadow", Rect2(-12, -68, 24, 68))
	else:
		var doll_frames := CharFrames.anim("ember_doll_knight", "idle")
		var walk_frames := CharFrames.anim("ember_doll_knight", "walk")
		if not doll_frames.is_empty():
			anim.register("idle", doll_frames, 5.6, true, stand_at)
			anim.play("idle")
			_knight_anim = anim
			_knight_walk_frames = walk_frames if not walk_frames.is_empty() else doll_frames
			_knight_run_offset = stand_at
			anim.register("walk", _knight_walk_frames, 16.0, true, stand_at)
			# One-shots from the matching ember-doll sheets. Death holds its last frame.
			for action in ["attack", "dash", "air", "hurt", "death"]:
				var extra := CharFrames.anim("ember_doll_knight", action)
				if extra.is_empty():
					continue
				var fps := 12.0 if action == "death" else (16.0 if action == "attack" else 8.0)
				anim.register(action, extra, fps, false, stand_at)
			if not anim.finished.is_connected(_on_knight_pose_finished):
				anim.finished.connect(_on_knight_pose_finished)
			_occluder(visual, "KnightShadow", Rect2(-12, -68, 24, 68))
	anim.modulate = SkinCatalog.tint_of(skin)
	_attach_knight_lighting(anim, visual, seated)
	visual.add_child(anim)
	var sword := Greatsword.new()
	visual.add_child(sword)
	sword.show_carried()
	# The doll frames already draw the sword. The old back-sword sheet stays off the title knight.
	sword.hide()


## Bakes a smooth multi-lobe elliptical contact AO texture ([cx, cy, rx, ry, weight] in normalized -1..1 coords).
static func _bake_ao_tex(w: int, h: int, lobes: Array, max_alpha: float = 0.92) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in h:
		var ny := (float(y) + 0.5 - hh) / hh
		for x in w:
			var nx := (float(x) + 0.5 - hw) / hw
			var a := 0.0
			for lobe in lobes:
				var dx := (nx - float(lobe[0])) / float(lobe[2])
				var dy := (ny - float(lobe[1])) / float(lobe[3])
				a = maxf(a, exp(-dx * dx - dy * dy) * float(lobe[4]))
			img.set_pixel(x, y, Color(0.015, 0.010, 0.014, clampf(a, 0.0, max_alpha)))
	return ImageTexture.create_from_image(img)


func _make_foot_shadow_tex(seated: bool) -> Texture2D:
	if seated:
		if _seated_shadow_tex == null:
			_seated_shadow_tex = _bake_ao_tex(64, 16, [
				[0.0, 0.0, 0.72, 0.68, 0.70],
				[0.04, 0.0, 0.24, 0.42, 0.90],
				[0.54, 0.0, 0.14, 0.36, 0.85],
			], 0.94)
		return _seated_shadow_tex
	if _standing_shadow_tex == null:
		_standing_shadow_tex = _bake_ao_tex(64, 16, [
			[-0.26, 0.0, 0.56, 0.70, 0.62],
			[-0.58, 0.0, 0.26, 0.42, 0.92],
			[0.0, 0.0, 0.25, 0.42, 0.92],
		], 0.94)
	return _standing_shadow_tex


func _attach_knight_lighting(anim: FrameAnimSprite, visual: Node2D, seated: bool = false) -> void:
	_knight_rim_mat = ShaderMaterial.new()
	_knight_rim_mat.shader = preload("res://assets/shaders/title_knight_rim.gdshader")
	anim.material = _knight_rim_mat
	var shadow_texture := _make_foot_shadow_tex(seated)
	if shadow_texture == null:
		return
	_knight_foot_shadow = Sprite2D.new()
	_knight_foot_shadow.name = "FootShadow"
	_knight_foot_shadow.texture = shadow_texture
	_knight_foot_shadow.position = Vector2(0.0, 0.5)
	var span := Vector2(46.0, 8.0) if seated else Vector2(34.0, 7.2)
	_knight_foot_shadow.scale = span / shadow_texture.get_size()
	_knight_foot_shadow.modulate = Color(1.0, 1.0, 1.0, 0.92)
	_knight_foot_shadow.z_index = -1
	_knight_foot_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visual.add_child(_knight_foot_shadow)


func _make_nest_shadow_tex() -> Texture2D:
	if _nest_shadow_tex == null:
		_nest_shadow_tex = _bake_ao_tex(64, 16, [
			[0.0, 0.0, 0.66, 0.66, 0.50],
			[-0.72, 0.04, 0.22, 0.36, 0.86],
			[-0.08, -0.04, 0.20, 0.32, 0.72],
			[0.58, 0.04, 0.22, 0.36, 0.86],
		], 0.88)
	return _nest_shadow_tex


func _make_planted_shadow_tex() -> Texture2D:
	if _planted_shadow_tex == null:
		_planted_shadow_tex = _bake_ao_tex(48, 16, [
			[0.0, 0.0, 0.70, 0.65, 0.58],
			[0.0, 0.0, 0.28, 0.36, 0.90],
		], 0.90)
	return _planted_shadow_tex


func _place_planted() -> void:
	_planted = Greatsword.spawn_planted(_stage, Vector2(KNIGHT_X - 6.0, DECK_Y + 2.0))
	if _planted != null:
		var slot := Sprite2D.new()
		slot.name = "PlantedShadow"
		slot.texture = _make_planted_shadow_tex()
		slot.position = Vector2(17.0, 62.6)
		slot.scale = Vector2(22.0, 6.0) / slot.texture.get_size()
		slot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		slot.show_behind_parent = true
		_planted.add_child(slot)


func _place_nest(x: float) -> void:
	_nest = _NestAnchor.new()
	_nest.name = "EmberNest"
	(_nest as _NestAnchor).shadow_tex = _make_nest_shadow_tex()
	_nest.position = Vector2(x, DECK_Y - 14.0)
	_stage.add_child(_nest)
	var base := Sprite2D.new()
	base.name = "Base"
	base.texture = DensityTextures.load_texture("res://assets/env/ember_nest.png")
	base.centered = false
	base.position = Vector2(-22.0, -20.0)
	base.texture_filter = DensityTextures.preferred_canvas_filter()
	_nest.add_child(base)
	var coals := Sprite2D.new()
	coals.name = "Coals"
	coals.texture = DensityTextures.load_texture("res://assets/env/ember_nest_coals.png")
	coals.centered = false
	coals.position = Vector2(-22.0, -20.0)
	coals.material = Fx.additive_mat()
	coals.z_index = 1
	coals.texture_filter = DensityTextures.preferred_canvas_filter()
	_nest.add_child(coals)
	# 巢火和桥头火盆同一条粒子火焰（升起 / 受风 / 渐冷），不再是 8 帧贴图条。
	# `keep` 状态的火焰体量为 1.0，比火盆的单口略足。
	var flame := FlameScript.new()
	flame.name = "Flame"
	flame.position = Vector2(0.3, -15.4)
	flame.z_index = 2
	flame.scale01 = 1.0
	_nest.add_child(flame)
	_nest_flame = flame


## Everything that depends on the grade AND the intro / quit levels.
func _refresh_grade() -> void:
	if _grade.is_empty():
		return
	var level := _intro_level * _quit_level
	var ambient: Color = _grade["ambient"]
	_ambient.color = Color(ambient.r, ambient.g, ambient.b).lerp(Color(0.02, 0.015, 0.03), 1.0 - lerpf(0.25, 1.0, level))
	var shaft := float(_grade["shaft"]) * level
	var sc: Color = _grade["shaft_color"]
	# the shaft is additive on the dimmed canvas: lift it by the ambient so diagonal moonbeams read clearly
	_beam_alpha = 0.88 * shaft
	_beam.modulate = Color(sc.r / maxf(ambient.r, 0.2), sc.g / maxf(ambient.g, 0.2),
			sc.b / maxf(ambient.b, 0.2), _beam_alpha * _cloud)
	var fc: Color = _grade["furnace_color"]
	var furnace := float(_grade["furnace"]) * level
	# 主光热量：冷厅（无存档）也保留老版本的低速铁水倾倒，铁水柱 + 熔池自己撑起画面主光，
	# 所以主光有一个下限；其它变体跟随炉温。它只驱动暖色梯度 / 熔池光，
	# 不改变炉口、熔河本身的温度（冷厅的炉门仍然停在冷帧）。
	var main_heat := furnace
	if variant() == VARIANT_COLD:
		main_heat = maxf(main_heat, COLD_MAIN_HEAT * level)
	_main_heat = main_heat
	_pit_glow.modulate = Color(fc.r / maxf(ambient.r, 0.2), fc.g / maxf(ambient.g, 0.2),
			fc.b / maxf(ambient.b, 0.2), clampf(0.24 * main_heat, 0.0, 0.70))
	var forge := float(_grade["forge"]) * level
	# 炉口不是白热灯箱：老版本是暗红炭火 + 少量橙金火舌。峰值压到 bloom 阈值附近，
	# 只留火焰芯轻微过曝；墙体/机械的被照靠 ForgeLight 与右侧溢光（见 _update_lights）。
	var heat := Color(0.015, 0.010, 0.010)
	if forge > MOUTH_FORGE_MIN:
		# keep 的 forge=1.3 与 act4 的 1.25 都压到同一档，避免最旺的结局炉口过曝。
		var forge_vis := minf(forge, 1.15)
		var glow_curve := clampf(pow(forge_vis, 0.62) * 0.84, 0.50, 0.90)
		var base_fire := Color(1.0, 0.84, 0.64)
		if variant() == VARIANT_TRUE_BREAK:
			base_fire = base_fire.lerp(fc, 0.58)
		heat = Color(0.07, 0.026, 0.016).lerp(base_fire * glow_curve, clampf(glow_curve * 0.86, 0.0, 0.80))
	elif forge > 0.04:
		# Cold forge keeps static frame (no flickering) while revealing rich smoldering hearth embers behind grate bars
		heat = Color(0.76, 0.36, 0.11) * level
	# The unshaded fire already carries its colour; ambient compensation clips it yellow-green.
	_mouth.modulate = heat
	# 熔河自发光贴图：保留贴图自带的玄武岩暗壳与橙金岩浆壳缝明暗反差，不压死成暗红泥糊。
	var river_heat := clampf(maxf(furnace, main_heat * 0.78), 0.0, 1.0)
	if variant() == VARIANT_SNUFF:
		river_heat = 0.0
	var crust := Color(0.17, 0.12, 0.13).lerp(Color(0.98, 0.88, 0.78), river_heat)
	_river.self_modulate = Color(crust.r, crust.g, crust.b, level)
	_pool_mat.set_shader_parameter("heat", river_heat)
	_river_current.self_modulate = Color(1.0, 0.78, 0.52, 0.27 * river_heat * level)
	# 主光对远处墙体 / 中景的暖反光（冷厅也有一点，让铁水真的落在空间里）。
	var wall_heat := maxf(furnace, main_heat * 0.80)
	if _hall_mid_mat != null:
		_hall_mid_mat.set_shader_parameter("heat_level", clampf(wall_heat * 1.15, 0.10, 1.25))
		_hall_mid_mat.set_shader_parameter("ember_tint", Color(fc.r, fc.g, fc.b))
	if _bridge_lit_mat != null:
		_bridge_lit_mat.set_shader_parameter("flow_time", _magma_time)
		_bridge_lit_mat.set_shader_parameter("heat_level", clampf(main_heat * 1.10, 0.0, 1.28))
		_bridge_lit_mat.set_shader_parameter("ember_tint", Vector3(fc.r, fc.g, fc.b))
	if _far_haze != null and _far_haze.has_method("set_grade"):
		_far_haze.set_grade(maxf(furnace, main_heat * 0.65), fc)
	_river_flow = 11.0 * river_heat
	_pit_light.color = fc.lerp(Color(0.90, 0.77, 0.64), 0.30)
	_shaft_light.color = sc
	_forge_light.color = Color(1.0, 0.5, 0.2)
	if variant() == VARIANT_SNUFF:
		_forge_light.position = FEET + Vector2(0.0, -10.0)
		_forge_light.texture_scale = 90.0 * 2.0 / 128.0
		_forge_light.color = Color(1.0, 0.18, 0.08)
	else:
		_forge_light.position = Vector2(486.0, 246.0)
		# 炉门对右侧墙体 / 机械的溢光：光圈放大（仍是同一盏灯，不新增 PointLight2D）。
		_forge_light.texture_scale = 200.0 * 2.0 / 128.0
	_update_lights(0.0)
	_apply_spill()
	_sparks.modulate.a = clampf(level * 1.05, 0.0, 1.0)
	_motes.modulate.a = clampf(level * 1.2, 0.0, 1.0)
	_push_prop_look()


## Lift the additive spill by 1/ambient so CanvasModulate doesn't swallow it.
func _apply_spill() -> void:
	if _wash == null or _grade.is_empty() or _ambient == null:
		return
	var level := _intro_level * _quit_level
	var main := _main_heat
	var snuff := variant() == VARIANT_SNUFF
	# 只有开口上方的铺板接到少量漫反射；桁架下缘由材质受光。
	var wash_a := (0.0 if snuff else clampf(main * (0.065 + 0.024 * _flare + 0.018 * _surge), 0.0, 0.10)) * level
	var amb := _ambient.color
	var lr := 1.0 / maxf(amb.r, 0.2)
	var lg := 1.0 / maxf(amb.g, 0.2)
	var lb := 1.0 / maxf(amb.b, 0.2)
	var wash_col := Color(0.90, 0.69, 0.50)
	_wash.modulate = Color(wash_col.r * lr, wash_col.g * lg, wash_col.b * lb, wash_a)


## 亮灯数驱动的头顶暖色梯度：吊灯真的烤热桁架 / 吊链，而不是只让自己亮。
func _update_lantern_warmth(delta: float) -> void:
	if _grade.is_empty():
		return
	var level := _intro_level * _quit_level
	var lit_ratio := clampf(float(lit_lanterns()) / float(LANTERN_COUNT), 0.0, 1.0) * level
	var warm_target := 0.18 * lit_ratio * (0.60 + 0.40 * clampf(float(_grade["furnace"]), 0.0, 1.2))
	_lantern_warm = lerpf(_lantern_warm, warm_target, 1.0 - exp(-4.0 * maxf(delta, 0.0)))
	# 近景铁件的掠射暖光：左侧跟主光走，右侧跟炉门走（右墙被炉门烤热）。
	var furnace_grade := float(_grade["furnace"]) * level
	var left_heat := maxf(furnace_grade, _main_heat * 0.55)
	var right_heat := maxf(furnace_grade * 0.55, float(_grade["forge"]) * level * 0.75)
	if _mass_left_mat != null:
		_mass_left_mat.set_shader_parameter("heat", clampf(left_heat, 0.0, 0.90))
	if _mass_right_mat != null:
		_mass_right_mat.set_shader_parameter("heat", clampf(right_heat, 0.0, 0.95))
	# 同一份强度喂给全屏加法暖溢层（title_heat_haze）：吊灯排 / 屋架 / 空气一起被烤暖。
	if _heat_haze_mat != null:
		_heat_haze_mat.set_shader_parameter("lantern_warmth", _lantern_warm)
		var lt: Color = _grade["lantern"]
		_heat_haze_mat.set_shader_parameter("lantern_tint", Vector3(lt.r, lt.g, lt.b))


func _update_lights(delta: float) -> void:
	if _grade.is_empty():
		return
	var level := _intro_level * _quit_level
	var pulse := 0.028 * sin(_t * TAU / 5.4)
	var snuff := variant() == VARIANT_SNUFF
	# 熔池主光：冷厅也有主光（老版本铁水一直在倒），热厅跟随炉温。
	_pit_light.energy = _main_heat * 0.72 * (1.0 + pulse + _flare * 0.25 + _surge * 0.31)
	_shaft_light.energy = 0.32 * float(_grade["shaft"]) * level * _cloud
	if snuff:
		_forge_light.energy = 0.28 * (0.85 + 0.15 * sin(_t * TAU / 3.8)) * level
	else:
		_forge_light.energy = float(_grade["forge"]) * level \
				* (1.0 + pulse * 0.75 + _flare * 0.22 + _surge * 0.28)
	_update_lantern_warmth(delta)
	_apply_spill()


# --------------------------------------------------------------- per frame -----

func _process(delta: float) -> void:
	_t += delta
	var k := 1.0 - exp(-POINTER_EASE * delta)
	var motion_scale := Settings.shake_scale
	_shift = _shift.lerp(Vector2(_pointer.x * PARALLAX.x, _pointer.y * PARALLAX.y) * motion_scale, k)
	var cr_target := Vector2(-68.0, 6.0) if _control_room_open else Vector2.ZERO
	_control_room_shift = _control_room_shift.lerp(cr_target, k)
	if _vignette != null:
		_vignette.modulate.a = lerpf(_vignette.modulate.a, 0.25 if _control_room_open else 1.0, k)
	_push_kick = move_toward(_push_kick, 0.0, delta * 6.0)
	_flare = move_toward(_flare, 0.0, delta * 1.8)
	_breath = 0.0 if _frozen_breath else sin(_t * TAU / BREATH_PERIOD) * motion_scale
	var cam := CENTER + Vector2(0.0, _breath)
	if _camera.position != cam:
		_camera.position = cam

	_apply_parallax(false)
	_animate_props(delta)
	_update_lights(delta)
	_animate_actors(delta)
	if _flash_amount > 0.0:
		_flash_amount = move_toward(_flash_amount, 0.0, delta * 2.2)
		_flash.color.a = _flash_amount * Settings.flash_scale


func _apply_parallax(force: bool) -> void:
	var push := _push + _push_kick
	for i in _px_nodes.size():
		var d := _px_depth[i]
		var off := -(_shift + _control_room_shift + _dolly) * d + _px_dir[i] * (push * d)
		var pos := _px_base[i] + off
		var node := _px_nodes[i]
		if force or node.position != pos:
			node.position = pos


## 吊牌的屏幕纵向偏移（世界像素），供 UI 占位框和印记环使用。
func sign_screen_offset() -> float:
	return _sign_drop + (CENTER.y - _camera.position.y)


## The only writer of `_mouth.frame` (do not add another one: a second writer here silently
## clipped the 16-frame strip to its first 8 frames and kept it moving in cold variants).
## While the forge burns the strip steps through every whole frame at MOUTH_FPS. A cold or
## snuffed hall (heat at or below MOUTH_FORGE_MIN) stops stepping: the mouth holds the frame
## it stopped on, so a fresh cold variant rests on the strip's base frame and nothing flicks.
func _animate_mouth() -> void:
	if _mouth == null:
		return
	if float(_grade.get("forge", 0.0)) * _intro_level * _quit_level <= MOUTH_FORGE_MIN:
		return
	_mouth.frame = posmod(int(floor(_t * MOUTH_FPS)), MOUTH_FRAMES)


func _animate_actors(delta: float) -> void:
	_animate_mouth()
	if _knight != null and is_instance_valid(_knight):
		var sword := _knight.get_node_or_null("Visual/Greatsword") as Greatsword
		if sword != null:
			var s := sin(_t * 1.7) * Greatsword.IDLE_SWAY
			sword.rotation = lerpf(sword.rotation, s, 1.0 - exp(-8.0 * delta))
			sword.position.y = Greatsword.BACK_HILT.y + sin(_t * 0.9) * 0.6
	_update_knight_rim()


func _update_knight_rim() -> void:
	if _knight_rim_mat == null or _grade.is_empty():
		return
	var sprite := knight_sprite()
	if sprite != null and sprite.texture != null:
		_knight_rim_mat.set_shader_parameter("logical_texel", Vector2.ONE / sprite.texture.get_size())
	var level := _intro_level * _quit_level
	var furnace_color: Color = _grade["furnace_color"]
	var shaft_color: Color = _grade["shaft_color"]
	# 骑士的暖边缘光来自主光（铁水 / 熔池），不是炉门；冷厅也有人在暖光里站着。
	var forge_heat := _main_heat * (1.0 + _flare * 0.22 + _surge * 0.28)
	var shaft_light := float(_grade["shaft"]) * level * _cloud
	_knight_rim_mat.set_shader_parameter("furnace_heat", forge_heat)
	_knight_rim_mat.set_shader_parameter("shaft_level", shaft_light)
	_knight_rim_mat.set_shader_parameter("facing_sign", float(knight_facing()))
	_knight_rim_mat.set_shader_parameter("ember_tint", furnace_color)
	_knight_rim_mat.set_shader_parameter("shaft_tint", shaft_color)


# ----------------------------------------------------------- living details ----

## 1.0 = the light shaft at full strength; down to 1 - CLOUD_DEPTH while a cloud passes the roof
## gap (two slow sines, so it never repeats exactly).
static func cloud_shade(phase: float) -> float:
	var c := clampf(0.5 + 0.32 * sin(phase) + 0.18 * sin(phase * 0.37 + 1.7), 0.0, 1.0)
	return 1.0 - CLOUD_DEPTH * c


## Per frame: the menu reactions decay, the shaft's cloud shade drifts, the knight's gaze clock
## runs, and every living detail is told how hot the forge is right now.
func _animate_props(delta: float) -> void:
	_surge = move_toward(_surge, 0.0, delta * 0.9)
	_brazier_boost = move_toward(_brazier_boost, 0.0, delta * 0.55)
	_gust = move_toward(_gust, 0.0, delta * 0.5)
	_soul_boost = move_toward(_soul_boost, 0.0, delta * 0.35)
	_cloud_speed = move_toward(_cloud_speed, _cloud_target, delta * 1.2)
	_cloud_phase += delta * TAU / CLOUD_PERIOD * _cloud_speed
	_cloud = cloud_shade(_cloud_phase)
	# 熔河流动：平滑对流推进，流速由 _refresh_grade 按炉温定。
	if _river_flow > 0.0:
		_magma_time += delta * _river_flow / 11.0
		_river_scroll = fposmod(_river_scroll + delta * _river_flow, 704.0)
		_current_mat.set_shader_parameter("scroll_uv", _river_scroll / 704.0)
		_pool_mat.set_shader_parameter("flow_time", _magma_time)
		_current_mat.set_shader_parameter("flow_time", _magma_time)
		if not _grade.is_empty():
			var fc_mag: Color = _grade["furnace_color"]
			var mag_heat := _main_heat * (1.0 + _surge * 0.35 + _flare * 0.20)
			if _bridge_lit_mat != null:
				_bridge_lit_mat.set_shader_parameter("flow_time", _magma_time)
				_bridge_lit_mat.set_shader_parameter("heat_level", clampf(mag_heat * 1.10, 0.0, 1.28))
				_bridge_lit_mat.set_shader_parameter("ember_tint", Vector3(fc_mag.r, fc_mag.g, fc_mag.b))
	if _beam != null and not _grade.is_empty():
		var alpha_now := _beam_alpha * _cloud
		if absf(_beam.modulate.a - alpha_now) > 0.002:
			_beam.modulate.a = alpha_now
		if _beam_mat != null:
			var fc: Color = _grade["furnace_color"]
			var level := _intro_level * _quit_level
			_beam_mat.set_shader_parameter("time_sec", _t)
			_beam_mat.set_shader_parameter("heat_level", float(_grade["furnace"]) * level)
			_beam_mat.set_shader_parameter("cloud_level", _cloud)
			_beam_mat.set_shader_parameter("ember_tint", Vector3(fc.r, fc.g, fc.b))
	if _mouth_mat != null and not _grade.is_empty():
		var fc2: Color = _grade["furnace_color"]
		var level2 := _intro_level * _quit_level
		var forge_h := float(_grade["forge"]) * level2 * (1.0 + _flare * 0.45 + _surge * 0.55)
		_mouth_mat.set_shader_parameter("time_sec", _t)
		_mouth_mat.set_shader_parameter("heat_level", minf(forge_h, 1.30))
		_mouth_mat.set_shader_parameter("ember_tint", Vector3(fc2.r, fc2.g, fc2.b))
	if _heat_haze_mat != null and not _grade.is_empty():
		var fc3: Color = _grade["furnace_color"]
		var level3 := _intro_level * _quit_level
		var h_haze := float(_grade["furnace"]) * level3 * (1.0 + _surge * 0.4)
		_heat_haze_mat.set_shader_parameter("time_sec", _t)
		_heat_haze_mat.set_shader_parameter("heat_level", h_haze)
		_heat_haze_mat.set_shader_parameter("motion_scale", Settings.shake_scale)
		_heat_haze_mat.set_shader_parameter("ember_tint", Vector3(fc3.r, fc3.g, fc3.b))
		if _braziers != null:
			_heat_haze_mat.set_shader_parameter("brazier_l", _braziers.level_of(0))
			_heat_haze_mat.set_shader_parameter("brazier_r", _braziers.level_of(1))
	_update_wave(delta)
	_update_gaze(delta)
	_update_knight_breath(delta)
	if _far_vault != null and is_instance_valid(_far_vault):
		_far_vault.set_cloud(_cloud)
	_push_prop_look()


## Tell every living detail how hot the forge is (grade x intro/quit level, plus the 'new' surge)
## and how much to lift its glowing parts to read on the ambient-dimmed canvas.
func _push_prop_look() -> void:
	if _grade.is_empty() or _heat_props.is_empty():
		return
	var level := _intro_level * _quit_level
	var amb := _ambient.color
	var lift := Color(1.0 / maxf(amb.r, 0.2), 1.0 / maxf(amb.g, 0.2), 1.0 / maxf(amb.b, 0.2), 1.0)
	var heat := float(_grade["forge"]) * level * (1.0 + _surge * 0.5)
	for prop in _heat_props:
		prop.set_look(heat, lift)
	# 吊运坩埚属于主光本身：冷厅也按主光下限低速倾倒（炉门 / 锻锤仍是冷的）。
	if _crucible != null and is_instance_valid(_crucible):
		_crucible.set_look(maxf(heat, _main_heat * (1.0 + _surge * 0.5)), lift)
	# 机务台不是 §6.1 的常驻道具（prop_nodes 仍是那 7 件），单独喂炉温与环境色。
	if _station != null and is_instance_valid(_station):
		_station.set_look(heat, lift)
	_braziers.boost = _brazier_boost
	# 巢火不是常驻道具（仅 `keep` 状态出现）：单独设置炉温与环境色。
	if _nest_flame != null and is_instance_valid(_nest_flame):
		_nest_flame.set_look(heat, lift)
	for banner in _banners:
		banner.gust = _gust
	_souls.boost = _soul_boost
	_souls.modulate.a = clampf(level * 1.2, 0.0, 1.0)


## 'continue': the lanterns flare one after another, nearest the knight first.
func _update_wave(delta: float) -> void:
	if _wave < 0.0:
		return
	_wave += delta
	while _wave_next < _lanterns.size() and _wave >= 0.16 * float(_wave_next):
		_lanterns[_wave_next].flare(0.9)
		_wave_next += 1
	if _wave_next >= _lanterns.size():
		_wave = -1.0


func _update_gaze(delta: float) -> void:
	if _walking_to_control_room or _control_room_open:
		return
	if _knight_walk != null and _knight_walk.is_running() and is_instance_valid(_knight_anim) and _knight_anim.current() == "walk":
		return
	if not _gaze_enabled or knight() == null:
		return
	if _gaze_hold > 0.0:
		_gaze_hold -= delta
		if _gaze_hold <= 0.0:
			_set_facing(rest_facing_for(variant()))
		return
	_gaze_wait -= delta
	if _gaze_wait <= 0.0:
		_gaze_wait = GAZE_PERIOD
		gaze_at_forge(GAZE_HOLD)


## 待机呼吸只交给骑士手里的巨剑帧序列本身；双脚与盔甲本体严格贴合桥面 DECK_Y 不上下浮动。
func _update_knight_breath(delta: float) -> void:
	if _knight_visual == null or not is_instance_valid(_knight_visual):
		return
	_knight_breath_t = fposmod(_knight_breath_t + delta, 4.2)
	_knight_visual.position.y = 0.0
	if _knight_foot_shadow != null:
		_knight_foot_shadow.position.y = 0.5


## The knight turns to look at the furnace for `hold` seconds (the forge flares a little as he
## does). Only knights that rest facing away turn: the 'keep' knight is always looking at the fire.
func gaze_at_forge(hold: float = GAZE_HOLD) -> void:
	if knight() == null or not _gaze_enabled:
		return
	_gaze_hold = maxf(hold, 0.1)
	_set_facing(1)
	_flare = maxf(_flare, 0.25)


## +1 = facing the furnace, -1 = facing away, 0 = no knight on the bridge.
func knight_facing() -> int:
	if knight() == null:
		return 0
	var visual := _knight.get_node_or_null("Visual") as Node2D
	if visual == null:
		return 0
	return 1 if visual.scale.x >= 0.0 else -1


func _set_facing(direction: int) -> void:
	if knight() == null:
		return
	var visual := _knight.get_node_or_null("Visual") as Node2D
	if visual != null:
		visual.scale.x = float(direction)


func _mouth_center() -> Vector2:
	return _mouth.global_position + Vector2(28.0, 34.0)


func _on_crucible_poured(at: Vector2) -> void:
	_sparks.burst(_crucible.to_global(at), 4, 22.0, Color(1.0, 0.64, 0.28))
	_flare = maxf(_flare, 0.92)
	_surge = maxf(_surge, 0.52)
	if not _walking_to_control_room and not _control_room_open and is_instance_valid(_knight_anim) and _knight_anim.current() != "death":
		_play_knight_once("air")


func _on_crucible_splash(at: Vector2) -> void:
	_sparks.burst(_crucible.to_global(at), 2, 16.0, Color(1.0, 0.57, 0.24))
	_flare = maxf(_flare, 0.40)


func _on_hammer_struck(at: Vector2) -> void:
	_sparks.burst(_hammer.to_global(at), 26, 108.0, Color(1.0, 0.94, 0.68))
	_flare = maxf(_flare, 0.78)
	# 落砧的声音：一记铁砧闷响 + 一点低频，和锤头落点同拍。
	Sfx.play(&"hit_metal", 0.05, -7.0)
	Sfx.play(&"land", 0.12, -15.0)


func _on_sword_delivered(at: Vector2) -> void:
	_sparks.burst(_sword_chain.to_global(at), 16, 68.0, Color(1.0, 0.84, 0.45))
	_flare = maxf(_flare, 0.48)


## Every menu row has a reaction in the hall (the title calls this when focus lands on a row):
##   new       the furnace surges: lights swell, embers pour out of the furnace mouth
##   continue  the knight turns to the furnace; the lanterns flare one after another
##   trial     the far trip-hammer strikes now
##   arena     the bridge-head braziers flare (even cold ones jump alight for a moment)
##   settings  the cloud shade over the light shaft slows right down (until focus moves on)
##   controls  a gust: the banners snap
##   quit      the souls rise faster / more of them (the hall is letting go)
## Returns false for an id with no reaction (ids outside REACTIONS are ignored).
func react_to(menu_id: StringName) -> bool:
	if not REACTIONS.has(menu_id):
		return false
	_last_reaction = menu_id
	_reaction_count += 1
	# sustained reactions last only while their row has focus
	_cloud_target = 1.0
	match menu_id:
		&"new":
			_surge = 1.0
			_flare = maxf(_flare, 0.6)
			_sparks.burst(_mouth_center(), 14, 72.0)
			_knight_walk_step(-1)
		&"continue":
			gaze_at_forge(GAZE_HOLD)
			_wave = 0.0
			_wave_next = 0
			_play_knight_once("dash")
		&"trial":
			_hammer.strike_now()
			_play_knight_once("attack")
		&"arena":
			_brazier_boost = 1.0
			_knight_walk_step(1)
		&"settings":
			_cloud_target = CLOUD_SLOW
		&"controls":
			_gust = 1.0
			_play_knight_once("hurt")
		&"quit":
			_soul_boost = 1.0
			_souls.kick(6)
			_play_knight_once("death")
	# 其它行：回到原位站好。冲刺 / 挥砍 / 受击 / 倒下不要被走回中线打断。
	if menu_id != &"new" and menu_id != &"arena" and menu_id != &"continue" \
			and menu_id != &"trial" and menu_id != &"controls" and menu_id != &"quit":
		_knight_walk_step(0)
	return true


## 从桥上穿过机务台前方，走进左侧门洞。
func walk_to_control_room(mode: StringName, arrive_cb: Callable) -> void:
	_walk_room_seq += 1
	_control_room_mode = mode
	if _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
	if not is_instance_valid(_knight_anim) or not _knight_visual.visible:
		arrive_cb.call()
		return
	var station_x := _bridge_door_x()
	if DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0:
		_knight_visual.position.x = station_x
		arrive_cb.call()
		return
	_walking_to_control_room = true
	_gaze_hold = 0.0
	_cloud_target = CLOUD_SLOW
	_walk_bridge_to(station_x, true)
	_knight_walk.tween_method(_cross_threshold, 0.0, 1.0, 0.18)
	_knight_walk.tween_callback(arrive_cb)


func _bridge_door_x() -> float:
	return _knight.to_local(_station.to_global(TitleMachineStation.THRESHOLD)).x


func _cross_threshold(depth: float) -> void:
	_knight.position.y = DECK_Y - 6.0 * depth
	_knight_visual.scale = Vector2(knight_facing(), 1) * lerpf(1.0, 0.74, depth)
	_knight_visual.modulate = Color.WHITE.lerp(Color(0.28, 0.35, 0.38, 0.05), depth)


func _walk_bridge_to(target: float, entering: bool) -> void:
	if _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
	# Pass in front of the service board (z 40), below the heat haze (z 42).
	_knight.z_index = 41 - _stage.z_index
	_station.passage_open = true
	_set_facing(-1 if entering else 1)
	_play_knight_frames(true)
	var duration := clampf(absf(target - _knight_visual.position.x) / 235.0, 0.05, 0.80)
	_knight_walk = create_tween()
	if not entering:
		_cross_threshold(1.0)
		_knight_walk.tween_method(_cross_threshold, 1.0, 0.0, 0.14)
	_knight_walk.tween_property(_knight_visual, "position:x", target, duration)
	for i in range(ceili(duration / 0.22)):
		_knight_walk.parallel().tween_callback(Sfx.play.bind(&"step", 0.06, -15.0)).set_delay(i * 0.22)


func _return_to_bridge(seq: int, on_done := Callable(), skip := false) -> void:
	if seq != _walk_room_seq:
		return
	_glow_layer.show()
	if not is_instance_valid(_knight_anim):
		_finish_return(on_done)
		return
	_knight_visual.show()
	if skip or DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0:
		if _knight_walk != null and _knight_walk.is_valid():
			_knight_walk.kill()
		_knight_visual.position.x = _knight_home_x
		_finish_return(on_done)
		return
	_walking_to_control_room = true
	_walk_bridge_to(_knight_home_x, false)
	_knight_walk.tween_callback(_finish_return.bind(on_done))


func _finish_return(on_done: Callable) -> void:
	_walking_to_control_room = false
	_station.passage_open = false
	if is_instance_valid(_knight_anim):
		_cross_threshold(0.0)
		_knight.z_index = 0
	_set_facing(rest_facing_for(variant()))
	_end_knight_walk()
	if on_done.is_valid():
		on_done.call()


func cancel_walk_to_control_room() -> void:
	_walk_room_seq += 1
	_control_room_open = false
	_control_room_mode = &""
	_cloud_target = 1.0
	_station.set_control_room(false, &"")
	_control_room_stage.leave(Callable(), true)
	_return_to_bridge(_walk_room_seq, Callable(), true)


func is_walking_to_control_room() -> bool:
	return _walking_to_control_room


## 进入 / 离开桥头控制室（设置仪表台与旁侧操作说明）：
## 机务台和室内各绘制一名角色，在门口交接。
func enter_control_room(active: bool, mode: StringName = &"settings", dir: int = 1,
		on_done := Callable(), skip := false) -> void:
	if _walking_to_control_room and _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
		if active and is_instance_valid(_knight_anim):
			_knight_visual.position.x = _bridge_door_x()
	_walking_to_control_room = false
	_control_room_open = active
	_control_room_mode = mode if active else &""
	if _station != null and is_instance_valid(_station) and _station.has_method("set_control_room"):
		_station.set_control_room(active, mode)
	if active:
		_corridor_dir = 1 if dir == 0 else (-1 if dir < 0 else 1)
		_cloud_target = CLOUD_SLOW
		_flare = maxf(_flare, 0.55)
		_push_kick = maxf(_push_kick, 3.0)
		if _control_room_stage != null and _control_room_stage.has_method("enter"):
			_glow_layer.hide()
			var has_actor := is_instance_valid(_knight_anim)
			if has_actor:
				_knight_visual.hide()
			_control_room_stage.set_actor(has_actor, _knight_anim.modulate if has_actor else Color.WHITE)
			_control_room_stage.enter(true, mode, _corridor_dir, on_done, skip)
	else:
		_walk_room_seq += 1
		_cloud_target = 1.0
		_control_room_stage.leave(_return_to_bridge.bind(_walk_room_seq, on_done, skip), skip)


func focus_control_room_station(target: StringName) -> void:
	if _control_room_stage != null and _control_room_stage.has_method("focus_station"):
		_control_room_stage.focus_station(target)


func hit_control_room(world_pos: Vector2) -> StringName:
	if _control_room_stage != null:
		return _control_room_stage.hit_test(_control_room_stage.to_local(world_pos))
	return &""


func control_room_stage() -> Node2D:
	return _control_room_stage


func is_in_control_room() -> bool:
	return _control_room_open


func control_room_mode() -> StringName:
	return _control_room_mode


func corridor_run_dir() -> int:
	return _corridor_dir


## 菜单焦点换行时骑士的走动：向左 = 点燃余烬，向右 = 余烬竞技场，其它行回到中间。
## 移动期间播放该皮肤的 run 帧（不是把站姿往左/右平移），结束回 idle。
## y 仍交给呼吸 bob 每帧写，避免抢属性。
func _knight_walk_step(dir: int) -> void:
	if not is_instance_valid(_knight_anim) or not _knight_visual.visible:
		return
	var target := _knight_home_x + float(dir) * 12.0
	if dir == 0 and is_equal_approx(_knight_visual.position.x, _knight_home_x):
		# Leaving a held pose (the quit collapse) returns to idle without a step.
		if _knight_anim != null and is_instance_valid(_knight_anim):
			var showing := _knight_anim.current()
			if showing != "" and showing != "idle" and showing != "walk" and showing != "seated":
				_play_knight_frames(false)
		return
	if _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
	_play_knight_frames(true)
	var away := 0.26 if dir != 0 else 0.20
	_knight_walk = create_tween()
	_knight_walk.tween_property(_knight_visual, "position:x", target, away) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if dir != 0:
		Sfx.play(&"step", 0.08, -16.0)
		_knight_walk.tween_interval(0.10)
		_knight_walk.tween_property(_knight_visual, "position:x", _knight_home_x, 0.28) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_knight_walk.tween_callback(_end_knight_walk)


## A walk that was already underway must not snap a one-shot back to idle.
func _end_knight_walk() -> void:
	if _knight_anim == null or not is_instance_valid(_knight_anim):
		return
	_knight_anim.set_fps("walk", 16.0)
	if _control_room_open:
		_set_facing(-1)
	var showing := _knight_anim.current()
	if showing != "" and showing != "walk" and showing != "idle":
		return
	_play_knight_frames(false)


## true = 走路帧（没有 run 帧的皮肤退回原地不动，但至少不会只剩平移）。
func _play_knight_frames(walking: bool) -> void:
	if _knight_anim == null or not is_instance_valid(_knight_anim):
		return
	if walking and not _knight_walk_frames.is_empty():
		_knight_anim.play("walk")
	else:
		_knight_anim.play("idle")


## Play one ember-doll sequence on the standing title knight. Seated has none of these.
func _play_knight_once(action: String) -> void:
	if _knight_anim == null or not is_instance_valid(_knight_anim):
		return
	if not _knight_anim.has_anim(action):
		return
	_knight_anim.play(action, true)


func _on_knight_pose_finished(action: StringName) -> void:
	if action == &"death" or action == &"idle" or action == &"walk" or action == &"seated":
		return
	if _knight_anim != null and is_instance_valid(_knight_anim) and _knight_anim.has_anim("idle"):
		_knight_anim.play("idle")


func last_reaction() -> StringName:
	return _last_reaction


func reaction_count() -> int:
	return _reaction_count


## Everything a reaction can change, for tests and tools.
func reaction_state() -> Dictionary:
	return {
		"last": _last_reaction,
		"count": _reaction_count,
		"surge": _surge,
		"wave_active": _wave >= 0.0,
		"strike_requests": _hammer.strike_requests(),
		"brazier_boost": _brazier_boost,
		"cloud_target": _cloud_target,
		"cloud_speed": _cloud_speed,
		"gust": _gust,
		"soul_boost": _soul_boost,
		"gazing": _gaze_hold > 0.0,
	}


# ------------------------------------------------------------------- public ----

## Pointer position over the title, -1..1 on both axes (centre = 0).
func set_pointer(norm: Vector2) -> void:
	_pointer = Vector2(clampf(norm.x, -1.0, 1.0), clampf(norm.y, -1.0, 1.0))


## Menu focus: lanterns flare and the whole hall gets a 1-2 px push.
func nudge(strength: float = 1.0) -> void:
	_flare = maxf(_flare, 0.7 * strength)
	_push_kick = maxf(_push_kick, 1.6 * strength)
	for lantern in _lanterns:
		lantern.flare(0.8 * strength)


## Confirm-to-enter: white-hot flash and a push toward the knight (px, seconds).
func enter_push(px: float = 5.0, seconds: float = 0.5) -> void:
	_flash_amount = 0.035
	_flash.color = Color(0.94, 0.74, 0.52, _flash_amount * Settings.flash_scale)
	if _push_tween != null and _push_tween.is_valid():
		_push_tween.kill()
	_push_tween = create_tween()
	_push_tween.tween_property(self, "_push", px * Settings.shake_scale, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for lantern in _lanterns:
		lantern.flare(1.0)
	_flare = 1.0


## Spark burst at a world position (menu cursor, confirm).
func burst_at(world_pos: Vector2, count: int = 10) -> void:
	_sparks.burst(world_pos, count)


## Boot: the hall starts dark, camera dollys down from the vault to the bridge,
## lanterns come on one by one. Returns the duration.
func play_intro(stagger: float = 0.16) -> float:
	# 吊牌从画面上方垂下来：牌子与字标一起落位，链子随下降变长。
	_sign_drop = -130.0
	if _sign_tween != null and _sign_tween.is_valid():
		_sign_tween.kill()
	_sign_tween = create_tween()
	_sign_tween.tween_property(self, "_sign_drop", 0.0, 1.35) \
			.set_delay(0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_intro_level = 0.0
	_dolly = DOLLY_FROM * Settings.shake_scale
	_apply_parallax(true)
	var lamps := lantern_mask(state)
	for i in _lanterns.size():
		_lanterns[i].set_lit(false, true)
	_refresh_grade()
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	var tw := create_tween()
	_intro_tween = tw
	tw.set_parallel(true)
	tw.tween_property(self, "_dolly", Vector2.ZERO, DOLLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_intro_level", 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var total := DOLLY_TIME
	# Short chains put their lamps higher in the hall. Reveal those distant
	# fixtures first, then the longer chains, while retaining chapter lamp ids.
	var order: Array[int] = []
	for i in _lanterns.size():
		if lamps[i]:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _lanterns[a].length < _lanterns[b].length)
	for step in order.size():
		var at := 0.30 + stagger * float(step)
		tw.tween_callback(_light_lantern.bind(order[step])).set_delay(at)
		total = maxf(total, at + 0.3)
	tw.tween_callback(_finish_intro).set_delay(total)
	return total


func _light_lantern(i: int) -> void:
	if i < _lanterns.size():
		_lanterns[i].set_lit(true)
		_lanterns[i].flare(0.9)
		_flare = maxf(_flare, 0.4)


func _finish_intro() -> void:
	_dolly = Vector2.ZERO
	_intro_level = 1.0
	_refresh_grade()
	_apply_parallax(true)


## Land in the final state at once (skip / tests).
func skip_intro() -> void:
	if _sign_tween != null and _sign_tween.is_valid():
		_sign_tween.kill()
	_sign_drop = 0.0
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_dolly = Vector2.ZERO
	_intro_level = 1.0
	var lamps := lantern_mask(state)
	for i in _lanterns.size():
		_lanterns[i].set_lit(lamps[i], true)
	_refresh_grade()
	_apply_parallax(true)


## Quit: lanterns go out one by one, the hall falls dark and only the greatsword's
## silhouette glows on. Returns the duration.
func quit_out(stagger: float = 0.2) -> float:
	_frozen_breath = true
	# the greatsword silhouette that stays lit is the unmirrored one: stop turning, face the furnace
	_gaze_enabled = false
	_gaze_hold = 0.0
	_set_facing(1)
	if _quit_tween != null and _quit_tween.is_valid():
		_quit_tween.kill()
	var tw := create_tween()
	_quit_tween = tw
	var t := 0.0
	var any := false
	for lantern in _lanterns:
		if lantern.is_lit():
			any = true
			tw.parallel().tween_callback(lantern.set_lit.bind(false)).set_delay(t)
			t += stagger
	if not any:
		t = 0.2
	tw.parallel().tween_property(self, "_quit_level", 0.0, 0.8).set_delay(t) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_show_quit_sword(t)
	return t + 0.8


func _show_quit_sword(delay: float) -> void:
	var tex: Texture2D = null
	var pos := FEET
	if _knight != null and is_instance_valid(_knight):
		tex = DensityTextures.load_texture(Greatsword.BACK_PATH)
		var blade := _knight.get_node_or_null("Visual/Greatsword/Blade") as Sprite2D
		if blade != null:
			pos = blade.global_position
	elif _planted != null and is_instance_valid(_planted):
		tex = _planted.texture
		pos = _planted.global_position
	if tex == null:
		return
	if _quit_sword == null:
		_quit_sword = Sprite2D.new()
		_quit_sword.name = "QuitSword"
		_quit_sword.centered = false
		_quit_sword.texture_filter = DensityTextures.preferred_canvas_filter()
		_quit_sword.material = Fx.additive_mat()
		_glow_layer.add_child(_quit_sword)
	_quit_sword.texture = tex
	_quit_sword.position = get_viewport().get_canvas_transform() * pos
	_quit_sword.modulate = Color(0.9, 0.42, 0.22, 0.0)
	_quit_tween.parallel().tween_property(_quit_sword, "modulate:a", 0.55, 0.6).set_delay(delay + 0.2)


# ---------------------------------------------------------------- queries -------

func light_count() -> int:
	var n := 0
	for node in find_children("*", "PointLight2D", true, false):
		if node is PointLight2D:
			n += 1
	return n


func node_count() -> int:
	return find_children("*", "", true, false).size() + 1


func lantern_count() -> int:
	return _lanterns.size()


## 和吊灯同一档 12fps 的呼吸，给标题短注用。不是新的 PointLight2D。
func lantern_pulse() -> float:
	var step := int(_t * 12.0)
	var n := sin(float(step) * 1.7) * 0.6 + sin(float(step) * 4.3) * 0.4
	return 0.88 + 0.12 * clampf(0.5 + 0.5 * n, 0.0, 1.0)


func lit_lanterns() -> int:
	var n := 0
	for lantern in _lanterns:
		if lantern.is_lit():
			n += 1
	return n


func lanterns() -> Array[TitleLantern]:
	return _lanterns


func station():
	return _station


func signboard() -> TitleSignboard:
	return _sign


func gears() -> Array[TitleGear]:
	return _gears


func sparks() -> TitleSparks:
	return _sparks


func knight() -> Node2D:
	return _knight if _knight != null and is_instance_valid(_knight) else null


func knight_sprite() -> FrameAnimSprite:
	if knight() == null:
		return null
	return _knight.get_node_or_null("Visual/KnightSprite") as FrameAnimSprite


func planted_sword() -> Sprite2D:
	return _planted if _planted != null and is_instance_valid(_planted) else null


func nest() -> Node2D:
	return _nest if _nest != null and is_instance_valid(_nest) else null


func camera() -> Camera2D:
	return _camera


func camera_offset() -> Vector2:
	return _camera.position - CENTER


func parallax_layers() -> Array[Node2D]:
	return _px_nodes


## Where the knight (or the planted sword) is, in world pixels.
func stage_focus() -> Vector2:
	if knight() != null:
		return _knight.position
	if planted_sword() != null:
		return FEET
	return FEET


func grade() -> Dictionary:
	return _grade


# --- living-detail queries (tests / tools) --------------------------------------

## The prop_plan the scene is currently showing.
func plan() -> Dictionary:
	return _plan


func crucible():
	return _crucible


func hammer():
	return _hammer


func sword_chain():
	return _sword_chain


func braziers():
	return _braziers


func souls():
	return _souls


func ghosts():
	return _ghosts


func banners() -> Array:
	return _banners


## Every living detail that is told the forge heat each frame (crucible, hammer, ghosts,
## braziers, banners, sword chain).
func prop_nodes() -> Array:
	return _heat_props.duplicate()


## The light shaft's current cloud shade (1.0 = full strength) and how fast the clouds drift.
func shaft_cloud() -> float:
	return _cloud


func cloud_speed() -> float:
	return _cloud_speed


func shaft_alpha() -> float:
	return _beam.modulate.a if _beam != null else 0.0


func far_vault() -> Node2D:
	return _far_vault


func parallax_depth(node: Node2D) -> float:
	var idx := _px_nodes.find(node)
	if idx != -1:
		return _px_depth[idx]
	return 0.0
