class_name TitleScreen
extends Control
## 标题屏（v3）：一幅实时点光的像素场景（TitleWorld，640x360 SubViewport）+ 轻量版式。
##
## 场景：余烬骑士背着巨剑站在铁桥上，天窗落下光柱，巨齿轮缓缓转动，几盏吊灯随存档
## 进度点亮（见 TitleWorld：无存档 / 进行中按幕调色 / 三种结局各一幅）。场景经由原有的
## `Keyart` TextureRect 显示（同一套像素平滑着色器，和游戏里的世界图一致）。
##
## 版式（1280x720 设计空间）：字标居中偏上，"锻入"式显现（白热 → 锈色扫过 + 火星），
## 副题随后淡入；菜单是左下一列压暗的"铁条"（行动 / 模式 / 系统 / 离开四组，每行
## 52px 触控高度，余烬光标；聚焦时在条上迸火星并让场景轻推一下）；右侧是"旅程标尺"：
## 14 个章节刻度（已通关亮、当前搏动）+ 四枚小数据片（阶位 / 外观 / 试炼 / 竞技场），
## 按 Tab 或点按短注展开完整档案；底部是慢速打字机轮换的墓志，
## 页脚右侧随菜单焦点写一句当前行的说明（MENU_HINTS）。
##
## 菜单每一行聚焦时，炉厅里还有各自的反应（TitleWorld.react_to：炉火一涌 / 锻锤敲一下 /
## 火盆加亮 / 光柱云影放缓 / 破旗一掀 / 魂光升起），见 docs/title-live-scene.md §6。
## 有结局时「继续」行写作「回看余烬」，打开 ember_recap.gd 的总结页（继续 / 重温序章与结局 /
## 再入某章）；旅程列里的「回看余烬」按钮随时打开同一页。
##
## 动效：开屏（吊灯逐盏点亮 → 字标锻入 → 菜单逐条落位，可被 _skip_intro 一把跳过，
## 不是输入门禁）、确认入场（白热闪光 + 镜头前推 + 淡出）、离开（吊灯一盏盏熄灭，
## 只剩巨剑剪影，再浮出墓志）。
##
## 印记（v3.1 新增）：字标外一圈 TitleSigilRing——EmberSigils 记下每一次「点燃」
## （真正踏入旅程）与「殁」（player_died），刻度随真实时间冷却、殁痕沉在里圈；
## 轮换墓志与档案卡也会带上这些私事。删档擦不掉，炉厅记得（docs/title-sigils.md）。
##
## 菜单由 MenuList 负责键鼠导航，操作说明复用 ControlsPanel（与暂停菜单同一份）。
## USE_LIVE_SCENE=false 时退回旧的静态 keyart（同一个 Keyart 节点）。

const KEYART_PATH := "res://assets/kenney_clean/backgrounds/title_keyart.png"
## The title shows a live, lit pixel scene (TitleWorld) instead of the static key art.
## Flip to false to fall back to the old keyart in the same `Keyart` TextureRect.
const USE_LIVE_SCENE := true
const WORLD_SCENE := "res://scenes/ui/TitleWorld.tscn"
## 标题用同一套手绘 HD 素材；视口仍可按 4K 原生像素渲染。
const TITLE_ART_DENSITY_CAP := 4
## 印记环：字标外一圈「炉厅记得你来过」的铁与余烬（EmberSigils 记录驱动）。
const SigilRingScript := preload("res://scripts/ui/title_sigil_ring.gd")
const SMOOTH_SHADER := preload("res://assets/shaders/pixel_smooth.gdshader")
const FORGE_SHADER := preload("res://assets/shaders/title_forge.gdshader")
const LEVEL_PATH := GameContext.WORLD_PATH
const Transitions := preload("res://scripts/ui/ui_transition.gd")
const ForgeWipeScript := preload("res://scripts/ui/title_forge_wipe.gd")
const AnvilScript := preload("res://scripts/ui/title_anvil.gd")
const MenuMountScript := preload("res://scripts/ui/title_menu_mount.gd")
const FurnaceDroneScript := preload("res://scripts/ui/title_furnace_drone.gd")
const EmbersScript := preload("res://scripts/ui/title_embers.gd")
const Modal := preload("res://scripts/ui/ui_modal.gd")
const ObjectKit := preload("res://scripts/ui/ui_object.gd")
const KnightLightScript := preload("res://scripts/ui/keyart_knight_light.gd")
const WorldStylePost := preload("res://scripts/visuals/world_style_post.gd")
## 回火试炼（新游戏模式）：入口由战役解锁旗标控制（契约 §5）。
const TrialCatalogScript := preload("res://scripts/data/trial_catalog.gd")
const TrialRecordsScript := preload("res://scripts/data/trial_records.gd")
const EmberRankScript := preload("res://scripts/data/ember_rank.gd")
const MobaRunScript := preload("res://scripts/moba/moba_run.gd")
const SkinCatalogScript := preload("res://scripts/data/skin_catalog.gd")
## 「回看余烬」总结页（ember_recap.gd，没有 class_name）。
const RecapScript := preload("res://scripts/ui/ember_recap.gd")
const TRIAL_MENU := "res://scenes/ui/TrialMenu.tscn"
## 「回看余烬」条：与 TitleChip 同一套深底、锈边、左侧色条与阶梯切角。
## 常态暗锈；焦点 / 悬停时边与色条烧成余烬色，右侧箭头旁亮一粒火星。
class RecapStrip:
	extends Control
	const HEIGHT := 30.0
	const LABEL := "回 看 余 烬"
	const FONT_SIZE := 14
	var _lit := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_lit(value: bool) -> void:
		if _lit == value:
			return
		_lit = value
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 一行刻字，不是芯片。亮的时候左端有一粒余烬，字是暖的。
		var col := UiKit.EMBER if _lit else Color(0.78, 0.72, 0.66, 0.8)
		draw_rect(Rect2(0.0, h - 1.0, w, 1.0), Color(0.42, 0.26, 0.16, 0.35 if _lit else 0.16))
		if _lit:
			draw_rect(Rect2(0.0, h * 0.5 - 2.0, 4.0, 4.0), Color(1.0, 0.55, 0.16, 0.9))
			draw_rect(Rect2(1.0, h * 0.5 - 1.0, 2.0, 2.0), Color(1.0, 0.94, 0.72))
		var font := get_theme_default_font()
		if font != null:
			draw_string(font, Vector2(10.0, h * 0.5 + 5.0), LocaleCatalog.translate(LABEL), HORIZONTAL_ALIGNMENT_LEFT, -1,
					FONT_SIZE, col)

## 副题两侧的余烬菱形饰：作为 Subtitle 的子节点画在文字两边，随副题定宽自动对中。
class SubtitleFlanks:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		offset_left = -30.0
		offset_right = 30.0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var cy := size.y * 0.5
		for cx in [12.0, size.x - 12.0]:
			var inward := 1.0 if cx < size.x * 0.5 else -1.0
			draw_line(Vector2(cx - 5.0 if inward < 0.0 else cx + 2.0, cy),
					Vector2(cx + 1.0 if inward < 0.0 else cx + 8.0, cy),
					Color(0.42, 0.26, 0.16, 0.8), 1.0, true)
			var c := Vector2(cx, cy - 1.0)
			var outer := PackedVector2Array([
				c + Vector2(0.0, -3.5), c + Vector2(3.5, 0.0),
				c + Vector2(0.0, 3.5), c + Vector2(-3.5, 0.0),
			])
			draw_colored_polygon(outer, Color(0.55, 0.28, 0.10, 0.9))
			var inner := PackedVector2Array([
				c + Vector2(0.0, -2.0), c + Vector2(2.0, 0.0),
				c + Vector2(0.0, 2.0), c + Vector2(-2.0, 0.0),
			])
			draw_colored_polygon(inner, Color(1.0, 0.76, 0.29, 0.95))

## 机务组的背板：一根从左下机器里竖起来的燃料管，三个卡箍把三件机件挂在上面。
## 没有它，三件机件就像三枚浮在墙上的图标；有了它，它们才是同一台机器上的三颗旋钮。
class MachineBank:
	extends Control

	const IRON_DARK := Color("#241C22")
	const IRON := Color("#3C343C")
	const IRON_LIGHT := Color("#6A5A5E")
	const RUST_MID := Color("#8B4513")
	## 三件机件的中心线（控件局部 y）：齿轮 / 手册 / 阀轮。
	var centres: Array[float] = [40.0, 92.0, 160.0]

	func _init() -> void:
		name = "MachineBank"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		# Beveled cylindrical iron fuel pipe + rounded flange brackets & bronze rivets
		draw_rect(Rect2(0.0, 8.0, 8.0, 188.0), IRON_DARK)
		draw_line(Vector2(2.0, 8.0), Vector2(2.0, 196.0), IRON, 2.4, true)
		draw_line(Vector2(6.5, 8.0), Vector2(6.5, 196.0), Color("#151016"), 2.0, true)
		draw_line(Vector2(-2.0, 4.5), Vector2(10.0, 4.5), IRON, 5.5, true)
		draw_line(Vector2(-2.0, 2.5), Vector2(10.0, 2.5), IRON_LIGHT, 1.5, true)
		draw_line(Vector2(-2.0, 193.0), Vector2(10.0, 193.0), IRON_DARK, 5.5, true)
		for y in centres:
			draw_line(Vector2(-2.0, y), Vector2(10.0, y), IRON, 7.5, true)
			draw_line(Vector2(-2.0, y - 3.0), Vector2(10.0, y - 3.0), IRON_LIGHT, 1.6, true)
			draw_line(Vector2(-2.0, y + 3.0), Vector2(10.0, y + 3.0), Color("#151016"), 1.6, true)
			draw_line(Vector2(10.0, y), Vector2(20.0, y), IRON, 2.2, true)
			draw_line(Vector2(10.0, y - 0.6), Vector2(20.0, y - 0.6), Color("#5A4A44"), 0.9, true)
			for bx in [1.8, 5.8]:
				draw_circle(Vector2(bx, y - 1.2), 1.1, Color(0.48, 0.40, 0.38, 0.92))
		for y in [24.0, 112.0, 132.0, 176.0]:
			draw_circle(Vector2(3.0, y + 1.0), 1.1, Color(0.30, 0.22, 0.20, 0.85))


## 左右文字共用的中性羽化衬底，不用额外的冷暖光斑。
class FeatheredScrim:
	extends ColorRect

	func _init(feather: Vector2, opacity: float) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		color = Color(0.018, 0.016, 0.021, opacity)
		var scrim := ShaderMaterial.new()
		scrim.shader = preload("res://assets/shaders/title_feathered_scrim.gdshader")
		scrim.set_shader_parameter("feather", feather)
		material = scrim

## 覆盖存档的"按住火漆"进度圈：12 段余烬沿蜡封外圈逐段点亮。
## 按下开始填、松手提前取消就清空；填满才真的压蜡。
class SealHoldGauge:
	extends Control
	const SEGMENTS := 12

	var progress := 0.0:
		set(value):
			var next := clampf(value, 0.0, 1.0)
			if is_equal_approx(progress, next):
				return
			progress = next
			queue_redraw()

	func _init() -> void:
		name = "SealHoldGauge"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var lit := int(round(float(SEGMENTS) * progress))
		for i in SEGMENTS:
			var a0 := -PI * 0.5 + TAU * float(i) / float(SEGMENTS) + 0.08
			var a1 := -PI * 0.5 + TAU * float(i + 1) / float(SEGMENTS) - 0.08
			var col := Color(1.0, 0.68, 0.24, 0.95) if i < lit else Color(0.42, 0.26, 0.16, 0.45)
			if i < lit:
				col = col.lerp(Color(1.0, 0.94, 0.72), 1.0 - progress)
			draw_arc(c, minf(size.x, size.y) * 0.5 - 2.0, a0, a1, 3, col, 2.0, true)


## 墓志首句使用中性占位，后续内容等待新剧本配置。
const EPITAPH := "旅程仍在继续。"
const FADE_OUT := 0.42
# fallback (static keyart) atmosphere
const EMBERS_RISING := 30
const EMBERS_FALLING := 14
const KEYART_BREATH_PERIOD := 5.5
const CORNER_INSET := 16.0
const BAND_HEIGHT := 34.0

# ---- layout (design px, 1280x720) -------------------------------------------------
## 字标下移，给吊牌的链子留出天空（牌面设计层 y 46..216）。
const TOP_INSET := 54.0
const LOGO_H := 110.0
const SUBTITLE_H := 30.0
## 左下菜单：七行 x 52 + 三道组间距 16 = 412；底边 666，"离开"行中心 640。
const RAIL_X := 72.0
const RAIL_TOP := 254.0
const GROUP_GAP := 16.0
const QUIT_CENTER_Y := 640.0
## 右侧一列，和左下菜单**同顶**（254），高度略短于菜单块（396，底边 650），
## 上下都留出呼吸：上半是旅程短注（计数 / 章名 / 14 格横轨），中段是五行档案摘要
## （阶位 / 外观 / 试炼 / 竞技场 / 印记）与行程注，底部是「回看余烬」。
## 平时很淡，焦点在「继续旅程」上才整列亮起。
const JOURNEY_X := 880.0
const JOURNEY_Y := 254.0
const JOURNEY_W := 328.0
const JOURNEY_H := 396.0
## 印记环的椭圆框（设计像素）：围着整个字标 + 副题，开口在顶（顶弧整段
## 藏在字标后面），左右两肩露在字标边翼之外，底弧从副题和菜单之间穿过。
## 环画在字标后面（先加环，后加字标）。
const SIGIL_RECT := Rect2(220.0, 34.0, 840.0, 190.0)
## 待机仍可读，只有「继续旅程」焦点会把字提高到全亮。
const JOURNEY_DIM := 0.94
const JOURNEY_LIT := 1.0
const JOURNEY_SHADE_RECT := Rect2(JOURNEY_X - 30.0, JOURNEY_Y - 36.0, JOURNEY_W + 60.0, JOURNEY_H + 66.0)
## 展开时文字跟右列对齐，和铁架、墓志留出空隙。
const CARD_RECT := Rect2(JOURNEY_X - 22.0, JOURNEY_Y - 22.0, JOURNEY_W + 44.0, 430.0)
const DOSSIER_SECONDARY_INK := Color("#D0C2B2")
## 不再从右边滑进来：原地淡入，位置就是右列自己。
const CARD_SLIDE := 0.0
## 墓志行（与"离开"行同一条中心线）。左移到菜单列与右列之间的空档居中（446..850），
## 不再和右侧旅程列的下半段叠在一起。
## 墓志在右下角，右对齐并停在版本更新按钮（UpdateNotice，x≈1040）左侧，避免任何分辨率下重叠。
const EPITAPH_RECT := Rect2(644.0, 660.0, 342.0, 28.0)
const FOOTER_RECT := Rect2(72.0, 688.0, 1136.0, 28.0)

# ---- motion ------------------------------------------------------------------------
const BOOT_FADE := 0.5
const LOGO_AT := 1.60
const LOGO_TIME := 0.80
const MENU_AT := 1.95
const MENU_STAGGER := 0.07
const MENU_LAND := 0.26
const EPITAPH_CHAR := 0.085
const EPITAPH_HOLD := 5.5
const EPITAPH_FADE := 0.7
## 墓志最亮也只到这里，字停在炉影里，不跟菜单抢。
const EPITAPH_PEAK := 0.72
## 离开锈墓：吊灯一盏盏熄灭 → 只剩巨剑剪影 → 留一句墓志才退出。任何按键/点击都能立刻跳到退出。
const QUIT_ROW_STAGGER := 0.055
const QUIT_RAIL_FADE := 0.30
const QUIT_SCENE_FADE := 0.55
const QUIT_CAPTION_FADE := 0.35
const QUIT_HOLD := 0.7
const QUIT_CAPTION := "余 烬 熄 灭。"
## 退场字幕烧尽的时长（之后熔铁幕接手）。
const QUIT_BURN_SEC := 1.35

const ID_NEW := &"new"
const ID_CONTINUE := &"continue"
const ID_TRIAL := &"trial"
const ID_ARENA := &"arena"
const ID_SETTINGS := &"settings"
const ID_CONTROLS := &"controls"
const ID_QUIT := &"quit"
const ID_KEEP := &"keep"
const ID_OVERWRITE := &"overwrite"

## 机务台铭牌上的字（世界里的三块铜牌）。机务行本身只剩输入代理，视觉在 TitleWorld。
const STATION_NAMES := ["设置", "操作说明", "离开锈墓"]
const STATION_IDS := [ID_SETTINGS, ID_CONTROLS, ID_QUIT]
const STATION_LABEL_W := 84.0
const STATION_LABEL_H := 22.0
const STATION_LABEL_SIZE := 13
const STATION_LABEL_IDLE := Color(0.86, 0.73, 0.54)
const STATION_LABEL_IDLE_ALPHA := 0.84
const STATION_LABEL_LIT := Color(0.99, 0.84, 0.61)

## 页脚右侧：焦点停在哪一行，就用一句话说明这一行是什么（每句 ≤ 24 字）。
## 「继续」行有结局时写作「回看余烬」（RECAP_HINT），有档时写章节与进度（continue_hint），
## 无档时写「尚无存档」。没有说明（或没有焦点）时是 FOOTER_DEFAULT。
const MENU_HINTS := {
	ID_NEW: "点燃余烬 · 以余烬骑士的身份启程",
	ID_CONTINUE: "继续旅程 · 回到上次的余烬巢",
	ID_TRIAL: "回火试炼 · 单场挑战，刷新最佳成绩",
	ID_ARENA: "余烬竞技场 · 炉城演武，推塔与挥剑",
	ID_SETTINGS: "设置 · 音量、画面、键位与辅助",
	ID_CONTROLS: "操作说明 · 当前键位与手柄按键",
	ID_QUIT: "离开锈墓 · 退出游戏",
}
## 标题屏的「机务组」：设置 / 操作说明 / 离开锈墓不再是三行字，而是装在左下机器上
## 的三件实体机件。顺序、行宽、52px 触控区和键盘导航都不变，变的只是它们长什么样：
## 灯照过来时齿轮转快、手册烧暖、阀轮发亮；确认离开时阀轮拧死、炉压灯熄灭。
const MACHINE_ROWS := {
	ID_SETTINGS: TitleMachineStation.Kind.GEAR,
	ID_CONTROLS: TitleMachineStation.Kind.MANUAL,
	ID_QUIT: TitleMachineStation.Kind.VALVE,
}
const MENU_GHOSTS := {
	ID_NEW: "EMBER", ID_TRIAL: "TRIALS", ID_ARENA: "ARENA",
	ID_SETTINGS: "SYSTEM", ID_CONTROLS: "CONTROLS", ID_QUIT: "LEAVE",
}
const RECAP_HINT := "回看余烬 · 翻看行程，重温序章与结局"
const FOOTER_DEFAULT := "↑↓ 选择 · Enter 确认 · Tab/Y 档案"
## 页脚左端「制作成员」按钮与它的页脚说明。
const CREDITS_LABEL := "制 作 成 员"
const CREDITS_HINT := "制作成员 · 认识做这款游戏的人"

