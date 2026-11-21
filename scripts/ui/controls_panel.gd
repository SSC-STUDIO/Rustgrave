class_name ControlsPanel
extends CanvasLayer
## 操作说明：四段键位各印在一张钉住的旧纸上，按 2×2 摊开。
## 右边是一排键帽（KeyCapPanel）。标题屏与暂停菜单共用，也是原先挤在 HUD 右上角那行操作提示的新家。
##
## 键名全部取自 Settings（经 KeyLabels），玩家在设置里改键后这里自动跟随：
## 每次 open() 和每次 Settings 发出 &"keys" 变更时重写键帽。
##
## 之所以是 CanvasLayer 而不是 Control：这个面板生成时就是隐藏的，而隐藏的
## Control 不会被排版（子节点的锚点算在 0x0 的父矩形上，面板会缩在左上角）。
## CanvasLayer 下的 Control 以视口为父矩形，隐藏期间也能正确排版。
## 调用方负责设置 layer（要盖在自己那层之上）。

signal closed

const Ornaments := preload("res://scripts/ui/ui_ornament.gd")
const Modal := preload("res://scripts/ui/ui_modal.gd")
const ObjectKit := preload("res://scripts/ui/ui_object.gd")
const SettingsUi := preload("res://scripts/ui/settings_screen.gd")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const INK := Color("#30251D")
const FADED_INK := Color("#65513E")
## 压暗到 0.76：这一层通常盖在暂停菜单上，底下的卡片要压到看不出字来，玻璃卡才不会透出串行。
const VEIL := 0.76
const CARD_GAP_H := 16
const CARD_GAP_V := 4
## The baked paper has 10–16px of transparent/deckled contour. Forty design
## pixels leave at least 12 physical pixels inside the paper at 960x540.
const PAPER_CONTENT_INSET := 40.0
const CONTROL_ROOM_DOCK_POS := Vector2(486.0, 50.0)
const CONTROL_ROOM_DOCK_SIZE := Vector2(784.0, 650.0)

## 键位表：[键位模板, 说明]。{action} 在显示时换成当前绑定；{attack2} 是挥砍的备用键
## （K，Settings 不改它），移动行的箭头同理由 KeyLabels.extra_keys 补在后面。
## 固定的键（Tab、Esc、鼠标）直接写字。
const ROWS: Array[Array] = [
	["{move_left} / {move_right}", "移动 · 沉重惯性"],
	["{jump}", "跳跃 · 落地可再跳"],
	["{dash}", "冲刺 · 无敌帧"],
	["{hookshot}", "钩锁 · 先镶钩锁核"],
	["{attack} / 鼠标左键", "挥砍 · 判定帧弹反"],
	["{attack2} / 鼠标右键", "同为挥砍 · 末段/收刀接三连"],
	["{skill_1} / {skill_2}", "技能 1 / 2 · 冷却后放"],
	["{interact}", "交互 · 废料/插座/祠"],
	["{socket_1} / {socket_2}", "镶核 · 剑插座 1 / 2"],
	["按住 Tab", "目标 · 天气 · 剑核"],
	["Esc", "暂停 / 返回"],
	["触控板", "左移 · 右斩跳冲互 · 上钩/1/2/暂停"],
]
## 分组：{起始行, 组名}。12 行摊成移动 / 战斗 / 交互与剑核 / 系统四张卡（2×2），
## 行序就是这个分组顺序，key_text(index) 仍按行号取。
const GROUPS: Array[Dictionary] = [
	{"start": 0, "count": 4, "title": "移 动", "blurb": "重剑压身，每一步都带着惯性。"},
	{"start": 4, "count": 3, "title": "战 斗", "blurb": "判定帧里抬刃，能把刀锋送回去。"},
	{"start": 7, "count": 2, "title": "交 互 · 剑 核", "blurb": "炉厅的东西，得用手去碰。"},
	{"start": 9, "count": 3, "title": "系 统", "blurb": "Tab 是这块炉厅的仪表盘。"},
]

var _root: Control
var _shell: Dictionary = {}
var _closing := false  ## 退场动画进行中：防连按 Esc 起两条 tween
var _dock_tween: Tween
var _scroll: ScrollContainer
## 每行键帽列（HBox）：refresh() 时按当前绑定重排。下标 = ROWS 的行号。
var _chip_boxes: Array[HBoxContainer] = []
var _notes: Array[Control] = []
var _note_tweens: Array[Tween] = []
var _note_open_token := 0
var _control_room_mode := false
var _open_settings_cb: Callable = Callable()
var _on_scene_click_cb: Callable = Callable()
var _switch_settings_btn: Button
var _board_frame: Control
var _header_cue: Control