## 页脚左端的完整素材/字体署名（不再为了 35 字删名字）。
## 确认信在暗色底面上使用暖象牙色与余烬金。
const LETTER_INK := ObjectKit.SURFACE_IVORY
const LETTER_RUST := UiKit.EMBER
## 覆盖存档：火漆必须按住这么久才生效；键盘路径不变。
const SEAL_HOLD_TIME := 0.45
const SEAL_HOLD_LABEL := "按住火漆 · 确认覆盖"
## 覆盖存档失败的页脚说明（保留原文件，不 fades，不清档）。
const LOAD_FAILED_HINT := "存档读不出来 · 已保留原文件，可点燃余烬"
const SCENE_FAILED_HINT := "无法载入目的地，请重试。"
const SAVE_FAILED_HINT := "保存失败，请重试；原有旅程已保留。"

## Instance switch (tests set it before add_child); defaults to the USE_LIVE_SCENE const.
var live_scene_enabled: bool = USE_LIVE_SCENE
## 测试开关：置 false 时把退出动画完整走一遍，但不真的结束进程（headless 套件用）。
var quit_on_finish := true
## 测试接缝：替换 MobaRun.start()（返回是否真的开始了一场）。
var arena_start: Callable = Callable()
## 退场宽限：选择「离开锈墓」的那次输入（以及同一次按键的 release）不能立刻跳完整段退场。
## 测试可调小到 0；只认"按下"的键盘/鼠标/手柄，release 永远不跳过。
var quit_skip_grace := 0.25

var _started := false
var _launch_target := ""
var _time := 0.0
var _look: Dictionary = {}
var _world_viewport: SubViewport
var _world: TitleWorld
var _smooth_material: ShaderMaterial
var _keyart: TextureRect
var _world_style_post: ColorRect
var _sigil_ring: TitleSigilRing
var _masthead: Control
var _masthead_column: VBoxContainer
var _logo: TextureRect
var _logo_material: ShaderMaterial
var _logo_flash_tween: Tween
var _subtitle: Label
var _menu: MenuList
var _menu_shade: Control
var _station_label_host: Control
var _station_labels: Array[Label] = []
var _lamp: TitleLampCursor
var _controls: ControlsPanel
var _settings: SettingsScreen
var _control_room_pending := false
var _room_destination: StringName = &""
var _entry_dir := 1
var _switching_control_room := false
var _title_chrome_visible := true
var _menu_fade: Tween
var _confirm: CanvasLayer
var _confirm_menu: MenuList
var _confirm_shell: Dictionary = {}
var _confirm_sealing := false
var _confirm_closing := false
var _confirm_action_serial := 0
var _confirm_seal_button: Button
var _confirm_seal_tween: Tween
var _confirm_seal_hint: Label
var _confirm_seal_gauge: Control
var _confirm_overwrite_item: MenuItem
## 按住火漆：按下开始计时，松手（未满）取消，满 0.45s 才走 _press_confirm_seal。
var _confirm_hold_t := 0.0
var _confirm_hold_active := false
var _char_select: CharacterSelectScreen
var _update_prompt: UpdatePrompt
var _update_notice: Button
## 页脚左端「制作成员」按钮与它打开的成员页。
var _credits_button: Button
var _credits: CreditsPanel
var _fade: ColorRect
var _forge_wipe: TitleForgeWipe
var _wipe_caption_tween: Tween
var _wipe_caption: Label
var _menu_mount: Node2D
var _quit_caption: Label
var _quitting := false
var _quit_done := false
var _quit_tween: Tween
var _quit_burn: ShaderMaterial
## 退场宽限截止（_time 秒）；在此之前收到的事件不跳退场。
var _quit_guard_until := 0.0
## 开屏黑幕：整段开场里盖在最上层的纯黑矩形，播完即撤。
var _curtain: ColorRect
var _intro_playing := false
var _intro_tween: Tween
var _knight_light: Control
var _ui_sparks: TitleSparks

# journey column
var _journey: Control
## 淡入淡出和「继续」高亮都打在这一层上，不跟开屏那层 JourneyColumn 的 alpha 抢。
var _journey_ink: Control
## 短注后面的径向暗斑（静态，不跟呼吸亮暗）。
var _journey_shade: Control
var _gauge: TitleGauge
var _journey_count: Label
var _journey_chapter: Label
## 右列下半的四行档案摘要（阶位 / 外观 / 试炼 / 竞技场），与展开档案卡同源数据。
var _journey_facts: Dictionary = {}
## 右列中段的行程注（与档案卡 recap 同源）。
var _journey_recap_line: Label
## 盖在计数/章名/横轨上的透明点按区：触屏/手柄也能展开档案（不盖「回看余烬」）。
var _journey_button: Button
var _journey_archive_hint: Label
var _dossier_close_button: Button
## 通关后的「回看余烬」总结页（ember_recap.gd）；菜单「继续」行在有结局时也打开它。
var _recap
var _recap_button: Button
var _continue_opens_recap := false
## 菜单里的「继续旅程」行（有档时行内写章节/进度，无档时写"尚无存档"）。
var _continue_item: MenuItem
## 页脚右侧的一句话说明（焦点在哪行就写哪行）。
var _footer_hint: Label
var _hint_tween: Tween
## 界面搭完之后才置 true：搭菜单时默认选中「继续」那一下焦点不触发场景反应。
var _ui_ready := false
var _card: TitleCard
var _dossier_panel: PanelContainer
var _dossier_values: Dictionary = {}
var _dossier_contents: VBoxContainer
var _dossier_recap: Label
var _dossier_open := false
var _dossier_pinned := false
var _card_tween: Tween
## 模态打开时：旅程列的两个辅助焦点目标（回看 / 更新提示）暂时不收焦点。
var _aux_focus_locked := false

# epitaph typewriter
var _epitaph: Label
var _ep_shade: Control
var _ep_lines: PackedStringArray = []
var _ep_index := 0
var _ep_phase := 0            # 0 idle, 1 typing, 2 holding, 3 fading
var _ep_t := 0.0

var _pointer_seen := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(PresentationMetrics.UI_SIZE)
	# 标题屏是根窗口里的普通 Control（不在 GamePresentation 下）。套上同一条
	# 整数内容矩形，非 16:9 窗口才会和游戏中 UI 一样留黑边，而不是被拉满。
	PresentationMetrics.bind_control(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	DisplayServer.window_set_title("Rustgrave")
	_build_window_backdrop()
	_look = TitleWorld.state_from_save()
	# 标题屏自己的主题：Music 的契约要求在这里显式声明（_poll_world 的轮询只是兜底）。
	# set_state(&"calm") 清掉上一局残留的 danger / boss / death 闭锁。
	Music.set_state(&"calm")
	Music.set_theme(&"title")
	DisplayFit.apply()
	WorldClock.hold_for_menu()
	# 炉厅环境床走 Sfx.set_title_bed（循环床，不进一次性 LIBRARY）。没有这个方法就不开。
	if Sfx.has_method(&"set_title_bed"):
		Sfx.call(&"set_title_bed", true)
	_build_backdrop()
	# 字标外那圈印记刻度在吊牌上读成了一圈游离的线（用户反馈），先不画；
	# 印记本身仍在「行程档案 → 印记」里。SIGIL_RECT / TitleSigilRing 保留给以后重做。
	# _build_sigil_ring()
	_build_masthead()
	_build_rail()
	_build_journey()
	_build_chrome()
	_build_inscription()
	_build_ui_sparks()
	# 覆盖层最后加：Control 的绘制与鼠标拾取都按子节点顺序，越后越上。
	_build_overlays()
	_refresh_locale()
	# 文字缩放改成主题单一来源后，标题自己的固定版式（副题行高 / 墓志条 / 档案卡 /
	# 版本按钮）要按真实字号重新排一遍；85/100/135% 下都不叠。
	_refresh_text_layout()
	# 新版本检查：静默拉一次 manifest，结果只让页脚多一个按钮，
	# 不弹窗、不打断。检查失败/没有新版时保持原样。
	UpdateService.checked.connect(_on_update_checked)
	UpdateService.check_async()
	Director.scene_load_failed.connect(_on_scene_load_failed)
	_ui_ready = true
	_play_intro()


## 内容矩形之外的留边：GamePresentation 用黑底垫世界图，标题屏也必须一致，
## 否则非 16:9 窗口会露出项目清屏色（暗紫）而不是黑边。
func _build_window_backdrop() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WindowBackdrop"
	layer.layer = -10
	add_child(layer)
	var black := ColorRect.new()
	black.name = "Black"
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)


func _build_backdrop() -> void:
	_keyart = TextureRect.new()
	_keyart.name = "Keyart"
	_keyart.set_anchors_preset(Control.PRESET_FULL_RECT)
	_keyart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_keyart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_keyart.texture_filter = DensityTextures.preferred_canvas_filter()
	_keyart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keyart)
	var live_built := live_scene_enabled and _build_live_world()
	_world_style_post = WorldStylePost.build_overlay()
	add_child(_world_style_post)
	move_child(_world_style_post, _keyart.get_index() + 1)
	if live_built:
		return
	_keyart.texture = UiKit.tex(KEYART_PATH)
	add_child(_soft_vignette())
	_knight_light = KnightLightScript.new()
	add_child(_knight_light)
	add_child(UiKit.EmberField.build(Rect2(Vector2.ZERO, Vector2(1280, 720)),
			EMBERS_RISING, EMBERS_FALLING))


## The live scene: a 640x360 SubViewport (same recipe as GamePresentation's world) holding
## a TitleWorld, shown through the existing `Keyart` TextureRect + pixel-smoothing shader.
func _build_live_world() -> bool:
	var packed := load(WORLD_SCENE) as PackedScene if ResourceLoader.exists(WORLD_SCENE) else null
	if packed == null:
		return false
	_world = packed.instantiate() as TitleWorld
	_world_viewport = SubViewport.new()
	_world_viewport.name = "WorldViewport"
	_configure_world_raster(presentation_for_size(_presentation_size(), DisplayFit.get_fit_mode()))
	_world_viewport.world_2d = World2D.new()
	_world_viewport.disable_3d = true
	_world_viewport.use_hdr_2d = DisplayServer.get_name() != "headless" \
			and RenderingServer.get_current_rendering_method() == "forward_plus"
	_world_viewport.snap_2d_transforms_to_pixel = not DensityTextures.hd_enabled
	_world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_world_viewport.canvas_item_default_texture_filter = DensityTextures.preferred_viewport_filter()
	add_child(_world_viewport)
	if _world_viewport.use_hdr_2d:
		_add_world_bloom()
	_world.state = _look
	_world_viewport.add_child(_world)
	_keyart.texture = _world_viewport.get_texture()
	_smooth_material = ShaderMaterial.new()
	_smooth_material.shader = SMOOTH_SHADER
	_smooth_material.set_shader_parameter("smoothing",
			bool(Settings.value(&"pixel_smoothing", GamePresentation.pixel_smoothing)))
	get_tree().root.size_changed.connect(_update_smooth_scale)
	if get_viewport() != get_tree().root:
		get_viewport().size_changed.connect(_update_smooth_scale)
	_update_smooth_scale()
	return true


func _add_world_bloom() -> void:
	_world_viewport.world_3d = World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.38
	env.glow_strength = 0.78
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.12
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.25)
	env.set_glow_level(1, 0.65)
	env.set_glow_level(2, 0.85)
	env.set_glow_level(3, 0.55)
	env.set_glow_level(4, 0.12)
	var env_node := WorldEnvironment.new()
	env_node.name = "TitleEnv"
	env_node.environment = env
	_world_viewport.add_child(env_node)


func _configure_live_composite(filtered_blit: bool) -> void:
	var encode_srgb := _world_viewport.use_hdr_2d and not get_viewport().use_hdr_2d
	_smooth_material.set_shader_parameter("encode_srgb", encode_srgb)
	_smooth_material.set_shader_parameter("filtered_blit", filtered_blit)
	_smooth_material.set_shader_parameter("scale_hint", 1)
	_keyart.material = _smooth_material if encode_srgb or not filtered_blit else null


func _configure_world_raster(metrics: Dictionary) -> void:
	PresentationMetrics.configure_world(_world_viewport, metrics)
	DensityTextures.set_world_density(mini(TITLE_ART_DENSITY_CAP, int(metrics["scale"])))


static func presentation_for_size(window_size: Vector2i, mode: int) -> Dictionary:
	var fit := DisplayFit.FitMode.INTEGER if mode == DisplayFit.FitMode.INTEGER else DisplayFit.FitMode.ADAPTIVE
	return PresentationMetrics.calculate(window_size, fit)


func _presentation_size() -> Vector2i:
	var viewport := get_viewport()
	return viewport.size if viewport is SubViewport else get_tree().root.size


func _update_smooth_scale() -> void:
	if _world_viewport == null:
		return
	_configure_world_raster(presentation_for_size(_presentation_size(), DisplayFit.get_fit_mode()))
	_keyart.texture_filter = DensityTextures.preferred_canvas_filter()
	_world_viewport.snap_2d_transforms_to_pixel = not DensityTextures.hd_enabled
	_world_viewport.canvas_item_default_texture_filter = DensityTextures.preferred_viewport_filter()
	_configure_live_composite(DensityTextures.hd_enabled)


## ---------------------------------------------------------------- 印记环 -----
## 「炉厅记得你来过」：EmberSigils 的每一次「点燃」是字标外的一枚刻度，
## 每一次「殁」是一粒内圈锈痕。环画在字标后面（子节点顺序在 Masthead 之前），
## 冷启动没有记录时整环不画。悬停某枚刻度，页脚写它的来历。
func _build_sigil_ring() -> void:
	_sigil_ring = SigilRingScript.new()
	_sigil_ring.name = "SigilRing"
	_sigil_ring.position = SIGIL_RECT.position
	_sigil_ring.size = SIGIL_RECT.size
	_sigil_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sigil_ring.configure(_sigil_visits_for_ring(), _sigil_deaths_for_ring())
	_sigil_ring.hover_changed.connect(_on_sigil_hover)
	add_child(_sigil_ring)


## 给环的记录带上解好的章名（环只管画，不管查表）。
func _sigil_visits_for_ring() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec in EmberSigils.visits:
		out.append({
			"d": int(rec.get("d", 0)),
			"label": EmberSigils.chapter_label_of(String(rec.get("c", ""))),
		})
	return out


func _sigil_deaths_for_ring() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec in EmberSigils.deaths:
		out.append({
			"d": int(rec.get("d", 0)),
			"label": EmberSigils.chapter_label_of(String(rec.get("c", ""))),
		})
	return out


func _on_sigil_hover(text: String) -> void:
	if _quitting or _started:
		return
	if text.is_empty():
		_refresh_footer_hint(_menu.selected_id() if _menu != null else &"")
	else:
		_set_footer_hint(text)


## 私人墓志：占位句后可跟随印记记录。有印记才会多出这些句子。
func _personal_epitaph_lines() -> PackedStringArray:
	var out := PackedStringArray()
	var visits := EmberSigils.visit_count()
	if visits <= 0:
		return out
	out.append(LocaleCatalog.translate("炉厅记得 · 你已点燃 %d 次") % visits)
	var last: Dictionary = EmberSigils.last_death()
	if not last.is_empty():
		var label := EmberSigils.chapter_label_of(String(last.get("c", "")))
		if label != "":
			var ago := EmberSigils.ago_text(EmberSigils.today() - int(last.get("d", 0)))
			out.append(LocaleCatalog.translate("上次殁于%s · %s") % [label, ago])
	return out


func _base_epitaph_lines() -> PackedStringArray:
	var lines := PackedStringArray([LocaleCatalog.translate(EPITAPH)])
	for line in preload("res://scripts/data/campaign_story.gd").EPITAPHS:
		lines.append(LocaleCatalog.translate(line))
	lines.append_array(_personal_epitaph_lines())
	return lines


## 顶部正中：字标夹在副题上面，整块居中。
func _build_masthead() -> void:
	var column := VBoxContainer.new()
	column.name = "MastheadColumn"
	column.set_anchors_preset(Control.PRESET_TOP_WIDE)
	column.offset_top = TOP_INSET
	column.offset_bottom = TOP_INSET + LOGO_H + 8.0 + SUBTITLE_H
	column.add_theme_constant_override("separation", 8)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_masthead_column = column

	_masthead = HBoxContainer.new()
	_masthead.name = "Masthead"
	(_masthead as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_masthead)

	_logo = UiKit.sprite_rect(UiKit.TEX_TITLE_LOGO)
	_logo.name = "TitleLogo"
	_pack(_logo)
	_logo_material = ShaderMaterial.new()
	_logo_material.shader = FORGE_SHADER
	_logo_material.set_shader_parameter("progress", 1.0)
	_logo.material = _logo_material
	_masthead.add_child(_logo)

	_subtitle = UiKit.label("锈 墓 · 余 烬 骑 士", &"SubHeadLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_subtitle.name = "Subtitle"
	_subtitle.custom_minimum_size = Vector2(0.0, SUBTITLE_H)
	_pack(_subtitle)
	column.add_child(_subtitle)
	# 副题两侧的余烬菱形饰（随副题定宽对中）。
	var flanks := SubtitleFlanks.new()
	flanks.name = "SubtitleFlanks"
	_subtitle.add_child(flanks)

	# 活景模式：主字标与副题已由 TitleSignboard 同一刚体渲染，
	# UI 层的 _masthead / _subtitle 仅保留精确版式占位（不重复绘制，杜绝与铁架相对漂移）。
	if _world != null and _world.signboard() != null:
		_logo.self_modulate.a = 0.0
		_subtitle.self_modulate.a = 0.0
		flanks.visible = false
		_sync_signboard_state()


## 左下菜单：四组刻在厅里的字。光标是一盏吊灯，不画铁条。
func _build_rail() -> void:
	_menu_shade = FeatheredScrim.new(Vector2(0.29, 0.24), 0.42)
	_menu_shade.name = "MenuShade"
	_menu_shade.position = Vector2(4.0, 156.0)
	_menu_shade.size = Vector2(500.0, 560.0)
	add_child(_menu_shade)

	# 菜单不是浮在空中的字：左侧一块铆在墙上的铁板，rows 像刻在这块板上。
	_menu_mount = MenuMountScript.new()
	_menu_mount.name = "MenuMount"
	_menu_mount.position = Vector2(RAIL_X - 26.0, RAIL_TOP - 12.0)
	_menu_mount.z_index = -1
	add_child(_menu_mount)

	_menu = MenuList.new()
	_menu.name = "Menu"
	_menu.lamp_style = true
	if _world != null and is_instance_valid(_world.station()):
		_menu.machine_kinds = MACHINE_ROWS
	_menu.add_theme_constant_override("separation", 0)
	_menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_menu.position = Vector2(RAIL_X, RAIL_TOP)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu)

	var has_save := SaveData.has_save()
	# 无存档时「继续」行隐藏：整列下移一行，「离开锈墓」仍落在墓志基线 QUIT_CENTER_Y。
	if not has_save:
		_menu.position.y += MenuItem.HEIGHT
	# 行动
	# 通关过：这一行写「回看余烬」，也就真的打开总结页（总结页里仍有「继续旅程」）。
	_continue_opens_recap = String(_look.get("ending", SaveData.peek_ending())) != "" or _look.get("route", {}).get("complete", false)
	var cont := "回 看 余 烬" if _continue_opens_recap else "继 续 旅 程"
	# 有存档：「继续」排第一格并默认选中（回车不会一键抹掉进度）。
	# 无存档：不摆一条灰掉的空行，「继续」行保留在列表里但隐藏、禁用，导航跳过它。
	if has_save:
		_continue_item = _menu.add_item(ID_CONTINUE, cont, false, MenuItem.Kind.PRIMARY, true)
		_menu.add_item(ID_NEW, "点 燃 余 烬", false, MenuItem.Kind.PRIMARY, true)
	else:
		_menu.add_item(ID_NEW, "点 燃 余 烬", false, MenuItem.Kind.PRIMARY, true)
		_continue_item = _menu.add_item(ID_CONTINUE, cont, true, MenuItem.Kind.PRIMARY, true)
		_continue_item.visible = false
	# 行内小注是"上次行程"的真话：结局 / 章节+进度。
	_continue_item.set_note(continue_note(_look), true)
	_continue_item.disabled_alpha = 0.55
	_gap(GROUP_GAP)
	# 模式
	var trial_ready := _trial_ready()
	var trial_item := _menu.add_item(ID_TRIAL, "回 火 试 炼", not trial_ready, MenuItem.Kind.SECONDARY, true)
	if not trial_ready:
		trial_item.set_note(_trial_lock_note())
		# 禁用行不进键盘导航，但鼠标悬停时页脚仍交代它为什么锁着。
		trial_item.mouse_entered.connect(
				func() -> void: _set_footer_hint(_trial_lock_hint()))
		trial_item.mouse_exited.connect(
				func() -> void: if _menu != null: _refresh_footer_hint(_menu.selected_id()))
	_menu.add_item(ID_ARENA, "余 烬 竞 技 场", false, MenuItem.Kind.SECONDARY, true)
	_gap(GROUP_GAP)
	# 系统
	_menu.add_item(ID_SETTINGS, "设 置", false, MenuItem.Kind.SECONDARY, true)
	_menu.add_item(ID_CONTROLS, "操 作 说 明", false, MenuItem.Kind.SECONDARY, true)
	_gap(GROUP_GAP)
	# 离开
	_menu.add_item(ID_QUIT, "离 开 锈 墓", false, MenuItem.Kind.GHOST, true)
	_menu.reset_size()
	_menu.chosen.connect(_on_chosen)
	_menu.focus_changed.connect(_on_focus_changed)
	_lamp = TitleLampCursor.new()
	_lamp.name = "LampCursor"
	# 链条沿菜单左侧垂下，避开世界里的悬挂牌。
	_lamp.anchor = Vector2(RAIL_X + 18.0, 0.0)
	add_child(_lamp)
	move_child(_lamp, _menu.get_index())
	_build_station_labels()


func _gap(height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(spacer)


func _pack(node: Control) -> void:
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## 机务台铭牌：三块世界里的铜牌，字是投影上去的 UI Label（随视差/相机呼吸整像素移动）。
func _build_station_labels() -> void:
	_station_label_host = Control.new()
	_station_label_host.name = "StationLabels"
	_station_label_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_station_label_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_station_label_host)
	for i in 3:
		var label := UiKit.label(STATION_NAMES[i], &"MenuItemLabel", HORIZONTAL_ALIGNMENT_CENTER)
		label.name = "StationLabel%d" % i
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size = Vector2(STATION_LABEL_W, STATION_LABEL_H)
		label.add_theme_constant_override("outline_size", 0)
		label.add_theme_color_override("font_color", STATION_LABEL_IDLE)
		label.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.01, 0.88))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.modulate.a = STATION_LABEL_IDLE_ALPHA
		_station_label_host.add_child(label)
		_station_labels.append(label)


## 将 UI 开屏/退场/语言/字号状态同步到世界内的统一刚体招牌 TitleSignboard。
func _sync_signboard_state() -> void:
	if _world == null:
		return
	var sb := _world.signboard()
	if sb == null or not is_instance_valid(sb):
		return
	var prog := 1.0
	if _logo_material != null:
		prog = float(_logo_material.get_shader_parameter("progress"))
	sb.set_forge_progress(prog)
	sb.set_logo_alpha(_masthead.modulate.a if _masthead != null else 1.0)
	if _subtitle != null:
		sb.set_subtitle(_subtitle.text, _subtitle.modulate.a, Settings.assist(&"text_scale"))
	if _masthead_column != null:
		sb.board_alpha = _masthead_column.modulate.a


## 字标不是 UI 悬浮：它与铁架统一在 TitleSignboard 刚体内渲染；这里仅保持 UI 占位框
## 与世界招牌同步（回退静态 keyart 模式与布局测试共用）。
func _sync_masthead_to_sign() -> void:
	var shift := 0.0
	if _world != null:
		shift = _world.sign_screen_offset() * 2.0
		_sync_signboard_state()
	if _masthead_column != null:
		_masthead_column.offset_top = TOP_INSET + shift
		var sub_h := SUBTITLE_H
		if _subtitle != null:
			sub_h = maxf(SUBTITLE_H, _subtitle.get_combined_minimum_size().y)
		_masthead_column.offset_bottom = minf(TOP_INSET + LOGO_H + 8.0 + sub_h, RAIL_TOP - 12.0) + shift
	if _sigil_ring != null:
		_sigil_ring.position = Vector2(SIGIL_RECT.position.x, SIGIL_RECT.position.y + shift)


## 每帧：把铭牌字钉到机务台的铜牌上；同时把吊灯的目标改成选中的卡座。
func _update_station_labels() -> void:
	if _station_labels.is_empty() or _station_label_host == null:
		_sync_lamp_cursor_target(null)
		return
	var board = _world.station() if _world != null else null
	if board == null or not is_instance_valid(board):
		_station_label_host.hide()
		_sync_lamp_cursor_target(null)
		return
	_station_label_host.visible = _title_chrome_visible
	if not _quitting and _keyart != null:
		_station_label_host.modulate.a = _keyart.modulate.a
	var selected := _menu.selected_id() if _menu != null else &""
	for i in 3:
		var label := _station_labels[i]
		var centre := _world_to_design(board.name_anchor(i))
		label.position = (centre - label.size * 0.5).round()
		var lit: bool = selected == STATION_IDS[i]
		label.modulate.a = 1.0 if lit else STATION_LABEL_IDLE_ALPHA
		label.add_theme_color_override("font_color",
				STATION_LABEL_LIT if lit else STATION_LABEL_IDLE)
	_sync_lamp_cursor_target(board)


func _sync_lamp_cursor_target(board) -> void:
	if _lamp == null:
		return
	var sb := _world.signboard() if _world != null else null
	if sb != null and is_instance_valid(sb) and sb.visible and sb.board_alpha > 0.05:
		var tl := _world_to_design(sb.to_global(Vector2.ZERO))
		var br := _world_to_design(sb.to_global(TitleSignboard.SIZE))
		if br.x > tl.x and br.y > tl.y:
			_lamp.set_occluder_rect(Rect2(tl, br - tl))
		else:
			_lamp.clear_occluder_rect()
	else:
		_lamp.clear_occluder_rect()
	if board == null or not is_instance_valid(board):
		_lamp.clear_target_override()
		_lamp.set_halo_scale(1.0)
		return
	var selected := _menu.selected_id() if _menu != null else &""
	var kind := _station_kind_for(selected)
	if kind >= 0:
		var target := _world_to_design(board.lamp_anchor(kind))
		if target.x > 1.0 and target.y > 1.0:
			_lamp.set_target_override(target)
			_lamp.set_halo_scale(0.35)
			return
	_lamp.clear_target_override()
	_lamp.set_halo_scale(1.0)


func _design_to_world_transform() -> Transform2D:
	var image_rect := Rect2(_keyart.position, _keyart.size)
	return _world_viewport.get_canvas_transform().affine_inverse() \
			* PresentationMetrics.world_input_transform(_world_viewport.size_2d_override, image_rect)


func _world_to_design(point: Vector2) -> Vector2:
	if _world_viewport == null or _keyart == null or not _keyart.size.is_finite() \
			or _keyart.size.x <= 0.0 or _keyart.size.y <= 0.0:
		return Vector2.ZERO
	return _design_to_world_transform().affine_inverse() * point


## 指针 → 世界，命中三个卡座/铭牌。返回 TitleMachineStation.Kind，-1 = 没点到。
func _station_kind_at(design_pos: Vector2) -> int:
	if _world == null or _world_viewport == null or _keyart == null:
		return -1
	var board = _world.station()
	if board == null or not is_instance_valid(board):
		return -1
	if not Rect2(_keyart.position, _keyart.size).has_point(design_pos):
		return -1
	var point := _design_to_world_transform() * design_pos
	for entry in board.hit_rects():
		if (entry["part"] as Rect2).has_point(point) or (entry["name"] as Rect2).has_point(point):
			return int(entry["kind"])
	return -1


func _station_kind_for(id: StringName) -> int:
	match id:
		ID_SETTINGS:
			return 0
		ID_CONTROLS:
			return 1
		ID_QUIT:
			return 2
	return -1


func _station_index_for(kind: int) -> int:
	if _menu == null or kind < 0 or kind >= STATION_IDS.size():
		return -1
	return _menu.item_ids().find(STATION_IDS[kind])


# ------------------------------------------------------------------ journey ----