## 控制室铆接铁艺挂图架：仅在标题屏桥头控制室模式下显影，把四张旧纸操典架进铸铁图板与鹅颈灯架里。
class ControlRoomBoardFrame:
	extends Control

	var target_card: Control
	var docked := false

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw_lamp_assembly(top_bar: Rect2, lx_positions: Array, cone_bottom_y: float) -> void:
		SettingsUi._draw_cr_plate(self, "cr_rack_unit.png", top_bar, 4.0)
		var pulse := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.0024)
		var glow := FxParticles.soft_glow()
		for raw_lx in lx_positions:
			var lx := float(raw_lx)
			# Dropper neck down from ceiling bar into hood
			draw_rect(Rect2(lx - 4.0, top_bar.end.y, 8.0, 5.0), Color("#3A2A1E"))
			var hood := Rect2(lx - 24.0, top_bar.end.y + 4.0, 48.0, 11.0)
			SettingsUi._draw_cr_plate(self, "cr_brass_plaque.png", hood, 4.0, Color("#C49D6A"))
			draw_rect(Rect2(lx - 15.0, hood.end.y - 2.0, 30.0, 3.5), Color(1.0, 0.78, 0.38, 0.96 * pulse))
			if glow != null:
				draw_texture_rect(
					glow,
					Rect2(lx - 96.0, hood.end.y - 16.0, 192.0, 116.0),
					false,
					Color(1.0, 0.72, 0.32, 0.22 * pulse)
				)
			var cone := PackedVector2Array([
				Vector2(lx - 16.0, hood.end.y + 1.0),
				Vector2(lx + 16.0, hood.end.y + 1.0),
				Vector2(lx + 136.0, cone_bottom_y),
				Vector2(lx - 136.0, cone_bottom_y),
			])
			draw_colored_polygon(cone, Color(1.0, 0.74, 0.34, 0.045 * pulse))

	func _draw_conduit_box(pipe_start_x: float, jbox: Rect2, pipe_y: float, ember_first: bool) -> void:
		var pipe_w := jbox.position.x - pipe_start_x + 3.0
		if pipe_w > 2.0:
			draw_rect(Rect2(pipe_start_x, pipe_y - 4.0, pipe_w, 8.0), Color("#1C1414"))
			draw_line(Vector2(pipe_start_x, pipe_y - 2.5), Vector2(pipe_start_x + pipe_w, pipe_y - 2.5), Color("#9C6E3B", 0.72), 2.0)
			draw_line(Vector2(pipe_start_x, pipe_y + 2.5), Vector2(pipe_start_x + pipe_w, pipe_y + 2.5), Color("#0A0809", 0.88), 2.0)
			# Brass pipe coupling collar near junction box
			var collar_x := jbox.position.x - 8.0
			if collar_x > pipe_start_x + 4.0:
				draw_rect(Rect2(collar_x, pipe_y - 6.0, 6.0, 12.0), Color("#6B4B2A"))
				draw_rect(Rect2(collar_x + 1.0, pipe_y - 5.0, 2.0, 10.0), Color("#C28A48"))
		SettingsUi._draw_cr_plate(self, "cr_rack_unit_lit.png", jbox, 5.0)
		var top_col := Color("#FF9B3E") if ember_first else Color("#68E870")
		var bot_col := Color("#68E870") if ember_first else Color("#FF9B3E")
		var cx := jbox.position.x + jbox.size.x * 0.5
		SettingsUi._draw_glow_orb(self, Vector2(cx, jbox.position.y + jbox.size.y * 0.32), 11.0, 3.2, top_col, 0.50)
		SettingsUi._draw_glow_orb(self, Vector2(cx, jbox.position.y + jbox.size.y * 0.68), 11.0, 3.2, bot_col, 0.50)

	func _draw() -> void:
		if target_card == null or not is_instance_valid(target_card):
			return
		var r := Rect2(target_card.position, target_card.size)
		var vp_size := get_viewport_rect().size
		if docked:
			# 贴墙隔断架构：以 4x HD 做旧铁板、铆钉立柱与鹅颈灯把右墙彻底改造成控制室挂图舱
			var pilaster_x := r.position.x - 16.0
			var wall_w := vp_size.x - pilaster_x
			draw_rect(Rect2(pilaster_x, 0.0, wall_w, vp_size.y), Color(0.042, 0.033, 0.032, 0.96))
			SettingsUi._draw_cr_plate(self, "cr_bay.png", Rect2(pilaster_x + 16.0, 0.0, wall_w - 16.0, r.position.y), 6.0, Color(0.68, 0.65, 0.65, 0.92))
			SettingsUi._draw_cr_plate(self, "cr_bay.png", Rect2(pilaster_x + 16.0, r.end.y, wall_w - 16.0, maxf(0.0, vp_size.y - r.end.y)), 6.0, Color(0.68, 0.65, 0.65, 0.95))
			SettingsUi._draw_cr_plate(self, "cr_rack_unit.png", Rect2(pilaster_x + 16.0, r.position.y - 8.0, wall_w - 16.0, 8.0), 3.0)
			SettingsUi._draw_cr_plate(self, "cr_rack_unit.png", Rect2(pilaster_x + 16.0, r.end.y, wall_w - 16.0, 8.0), 3.0)
			# Full-height riveted iron pilaster
			SettingsUi._draw_cr_plate(self, "cr_rack_unit.png", Rect2(pilaster_x, 0.0, 16.0, vp_size.y), 4.0)
			for ry in range(22, int(vp_size.y) - 16, 56):
				draw_circle(Vector2(pilaster_x + 8.0, float(ry)), 2.5, Color("#241913"))
				draw_circle(Vector2(pilaster_x + 7.5, float(ry) - 0.5), 1.4, Color("#A87A42"))
			# Overhead gooseneck lamps centered cleanly in ceiling bay (y=8..28) above board
			var top_bar := Rect2(r.position.x + 64.0, 8.0, r.size.x - 128.0, 9.0)
			_draw_lamp_assembly(top_bar, [r.position.x + r.size.x * 0.28, r.position.x + r.size.x * 0.72], r.position.y + 180.0)
			# Twin conduit junction boxes aligned to control room pipes (y=292 & 496)
			for j in 2:
				var pipe_y := 292.0 if j == 0 else 496.0
				var jbox := Rect2(pilaster_x - 6.0, pipe_y - 18.0, 24.0, 36.0)
				_draw_conduit_box(pilaster_x - 38.0, jbox, pipe_y, j == 0)
			return
		# Standalone heavy drafting easel frame around the modal card
		var frame := r.grow(10.0)
		SettingsUi._draw_cr_plate(self, "cr_chassis.png", frame, 12.0, Color(0.92, 0.90, 0.90, 0.96))
		var corner_sz := Vector2(20.0, 20.0)
		for corner in [
			frame.position,
			Vector2(frame.end.x - corner_sz.x, frame.position.y),
			Vector2(frame.position.x, frame.end.y - corner_sz.y),
			frame.end - corner_sz,
		]:
			SettingsUi._draw_cr_plate(self, "cr_brass_plaque.png", Rect2(corner, corner_sz), 4.0, Color("#B48C5E"))
			draw_circle(corner + corner_sz * 0.5, 2.2, Color("#281C13"))
		var bar_y := maxf(2.0, frame.position.y - 20.0)
		var standalone_bar := Rect2(frame.position.x + 36.0, bar_y, frame.size.x - 72.0, 9.0)
		_draw_lamp_assembly(standalone_bar, [r.position.x + r.size.x * 0.28, r.position.x + r.size.x * 0.72], r.position.y + 200.0)
		var sp_y := r.position.y + r.size.y * 0.62
		var sjbox := Rect2(maxf(2.0, frame.position.x - 24.0), sp_y - 20.0, 24.0, 44.0)
		_draw_conduit_box(0.0, sjbox, sp_y, true)
		if frame.position.x >= 44.0:
			var shelf := Rect2(2.0, sjbox.position.y - 38.0, sjbox.position.x - 6.0, 30.0)
			if shelf.size.x >= 28.0:
				SettingsUi._draw_cr_plate(self, "cr_diorama_frame.png", shelf, 4.0)
				draw_rect(Rect2(shelf.position + Vector2(4.0, 5.0), Vector2(14.0, 11.0)), Color("#0B2012"))
				draw_line(shelf.position + Vector2(6.0, 9.0), shelf.position + Vector2(16.0, 9.0), Color("#6AE876", 0.9), 1.5)
				var kx := shelf.end.x - 9.0
				var ky := shelf.end.y - 3.0
				draw_rect(Rect2(kx - 4.0, ky - 11.0, 8.0, 11.0), Color("#261B1A"))
				draw_rect(Rect2(kx - 3.0, ky - 16.0, 6.0, 6.0), Color("#3A2B26"))
				SettingsUi._draw_glow_orb(self, Vector2(kx - 1.0, ky - 13.0), 4.0, 1.3, Color("#FFB048"), 0.75)