## 右侧一条短注：旅程计数、章名、14 格横轨、回看。平时很淡，焦点在「继续旅程」上才亮。
## 阶位 / 外观 / 试炼 / 竞技场只留在 Tab 展开的档案里。
func _build_journey() -> void:
	_journey = Control.new()
	_journey.name = "JourneyColumn"
	_journey.position = Vector2(JOURNEY_X, JOURNEY_Y)
	_journey.size = Vector2(JOURNEY_W, JOURNEY_H)
	_journey.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_journey)

	var shade := FeatheredScrim.new(Vector2(0.10, 0.16), 0.35)
	shade.name = "JourneyShade"
	shade.position = JOURNEY_SHADE_RECT.position - Vector2(JOURNEY_X, JOURNEY_Y)
	shade.size = JOURNEY_SHADE_RECT.size
	_journey.add_child(shade)
	_journey_shade = shade

	_journey_ink = Control.new()
	_journey_ink.name = "JourneyInk"
	_journey_ink.position = Vector2.ZERO
	_journey_ink.size = Vector2(JOURNEY_W, JOURNEY_H)
	_journey_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journey_ink.modulate.a = JOURNEY_DIM
	_journey.add_child(_journey_ink)

	var header := UiKit.label("旅 程", &"TinyStrongLabel")
	header.set_meta(&"title_locale_source", "旅 程")
	var display_theme := load(UiKit.THEME_PATH) as Theme
	var display_font: Font = display_theme.get_font(&"font", &"HeadLabel") if display_theme != null else null
	if display_font != null:
		header.add_theme_font_override(&"font", display_font)
	header.add_theme_color_override(&"font_color", Color(1.0, 0.80, 0.57))
	_style_engraved_label(header)
	header.name = "JourneyHeader"
	header.position = Vector2(0.0, 0.0)
	header.size = Vector2(72.0, 16.0)
	_journey_ink.add_child(header)
	_journey_archive_hint = UiKit.label("打开档案 · Tab / Y", &"TinyStrongLabel")
	_journey_archive_hint.name = "JourneyArchiveHint"
	_journey_archive_hint.add_theme_color_override(&"font_color", Color("#E6C398"))
	_style_engraved_label(_journey_archive_hint)
	_journey_ink.add_child(_journey_archive_hint)
	_journey_count = UiKit.label("", &"TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_journey_count.name = "JourneyCount"
	_journey_count.position = Vector2(JOURNEY_W - 88.0, 0.0)
	_journey_count.size = Vector2(88.0, 16.0)
	_style_engraved_label(_journey_count)
	_journey_ink.add_child(_journey_count)
	_journey_chapter = UiKit.label("", &"TinyStrongLabel", HORIZONTAL_ALIGNMENT_LEFT)
	_journey_chapter.name = "JourneyChapter"
	_journey_chapter.position = Vector2(0.0, 16.0)
	_journey_chapter.size = Vector2(JOURNEY_W, 16.0)
	_journey_chapter.clip_text = true
	_journey_chapter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_engraved_label(_journey_chapter)
	_journey_ink.add_child(_journey_chapter)

	_gauge = TitleGauge.new()
	_gauge.name = "JourneyGauge"
	_gauge.use_horizontal(JOURNEY_W)
	_gauge.position = Vector2(0.0, 38.0)
	_journey_ink.add_child(_gauge)

	# 渐隐细蚀线：两端自然融进石壁阴影，不再形成浮空卡片分割感。
	var divider := _tapered_rule(Vector2(0.0, 100.0), JOURNEY_W, Color(UiKit.EMBER.r, UiKit.EMBER.g, UiKit.EMBER.b, 0.24))
	divider.name = "JourneyRule"
	_journey_ink.add_child(divider)
	var facts_title := UiKit.label("档 案", &"TinyLabel")
	facts_title.set_meta(&"title_locale_source", "档 案")
	if display_font != null:
		facts_title.add_theme_font_override(&"font", display_font)
	facts_title.add_theme_color_override(&"font_color", Color(0.95, 0.78, 0.56, 1.0))
	_style_engraved_label(facts_title)
	facts_title.name = "JourneyFactsTitle"
	facts_title.position = Vector2(0.0, 110.0)
	facts_title.size = Vector2(72.0, 16.0)
	_journey_ink.add_child(facts_title)
	var fact_rows := [["FactRank", "阶 位"], ["FactSkin", "外 观"],
			["FactTrial", "试 炼"], ["FactArena", "竞 技 场"]]
	for i in fact_rows.size():
		var row: Array = fact_rows[i]
		var key := UiKit.label(String(row[1]), &"TinyLabel")
		key.set_meta(&"title_locale_source", String(row[1]))
		key.name = "JourneyFactKey%d" % i
		key.position = Vector2(0.0, 136.0 + 27.0 * float(i))
		key.size = Vector2(96.0, 18.0)
		key.modulate = Color(0.88, 0.82, 0.74, 0.98)
		_style_engraved_label(key)
		_journey_ink.add_child(key)
		var value := UiKit.label("", &"TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT)
		value.name = "Journey" + String(row[0])
		value.position = Vector2(100.0, 136.0 + 27.0 * float(i))
		value.size = Vector2(JOURNEY_W - 100.0, 18.0)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_style_engraved_label(value)
		_journey_ink.add_child(value)
		_journey_facts[String(row[0]).trim_prefix("Fact")] = value
	# 印记：与档案卡同源（第几次点燃 / 上次殁于哪里）。
	var sigil_key := UiKit.label("印 记", &"TinyLabel")
	sigil_key.set_meta(&"title_locale_source", "印 记")
	sigil_key.name = "JourneyFactKeySigil"
	sigil_key.position = Vector2(0.0, 136.0 + 27.0 * 4.0)
	sigil_key.size = Vector2(96.0, 18.0)
	sigil_key.modulate = Color(0.88, 0.82, 0.74, 0.98)
	_style_engraved_label(sigil_key)
	_journey_ink.add_child(sigil_key)
	var sigil_value := UiKit.label("", &"TinyLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	sigil_value.name = "JourneyFactSigil"
	sigil_value.position = Vector2(100.0, 136.0 + 27.0 * 4.0)
	sigil_value.size = Vector2(JOURNEY_W - 100.0, 18.0)
	sigil_value.clip_text = true
	sigil_value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_engraved_label(sigil_value)
	_journey_ink.add_child(sigil_value)
	_journey_facts["Sigil"] = sigil_value

	# 触屏 / 鼠标点按短注上半区 = 展开档案；focus_mode NONE（键盘仍走 Tab，手柄走 Y），
	# 不盖住下面那条「回看余烬」按钮。
	var tap := Button.new()
	tap.name = "JourneyButton"
	tap.flat = true
	tap.text = ""
	tap.focus_mode = Control.FOCUS_NONE
	tap.mouse_filter = Control.MOUSE_FILTER_STOP
	tap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tap.position = Vector2.ZERO
	tap.custom_minimum_size = Vector2(JOURNEY_W, 96.0)
	tap.size = Vector2(JOURNEY_W, 96.0)
	tap.pressed.connect(_toggle_dossier_pinned)
	_journey_ink.add_child(tap)
	_journey_button = tap

	# 回看余烬收进这一列的底部。Button 负责点击；字由 RecapStrip 画，14px。
	var recap := Button.new()
	recap.name = "RecapButton"
	recap.flat = true
	recap.text = ""
	recap.focus_mode = Control.FOCUS_ALL
	recap.position = Vector2(0.0, JOURNEY_H - RecapStrip.HEIGHT)
	recap.custom_minimum_size = Vector2(JOURNEY_W, RecapStrip.HEIGHT)
	recap.size = Vector2(JOURNEY_W, RecapStrip.HEIGHT)
	recap.pressed.connect(open_recap)
	recap.mouse_entered.connect(_on_recap_attention.bind(true))
	recap.focus_entered.connect(_on_recap_attention.bind(true))
	recap.mouse_exited.connect(_on_recap_attention.bind(false))
	recap.focus_exited.connect(_on_recap_attention.bind(false))
	_journey_ink.add_child(recap)
	var strip := RecapStrip.new()
	strip.name = "Strip"
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	recap.add_child(strip)
	recap.focus_entered.connect(strip.set_lit.bind(true))
	recap.focus_exited.connect(strip.set_lit.bind(false))
	recap.mouse_entered.connect(strip.set_lit.bind(true))
	recap.mouse_exited.connect(strip.set_lit.bind(false))
	# 冷启动（没有存档）没有可回看的行程；有结局时菜单「继续」行本身就是一步入口：
	# 两种情况下都不再放第二个入口。有档无结局时保留这个按钮。
	recap.visible = bool(_look.get("has_save", SaveData.has_save())) and not _continue_opens_recap
	_recap_button = recap

	_build_dossier_card()
	_refresh_dossier()
	_refresh_journey_typography()


## 短注用 13px 小字（辅助字号放大时封顶 16）；按真实行高向下排，
## 不让正文默认字号把标题/章名行挤在一起。横轨和「回看」跟着行高往下走。
func _refresh_journey_typography() -> void:
	if _journey_ink == null:
		return
	var font_size := mini(roundi(13.0 * Settings.assist(&"text_scale")), 16)
	var line_height := 16.0
	for node_name in ["JourneyHeader", "JourneyCount", "JourneyChapter", "JourneyArchiveHint"]:
		var label := _journey_ink.get_node_or_null(node_name) as Label
		if label == null:
			continue
		label.add_theme_font_size_override("font_size", font_size)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.reset_size()
		line_height = maxf(line_height, label.get_combined_minimum_size().y)
	var header := _journey_ink.get_node("JourneyHeader") as Label
	header.position = Vector2.ZERO
	header.size = Vector2(72.0, line_height)
	_journey_archive_hint.position = Vector2(72.0, 0.0)
	_journey_archive_hint.size = Vector2(JOURNEY_W - 168.0, line_height)
	_journey_count.position = Vector2(JOURNEY_W - 88.0, 0.0)
	_journey_count.size = Vector2(88.0, line_height)
	_journey_chapter.position = Vector2(0.0, line_height)
	_journey_chapter.size = Vector2(JOURNEY_W, line_height)
	var gauge_y := maxf(38.0, line_height * 2.0)
	_gauge.position.y = gauge_y
	for i in _journey_facts.size():
		var value := _journey_facts.values()[i] as Label
		if value != null:
			value.add_theme_font_size_override("font_size", font_size)
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var recap := _journey_ink.get_node_or_null("RecapButton") as Control
	var recap_y := JOURNEY_H - RecapStrip.HEIGHT
	if recap != null:
		recap.position.y = recap_y
	if _journey_button != null:
		# 点按区只盖上半的短注（计数/章名/横轨/档案摘要），不盖最底下的「回看余烬」。
		var tap_h := maxf(recap_y - 8.0, 96.0)
		_journey_button.custom_minimum_size = Vector2(JOURNEY_W, tap_h)
		_journey_button.size = Vector2(JOURNEY_W, tap_h)


## 顶底一层很软的纵向渐变。中间是透的，左右不再压一块硬遮罩。
func _soft_vignette() -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.46, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(0.02, 0.012, 0.02, 0.20),
		Color(0.02, 0.012, 0.02, 0.03),
		Color(0.02, 0.012, 0.02, 0.0),
		Color(0.02, 0.012, 0.02, 0.05),
		Color(0.02, 0.012, 0.02, 0.26),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 4
	gt.height = 256
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	var shade := TextureRect.new()
	shade.name = "SoftVignette"
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade


## 展开的完整档案：与旧版同名的节点（Dossier / DossierRank / ...），平时收起。
func _build_dossier_card() -> void:
	_card = TitleCard.new()
	_card.name = "DossierWrap"
	_card.position = CARD_RECT.position + Vector2(CARD_SLIDE, 0.0)
	_card.size = CARD_RECT.size
	_card.visible = false
	_card.modulate.a = 0.0
	_card.framed = false
	add_child(_card)
	var wash := FeatheredScrim.new(Vector2(0.105, 0.092), 0.82)
	wash.name = "DossierWash"
	wash.position = Vector2(-16.0, -2.0)
	wash.size = CARD_RECT.size + Vector2(32.0, 4.0)
	_card.add_child(wash)

	var content_size := CARD_RECT.size - Vector2(44.0, 44.0)
	var clip := Control.new()
	clip.position = Vector2(22.0, 22.0)
	clip.size = content_size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(clip)

	var panel := PanelContainer.new()
	panel.name = "Dossier"
	panel.size = content_size
	panel.custom_minimum_size = content_size
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(panel)
	_dossier_panel = panel
	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_dossier_contents = box
	var head := UiKit.label("行 程 档 案", &"TinyStrongLabel")
	head.set_meta(&"title_locale_source", "行 程 档 案")
	head.add_theme_color_override(&"font_color", Color("#F0C493"))
	head.name = "DossierHead"
	_style_engraved_label(head)
	box.add_child(head)
	_dossier_section(box, "成 长")
	_add_dossier_row(box, "Rank", "余 烬 阶 位")
	_add_dossier_row(box, "Skin", "当 前 外 观")
	_dossier_section(box, "旅 程")
	_add_dossier_row(box, "Trials", "回 火 试 炼")
	_add_dossier_row(box, "Arena", "余 烬 竞 技 场")
	_add_dossier_row(box, "Chapter", "上 次 行 程")
	_add_dossier_row(box, "Sigil", "印 记")
	_dossier_recap = UiKit.label("", &"FootnoteLabel")
	_dossier_recap.name = "DossierRecap"
	_dossier_recap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# max_lines_visible 同时封顶最小高度：autowrap 标签在宽度 0 下会把每个字算一行，
	# 不封顶会把整张卡的最小高撑到几百像素（135% 下直接溢出卡身）。
	_dossier_recap.max_lines_visible = 2
	_dossier_recap.clip_text = true
	_dossier_recap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dossier_recap.add_theme_color_override(&"font_color", Color("#CBB59E"))
	_style_engraved_label(_dossier_recap)
	box.add_child(_dossier_recap)
	if not _trial_ready():
		var trial_hint := UiKit.label("", &"FootnoteLabel")
		trial_hint.name = "TrialLockHint"
		trial_hint.add_theme_color_override(&"font_color", DOSSIER_SECONDARY_INK)
		trial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# 同上：给 autowrap 底注封顶，避免它按"每字一行"撑爆卡片最小高。
		trial_hint.max_lines_visible = 2
		trial_hint.clip_text = true
		trial_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trial_hint.custom_minimum_size = Vector2(0.0, 30.0)
		_style_engraved_label(trial_hint)
		box.add_child(trial_hint)
	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(flex)
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer)
	var hint := Button.new()
	hint.name = "DossierHint"
	hint.flat = true
	hint.clip_text = true
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint.focus_mode = Control.FOCUS_NONE
	hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hint.add_theme_font_override(&"font", get_theme_font(&"font", &"FootnoteLabel"))
	hint.add_theme_color_override(&"font_color", Color("#E6C398"))
	hint.pressed.connect(_toggle_dossier_pinned)
	footer.add_child(hint)
	_dossier_close_button = hint


static func _style_engraved_label(label: Label) -> void:
	label.add_theme_color_override(&"font_shadow_color", Color(0.01, 0.008, 0.014, 0.92))
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	label.add_theme_constant_override(&"shadow_outline_size", 2)


static func _tapered_rule(pos: Vector2, width: float, color: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.82, 1.0])
	var clear := Color(color.r, color.g, color.b, 0.0)
	grad.colors = PackedColorArray([clear, color, color, clear])
	var tex := GradientTexture1D.new()
	tex.gradient = grad
	tex.width = 64
	var rule := TextureRect.new()
	rule.texture = tex
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.position = pos
	rule.size = Vector2(width, 1.0)
	rule.custom_minimum_size = Vector2(width, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


## 档案卡的小节标题：琥珀色小字 + 渐隐蚀线，把"成长/旅程"分开。
func _dossier_section(parent: VBoxContainer, title: String) -> void:
	var row := HBoxContainer.new()
	row.name = "DossierSection" + title
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var lab := UiKit.label(title, &"TinyStrongLabel")
	lab.set_meta(&"title_locale_source", title)
	lab.add_theme_color_override(&"font_color", Color("#D2A37E"))
	_style_engraved_label(lab)
	row.add_child(lab)
	var rule := _tapered_rule(Vector2.ZERO, 1.0, Color(0.42, 0.26, 0.16, 0.45))
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)


func _add_dossier_row(parent: VBoxContainer, key: String, title: String) -> void:
	var row := HBoxContainer.new()
	row.name = "DossierRow" + key
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var tick := ColorRect.new()
	tick.name = "Tick" + key
	tick.color = Color(UiKit.ASH.r, UiKit.ASH.g, UiKit.ASH.b, 0.55)
	tick.custom_minimum_size = Vector2(10.0, 2.0)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tick)
	var tag := UiKit.label(title, &"TinyLabel")
	tag.set_meta(&"title_locale_source", title)
	tag.add_theme_color_override(&"font_color", DOSSIER_SECONDARY_INK)
	tag.custom_minimum_size = Vector2(112.0, 0.0)
	tag.clip_text = true
	tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_engraved_label(tag)
	row.add_child(tag)
	var value := UiKit.label("", &"TinyStrongLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	value.name = "Dossier" + key
	value.add_theme_color_override(&"font_color", Color("#EDD4B7"))
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.clip_text = true
	value.max_lines_visible = 1
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_engraved_label(value)
	row.add_child(value)
	_dossier_values[key] = value


func _refresh_dossier() -> void:
	if _dossier_values.is_empty():
		return
	var peek := TitleWorld.peek_save()
	# the same look the live scene was built from (forced states in tools / tests included)
	var has_save := bool(_look.get("has_save", peek.get("has_save", false)))
	var rank := clampi(int(_look.get("rank", peek.get("rank", 1))), 1, 10)
	var points := int(_look.get("points", peek.get("points", 0)))
	var rank_text := "尚无余烬 · 点燃后开始记录"
	if has_save:
		# 一行放得下：阶位 + 阶名 + 属性点；XP 进度在角色面板里看。
		rank_text = "%d 阶 · %s · 点 %d" % [rank, EmberRankScript.name_for_rank(rank), points]
	if LocaleCatalog.is_english():
		rank_text = "Rank %d · %d pts" % [rank, points] if has_save else "Start a journey to record rank"
	_dossier_values["Rank"].text = rank_text

	var skin_id := String(_look.get("skin", peek.get("skin", "")))
	var skin := StringName(skin_id) if skin_id != "" else SkinCatalogScript.DEFAULT_SKIN
	var skin_name: String = SkinCatalogScript.name_of(skin)
	_dossier_values["Skin"].text = skin_name

	var trial_text := LocaleCatalog.translate("未踏足")
	var trial_count := 0
	if ResourceLoader.exists("res://scripts/data/trial_records.gd"):
		var all: Dictionary = TrialRecordsScript.all()
		for track in all.values():
			if track is Dictionary:
				trial_count += (track as Dictionary).size()
		if trial_count > 0:
			trial_text = ("%d records" if LocaleCatalog.is_english() else "%d 条记录") % trial_count
	_dossier_values["Trials"].text = trial_text

	# 3D 竞技场自己的对战记录（MobaRun 独立文件；旧 2.5D 战绩不计入新模式的账）。
	_dossier_values["Arena"].text = MobaRunScript.record_summary()

	var chapter_text := LocaleCatalog.translate("尚无旅程")
	var recap := ""
	var route: Dictionary = _look.get("route", {})
	var room := int(route.get("room", 0))
	var chapter_id := String(_look.get("chapter_id", ""))
	if not route.is_empty():
		chapter_text = _route_location(room, route.get("room_id", "")) if room > 0 else LocaleCatalog.translate("余烬巢")
	elif has_save and chapter_id != "":
		chapter_text = ChapterText.title_of(chapter_id)
		recap = ChapterText.recap_of(chapter_id)
	var ending := String(_look.get("ending", ""))
	if ending != "":
		chapter_text = _ending_name(ending)
		recap = ChapterText.ending_summary_of(ending)
	_dossier_values["Chapter"].text = chapter_text
	_dossier_recap.text = recap
	_dossier_recap.visible = not recap.is_empty()

	# 印记行：炉厅记得的账——第几次点燃、上次殁于哪里（与存档无关，删档不清）。
	var sigil_text := LocaleCatalog.translate("尚无印记")
	if EmberSigils.visit_count() > 0:
		sigil_text = LocaleCatalog.translate("第 %d 次点燃") % EmberSigils.visit_count()
		var last: Dictionary = EmberSigils.last_death()
		if not last.is_empty():
			var death_label := EmberSigils.chapter_label_of(String(last.get("c", "")))
			if death_label != "":
				sigil_text += LocaleCatalog.translate(" · 殁于%s") % death_label
	_dossier_values["Sigil"].text = sigil_text

	# 右列下半的四行摘要：与档案卡同一份数据，短到能放进 228px 的值列。
	if _journey_facts.has("Rank"):
		(_journey_facts["Rank"] as Label).text = rank_text
	if _journey_facts.has("Skin"):
		(_journey_facts["Skin"] as Label).text = skin_name
	if _journey_facts.has("Trial"):
		(_journey_facts["Trial"] as Label).text = trial_text
	if _journey_facts.has("Arena"):
		(_journey_facts["Arena"] as Label).text = String(_dossier_values["Arena"].text)
	if _journey_facts.has("Sigil"):
		(_journey_facts["Sigil"] as Label).text = sigil_text
	if _journey_recap_line != null:
		var journey_note := recap
		if journey_note == "":
			journey_note = ("旅程 · %s" % chapter_text) if has_save else "尚无旅程 · 点燃余烬后开始记录"
		_journey_recap_line.text = journey_note
		_journey_recap_line.visible = journey_note != ""

	# A skipped nest remains dark even if it is in the saved room.
	var lamps := TitleWorld.lantern_mask(_look)
	var current := TitleWorld.Route.NEST_ROOMS.find(room)
	if current >= 0 and not lamps[current]:
		current = -1
	_gauge.set_journey(lamps, current)
	_journey_count.text = "%02d / %02d" % [_gauge.lit_count(), lamps.size()]
	_journey_chapter.text = chapter_text
	var cold := not has_save and ending == ""
	_journey_chapter.modulate = Color(0.75, 0.73, 0.71) if cold else Color(0.92, 0.86, 0.78)


static func _route_location(room: int, id := "") -> String:
	if TitleWorld.Route.Side.number(id):
		return "%s · %s" % [TitleWorld.Route.section(room), id]
	return "%s · A%d" % [TitleWorld.Route.section(room), room]


## 结局的短名取自结局概述冒号前的几个字。
func _ending_name(kind: String) -> String:
	return ending_name(kind)


## 结局的短名。静态版给「继续」行的行内小注 / 页脚说明用。
static func ending_name(kind: String) -> String:
	if kind in ["rest", "keep"]:
		return preload("res://scripts/data/campaign_story.gd").ending_name(kind)
	var summary := ChapterText.ending_summary_of(kind)
	var cut := summary.find("：")
	if cut < 0:
		cut = summary.find(":")
	return summary.substr(0, cut) if cut > 0 else LocaleCatalog.translate("旅程已终")


## 「继续旅程」行的行内小注（说真话，不猜）：结局名 / 章节 + 进度 / 尚无存档。
## 有档但章节认不出来（旧档 / meta.scene 缺失）时写「继续上次旅程」。
static func continue_note(look: Dictionary) -> String:
	var ending := String(look.get("ending", ""))
	if ending != "":
		return LocaleCatalog.translate("结局 · %s") % ending_name(ending)
	if not bool(look.get("has_save", false)):
		return LocaleCatalog.translate("尚无存档")
	var route: Dictionary = look.get("route", {})
	if route.get("complete", false):
		return LocaleCatalog.translate("已通关")
	if int(route.get("room", 0)) > 0:
		return _route_location(route.room, route.get("room_id", ""))
	var number := ChapterText.number_of(String(look.get("chapter_id", "")))
	if number == "":
		return LocaleCatalog.translate("继续上次旅程")
	return LocaleCatalog.translate("%s章 · %02d/%02d") % [number, int(look.get("cleared", 0)), ChapterText.order().size()]


## 「继续旅程」行的页脚说明（焦点停在这一行时写）：无档先点燃余烬；有结局回看；有档写章节 + 进度。
static func continue_hint(look: Dictionary) -> String:
	var ending := String(look.get("ending", ""))
	if ending != "" or look.get("route", {}).get("complete", false):
		return LocaleCatalog.translate(RECAP_HINT)
	if not bool(look.get("has_save", false)):
		return LocaleCatalog.translate("继续旅程 · 尚无存档，先点燃余烬")
	var chapter_name := ChapterText.name_of(String(look.get("chapter_id", "")))
	if chapter_name == "":
		return LocaleCatalog.translate(String(MENU_HINTS[ID_CONTINUE]))
	return LocaleCatalog.translate("继续旅程 · %s · %02d/%02d") % [chapter_name, int(look.get("cleared", 0)),
			ChapterText.order().size()]


# ------------------------------------------------------------- inscription -----

## 底部墓志：一行字，慢速打字机轮换；第一句永远是 EPITAPH。
func _build_inscription() -> void:
	var strip := Control.new()
	strip.name = "Inscription"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	strip.position = EPITAPH_RECT.position
	strip.size = EPITAPH_RECT.size
	add_child(strip)

	var row := Control.new()
	row.name = "EpitaphRow"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)

	# 炉影里一块四边完全羽化的软暗斑（与左右文案共用的 FeatheredScrim），绝不在岩浆上切出硬矩形边。
	_ep_shade = FeatheredScrim.new(Vector2(0.28, 0.44), 0.56)
	_ep_shade.name = "EpitaphShade"
	row.add_child(_ep_shade)

	_ep_lines = _base_epitaph_lines()
	# 整句右齐，右缘贴着墓志条。条宽够放下最长的轮换句。
	_epitaph = UiKit.label(EPITAPH, &"EpitaphLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_epitaph.name = "Epitaph"
	_epitaph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pack(_epitaph)
	row.add_child(_epitaph)
	_fit_epitaph()


## 页脚：署名靠左、导航提示靠右，一行小字，没有底板。
func _build_chrome() -> void:
	var shade := TextureRect.new()
	shade.name = "FooterShade"
	shade.position = Vector2(0.0, 648.0)
	shade.size = Vector2(1280.0, 72.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	grad.colors = PackedColorArray([
		Color(0.02, 0.012, 0.02, 0.0),
		Color(0.02, 0.012, 0.02, 0.45),
		Color(0.02, 0.012, 0.02, 0.85),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 4
	gt.height = 72
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	shade.texture = gt
	add_child(shade)

	var band := Control.new()
	band.name = "CreditBand"
	band.position = FOOTER_RECT.position
	band.size = FOOTER_RECT.size
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	var rule := ColorRect.new()
	rule.name = "FooterRule"
	rule.color = Color(0.23, 0.125, 0.07, 0.12)
	rule.position = Vector2(0.0, 0.0)
	rule.size = Vector2(FOOTER_RECT.size.x, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(rule)
	# 页脚右侧染成余烬色：页脚里只有这一行是"给玩家的话"——焦点停在哪一行，
	# 就用一句话说明它是什么（MENU_HINTS）；没有焦点时是操作提示。
	var hint := UiKit.label(FOOTER_DEFAULT, &"FootnoteLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	hint.name = "FooterHint"
	hint.position = Vector2(FOOTER_RECT.size.x - 400.0, 4.0)
	hint.size = Vector2(400.0, 24.0)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.modulate = UiKit.EMBER_ASH
	band.add_child(hint)
	_footer_hint = hint
	_build_credits_button(band)
	_refresh_footer_typography()
	Settings.changed.connect(_on_title_setting_changed)
	if _menu != null:
		_refresh_footer_hint(_menu.selected_id())

	_update_notice = Button.new()
	_update_notice.name = "UpdateNotice"
	_update_notice.text = "有 新 版 本 · 查 看"
	# SettingsButton lives in the runtime extras theme (not the project theme)
	_update_notice.theme = UiKit.extras_theme()
	_update_notice.theme_type_variation = &"SettingsButton"
	# 档案行都是 12px 小字，按钮保持同量级：stylebox 自带 6px 上下边距，
	# 这里显式压掉，22px 一行才和小字协调（默认会撑到 40）。
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var sb := _update_notice.get_theme_stylebox(st).duplicate() as StyleBox
		if sb != null:
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
			_update_notice.add_theme_stylebox_override(st, sb)
	_update_notice.add_theme_font_size_override("font_size", 12)
	_update_notice.focus_mode = Control.FOCUS_ALL
	_update_notice.visible = false
	_update_notice.pressed.connect(_open_update_prompt)
	add_child(_update_notice)
	# Size only after it is in the tree: a Control's size is clamped *up* to its minimum, and
	# outside the tree the minimum still comes from the default (24px, wide-margin) button theme.
	# 右对齐到页脚右缘 1208，不压住中间的导航提示（x=736 起）。
	_update_notice.reset_size()
	_update_notice.size = Vector2(_update_notice.size.x, 22.0)
	_update_notice.position = Vector2(FOOTER_RECT.end.x - _update_notice.size.x, 661.0)


## 页脚左端「制作成员」：一行小字按钮（不进菜单，菜单七行版式不动），打开 CreditsPanel。
## 挂在 CreditBand 下，开屏淡入 / 控制室隐藏都跟着页脚带走。
func _build_credits_button(band: Control) -> void:
	_credits_button = Button.new()
	_credits_button.name = "CreditsButton"
	_credits_button.text = LocaleCatalog.translate(CREDITS_LABEL)
	_credits_button.flat = true
	_credits_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_credits_button.add_theme_stylebox_override(st, sb)
	_credits_button.add_theme_color_override("font_color", Color("#C4B6A4"))
	_credits_button.add_theme_color_override("font_hover_color", Color("#FFE4A8"))
	_credits_button.add_theme_color_override("font_focus_color", Color("#FFE4A8"))
	_credits_button.add_theme_color_override("font_pressed_color", Color("#FFC14A"))
	_credits_button.add_theme_color_override("font_disabled_color", Color("#7A746C"))
	_credits_button.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	_credits_button.add_theme_constant_override("shadow_offset_x", 1)
	_credits_button.add_theme_constant_override("shadow_offset_y", 1)
	_credits_button.add_theme_font_size_override("font_size", 12)
	_credits_button.focus_mode = Control.FOCUS_ALL
	_credits_button.pressed.connect(open_credits)
	_credits_button.mouse_entered.connect(func() -> void: _on_credits_attention(true))
	_credits_button.mouse_exited.connect(func() -> void: _on_credits_attention(false))
	_credits_button.focus_entered.connect(func() -> void: _on_credits_attention(true))
	_credits_button.focus_exited.connect(func() -> void: _on_credits_attention(false))
	band.add_child(_credits_button)
	_layout_credits_button()


func _layout_credits_button() -> void:
	if _credits_button == null:
		return
	var scale_f := Settings.assist(&"text_scale")
	_credits_button.add_theme_font_size_override("font_size", mini(roundi(12.0 * scale_f), 14))
	_credits_button.reset_size()
	var h := clampf(_credits_button.size.y, 22.0, FOOTER_RECT.size.y)
	_credits_button.size = Vector2(_credits_button.size.x, h)
	_credits_button.position = Vector2(0.0, maxf(0.0, (FOOTER_RECT.size.y - _credits_button.size.y) * 0.5))


func _on_credits_attention(over: bool) -> void:
	if _quitting or _started:
		return
	if over:
		_set_footer_hint(LocaleCatalog.translate(CREDITS_HINT))
	elif _menu != null:
		_refresh_footer_hint(_menu.selected_id())


## 打开制作成员页（页脚按钮 / 测试）。
func open_credits() -> void:
	if not _title_menu_available():
		return
	if _intro_playing:
		_skip_intro()
	get_viewport().gui_release_focus()
	_menu.active = false
	if _credits != null:
		_credits.open()
	_sync_aux_focus()


func credits_open() -> bool:
	return _credits != null and _credits.is_open()


func credits_panel() -> CreditsPanel:
	return _credits


## 页脚小字：署名 13px（封顶 16）、导航提示 12px（封顶 16），都停在 28px 页脚带内。
## 署名宽 700，右端在导航提示（x=736）左侧收住；最后一位署名不省略。
func _refresh_footer_typography() -> void:
	var scale_f := Settings.assist(&"text_scale")
	var hint_size := mini(roundi(12.0 * scale_f), 16)
	if _footer_hint != null:
		_footer_hint.add_theme_font_size_override("font_size", hint_size)
		_footer_hint.clip_text = true
		_footer_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_footer_hint.reset_size()
		_footer_hint.position = Vector2(FOOTER_RECT.size.x - 400.0, 4.0)
		_footer_hint.size = Vector2(400.0, 24.0)
	_layout_credits_button()


## 辅助字号（85/100/135%）下标题自己的固定版式重排：副题行高、字标列底、
## 墓志字号与条高、档案卡间距、页脚字号、版本按钮右对齐。主题是唯一字号来源，
## 这里只跟着真实行高挪盒子，85/100/135% 下各区块都不叠。
func _refresh_text_layout() -> void:
	var scale_f := Settings.assist(&"text_scale")
	# 副题：行高至少 30，字标列底边跟着它走，但永远停在菜单顶（RAIL_TOP）上方。
	if _subtitle != null:
		_subtitle.reset_size()
		var sub_h := maxf(SUBTITLE_H, _subtitle.get_combined_minimum_size().y)
		_subtitle.custom_minimum_size = Vector2(0.0, sub_h)
		if _masthead_column != null:
			var bottom := TOP_INSET + LOGO_H + 8.0 + sub_h
			_masthead_column.offset_bottom = minf(bottom, RAIL_TOP - 12.0)
	if _continue_item != null:
		_continue_item.set_note(continue_note(_look), true)
	if _epitaph != null:
		_fit_epitaph()
	for label in _station_labels:
		var font := label.get_theme_font(&"font")
		var font_size := roundi(float(STATION_LABEL_SIZE) * scale_f)
		while font_size > 11 and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 64.0:
			font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)
	_refresh_journey_typography()
	_refresh_footer_typography()
	# 档案遇到大字号时留出更多行高，避免卡身伸进墓志。
	if _dossier_contents != null:
		var tight := scale_f >= 1.3
		_dossier_contents.add_theme_constant_override("separation", 4 if tight else 8)
		if _dossier_recap != null:
			var line_height := _dossier_recap.get_line_height()
			_dossier_recap.custom_minimum_size = Vector2(0.0,
					2.0 * line_height + _dossier_recap.get_theme_constant(&"line_spacing"))
		if _dossier_panel != null:
			var body_size := CARD_RECT.size - Vector2(44.0, 44.0)
			_dossier_panel.custom_minimum_size = body_size
			_dossier_panel.size = body_size
	if _dossier_close_button != null:
		_dossier_close_button.add_theme_font_size_override(&"font_size", roundi(13.0 * scale_f))
	# 版本按钮：右对齐页脚右缘，高 22。
	if _update_notice != null:
		_update_notice.reset_size()
		_update_notice.size = Vector2(_update_notice.size.x, 22.0)
		_update_notice.position = Vector2(FOOTER_RECT.end.x - _update_notice.size.x, 661.0)


func _on_title_setting_changed(key: StringName) -> void:
	if key == &"text_scale":
		_refresh_text_layout()
	elif key == &"locale":
		_refresh_locale()
		_refresh_text_layout()


static func _trial_lock_note() -> String:
	return "After %s" % TrialCatalogScript.unlock_chapter_label() if LocaleCatalog.is_english() else "通关后解锁"


static func _trial_lock_hint() -> String:
	if LocaleCatalog.is_english():
		return LocaleCatalog.translate("通关%s或任一结局后解锁「回火试炼」") % TrialCatalogScript.unlock_chapter_label()
	return "通关主线或达成任一结局后解锁「回火试炼」"


func _refresh_locale() -> void:
	var english := LocaleCatalog.is_english()
	if _subtitle != null:
		_subtitle.text = LocaleCatalog.translate("锈 墓 · 余 烬 骑 士")
	if _quit_caption != null:
		_quit_caption.text = LocaleCatalog.translate(QUIT_CAPTION)
	if _journey_archive_hint != null:
		_journey_archive_hint.text = "Archive · Tab / Y" if english else "打开档案 · Tab / Y"
	_dossier_close_button.text = "Close archive · Tab / Y" if english else "收起档案 · Tab / Y"
	for root: Control in [_journey_ink, _card]:
		for node in root.find_children("*", "Label", true, false):
			if node.has_meta(&"title_locale_source"):
				(node as Label).text = LocaleCatalog.translate(String(node.get_meta(&"title_locale_source")))
	var lock_hint := _card.find_child("TrialLockHint", true, false) as Label
	if lock_hint != null:
		lock_hint.text = _trial_lock_hint()
	var english_station_names := ["Settings", "Controls", "Quit"]
	for i in _station_labels.size():
		_station_labels[i].text = english_station_names[i] if english else STATION_NAMES[i]
	if _menu != null:
		var cont := "回 看 余 烬" if _continue_opens_recap else "继 续 旅 程"
		var row_titles := {
			ID_CONTINUE: cont,
			ID_NEW: "点 燃 余 烬",
			ID_TRIAL: "回 火 试 炼",
			ID_ARENA: "余 烬 竞 技 场",
			ID_SETTINGS: "设 置",
			ID_CONTROLS: "操 作 说 明",
			ID_QUIT: "离 开 锈 墓",
		}
		for child in _menu.items():
			var row := child as MenuItem
			if row != null and row_titles.has(row.id):
				row.set_text(LocaleCatalog.translate(String(row_titles[row.id])))
				row.ghost = "" if english else String(MENU_GHOSTS.get(row.id, ""))
				if row.id == ID_TRIAL and row.disabled:
					row.set_note(_trial_lock_note())
	_ep_lines = _base_epitaph_lines()
	_ep_index = mini(_ep_index, _ep_lines.size() - 1)
	_epitaph.text = _ep_lines[_ep_index]
	_update_notice.text = LocaleCatalog.translate("有 新 版 本 · 查 看")
	if _credits_button != null:
		_credits_button.text = LocaleCatalog.translate(CREDITS_LABEL)
		_layout_credits_button()
	(_recap_button.get_node("Strip") as Control).queue_redraw()
	_refresh_dossier()
	if _menu != null:
		_refresh_footer_hint(_menu.selected_id())


## UI 层的火星池（聚焦迸火星、字标锻入的火星）：复用 TitleSparks 的火星部分，放大两倍，
## 落在 UI 的 2px 栅格上。
func _build_ui_sparks() -> void:
	_ui_sparks = TitleSparks.new()
	_ui_sparks.name = "UiSparks"
	_ui_sparks.scale = Vector2(2.0, 2.0)
	add_child(_ui_sparks)


# ---------------------------------------------------------------- overlays -----

func _build_overlays() -> void:
	_controls = ControlsPanel.new()
	_controls.layer = 5
	_controls.closed.connect(_close_control_room)
	add_child(_controls)
	_settings = SettingsScreen.new()
	_settings.layer = 6
	_settings.closed.connect(_close_control_room)
	add_child(_settings)
	if _world != null:
		_settings.bind_control_room(_switch_to_controls_in_control_room)
		_controls.bind_control_room(_switch_to_settings_in_control_room, _on_control_room_scene_click)
	_build_recap_page()
	_build_confirm()
	_build_character_select()
	_update_prompt = UpdatePrompt.new()
	_update_prompt.layer = 7
	_update_prompt.closed.connect(func() -> void:
		_menu.active = true
		_sync_aux_focus()
	)
	add_child(_update_prompt)
	_credits = CreditsPanel.new()
	_credits.name = "CreditsPanel"
	_credits.layer = 7
	_credits.closed.connect(func() -> void:
		_menu.active = true
		_sync_aux_focus()
	)
	add_child(_credits)
	_fade = ColorRect.new()
	_fade.name = "Fade"
	# 直接挂在 CanvasLayer 下，锚点没有父 Control 可参照，会得到 0x0；
	# 显式给设计空间的整屏尺寸（层上的 UI 缩放会把它放大到窗口）。
	_fade.size = Vector2(PresentationMetrics.UI_SIZE)
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)

	# 压黑之后才浮出来的一句话：退场不是"闪断"，是余烬熄灭。
	_quit_caption = UiKit.label(QUIT_CAPTION, &"EpitaphLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_quit_caption.name = "QuitCaption"
	_quit_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quit_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quit_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quit_caption.modulate.a = 0.0
	# 退场字幕不是淡出：用噪波阈值烧掉它（assets/shaders/title_burn.gdshader）。
	_quit_burn = ShaderMaterial.new()
	_quit_burn.shader = preload("res://assets/shaders/title_burn.gdshader")
	_quit_burn.set_shader_parameter("progress", 0.0)
	_quit_caption.material = _quit_burn
	_fade.add_child(_quit_caption)

	# 进关/退场：黑幕之上再加一层「熔铁幕」（白热前缘推过、后面留焦黑）。
	_forge_wipe = ForgeWipeScript.new()
	add_child(_forge_wipe)
	# 炉厅深处的锻打：合成的一声闷锤，每 5–9 秒一记，压在 bed_title 底下。
	if get_node_or_null("Anvil") == null:
		add_child(AnvilScript.new())
	if get_node_or_null("FurnaceDrone") == null:
		add_child(FurnaceDroneScript.new())
	# 火盆的噼啪声：和画面里两座火盆的火焰同拍。
	if get_node_or_null("Embers") == null:
		add_child(EmbersScript.new())
	# 换场时压在熔铁幕上的「前情提要 / 序章」一句：让继续旅程之前知道故事走到哪。
	_wipe_caption = UiKit.label("", &"EpitaphLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_wipe_caption.name = "WipeCaption"
	_wipe_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wipe_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wipe_caption.position = Vector2(190.0, 290.0)
	_wipe_caption.size = Vector2(900.0, 140.0)
	_wipe_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe_caption.modulate.a = 0.0
	add_child(_wipe_caption)


# ------------------------------------------------------------------- intro -----

## 开屏：黑幕退去 → 吊灯一盏盏点亮 → 字标锻入（白热扫过 + 火星）→ 副题 → 菜单逐条落位 →
## 旅程列、墓志、页脚收尾。整段约 2.5 秒，期间不挡操作（菜单一直可点）。
## 任何一步都可以被 _skip_intro() 一把跳过：玩家进设置再回来、或者换关回来时
## 不该被同一段开场拖第二次。
func _play_intro() -> void:
	_intro_playing = true
	# 开屏期间的确认键只揭开菜单，避免在选择还没显现时启动游戏。
	# 黑幕盖住整个内容矩形，单独淡出以露出场景。
	_curtain = ColorRect.new()
	_curtain.name = "BootCurtain"
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.color = Color.BLACK
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)

	# 初始态：背景保持不透明仅由黑幕揭开，前景元素待帷幕退去后依次显现。
	_keyart.modulate.a = 1.0
	_masthead.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_logo_material.set_shader_parameter("progress", 0.0)
	_journey.modulate.a = 0.0
	var inscription := get_node_or_null("Inscription") as CanvasItem
	var band := get_node_or_null("CreditBand") as CanvasItem
	if inscription != null:
		inscription.modulate.a = 0.0
	if band != null:
		band.modulate.a = 0.0
	if _lamp != null:
		_lamp.modulate.a = 0.0
	if _menu_shade != null:
		_menu_shade.modulate.a = 0.0
	if _station_label_host != null:
		_station_label_host.modulate.a = _keyart.modulate.a if _keyart != null else 1.0
	if _knight_light != null:
		_knight_light.modulate.a = 0.0
	var rows: Array[MenuItem] = []
	for child in _menu.get_children():
		var control := child as Control
		if control == null:
			continue
		control.modulate.a = 0.0
		if child is MenuItem:
			(child as MenuItem).land = 1.0
			rows.append(child as MenuItem)
	if _world != null:
		_world.play_intro()
	_ep_phase = 0
	# 印记环等字标锻入过半才从 12 点向两侧点亮（没有记录的冷启动本来就不画）。
	if _sigil_ring != null:
		_sigil_ring.reveal = 0.0
		_sigil_ring.wake(LOGO_AT + LOGO_TIME * 0.5)

	var tw := create_tween()
	_intro_tween = tw
	tw.set_parallel(true)
	tw.tween_property(_curtain, "modulate:a", 0.0, BOOT_FADE) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _knight_light != null:
		tw.tween_property(_knight_light, "modulate:a", 1.0, 0.4).set_delay(BOOT_FADE)
	# 字标锻入
	tw.tween_property(_masthead, "modulate:a", 1.0, 0.30).set_delay(0.20)
	tw.tween_property(_logo_material, "shader_parameter/progress", 1.0, 1.30) \
			.set_delay(0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: UiKit.sfx(&"forge_pulse", &"gate")).set_delay(LOGO_AT)
	tw.tween_callback(_logo_settle_flash).set_delay(LOGO_AT + LOGO_TIME)
	for k in 5:
		tw.tween_callback(_logo_spark.bind(0.12 + 0.19 * float(k))) \
				.set_delay(LOGO_AT + LOGO_TIME * (0.12 + 0.19 * float(k)))
	tw.tween_property(_subtitle, "modulate:a", 1.0, 0.35).set_delay(LOGO_AT + LOGO_TIME * 0.85) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 菜单逐条落位。吊灯和第一行一起出现，然后自己落到选中的那一行。
	if _lamp != null:
		tw.tween_property(_lamp, "modulate:a", 1.0, 0.35).set_delay(MENU_AT)
	if _menu_shade != null:
		tw.tween_property(_menu_shade, "modulate:a", 1.0, 0.4).set_delay(MENU_AT)
	var delay := MENU_AT
	for i in rows.size():
		var row := rows[i]
		tw.tween_property(row, "modulate:a", 1.0, 0.2).set_delay(delay)
		# TRANS_BACK：落位带一点回弹，像铁条被挂上挂架。
		tw.tween_property(row, "land", 0.0, MENU_LAND).set_delay(delay) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		delay += MENU_STAGGER
	var menu_end := delay + MENU_LAND
	tw.tween_property(_journey, "modulate:a", 1.0, 0.35).set_delay(MENU_AT + 0.35)
	if inscription != null:
		tw.tween_property(inscription, "modulate:a", 1.0, 0.3).set_delay(menu_end - 0.1)
	if band != null:
		tw.tween_property(band, "modulate:a", 1.0, 0.3).set_delay(menu_end - 0.1)
	# 收尾：全部就位后撤掉黑幕、置回非播放态、墓志开始打字。
	tw.tween_callback(_finish_intro).set_delay(menu_end + 0.1)


func _finish_intro() -> void:
	_intro_playing = false
	if _curtain != null and is_instance_valid(_curtain):
		_curtain.queue_free()
		_curtain = null
	# 第一句墓志在开屏结束时已经"在"了：整句可见 + 进入停留，不再从 0 开始打字。
	_hold_first_epitaph()


## 开屏落位后的墓志：第一句整句可见并停留，之后的轮换才走打字机。
func _hold_first_epitaph() -> void:
	if _epitaph == null or _ep_lines.is_empty():
		return
	_epitaph.text = _ep_lines[_ep_index]
	_epitaph.visible_characters = -1
	_epitaph.modulate.a = EPITAPH_PEAK
	_fit_epitaph()
	_ep_phase = 2
	_ep_t = 0.0


## 锻入收尾的闪光只落在字形上，不照亮透明的边框。
func _logo_settle_flash() -> void:
	var peak := 0.42 * Settings.flash_scale
	_logo_flash_tween = create_tween()
	_logo_flash_tween.tween_method(_set_logo_flash, 0.0, peak, 0.05)
	_logo_flash_tween.tween_method(_set_logo_flash, peak, 0.0, 0.32) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _set_logo_flash(amount: float) -> void:
	if _world != null and _world.signboard() != null:
		_world.signboard().set_flash(amount)
	elif _logo_material != null:
		_logo_material.set_shader_parameter("flash_amount", amount)


## 字标锻入时沿着扫过的前沿在招牌实体的字母表面迸发火星。
func _logo_spark(k: float) -> void:
	if _world != null and _world.signboard() != null:
		var wr := _world.signboard().logo_world_rect()
		_world.burst_at(Vector2(wr.position.x + wr.size.x * k, wr.position.y + wr.size.y * 0.52), 14)
		return
	if _ui_sparks == null or _logo == null:
		return
	var r := _local_rect(_logo)
	_ui_sparks.burst(Vector2(r.position.x + r.size.x * k, r.position.y + r.size.y * 0.55) * 0.5, 7, 70.0)


## 跳过开屏：直接落到终态（不删帷幕之外的东西，_quit_sequence 还要用）。
func _skip_intro() -> void:
	if not _intro_playing:
		return
	_intro_playing = false
	# 先把还在跑的入场 tween 杀掉，再把透明状态和位置落到位：
	# 不然它的后续步骤会把这里写下的终态又改回去。
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	if _logo_flash_tween != null and _logo_flash_tween.is_valid():
		_logo_flash_tween.kill()
	_set_logo_flash(0.0)
	_logo_material.set_shader_parameter("progress", 1.0)
	Transitions.snap_visible([
			_keyart, _masthead, _subtitle, _journey, _lamp, _menu_shade, _station_label_host,
			get_node_or_null("Inscription"),
			get_node_or_null("CreditBand"),
			_knight_light,
	])
	for child in _menu.get_children():
		var control := child as Control
		if control != null:
			control.modulate.a = 1.0
		if child is MenuItem:
			(child as MenuItem).land = 0.0
	if _world != null:
		_world.skip_intro()
	_sync_masthead_to_sign()
	if _sigil_ring != null:
		_sigil_ring.skip_reveal()
	if _curtain != null and is_instance_valid(_curtain):
		_curtain.queue_free()
		_curtain = null
	# 跳过开屏 = 直接落到终态：第一句墓志整句可见（不是停在打字机中途）。
	_hold_first_epitaph()


## 开屏是否还在播（测试与 _on_chosen 用：动画期间选择键不响应）。
func intro_playing() -> bool:
	return _intro_playing


func skip_intro() -> void:
	_skip_intro()


# ------------------------------------------------------------------ per frame ---

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer_seen = true
	var pointer_pressed: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventScreenTouch) and event.is_pressed()
	if _intro_playing and (pointer_pressed or event is InputEventJoypadButton and event.is_pressed() \
			or event is InputEventKey and event.is_pressed() and not event.is_echo()):
		_skip_intro()
		# An accept key used to reveal the menu must not activate an unseen choice.
		if event.is_action_pressed(&"ui_accept"):
			get_viewport().set_input_as_handled()
			return
	if _control_room_pending:
		var skip := event.is_action_pressed(&"ui_accept") or pointer_pressed
		if event.is_action_pressed(&"ui_cancel") or (skip and _room_destination == &""):
			_cancel_control_room_walk()
		elif skip:
			_arrive_at_room(true)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.is_pressed() and _world != null \
			and _world.is_in_control_room():
		var touch := event as InputEventScreenTouch
		var room_pos := get_global_transform_with_canvas().affine_inverse() * touch.position
		if _on_control_room_scene_click(room_pos):
			get_viewport().set_input_as_handled()
			return
	if not _title_menu_available() or _intro_playing:
		return
	if _archive_shortcut(event):
		_toggle_dossier_pinned()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion or pointer_pressed:
		var pointer: Vector2 = event.get("position")
		var design_pos := get_global_transform_with_canvas().affine_inverse() * pointer
		if event is InputEventScreenTouch:
			var archive_button := _dossier_close_button if _dossier_open else _journey_button
			if archive_button.is_visible_in_tree() and _local_rect(archive_button).has_point(design_pos):
				_toggle_dossier_pinned()
				get_viewport().set_input_as_handled()
				return
		var index := _station_index_for(_station_kind_at(design_pos))
		if event is InputEventMouseMotion:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index >= 0 else Control.CURSOR_ARROW
			if index >= 0:
				_menu.select(index)
		elif index >= 0:
			_menu.select(index, false)
			_menu.activate_selected()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	_update_pointer()
	_update_epitaph(delta)
	_update_seal_hold(delta)
	_sync_aux_focus()
	_sync_masthead_to_sign()
	_update_station_labels()
	if _lamp != null and _menu != null:
		if _quitting:
			_lamp.douse()
		_lamp.advance(delta, _menu)
	if not _quitting:
		_pulse_journey()
	if _quitting or _intro_playing:
		return
	if _world == null:
		var warm := 0.5 + 0.5 * sin(TAU * _time / KEYART_BREATH_PERIOD)
		_keyart.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.06, 0.94, 0.86), warm)


## 鼠标在标题屏上的位置 → 场景的整数像素视差（没动过鼠标就居中，截图/测试因此可重复）。
func _update_pointer() -> void:
	if _world == null:
		return
	if not _pointer_seen or _quitting or _sub_screen_open():
		_world.set_pointer(Vector2.ZERO)
		return
	var local := get_local_mouse_position()
	_world.set_pointer(Vector2(local.x / 640.0 - 1.0, local.y / 360.0 - 1.0))


## 任何盖在标题上的子界面（设置 / 说明 / 续看页 / 选人 / 覆盖确认 / 更新提示）。
func _modal_open() -> bool:
	return _control_room_pending or _switching_control_room \
			or (_settings != null and _settings.visible) \
			or (_controls != null and _controls.visible) \
			or (_recap != null and _recap.is_open()) \
			or (_char_select != null and _char_select.is_open()) \
			or confirm_open() \
			or (_update_prompt != null and _update_prompt.is_open()) \
			or (_credits != null and _credits.is_open())


func _sub_screen_open() -> bool:
	return _modal_open()


func sub_screen_open() -> bool:
	return _sub_screen_open()


func _title_menu_available() -> bool:
	return _menu != null and _menu.active and not _started and not _quitting and not _modal_open()


## 模态开着时，旅程列里的「回看余烬」和页脚版本按钮暂时不收焦点；
## 关闭后恢复。只在真的换状态时写属性。
func _sync_aux_focus() -> void:
	var locked := not _title_menu_available()
	if locked == _aux_focus_locked:
		return
	_aux_focus_locked = locked
	if _recap_button != null:
		_recap_button.focus_mode = Control.FOCUS_NONE if locked or _dossier_open else Control.FOCUS_ALL
		_recap_button.disabled = locked or _dossier_open
	if _update_notice != null:
		_update_notice.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
		_update_notice.disabled = locked
	if _credits_button != null:
		_credits_button.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
		_credits_button.disabled = locked
	if _journey_button != null:
		_journey_button.disabled = locked
	_dossier_close_button.disabled = locked


## 点按短注（触屏/鼠标）或手柄 Y：固定 / 收起完整档案（和 Tab 同一条路）。
func _toggle_dossier_pinned() -> void:
	if not _title_menu_available():
		return
	_dossier_pinned = not _dossier_pinned
	_set_dossier_open(_dossier_pinned)


func _set_dossier_open(open: bool) -> void:
	_dossier_open = open
	if _recap_button != null:
		_recap_button.disabled = open
		_recap_button.focus_mode = Control.FOCUS_NONE if open else Control.FOCUS_ALL
	# 档案展开/收起的一记轻响：和旅程列的灯标短注同一套 UI 音。
	Sfx.play(&"ui_move" if open else &"ui_back", 0.03, -6.0)
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	var instant := DisplayServer.get_name() == "headless"
	if open:
		_card.visible = true
	var home_x := CARD_RECT.position.x
	if instant:
		_card.modulate.a = 1.0 if open else 0.0
		_card.position.x = home_x if open else home_x + CARD_SLIDE
		_card.visible = open
		_journey.modulate.a = 0.0 if open else (1.0 if not _intro_playing else _journey.modulate.a)
		return
	_card_tween = create_tween()
	_card_tween.set_parallel(true)
	_card_tween.tween_property(_card, "modulate:a", 1.0 if open else 0.0, 0.18)
	_card_tween.tween_property(_card, "position:x", home_x if open else home_x + CARD_SLIDE, 0.18) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_card_tween.tween_property(_journey, "modulate:a", 0.0 if open else 1.0, 0.18)
	if not open:
		_card_tween.chain().tween_callback(func() -> void: _card.visible = false)


func dossier_open() -> bool:
	return _dossier_open


## 墓志：慢速打字机轮换，第一句永远是 EPITAPH。
func _update_epitaph(delta: float) -> void:
	if _epitaph == null or _ep_phase == 0 or _quitting:
		return
	_ep_t += delta
	var line: String = _ep_lines[_ep_index]
	match _ep_phase:
		1:
			# 新句先轻轻亮起，再开始打字；换行不再硬切。
			_epitaph.modulate.a = EPITAPH_PEAK * smoothstep(0.0, 1.0,
					clampf(_ep_t / 0.22, 0.0, 1.0))
			var shown := int(_ep_t / EPITAPH_CHAR)
			_epitaph.visible_characters = shown
			if shown >= line.length():
				_epitaph.visible_characters = -1
				_ep_phase = 2
				_ep_t = 0.0
		2:
			if _ep_t >= EPITAPH_HOLD:
				_ep_phase = 3
				_ep_t = 0.0
		3:
			_epitaph.modulate.a = EPITAPH_PEAK * (1.0 - smoothstep(0.0, 1.0,
				clampf(_ep_t / EPITAPH_FADE, 0.0, 1.0)))
			if _ep_t >= EPITAPH_FADE:
				_ep_index = (_ep_index + 1) % _ep_lines.size()
				_epitaph.text = _ep_lines[_ep_index]
				_fit_epitaph()
				_epitaph.visible_characters = 0
				_epitaph.modulate.a = EPITAPH_PEAK
				_ep_phase = 1
				_ep_t = 0.0


## 整句先在墓志条内适配字号，再开始逐字显现，右缘始终避开版本提示。
func _fit_epitaph() -> void:
	var font := _epitaph.get_theme_font(&"font")
	var font_size := mini(roundi(24.0 * Settings.assist(&"text_scale")), 26)
	var max_w := EPITAPH_RECT.size.x
	var padding := 8.0
	var width := font.get_string_size(_epitaph.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while font_size > 16 and ceilf(width) + padding > max_w:
		font_size -= 1
		width = font.get_string_size(_epitaph.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_epitaph.add_theme_font_size_override(&"font_size", font_size)
	_epitaph.clip_text = true
	_epitaph.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var use := minf(ceilf(width) + padding, max_w)
	var line_h := maxf(EPITAPH_RECT.size.y, _epitaph.get_minimum_size().y)
	_epitaph.custom_minimum_size = Vector2(use, line_h)
	_epitaph.size = Vector2(use, line_h)
	_epitaph.position = Vector2(max_w - use, EPITAPH_RECT.size.y - line_h)
	_epitaph.modulate = Color(0.78, 0.72, 0.66, _epitaph.modulate.a)
	if _ep_shade != null:
		# 暗斑比字宽，并往右下偏进炉影，不给字加框。
		_ep_shade.position = Vector2(max_w - use - 36.0, EPITAPH_RECT.size.y - line_h - 8.0)
		_ep_shade.size = Vector2(use + 72.0, line_h + 16.0)


## 当前打字机的那一行（测试读）。
func epitaph_line() -> String:
	return _ep_lines[_ep_index] if not _ep_lines.is_empty() else ""


# ------------------------------------------------------------------ choices -----

## 只有横轨灯珠跟着厅灯呼吸；正文的亮度只随焦点变化。
func _pulse_journey() -> void:
	if _journey_ink == null or _menu == null or _dossier_open:
		return
	_journey_ink.modulate.a = JOURNEY_LIT if _menu.selected_id() == ID_CONTINUE else JOURNEY_DIM
	if _gauge != null:
		_gauge.set_lantern_pulse(_world.lantern_pulse() if _world != null else 1.0)


func _on_focus_changed(id: StringName) -> void:
	if _quitting or _started or _menu == null:
		return
	_pulse_journey()
	var idx := _menu.item_ids().find(id)
	var items := _menu.items()
	if idx < 0 or idx >= items.size():
		return
	var item := items[idx] as MenuItem
	_refresh_footer_hint(id)
	var board = _world.station() if _world != null else null
	if board != null and is_instance_valid(board):
		board.set_focus(_station_kind_for(id))
	_sync_lamp_cursor_target(board)
	if _world != null and not _intro_playing:
		_world.nudge(1.0)
		# 每一行在炉厅里有自己的反应（炉火一涌 / 锻锤敲一下 / 火盆加亮…），见 TitleWorld.react_to
		if _ui_ready:
			_world.react_to(id)
	if _lamp != null and not _intro_playing:
		_lamp.flare(0.85)
	if _ui_sparks != null and item != null and not _intro_playing:
		# 火星打在这一行的落点上：机务行现在在世界里的桥头机务台上，不在旧灯位。
		var at := Vector2(RAIL_X + 18.0, _local_rect(item).get_center().y)
		if item.machine_kind >= 0 and board != null and is_instance_valid(board):
			at = _world_to_design(board.anchor(item.machine_kind))
		_ui_sparks.burst(at * 0.5, 8, 62.0)


## 页脚右侧的说明：这一行是什么（MENU_HINTS）。「继续」行在有结局时是「回看余烬」。
## 不认识的 id 返回空串。
static func hint_for(id: StringName, recap_row: bool = false) -> String:
	if id == ID_CONTINUE and recap_row:
		return LocaleCatalog.translate(RECAP_HINT)
	return LocaleCatalog.translate(String(MENU_HINTS.get(id, "")))


## 「回看余烬」按钮的悬停 / 聚焦：页脚写它的说明，左缘迸一小簇火星。
func _on_recap_attention(over: bool) -> void:
	if _quitting or _started:
		return
	if over:
		_set_footer_hint(RECAP_HINT)
		if _ui_ready and not _intro_playing and _ui_sparks != null:
			var recap := _journey.find_child("RecapButton", true, false) as Control
			if recap != null:
				var r := _local_rect(recap)
				_ui_sparks.burst(Vector2(r.position.x + 4.0, r.position.y + r.size.y * 0.5) * 0.5,
						6, 52.0)
	elif _menu != null:
		_refresh_footer_hint(_menu.selected_id())


func _refresh_footer_hint(id: StringName) -> void:
	# 「继续旅程」这一行的说明要跟着存档说真话（结局 / 章节+进度 / 尚无存档），
	# 其余行仍走静态 MENU_HINTS。
	var text := continue_hint(_look) if id == ID_CONTINUE else hint_for(id, _continue_opens_recap)
	_set_footer_hint(text if text != "" else LocaleCatalog.translate(FOOTER_DEFAULT))


## 换页脚说明：淡出 → 换字 → 淡入，不硬切。无显示服务器（headless）时直接写。
func _set_footer_hint(text: String) -> void:
	if _footer_hint == null:
		return
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	if _footer_hint.text == text:
		_footer_hint.modulate.a = 1.0
		return
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_footer_hint.text = text
		return
	_hint_tween = create_tween()
	_hint_tween.tween_property(_footer_hint, "modulate:a", 0.0, 0.08)
	_hint_tween.tween_callback(func() -> void: _footer_hint.text = text)
	_hint_tween.tween_property(_footer_hint, "modulate:a", 1.0, 0.16) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 页脚右侧现在写的是什么（测试读）。
func footer_hint_text() -> String:
	return _footer_hint.text if _footer_hint != null else ""


## 控件在标题屏设计空间里的矩形（与窗口缩放无关：标题屏自己被缩放时
## Control.get_global_rect() 的 size 不跟着缩，所以走完整的全局变换）。
func _local_rect(control: Control) -> Rect2:
	var to_local := get_global_transform().affine_inverse() * control.get_global_transform()
	var a: Vector2 = to_local * Vector2.ZERO
	var b: Vector2 = to_local * control.size
	return Rect2(a, b - a).abs()


## 设计空间里的矩形（公开给测试 / 工具）。
func design_rect(control: Control) -> Rect2:
	return _local_rect(control)


func _on_chosen(id: StringName) -> void:
	if not _title_menu_available():
		return
	# 鼠标点中菜单项时先结束开屏，再执行该项。
	if _intro_playing:
		_skip_intro()
	match id:
		ID_NEW:
			# 有存档时"点燃余烬"先弹确认覆盖；无存档时直接以唯一的余烬骑士启程
			# （用户：三个角色合成一个，不再打开选人界面）。
			if SaveData.has_save():
				open_confirm()
			else:
				_menu.active = false
				_embark_single_character()
		ID_CONTINUE:
			# 有结局时这一行写的是「回看余烬」：打开总结页，由总结页决定继续 / 重温 / 再入某章。
			if _continue_opens_recap:
				open_recap()
			else:
				_start(true)
		ID_TRIAL:
			if not _trial_ready():
				Sfx.play(&"ui_denied")
				return
			if SaveData.data.is_empty() and SaveData.has_save() and not SaveData.load_game():
				_restore_after_launch_failure(LOAD_FAILED_HINT)
				return
			if not _prepare_launch(TRIAL_MENU):
				return
			Sfx.play(&"gate")
			_confirm_effect()
			_play_forge_wipe(1, func() -> void: _change_from_title(TRIAL_MENU, 0.45),
					"回火试炼 · 把命押进炉里，看看还剩多少可以烧。")
		ID_ARENA:
			if not _prepare_launch(MobaRunScript.SCENE):
				return
			Sfx.play(&"gate")
			_confirm_effect()
			_play_forge_wipe(1, func() -> void:
				if not _start_arena():
					_restore_after_launch_failure(SCENE_FAILED_HINT),
				"余烬竞技场 · 没有故事，只有还站着的那个。")
		ID_SETTINGS:
			_open_control_room(&"settings")
		ID_CONTROLS:
			_open_control_room(&"controls")
		ID_QUIT:
			_quit_sequence()


func _open_control_room(mode: StringName, corridor_dir: int = 1) -> void:
	if not _title_menu_available():
		return
	if _intro_playing:
		_skip_intro()
	_entry_dir = -1 if corridor_dir < 0 else 1
	_room_destination = mode
	_control_room_pending = true
	_menu.active = false
	get_viewport().gui_release_focus()
	_fade_title_menu(0.0)
	_set_title_chrome_visible(false)
	_sync_aux_focus()
	if _world != null:
		_world.walk_to_control_room(mode, _arrive_at_room)
	else:
		_open_room_panel(true)


func _arrive_at_room(skip := false) -> void:
	if not _control_room_pending or _room_destination == &"":
		return
	_world.enter_control_room(true, _room_destination, _entry_dir, _open_room_panel.bind(skip), skip)


func _open_room_panel(skip: bool) -> void:
	if not _control_room_pending:
		return
	_control_room_pending = false
	if _room_destination == &"controls":
		_controls.open()
	else:
		_settings.set_corridor_entry_dir(_entry_dir)
		_settings.open(skip)
	_sync_aux_focus()


func _cancel_control_room_walk() -> void:
	if _world != null:
		_world.cancel_walk_to_control_room()
	_restore_title_menu()


func _close_control_room() -> void:
	if _switching_control_room:
		return
	if _world == null:
		_restore_title_menu()
		return
	_room_destination = &""
	_control_room_pending = true
	_world.enter_control_room(false, &"", _entry_dir, _restore_title_menu)


func _restore_title_menu() -> void:
	_control_room_pending = false
	_room_destination = &""
	_menu.active = true
	_fade_title_menu(1.0)
	_set_title_chrome_visible(true)
	if _world != null:
		var board = _world.station()
		if board != null and is_instance_valid(board):
			board.set_focus(_station_kind_for(_menu.selected_id()))
	_refresh_footer_hint(_menu.selected_id())
	_sync_aux_focus()


func _leave_for(path: String) -> void:
	_play_forge_wipe(0, _change_from_title.bind(path, FADE_OUT))


func _change_from_title(path: String, duration: float) -> void:
	Director.fade_to(path, duration, _forge_wipe != null and _forge_wipe.visible)


func _set_title_chrome_visible(show_chrome: bool) -> void:
	_title_chrome_visible = show_chrome
	if _card_tween != null and _card_tween.is_valid():
		_card_tween.kill()
	var inscription := get_node_or_null("Inscription") as CanvasItem
	var footer_shade := get_node_or_null("FooterShade") as CanvasItem
	var credit_band := get_node_or_null("CreditBand") as CanvasItem
	for item: CanvasItem in [inscription, footer_shade, credit_band, _ui_sparks]:
		item.visible = show_chrome
	_journey.visible = show_chrome
	_journey.modulate.a = 0.0 if _dossier_open else 1.0
	_card.visible = show_chrome and _dossier_open
	_card.modulate.a = 1.0 if _dossier_open else 0.0
	_card.position.x = CARD_RECT.position.x
	_masthead_column.modulate.a = 1.0 if show_chrome else 0.0
	_station_label_host.visible = show_chrome and _world != null
	_update_notice.modulate.a = 1.0 if show_chrome else 0.0


func _on_control_room_scene_click(design_pos: Vector2) -> bool:
	# The terminal fills the viewport. Only the wall chart exposes room hotspots.
	if _world == null or _switching_control_room or not _world.is_in_control_room() \
			or not _controls.visible or not Rect2(_keyart.position, _keyart.size).has_point(design_pos):
		return false
	var hit := _world.hit_control_room(_design_to_world_transform() * design_pos)
	match hit:
		&"controls":
			_world.focus_control_room_station(&"controls")
		&"settings":
			_switch_to_settings_in_control_room()
		&"exit":
			_controls.close()
	return hit != &""


func _switch_to_controls_in_control_room() -> void:
	if _switching_control_room or not _settings.visible or _settings.is_closing():
		return
	_switching_control_room = true
	var keep_dir := _world.corridor_run_dir()
	_settings.close(true)
	_world.enter_control_room(true, &"controls", keep_dir)
	_controls.open()
	_switching_control_room = false
	_sync_aux_focus()


func _switch_to_settings_in_control_room() -> void:
	if _switching_control_room or not _controls.visible or _controls.is_closing():
		return
	_switching_control_room = true
	var keep_dir := _world.corridor_run_dir()
	_controls.close(true)
	_switching_control_room = false
	_entry_dir = keep_dir
	_room_destination = &"settings"
	_control_room_pending = true
	_arrive_at_room()


func _start_arena() -> bool:
	if arena_start.is_valid():
		return bool(arena_start.call())
	return MobaRunScript.start(_change_from_title)


func _scene_available(path: String) -> bool:
	if not ResourceLoader.exists(path, "PackedScene") or not ResourceLoader.load(path) is PackedScene:
		return false
	if GameContext.is_world_scene(path):
		return ResourceLoader.load(GameContext.PRESENTATION_PATH) is PackedScene
	return true


func _prepare_launch(path: String) -> bool:
	if not _scene_available(path):
		_restore_after_launch_failure(SCENE_FAILED_HINT)
		return false
	_begin_launch(path)
	return true


func _begin_launch(path: String) -> void:
	_launch_target = path
	_started = true
	_menu.active = false
	get_viewport().gui_release_focus()
	_fade_title_menu(0.0)
	_set_title_chrome_visible(false)
	_sync_aux_focus()


func _on_scene_load_failed(path: String) -> void:
	if _started and path == _launch_target:
		if path == MobaRunScript.SCENE:
			MobaRunScript.abandon()
		_restore_after_launch_failure(SCENE_FAILED_HINT)


func _restore_after_launch_failure(hint: String) -> void:
	_started = false
	_launch_target = ""
	if _forge_wipe != null:
		_forge_wipe.reset()
	if _wipe_caption_tween != null and _wipe_caption_tween.is_valid():
		_wipe_caption_tween.kill()
	if _wipe_caption != null:
		_wipe_caption.modulate.a = 0.0
	_restore_title_menu()
	Sfx.play(&"ui_denied")
	_set_footer_hint(LocaleCatalog.translate(hint))


## 「回看余烬」总结页：结局、已过的章数、继续旅程、重温序章 / 结局、模式入口、再入某一章。
## 有结局时菜单里的「继续」行（写作「回看余烬」）和旅程列的「回看余烬」按钮都打开它。
## 页面本身见 ember_recap.gd（OrnatePanel 卡片 + MenuList，与其他弹窗一致）。
func open_recap() -> void:
	if _started or _quitting or _recap == null or _modal_open():
		return
	if _intro_playing:
		_skip_intro()
	get_viewport().gui_release_focus()
	_menu.active = false
	# 总结页是一块半透明的玻璃卡：标题菜单若还亮着，它的文字会从卡片下面透出来。淡出菜单，
	# 只让场景的光透过去（关闭时再淡回来）。
	_fade_title_menu(0.0)
	_recap.open(_recap_info())
	_sync_aux_focus()


## 炉厅收光后由 Director 接住同一帧黑幕，再显出目的地。
func _play_forge_wipe(style: int, action: Callable, caption: String = "") -> void:
	if _forge_wipe == null or DisplayServer.get_name() == "headless":
		action.call()
		return
	# 熔铁幕推过来的一记铁锤重音（和画面同拍）。
	Sfx.play(&"hit_metal", 0.04, -6.0)
	if caption != "" and _wipe_caption != null:
		_wipe_caption.text = caption
		_wipe_caption.modulate.a = 0.0
		_wipe_caption_tween = create_tween()
		_wipe_caption_tween.tween_property(_wipe_caption, "modulate:a", 0.96, 0.26).set_delay(0.12)
	var hearth := Vector2(0.75, 0.66)
	if _world != null:
		hearth = _world_to_design(_world._mouth_center()) / Vector2(PresentationMetrics.UI_SIZE)
	_forge_wipe.play(style, 0.52, action, hearth)


func _fade_title_menu(alpha: float) -> void:
	if _menu == null:
		return
	if DisplayServer.get_name() == "headless":
		_menu.modulate.a = alpha
		if _lamp != null:
			_lamp.modulate.a = alpha
		if _menu_shade != null:
			_menu_shade.modulate.a = alpha
		return
	if _menu_fade != null and _menu_fade.is_valid():
		_menu_fade.kill()
	var tw := create_tween()
	_menu_fade = tw
	tw.set_parallel(true)
	tw.tween_property(_menu, "modulate:a", alpha, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _lamp != null:
		tw.tween_property(_lamp, "modulate:a", alpha, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _menu_shade != null:
		tw.tween_property(_menu_shade, "modulate:a", alpha, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 标题还没读档时，试炼解锁只在磁盘旗标里。内存空着不能把钟楼之后的存档显示成未解锁。
func _trial_ready() -> bool:
	if TrialCatalogScript.unlocked():
		return true
	if not SaveData.data.is_empty():
		return false
	var peek := TitleWorld.peek_save()
	return TrialCatalogScript.unlocked_from(peek["flags"], peek["ending"])


## 总结页要的数据。旗标取「内存 + 磁盘合并」的那份（标题刚启动时 SaveData.flags 还没读档，
## 直接读它会把已通关的章全算成 0）。
func _recap_info() -> Dictionary:
	var peek := TitleWorld.peek_save()
	var info := {
		"ending": SaveData.peek_ending(),
		"flags": peek.get("flags", PackedStringArray()),
		"has_save": bool(peek.get("has_save", false)),
		"trial_ready": _trial_ready(),
	}
	var progress: Dictionary = TitleWorld.build_state(peek).route
	if not progress.is_empty():
		info.route = progress
	return info


func _build_recap_page() -> void:
	_recap = RecapScript.new()
	_recap.layer = 4
	_recap.closed.connect(_close_recap)
	_recap.dismissed.connect(_close_recap)
	_recap.continue_requested.connect(_recap_continue)
	_recap.arena_requested.connect(_recap_arena)
	_recap.trial_requested.connect(_recap_trial)
	_recap.chapter_requested.connect(_reenter_chapter)
	add_child(_recap)


## 总结页关了（Esc / 返回 / 点卡片外）：菜单把输入拿回来，页脚说明也回到当前焦点行。
func _close_recap() -> void:
	if _menu != null and not _started and not _quitting:
		_menu.active = true
		_fade_title_menu(1.0)
		_refresh_footer_hint(_menu.selected_id())
	_sync_aux_focus()


## 总结页里的「继续旅程」：和菜单的「继续」行读同一份存档。
func _recap_continue() -> void:
	if _started or _quitting:
		return
	_recap.dismiss()
	_start(true)


func _recap_arena() -> void:
	if _started or _quitting:
		return
	_recap.dismiss()
	_on_chosen(ID_ARENA)


func _recap_trial() -> void:
	if _started or _quitting:
		return
	_recap.dismiss()
	_on_chosen(ID_TRIAL)


## 再入某章的落点：该章的入口出生点（出口门把人送进这一章时用的同一个点）。
static func chapter_entry_spawn(id: String) -> Vector2:
	return ChapterLayout.entry_spawn_of(id)


func _reenter_chapter(id: String) -> void:
	if _started or _quitting:
		return
	var path := String(GameContext.LEVELS.get(id, ""))
	if path == "" or not GameContext.is_world_scene(path):
		return
	_recap.dismiss()
	if not _prepare_launch(path):
		return
	var spawn := chapter_entry_spawn(id)
	if not SaveData.data.has("meta") or not SaveData.data["meta"] is Dictionary:
		SaveData.data["meta"] = {}
	(SaveData.data["meta"] as Dictionary)["scene"] = path
	if SaveData.data.has("player") and SaveData.data["player"] is Dictionary:
		(SaveData.data["player"] as Dictionary)["pos"] = spawn
	var room := MapScreen.default_entry_room(id)
	StageRoomMemory.clear_stage(id)
	StageRoomMemory.set_pending(id, room, "west")
	SaveData.set_stage_room(id, room, "west")
	SaveData.pending_spawn = spawn
	Sfx.play(&"gate")
	_confirm_effect()
	_leave_for(path)


## 测试 / 工具：总结页句柄与是否正开着。
func recap_page():
	return _recap


func recap_open() -> bool:
	return _recap != null and _recap.is_open()


## 确认入场：白热闪光 + 镜头朝骑士前推 + 在选中条上迸一簇火星 + 条身一道白热扫过。
## 随后调用方淡出换关。
func _confirm_effect() -> void:
	if _world != null:
		_world.enter_push(5.0, 0.55)
	if _menu != null:
		var items := _menu.items()
		var idx := _menu.item_ids().find(_menu.selected_id())
		if idx >= 0 and idx < items.size():
			var item := items[idx] as MenuItem
			if _lamp != null:
				_lamp.flare(1.4)
			if _ui_sparks != null:
				var at := _lamp.lantern_center() if _lamp != null else _local_rect(item).get_center()
				_ui_sparks.burst(at * 0.5, 14, 90.0)
			item.flash()


func _on_update_checked(status: StringName, _entry: Dictionary) -> void:
	if status != &"available":
		return
	if _update_notice == null or not is_instance_valid(_update_notice):
		return
	_update_notice.visible = true


## 版本提示不进菜单（模式组固定，不会被动态行撑出屏幕）：页脚上方一个小按钮。
func _open_update_prompt() -> void:
	if not _title_menu_available():
		return
	if _intro_playing:
		_skip_intro()
	get_viewport().gui_release_focus()
	_menu.active = false
	if _update_prompt != null:
		_update_prompt.open(UpdateService.entry())
	_sync_aux_focus()


# --------------------------------------------------------------------- quit -----

## 离开锈墓的退场：菜单条逐格熄灭、吊灯一盏盏灭掉、整个炉厅暗下去，只剩巨剑的剪影；
## 然后浮出一句"余烬熄灭"再退出进程。任何输入都能立刻跳到退出。
func _quit_sequence() -> void:
	if _quitting or _started:
		return
	# 开屏中途离开：先把入场动画抹平，否则逐格熄灭会和淡入的 tween 抢属性。
	if _intro_playing:
		_skip_intro()
	_quitting = true
	if _menu_fade != null and _menu_fade.is_valid():
		_menu_fade.kill()
	# 宽限：选中「离开锈墓」的那一次按下，以及同一次输入的 release，都不能一把跳完整段退场。
	_quit_guard_until = _time + quit_skip_grace
	_menu.active = false
	_sync_aux_focus()
	_dossier_pinned = false
	if _dossier_open:
		_set_dossier_open(false)
	Sfx.play(&"ui_back")
	# 先关阀：手轮拧死、炉压灯灭、法兰口泄汽，然后才是吊灯一盏盏灭。
	if _world != null:
		var board = _world.station()
		if board != null and is_instance_valid(board):
			board.engage()
	# 音乐先让路，给铁门声留出空间。
	Music.duck(-10.0, 1.6)
	var dark_at := 0.9
	if _world != null:
		dark_at = _world.quit_out(0.2)
	_quit_tween = create_tween()
	_quit_tween.set_parallel(true)

	# 一格格熄灭：从"点燃余烬"一路烧到"离开锈墓"。
	var row := 0
	for child in _menu.get_children():
		var control := child as Control
		if control == null:
			continue
		_quit_tween.tween_property(control, "modulate:a", 0.0, QUIT_RAIL_FADE) \
				.set_delay(QUIT_ROW_STAGGER * row) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		row += 1

	# 字标、旅程列、墓志、页脚一起暗下去：TitleScreen 的直系画布子节点里，
	# 黑幕和菜单自己另有安排；活景留着（巨剑剪影还要在里面亮着）。
	for child in get_children():
		if not (child is CanvasItem) or child == _fade or child == _menu:
			continue
		if _world != null and (child == _keyart or child == _world_style_post):
			continue
		_quit_tween.tween_property(child, "modulate:a", 0.0, QUIT_SCENE_FADE) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# 铁门落下的闷响：进关用 gate，离开锈墓也用 gate，一来一去。
	_quit_tween.tween_callback(func() -> void: Sfx.play(&"gate", 0.0, -6.0)).set_delay(dark_at * 0.85)
	# 最后浮出一句墓志。
	_quit_tween.tween_property(_quit_caption, "modulate:a", 1.0, QUIT_CAPTION_FADE) \
			.set_delay(dark_at + 0.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_quit_tween.chain().tween_interval(QUIT_HOLD)
	# 先把这句墓志本身烧掉（噪波边缘白热 → 焦黑 → 散尽），再让熔铁幕收走画面。
	if _quit_burn != null:
		_quit_tween.chain().tween_method(func(v: float) -> void:
			_quit_burn.set_shader_parameter("progress", v), 0.0, 1.0, QUIT_BURN_SEC) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_quit_tween.chain().tween_interval(0.12)
	_quit_tween.chain().tween_callback(func() -> void: _play_forge_wipe(1, _finish_quit))


## 收尾：把黑幕补满（跳过时不留下半透明的中间帧），然后退出。
## quit_on_finish 是给 headless 测试留的开关，正常游戏永远是 true。
func _finish_quit() -> void:
	if _quit_done:
		return
	_quit_done = true
	if _quit_tween != null and _quit_tween.is_valid():
		_quit_tween.kill()
	_fade.color.a = 1.0
	if not quit_on_finish:
		return
	var tree := get_tree()
	await GameContext.drain_audio(tree)
	tree.quit()


func is_quitting() -> bool:
	return _quitting


func quit_finished() -> bool:
	return _quit_done


## 覆盖存档确认框：取消在上、默认选中；确认覆盖才真的清档开局。
func _build_confirm() -> void:
	_confirm = CanvasLayer.new()
	_confirm.name = "OverwriteConfirm"
	_confirm.layer = 7
	_confirm.visible = false
	add_child(_confirm)
	PresentationMetrics.bind_layer(_confirm)
	_confirm_shell = Modal.build(_confirm, {
		"object": ObjectKit.Kind.LETTER,
		"title": "覆 盖 存 档 ？",
		"kicker": "重 燃 之 前",
		"size": Vector2(640.0, 420.0),
		"hint": "启程时才会替换现有进度",
		"back": "Esc 折回信笺",
	})
	var column := VBoxContainer.new()
	column.name = "LetterContent"
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	(_confirm_shell["body"] as Control).add_child(column)
	var body_label := UiKit.label("现有进度会被清除，从头点燃。", &"DimLabel",
			HORIZONTAL_ALIGNMENT_CENTER)
	body_label.name = "ConfirmBody"
	column.add_child(body_label)
	_confirm_menu = MenuList.new()
	_confirm_menu.name = "ConfirmMenu"
	_confirm_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm_menu.add_theme_constant_override("separation", 12)
	_confirm_menu.active = false
	_confirm_menu.ink_style = true
	column.add_child(_confirm_menu)
	# 取消是默认项、也是安全出口，用燕尾板；清档是不可逆动作，只留四只角标。
	_confirm_menu.compact(_confirm_menu.add_item(
			ID_KEEP, "取 消", false, MenuItem.Kind.SECONDARY))
	_confirm_overwrite_item = _confirm_menu.add_item(
			ID_OVERWRITE, "确 认 覆 盖", false, MenuItem.Kind.GHOST)
	_confirm_menu.compact(_confirm_overwrite_item)
	# 确认覆盖永远比「取消」低一档：压暗 0.85，被键盘选中也不额外提亮。
	_confirm_overwrite_item.tint = Color(0.85, 0.85, 0.85, 1.0)
	_confirm_menu.chosen.connect(_on_confirm_chosen)
	# 暗色信笺以余烬金标出标题，正文与操作提示使用象牙白。
	var root := _confirm_shell["root"] as Control
	_ink_letter_label(root.find_child("Kicker", true, false) as Label)
	_ink_letter_label(root.find_child("Title", true, false) as Label, LETTER_RUST)
	_ink_letter_label(body_label)
	_ink_letter_label(_confirm_shell.get("hint") as Label)
	_ink_letter_label(_confirm_shell.get("back") as Label)
	# 画出来的蜡封同时也是真正的操作目标：外观由 LetterDressing 画，按钮只负责接输入。
	_confirm_seal_button = Button.new()
	_confirm_seal_button.name = "SealButton"
	_confirm_seal_button.tooltip_text = SEAL_HOLD_LABEL
	_confirm_seal_button.focus_mode = Control.FOCUS_ALL
	_confirm_seal_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# 信笺主题的按钮样式有 64+28 的内容边距。进树时会把点按区撑到 92px 宽，
	# 比 36px 蜡封大一圈。空样式盖掉主题后，再把尺寸锁回 48，否则宽度不会缩回去。
	for state in ["normal", "hover", "pressed", "disabled"]:
		_confirm_seal_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus_ring := StyleBoxFlat.new()
	focus_ring.bg_color = Color.TRANSPARENT
	focus_ring.border_color = UiKit.EMBER
	focus_ring.set_border_width_all(2)
	focus_ring.set_content_margin_all(0.0)
	focus_ring.set_corner_radius_all(12)
	_confirm_seal_button.add_theme_stylebox_override("focus", focus_ring)
	_lock_confirm_seal_button_size()
	root.add_child(_confirm_seal_button)
	_lock_confirm_seal_button_size()
	# 按住 0.45s 才生效：按下开始填圈，松手（没满）取消；键盘改走 _on_confirm_chosen 两步确认。
	_confirm_seal_button.button_down.connect(_begin_seal_hold)
	_confirm_seal_button.button_up.connect(_end_seal_hold)
	var gauge := SealHoldGauge.new()
	gauge.set_anchors_preset(Control.PRESET_FULL_RECT)
	gauge.visible = false
	_confirm_seal_button.add_child(gauge)
	_confirm_seal_gauge = gauge
	# 蜡封上方的可见操作说明（12px 墨色）：告诉玩家这里是"按住"而不是点一下。
	_confirm_seal_hint = UiKit.label(SEAL_HOLD_LABEL, &"FootnoteLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_confirm_seal_hint.name = "SealHint"
	_confirm_seal_hint.add_theme_font_size_override("font_size", 12)
	_confirm_seal_hint.add_theme_color_override("font_color", LETTER_INK)
	_confirm_seal_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_seal_hint.size = Vector2(240.0, 16.0)
	root.add_child(_confirm_seal_hint)
	(_confirm_shell["card"] as Control).item_rect_changed.connect(_place_confirm_seal_button)
	_place_confirm_seal_button.call_deferred()


## 暗色信笺上的高对比文字。
func _ink_letter_label(label: Label, color: Color = LETTER_INK) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	label.add_theme_constant_override("outline_size", 0)


func _lock_confirm_seal_button_size() -> void:
	if _confirm_seal_button == null:
		return
	_confirm_seal_button.custom_minimum_size = Vector2(48.0, 48.0)
	_confirm_seal_button.size = Vector2(48.0, 48.0)


func _place_confirm_seal_button() -> void:
	if _confirm_seal_button == null:
		return
	var seal: Node2D = _confirm_shell["dressing"]
	if seal == null:
		return
	var center: Vector2 = seal.call("seal_center")
	_lock_confirm_seal_button_size()
	_confirm_seal_button.position = center - _confirm_seal_button.size * 0.5
	if _confirm_seal_hint != null:
		_confirm_seal_hint.position = Vector2(
				center.x - _confirm_seal_hint.size.x * 0.5,
				_confirm_seal_button.position.y - _confirm_seal_hint.size.y - 6.0)


func open_confirm() -> void:
	var other_modal: bool = _control_room_pending or _switching_control_room \
			or (_settings != null and _settings.visible) \
			or (_controls != null and _controls.visible) \
			or (_recap != null and _recap.is_open()) \
			or (_char_select != null and _char_select.is_open()) \
			or (confirm_open() and not _confirm_closing) \
			or (_update_prompt != null and _update_prompt.is_open()) \
			or (_credits != null and _credits.is_open())
	if _started or _quitting or _confirm_sealing or other_modal:
		return
	_confirm_action_serial += 1
	_confirm_closing = false
	_cancel_seal_hold()
	_menu.active = false
	get_viewport().gui_release_focus()
	_confirm.visible = true
	_confirm_menu.active = true
	_confirm_seal_button.disabled = false
	_confirm_menu.select(0, false)
	(_confirm_shell["play_intro"] as Callable).call()
	_place_confirm_seal_button()
	_sync_aux_focus()


func close_confirm() -> void:
	if _confirm_sealing or _confirm_closing or not _confirm.visible:
		return
	_confirm_closing = true
	_confirm_action_serial += 1
	var serial := _confirm_action_serial
	_confirm_menu.active = false
	_confirm_seal_button.disabled = true
	_cancel_seal_hold()
	(_confirm_shell["play_outro"] as Callable).call(func() -> void:
		if serial != _confirm_action_serial or not _confirm_closing:
			return
		_confirm_closing = false
		_confirm.visible = false
		_menu.active = not _started and not _quitting
		_refresh_footer_hint(_menu.selected_id())
		_sync_aux_focus())


func confirm_open() -> bool:
	return _confirm != null and _confirm.visible


func _on_confirm_chosen(id: StringName) -> void:
	if _started or _quitting or _confirm_sealing or _confirm_closing or not confirm_open():
		return
	if id == ID_OVERWRITE:
		_press_confirm_seal()
	else:
		close_confirm()


## 按下蜡封：开始累计按住时长（不立即确认）。
func _begin_seal_hold() -> void:
	if _started or _quitting or _confirm_sealing or _confirm_closing or not confirm_open():
		return
	_confirm_hold_active = true
	_confirm_hold_t = 0.0
	if _confirm_seal_gauge != null:
		_confirm_seal_gauge.progress = 0.0
		_confirm_seal_gauge.visible = true


## 松开蜡封：没按满就取消（不弹选人、不覆盖），按满了由 _update_seal_hold 结算。
func _end_seal_hold() -> void:
	_cancel_seal_hold()


func _cancel_seal_hold() -> void:
	_confirm_hold_active = false
	_confirm_hold_t = 0.0
	if _confirm_seal_gauge != null:
		_confirm_seal_gauge.progress = 0.0
		_confirm_seal_gauge.visible = false


## 按住进度：满了才走一次真正的压蜡（_press_confirm_seal）。释放前松手在 _end_seal_hold 里取消。
func _update_seal_hold(delta: float) -> void:
	if not _confirm_hold_active:
		return
	if not confirm_open() or _confirm_sealing or _confirm_closing:
		_cancel_seal_hold()
		return
	_confirm_hold_t += delta
	if _confirm_seal_gauge != null:
		_confirm_seal_gauge.progress = _confirm_hold_t / SEAL_HOLD_TIME
	if _confirm_hold_t >= SEAL_HOLD_TIME:
		_cancel_seal_hold()
		_press_confirm_seal()


## 按住火漆的当前进度 0..1（测试读）。
func seal_hold_progress() -> float:
	return clampf(_confirm_hold_t / SEAL_HOLD_TIME, 0.0, 1.0) if _confirm_hold_active else 0.0


func _press_confirm_seal(force_tween: bool = false) -> Tween:
	if _started or _quitting or _confirm_sealing or _confirm_closing or not confirm_open():
		return null
	_cancel_seal_hold()
	_confirm_menu.active = false
	_confirm_seal_button.disabled = true
	_confirm_sealing = true
	_confirm_action_serial += 1
	var serial := _confirm_action_serial
	# Finish arrival before the actual wax press. Appearance stays in the same
	# save transaction as identity/gear later, only after character embark.
	(_confirm_shell["finish_instantly"] as Callable).call()
	var seal := _confirm_shell["dressing"] as Node2D
	if DisplayServer.get_name() == "headless" and not force_tween:
		_finish_seal(serial)
		return null
	var tw := _confirm.create_tween()
	_confirm_seal_tween = tw
	tw.tween_property(seal, "press", 1.0, 0.07)
	# Reduced flash suppresses heat, while the tactile press still plays.
	tw.tween_property(seal, "heat", Settings.flash_scale, 0.06)
	tw.tween_property(seal, "heat", 0.0, 0.09)
	tw.parallel().tween_property(seal, "press", 0.6, 0.09)
	tw.tween_callback(_finish_seal.bind(serial))
	return tw


func _finish_seal(serial: int = -1) -> void:
	if not _confirm_sealing or (serial >= 0 and serial != _confirm_action_serial):
		return
	_confirm_seal_tween = null
	_confirm_sealing = false
	_confirm.visible = false
	# 覆盖确认之后也直接启程：没有第二个角色可选。
	_embark_single_character()


func _build_character_select() -> void:
	var packed: PackedScene = load("res://scenes/ui/CharacterSelectScreen.tscn")
	if packed != null:
		_char_select = packed.instantiate() as CharacterSelectScreen
	if _char_select == null:
		_char_select = CharacterSelectScreen.new()
	_char_select.layer = 8
	_char_select.cancelled.connect(_on_char_select_cancelled)
	_char_select.embark_requested.connect(_on_char_select_embark)
	add_child(_char_select)


func _on_char_select_cancelled() -> void:
	if _started or _quitting:
		return
	_char_select.close()
	_menu.active = true
	_sync_aux_focus()


## 唯一角色：不再打开选人界面，直接用默认出身与配装启程。
const SINGLE_ORIGIN := &"ember_vanguard"

func _embark_single_character() -> void:
	var loadout: Dictionary = {}
	if _char_select != null:
		loadout = _char_select.get_selected_loadout()
	if loadout.is_empty():
		loadout = {
			"weapon": &"broken_sword", "armor": &"broken_armor",
			"trinket": OriginCatalog.ALLOWED_TRINKETS[0],
			"skin": SkinCatalog.default_for_origin(SINGLE_ORIGIN), "rune": &"",
		}
	_embark_new_game(SINGLE_ORIGIN, loadout)


func _on_char_select_embark(origin_id: StringName, loadout: Dictionary) -> void:
	_embark_new_game(origin_id, loadout)


func _embark_new_game(origin_id: StringName, loadout: Dictionary) -> void:
	if _started or _quitting:
		return
	if not _scene_available(LEVEL_PATH):
		_restore_after_launch_failure(SCENE_FAILED_HINT)
		return
	if not _initialize_new_game(origin_id, loadout):
		if _char_select != null and _char_select.is_open():
			var hint := _char_select._shell.get("hint") as Label
			if hint != null:
				hint.text = SAVE_FAILED_HINT
		else:
			_restore_after_launch_failure(SAVE_FAILED_HINT)
		return
	if _char_select != null and _char_select.is_open():
		_char_select.close()
	_begin_launch(LEVEL_PATH)
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	Sfx.play(&"gate")
	_confirm_effect()
	_leave_for(LEVEL_PATH)


## 保存成功才交接场景；测试可注入拒绝写入，实际失败也保留原有存档。
func _initialize_new_game(origin_id: StringName, loadout: Dictionary) -> bool:
	return SaveData.init_new_game(origin_id, loadout)


func character_select_screen() -> CharacterSelectScreen:
	return _char_select


func _archive_shortcut(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and key.keycode == KEY_TAB
	if event is InputEventJoypadButton:
		var pad := event as InputEventJoypadButton
		return pad.pressed and pad.button_index == JOY_BUTTON_Y
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _quitting:
		# 退场不该被动画拖住：宽限期过后，任意"按下"直接收尾。只认 pressed ——
		# 选择离开的那次输入自己的 release 不能把整段退场跳掉（宽限期也兜住这一点）。
		if _time < _quit_guard_until:
			get_viewport().set_input_as_handled()
			return
		var pressed := false
		if event is InputEventKey:
			pressed = (event as InputEventKey).pressed and not (event as InputEventKey).echo
		elif event is InputEventMouseButton or event is InputEventJoypadButton:
			pressed = event.is_pressed()
		if pressed:
			_finish_quit()
			get_viewport().set_input_as_handled()
		return
	if confirm_open() and event.is_action_pressed("ui_cancel"):
		close_confirm()
		get_viewport().set_input_as_handled()


func _start(continue_game: bool) -> void:
	if _started or _quitting:
		return
	var target := LEVEL_PATH
	if continue_game:
		# 读档失败：不能假装开始（会 fade 进一个空场景，甚至把档删了）。
		# 菜单留在原地、保留原文件，页脚说清楚，玩家可以改点「点燃余烬」。
		if not SaveData.load_game(true):
			_restore_after_launch_failure(LOAD_FAILED_HINT)
			return
		target = SaveData.saved_scene(LEVEL_PATH)
	if not _prepare_launch(target):
		return
	if not continue_game:
		SaveData.delete_save()
	# 炉厅记下这一次「点燃」（自动化 headless 会话不记，见 EmberSigils）。
	if target != GameContext.WORLD_PATH:
		EmberSigils.record_visit("continue" if continue_game else "new",
				String(_look.get("chapter_id", "")) if continue_game else "stage01")
	# 标题进关不沿用上一局死亡排队：继续走存档坐标，新开清档。
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	Sfx.play(&"gate")
	_confirm_effect()
	_leave_for(target)


func _notification(what: int) -> void:
	# 活景只在标题可见时渲染：被盖住 / 隐藏时不再烧 GPU。
	if what == NOTIFICATION_VISIBILITY_CHANGED and _world_viewport != null:
		_world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS \
				if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


## 暴露给测试 / 工具的只读句柄。
func world() -> TitleWorld:
	return _world


func look() -> Dictionary:
	return _look


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_title_setting_changed):
		Settings.changed.disconnect(_on_title_setting_changed)
	if UpdateService.checked.is_connected(_on_update_checked):
		UpdateService.checked.disconnect(_on_update_checked)
	var tree := get_tree()
	if tree != null and tree.root.size_changed.is_connected(_update_smooth_scale):
		tree.root.size_changed.disconnect(_update_smooth_scale)
	if Sfx.has_method(&"set_title_bed"):
		Sfx.call(&"set_title_bed", false)
	WorldClock.release_menu()