## 标题栏右侧的控制室同厅指示牌（零高度占用，不挤压四张操典旧纸）
class ControlRoomHeaderCue:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()
		set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		offset_left = -224.0
		offset_right = -4.0
		offset_top = -14.0
		offset_bottom = 14.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		SettingsUi._draw_cr_plate(self, "cr_rack_unit_lit.png", r, 5.0)
		# 左侧微型古董 CRT + 骑士立影
		draw_rect(Rect2(8.0, 6.0, 15.0, 14.0), Color("#2B1F19"))
		draw_rect(Rect2(8.0, 6.0, 15.0, 14.0), Color("#9E743E", 0.75), false, 1.0)
		draw_rect(Rect2(10.0, 8.0, 11.0, 9.0), Color("#0C2012"))
		draw_line(Vector2(11.0, 12.5), Vector2(19.0, 12.5), Color("#6EE878"), 1.5)
		draw_rect(Rect2(26.0, 13.0, 6.0, 9.0), Color("#3E2924"))
		draw_rect(Rect2(27.0, 8.0, 5.0, 5.0), Color("#584136"))
		SettingsUi._draw_glow_orb(self, Vector2(29.0, 10.0), 5.0, 1.4, Color("#FFB048"), 0.75)
		var font := get_theme_font(&"font", &"Label")
		if font != null:
			draw_string(font, Vector2(37.0, 18.5), "Settings terminal" if LocaleCatalog.is_english() else "设置终端",
					HORIZONTAL_ALIGNMENT_LEFT, int(size.x - 44.0), 11, Color("#F6DFAD"))


## A real brass pin sits through the baked hole, above each independently moving
## sheet. Keep it outside the content container so it never consumes text space.
class PaperPin extends Node2D:
	var paper: PanelContainer
	func bind_sheet(sheet: PanelContainer) -> void:
		paper = sheet
		sheet.item_rect_changed.connect(queue_redraw)
	func pin_center() -> Vector2:
		if not is_instance_valid(paper):
			return Vector2.ZERO
		var style := paper.get_theme_stylebox("panel") as StyleBoxTexture
		if style == null or style.texture == null:
			return Vector2(paper.size.x * 0.5, 20.0).snapped(Vector2(2, 2))
		# Source hole is (204,20) on paper.png. Match its 9-slice transform;
		# the pin stays in the hole when a sheet is laid out wider or narrower.
		var left := style.texture_margin_left
		var right := style.texture_margin_right
		var source_span := style.texture.get_width() - left - right
		var x := left + (204.0 - left) * (paper.size.x - left - right) / maxf(source_span, 1.0)
		return Vector2(x, 20.0).snapped(Vector2(2, 2))
	func _draw() -> void:
		if not is_instance_valid(paper):
			return
		var p := pin_center()
		# Short shaft shadow, stepped forged head, worn highlight and screwdriver
		# slot distinguish an installed pin from the texture's dark empty hole.
		# 锈铁钉：钉帽是锈的，不是干净黄铜；槽里积着锈水。
		draw_rect(Rect2(p + Vector2(-6, -2), Vector2(16, 12)), Color("#3A2A1E"))
		var head := PackedVector2Array([
			p + Vector2(-6, -8), p + Vector2(4, -8), p + Vector2(8, -4),
			p + Vector2(8, 4), p + Vector2(4, 8), p + Vector2(-6, 8),
			p + Vector2(-10, 4), p + Vector2(-10, -4)])
		draw_colored_polygon(head, Color("#241812"))
		draw_rect(Rect2(p + Vector2(-6, -6), Vector2(10, 12)), Color("#6B4A2E"))
		draw_rect(Rect2(p + Vector2(-8, -4), Vector2(14, 8)), Color("#5A3A24"))
		draw_rect(Rect2(p + Vector2(-6, -6), Vector2(8, 2)), Color("#B06A38"))
		draw_rect(Rect2(p + Vector2(-8, -4), Vector2(2, 6)), Color("#8A5A32"))
		draw_line(p + Vector2(-4, 2), p + Vector2(4, -2), Color("#1A120C"), 2.0)
		draw_rect(Rect2(p + Vector2(-2, 4), Vector2(6, 2)), Color("#4A2E1A"))
		draw_rect(Rect2(p + Vector2(2, -2), Vector2(1, 2)), Color("#C08048"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	PresentationMetrics.bind_layer(self)
	Settings.changed.connect(_on_setting_changed)


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_setting_changed):
		Settings.changed.disconnect(_on_setting_changed)


func _build() -> void:
	_shell = Modal.build(self, {
		"object": ObjectKit.Kind.NOTES,
		"title": "操 作 说 明",
		"size": Vector2(1176.0, 720.0),
		"hint": "弹反：判定帧命中敌弹 · 改键：设置 → 键位",
		"back": "Esc / 回车 返回",
		"veil": VEIL,
	})
	_root = _shell["root"] as Control
	# 遮罩会吃掉鼠标事件，所以点击关闭必须走 gui_input —— 被 GUI 消化的事件
	# 不会再进 _unhandled_input。
	_root.gui_input.connect(func(event: InputEvent) -> void:
		if _closing:
			return
		if event is InputEventMouseButton and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			if _control_room_mode:
				var mb := event as InputEventMouseButton
				if mb.position.x < CONTROL_ROOM_DOCK_POS.x and _on_scene_click_cb.is_valid():
					_on_scene_click_cb.call(mb.position)
					_root.accept_event()
				return
			close())

	var body := _shell["body"] as Control
	var bay_bg := Panel.new()
	bay_bg.name = "BoardBayBacking"
	bay_bg.visible = false
	bay_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bay_bg.offset_left = -8.0
	bay_bg.offset_top = -6.0
	bay_bg.offset_right = 8.0
	bay_bg.offset_bottom = 6.0
	bay_bg.add_theme_stylebox_override(&"panel", SettingsUi._cr_box("cr_bay.png", 12.0))
	body.add_child(bay_bg)

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_scroll.resized.connect(_layout_notes)

	var column := VBoxContainer.new()
	column.name = "Column"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	_scroll.add_child(column)

	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", CARD_GAP_H)
	grid.add_theme_constant_override("v_separation", CARD_GAP_V)
	column.add_child(grid)
	_chip_boxes.resize(ROWS.size())
	for group in GROUPS:
		var note := _group_card(group)
		grid.add_child(note)
		_notes.append(note)

	var footer_row := (_shell["footer"] as Control).get_node_or_null("Row") as HBoxContainer
	if footer_row != null:
		_switch_settings_btn = Button.new()
		_switch_settings_btn.name = "OpenSettingsButton"
		_switch_settings_btn.text = "设置 [Tab]"
		_switch_settings_btn.theme_type_variation = &"PlateButton"
		_switch_settings_btn.focus_mode = Control.FOCUS_NONE
		_switch_settings_btn.custom_minimum_size = Vector2(238.0, 34.0)
		_switch_settings_btn.add_theme_font_size_override("font_size", 14)
		_switch_settings_btn.add_theme_color_override("font_color", Color("#FFE4A8"))
		_switch_settings_btn.add_theme_color_override("font_hover_color", Color("#FFF4D2"))
		var sb_btn := SettingsUi._cr_box("cr_keycap.png", 6.0).duplicate() as StyleBoxTexture
		sb_btn.content_margin_left = 14
		sb_btn.content_margin_right = 14
		sb_btn.content_margin_top = 4
		sb_btn.content_margin_bottom = 4
		var sb_hot := SettingsUi._cr_box("cr_keycap_lit.png", 6.0).duplicate() as StyleBoxTexture
		sb_hot.content_margin_left = 14
		sb_hot.content_margin_right = 14
		sb_hot.content_margin_top = 4
		sb_hot.content_margin_bottom = 4
		_switch_settings_btn.add_theme_stylebox_override("normal", sb_btn)
		_switch_settings_btn.add_theme_stylebox_override("hover", sb_hot)
		_switch_settings_btn.add_theme_stylebox_override("pressed", sb_hot)
		_switch_settings_btn.visible = _open_settings_cb.is_valid()
		_switch_settings_btn.pressed.connect(_trigger_open_settings)
		footer_row.add_child(_switch_settings_btn)
		footer_row.move_child(_switch_settings_btn, 1)

	_board_frame = ControlRoomBoardFrame.new()
	_board_frame.name = "ControlRoomBoardFrame"
	_board_frame.target_card = _shell["card"] as Control
	_board_frame.visible = _control_room_mode
	_root.add_child(_board_frame)
	_root.move_child(_board_frame, (_shell["card"] as Control).get_index())

	var title_lbl := _root.find_child("Title", true, false) as Control
	if title_lbl != null:
		_header_cue = ControlRoomHeaderCue.new()
		_header_cue.name = "ControlRoomHeaderCue"
		_header_cue.visible = _control_room_mode
		title_lbl.add_child(_header_cue)

	refresh()
	_layout_notes.call_deferred()


func bind_control_room(open_settings_cb: Callable = Callable(), on_scene_click_cb: Callable = Callable()) -> void:
	_control_room_mode = true
	_open_settings_cb = open_settings_cb
	_on_scene_click_cb = on_scene_click_cb
	if _root != null:
		for ch in _root.get_children():
			var item := ch as CanvasItem
			if item == null:
				continue
			if ch.name == "Veil" and ch is ColorRect:
				(ch as ColorRect).color.a = 0.0
			elif ch.name != "Card" and ch.name != "ModalEmbers" and ch.name != "ControlRoomBoardFrame":
				item.visible = false
	if _board_frame != null:
		(_board_frame as ControlRoomBoardFrame).docked = true
		_board_frame.visible = true
		_board_frame.queue_redraw()
	var card := _shell.get("card") as PanelContainer
	if card != null:
		var prev_box := card.get_theme_stylebox(&"panel")
		var chassis_sb := SettingsUi._cr_box("cr_chassis.png", 16.0).duplicate() as StyleBoxTexture
		if prev_box != null:
			chassis_sb.content_margin_left = prev_box.content_margin_left
			chassis_sb.content_margin_top = prev_box.content_margin_top
			chassis_sb.content_margin_right = prev_box.content_margin_right
			chassis_sb.content_margin_bottom = prev_box.content_margin_bottom
		card.add_theme_stylebox_override(&"panel", chassis_sb)
		if card.get_node_or_null("BoardWarmWash") == null:
			var wash := TextureRect.new()
			wash.name = "BoardWarmWash"
			wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wash.texture = FxParticles.soft_glow()
			wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			wash.stretch_mode = TextureRect.STRETCH_SCALE
			wash.set_anchors_preset(Control.PRESET_TOP_WIDE)
			wash.offset_top = 0.0
			wash.offset_bottom = 260.0
			wash.modulate = Color(1.0, 0.72, 0.32, 0.14)
			card.add_child(wash)
	var body := _shell.get("body") as Control
	if body != null:
		var bay_bg := body.get_node_or_null("BoardBayBacking") as CanvasItem
		if bay_bg != null:
			bay_bg.visible = true
	if _header_cue != null:
		_header_cue.visible = true
	if _switch_settings_btn != null:
		_switch_settings_btn.text = "设置 [Tab]"
		_switch_settings_btn.custom_minimum_size = Vector2(228.0, 34.0)
		_switch_settings_btn.visible = _open_settings_cb.is_valid()
	var hint_lbl := _shell.get("hint") as Label
	if hint_lbl != null:
		hint_lbl.text = "弹反：判定帧 · 改键：电脑台"
		hint_lbl.add_theme_font_size_override("font_size", 13)
	var back_lbl := _shell.get("back") as Label
	if back_lbl != null:
		back_lbl.text = "◀ 退出控制室 [Esc]"
		back_lbl.add_theme_font_size_override("font_size", 13)
	var column := _scroll.get_node_or_null("Column") as VBoxContainer if _scroll != null else null
	if column != null:
		var grid := column.get_node_or_null("Grid") as GridContainer
		if grid != null:
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 8)
	_compact_notes_for_dock()
	_apply_control_room_dock(true)


func _compact_notes_for_dock() -> void:
	for note in _notes:
		var card := note as PanelContainer
		if card == null:
			continue
		card.custom_minimum_size.x = 0.0
		var box := card.get_theme_stylebox("panel") as StyleBoxTexture
		if box != null:
			box.content_margin_left = 24.0
			box.content_margin_top = 24.0
			box.content_margin_right = 24.0
			box.content_margin_bottom = 20.0
		var inner := card.get_node_or_null("Inner")
		if inner == null:
			continue
		for ch in inner.get_children():
			if ch.name.begins_with("Group_"):
				for gch in ch.get_children():
					if gch is Label:
						(gch as Label).add_theme_font_size_override("font_size", 18)
			elif ch.name == "GroupBlurb" and ch is Label:
				(ch as Label).add_theme_font_size_override("font_size", 12)
			elif ch.name.begins_with("Row"):
				var row_ctrl := ch as Control
				if row_ctrl != null:
					row_ctrl.custom_minimum_size.y = 24.0
				var action_lbl := ch.get_node_or_null("Action") as Label
				if action_lbl != null:
					action_lbl.add_theme_font_size_override("font_size", 15)
	refresh()


func _apply_control_room_dock(set_pos: bool = true) -> void:
	if not _control_room_mode or _shell.is_empty():
		return
	var card := _shell.get("card") as Control
	if card == null:
		return
	var rule := card.find_child("Rule", true, false) as Control
	if rule != null:
		rule.custom_minimum_size.x = CONTROL_ROOM_DOCK_SIZE.x - 96.0
		rule.size.x = CONTROL_ROOM_DOCK_SIZE.x - 96.0
		rule.queue_redraw()
	_layout_notes()
	card.anchor_left = 0.0
	card.anchor_top = 0.0
	card.anchor_right = 0.0
	card.anchor_bottom = 0.0
	card.custom_minimum_size = CONTROL_ROOM_DOCK_SIZE
	card.size = CONTROL_ROOM_DOCK_SIZE
	if set_pos:
		card.position = CONTROL_ROOM_DOCK_POS
	_layout_notes.call_deferred()


func _trigger_open_settings() -> void:
	if not _open_settings_cb.is_valid():
		return
	_open_settings_cb.call()


## 等宽纸面为长键帽与说明预留空间，四张纸不受某一行键名宽度挤压。
func _layout_notes() -> void:
	if _scroll == null:
		return
	if _control_room_mode:
		var dock_scroll_w := CONTROL_ROOM_DOCK_SIZE.x - 68.0
		var avail_w := dock_scroll_w if _scroll.size.x < 100.0 else minf(_scroll.size.x, dock_scroll_w)
		var width := clampf((avail_w - 10.0 - 14.0) * 0.5, 240.0, 330.0)
		for note in _notes:
			note.custom_minimum_size.x = width
		return
	if _scroll.size.x < 100.0:
		return
	var width := (_scroll.size.x - CARD_GAP_H - 16.0) * 0.5
	for note in _notes:
		note.custom_minimum_size.x = width


## 一张独立旧纸：纸纹与钉孔跟随实际布局，避免把四纸画死在外壳底纹里。
func _group_card(group: Dictionary) -> Control:
	var title := String(group["title"])
	var card := PanelContainer.new()
	card.name = "Card_" + title.replace(" ", "")
	card.theme = ObjectKit.surface_theme(ObjectKit.Kind.JOURNAL)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(&"panel", _paper_card())
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	inner.add_theme_constant_override("separation", 0)
	card.add_child(inner)
	inner.add_child(_group_header(title))
	# 每组一句短注：操作说明不再只是键位表，先给出这组动作的手感。
	var blurb := String(group.get("blurb", ""))
	if blurb != "":
		var note := UiKit.label(blurb, &"FootnoteLabel", HORIZONTAL_ALIGNMENT_LEFT)
		note.name = "GroupBlurb"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_color_override("font_color", FADED_INK)
		note.add_theme_font_size_override("font_size", 14)
		note.modulate.a = 0.9
		inner.add_child(note)
	var start_index := int(group["start"])
	for i in range(start_index, start_index + int(group["count"])):
		inner.add_child(_key_row(i))
	var pin := PaperPin.new()
	pin.name = "PaperPin"
	pin.bind_sheet(card)
	card.add_child(pin)
	return card


static func _paper_card() -> StyleBoxTexture:
	var box := ObjectKit.journey_tag_style_box().duplicate() as StyleBoxTexture
	# Preserve this paper's dog-ear and torn contour when the short landscape
	# sheets are stretched. These overrides affect the controls sheets only.
	box.texture_margin_left = 24.0
	box.texture_margin_top = 60.0
	box.texture_margin_right = 60.0
	box.texture_margin_bottom = 36.0
	box.content_margin_left = PAPER_CONTENT_INSET
	box.content_margin_top = PAPER_CONTENT_INSET
	box.content_margin_right = PAPER_CONTENT_INSET
	box.content_margin_bottom = PAPER_CONTENT_INSET
	return box


## 卡片题头：GlassKit 的 kicker（12px 余烬小字）+ 一道锈色发丝线，和故事页、暂停页的题头同一语汇。
func _group_header(title: String) -> Control:
	var row := HBoxContainer.new()
	row.name = "Group_" + title.replace(" ", "")
	row.add_theme_constant_override("separation", 10)
	var label := GlassKit.kicker(title)
	label.modulate = Color.WHITE
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 20)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var rule := Ornaments.stub_rule(false)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rule)
	# The folded upper-right corner protrudes into the first title line only.
	# Stop its rule before the fold; later action rows use the full paper width.
	var fold_clearance := Control.new()
	fold_clearance.custom_minimum_size.x = 24.0
	row.add_child(fold_clearance)
	return row


## 左边是简短动作说明，右边是铅字键帽；使用 24px 字号，
## 在 960 窗口的整数半倍显示下仍保留 12px 字形，四纸等宽并自动折行。
func _key_row(index: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Row%d" % index
	row.custom_minimum_size.y = 22.0
	row.add_theme_constant_override("separation", 10)
	var action := UiKit.label(String(ROWS[index][1]), &"BodyLabel")
	action.add_theme_color_override("font_color", FADED_INK)
	action.add_theme_font_size_override("font_size", 24)
	action.add_theme_constant_override("outline_size", 0)
	action.name = "Action"
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(action)
	var chips := HBoxContainer.new()
	chips.name = "Keys"
	chips.size_flags_horizontal = Control.SIZE_SHRINK_END
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.add_theme_constant_override("separation", 4)
	row.add_child(chips)
	_chip_boxes[index] = chips
	return row


func _chip(text: String) -> Control:
	var plate := UiKit.panel(&"KeyCapPanel")
	plate.name = "Chip"
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stamp := StyleBoxFlat.new()
	stamp.bg_color = Color("#C2AE8A")
	stamp.border_color = Color("#6E593D")
	stamp.border_width_left = 1
	stamp.border_width_top = 1
	stamp.border_width_right = 1
	stamp.border_width_bottom = 2
	stamp.set_corner_radius_all(2)
	stamp.shadow_color = Color(0.14, 0.10, 0.06, 0.42)
	stamp.shadow_size = 2
	stamp.shadow_offset = Vector2(0.0, 1.5)
	stamp.content_margin_left = 5.0 if _control_room_mode else 6.0
	stamp.content_margin_right = 5.0 if _control_room_mode else 6.0
	stamp.content_margin_top = 1.0
	stamp.content_margin_bottom = 1.0
	plate.add_theme_stylebox_override("panel", stamp)
	var key := UiKit.label(text, &"KeyCapLabel", HORIZONTAL_ALIGNMENT_CENTER)
	key.add_theme_color_override("font_color", INK)
	key.add_theme_font_size_override("font_size", 15 if _control_room_mode else 18)
	key.add_theme_constant_override("outline_size", 0)
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(key)
	return plate


## 把键帽列重写成当前绑定（含备用键）。公开：测试与改键后直接调用。
func refresh() -> void:
	if _control_room_mode:
		if _switch_settings_btn != null:
			_switch_settings_btn.text = "Settings [Tab]" if LocaleCatalog.is_english() else "设置 [Tab]"
		var back := _shell.get("back") as Label
		if back != null:
			back.text = "◀ Exit control room [Esc]" if LocaleCatalog.is_english() else "◀ 退出控制室 [Esc]"
		var hint := _shell.get("hint") as Label
		if hint != null:
			hint.text = "Parry at impact · Change bindings in Settings" if LocaleCatalog.is_english() else "弹反：判定帧 · 改键：设置"
		if _header_cue != null:
			_header_cue.queue_redraw()
	for i in _chip_boxes.size():
		var box := _chip_boxes[i]
		if box == null:
			continue
		for old in box.get_children():
			box.remove_child(old)
			old.queue_free()
		for text in key_chips(i):
			box.add_child(_chip(text))


## 第 i 行的键位文字（整段，和设置页键帽同一个出口）。
func key_text(index: int) -> String:
	var template := _template(index)
	var text := KeyLabels.format(template)
	var arrows := _arrows_for(template)
	if arrows != "":
		text += "  " + arrows
	return text


## 第 i 行的键帽列：每个键一枚（"A / D" + 备用箭头 → A、D、←、→）。
func key_chips(index: int) -> PackedStringArray:
	var template := _template(index)
	var out := PackedStringArray()
	for part in KeyLabels.format(template).split(" / "):
		var chip := String(part).strip_edges()
		if chip != "":
			out.append(chip)
	var arrows := _arrows_for(template)
	if arrows != "":
		out.append_array(arrows.split("/"))
	return out


## 模板里的 {attack2} 换成挥砍的备用键；没有备用键就把这一段去掉。
func _template(index: int) -> String:
	var template := String(ROWS[index][0])
	if template.begins_with("{attack2}"):
		var alt := KeyLabels.extra_keys(&"attack")
		if alt.is_empty():
			template = template.replace("{attack2} / ", "")
		else:
			template = template.replace("{attack2}", alt[0])
	return template


## 移动行的备用键（←/→，Settings 不改它们）补在后面。
func _arrows_for(template: String) -> String:
	if not template.contains("{move_left}"):
		return ""
	var parts: Array[String] = []
	parts.append_array(KeyLabels.extra_keys(&"move_left"))
	parts.append_array(KeyLabels.extra_keys(&"move_right"))
	return "/".join(parts)


func _on_setting_changed(key: StringName) -> void:
	if key == &"keys" or key == &"locale":
		refresh()


func open() -> void:
	if visible:
		return
	refresh()
	_closing = false
	visible = true
	if _control_room_mode:
		(_shell.get("finish_instantly") as Callable).call()
		_apply_control_room_dock(true)
		var card := _shell.get("card") as Control
		if card != null and DisplayServer.get_name() != "headless":
			card.position.x = CONTROL_ROOM_DOCK_POS.x + 36.0
			card.modulate.a = 0.0
			var tw := create_tween()
			_dock_tween = tw
			tw.set_parallel(true)
			tw.tween_property(card, "position:x", CONTROL_ROOM_DOCK_POS.x, 0.20) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", 1.0, 0.16)
	else:
		(_shell.get("play_intro") as Callable).call()
	_note_open_token += 1
	_play_notes_intro.call_deferred(_note_open_token)
	GameContext.suppress_gameplay_input()
	Sfx.play(&"ui_select")


## 纸张依次平滑落到钉子下，不旋转或缩放字形。
func _play_notes_intro(token: int) -> void:
	if token != _note_open_token:
		return
	_stop_notes_intro()
	# Binding refresh queues nested container sorts. Capture paper homes only
	# after those sorts finish, otherwise both bottom papers animate to row one.
	_layout_notes()
	await get_tree().process_frame
	await get_tree().process_frame
	if token != _note_open_token:
		return
	if not visible or _closing:
		return
	if DisplayServer.get_name() == "headless":
		return
	for i in _notes.size():
		var note := _notes[i]
		var home := note.position
		note.set_meta("note_home", home)
		note.position = home + Vector2(0.0, 12.0)
		note.modulate.a = 0.0
		var tween := create_tween().set_parallel(true)
		_note_tweens.append(tween)
		tween.tween_method(func(y: float) -> void:
			note.position = Vector2(home.x, y), home.y + 12.0, home.y, 0.18) \
				.set_delay(float(i) * 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(note, "modulate:a", 1.0, 0.18).set_delay(float(i) * 0.06)
		tween.finished.connect(func() -> void: note.remove_meta("note_home"))


func _stop_notes_intro() -> void:
	for tween in _note_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_note_tweens.clear()
	for note in _notes:
		if note.has_meta("note_home"):
			note.position = note.get_meta("note_home") as Vector2
			note.remove_meta("note_home")
		note.modulate.a = 1.0


func is_closing() -> bool:
	return _closing


func close(immediate: bool = false) -> void:
	if not visible or _closing:
		return
	_closing = true
	_note_open_token += 1
	_stop_notes_intro()
	GameContext.suppress_gameplay_input()
	Sfx.play(&"ui_back")
	if _control_room_mode:
		var card := _shell.get("card") as Control
		if _dock_tween != null and _dock_tween.is_valid():
			_dock_tween.kill()
		if immediate or card == null or DisplayServer.get_name() == "headless":
			_finish_dock_close(card)
			return
		var tw := create_tween()
		_dock_tween = tw
		tw.set_parallel(true)
		tw.tween_property(card, "position:x", CONTROL_ROOM_DOCK_POS.x + 36.0, 0.16) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(card, "modulate:a", 0.0, 0.15)
		tw.chain().tween_callback(_finish_dock_close.bind(card))
		return
	# 退场动画播完才隐藏：卡片沉回去、纱幕收掉，然后才 emit closed。
	(_shell.get("play_outro") as Callable).call(func() -> void:
		if not is_instance_valid(self):
			return
		_closing = false
		visible = false
		closed.emit()
	)


func _finish_dock_close(card: Control) -> void:
	if card != null:
		card.position = CONTROL_ROOM_DOCK_POS
		card.modulate.a = 1.0
	_closing = false
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_TAB and _open_settings_cb.is_valid():
		_trigger_open_settings()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_scroll.scroll_vertical += 48
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - 48)
		get_viewport().set_input_as_handled()
