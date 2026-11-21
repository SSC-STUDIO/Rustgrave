class_name CorridorLoadingOverlay
extends Control
## 通道奔跑过场 / 载入界面：
## 1) 点击「继续旅程 / 点燃余烬」（载入游戏）或点击「设置 / 操作说明」（前往控制室）时触发；
## 2) 画面中央呈现一条铁锈机械通道小景，余烬骑士随机向通道左侧或右侧奔跑，
##    上方/旁侧附带当前实时键位的「操作说明」速查条，点击或按确认可提前跳过。

const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const BG_DARK := Color(0.03, 0.025, 0.03, 0.94)
const PANEL_BG := Color(0.09, 0.075, 0.08, 0.96)
const BRASS := Color("#C4944C")
const BRASS_DIM := Color("#6E4F28")
const INK_WARM := Color("#FFE6B4")
const INK_AMBER := Color("#FFB848")
const INK_MUTED := Color("#A89278")

const GUIDE_SPECS: Array[Array] = [
	["移动", "{move_left} / {move_right}"],
	["跳跃", "{jump} (可二段)"],
	["冲刺", "{dash}"],
	["挥砍 / 弹反", "{attack} / 左键"],
	["技能 1/2", "{skill_1} / {skill_2}"],
	["钩锁", "{hookshot}"],
	["交互", "{interact}"],
	["镶核", "{socket_1} / {socket_2}"],
]

var _mode: StringName = &"load"
var _dir := -1  # -1 = 向通道左侧奔跑；+1 = 向通道右侧奔跑
var _caption := ""
var _duration := 0.95
var _elapsed := 0.0
var _playing := false
var _on_done: Callable = Callable()

var _walk_frames: Array[Texture2D] = []
var _knight_x := 640.0
var _scroll := 0.0
var _sparks: Array[Dictionary] = []

var _title_lbl: Label
var _sub_lbl: Label
var _guide_grid: GridContainer
var _guide_caps: Array[Dictionary] = []
var _skip_lbl: Label


func _init() -> void:
	name = "CorridorLoadingOverlay"
	size = Vector2(PresentationMetrics.UI_SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_walk_frames = CharFrames.anim("ember_doll_knight", "walk")
	if _walk_frames.is_empty():
		_walk_frames = CharFrames.anim("ember_doll_knight", "idle")
	_build_ui()


func _build_ui() -> void:
	# 上半区：复古控制室「操作说明」速查卡片（进关前/奔跑前往控制室时一目了然）
	var guide_panel := PanelContainer.new()
	guide_panel.name = "GuidePanel"
	guide_panel.position = Vector2(180.0, 96.0)
	guide_panel.size = Vector2(920.0, 186.0)
	guide_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = BRASS
	sb.set_border_width_all(2)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	guide_panel.add_theme_stylebox_override("panel", sb)
	add_child(guide_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	guide_panel.add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)
	_title_lbl = UiKit.label("操 作 说 明 · 铁 锈 通 道 速 览", &"HeadLabel")
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", INK_WARM)
	head.add_child(_title_lbl)

	var chip_note := UiKit.label("Tab 状态总览 · Esc 暂停 / 控制室", &"FootnoteLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	chip_note.add_theme_font_size_override("font_size", 13)
	chip_note.add_theme_color_override("font_color", INK_AMBER)
	head.add_child(chip_note)

	_guide_grid = GridContainer.new()
	_guide_grid.name = "GuideGrid"
	_guide_grid.columns = 4
	_guide_grid.add_theme_constant_override("h_separation", 14)
	_guide_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_guide_grid)

	for spec in GUIDE_SPECS:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.05, 0.04, 0.045, 0.95)
		csb.border_color = BRASS_DIM
		csb.set_border_width_all(1)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 6
		csb.content_margin_bottom = 6
		cell.add_theme_stylebox_override("panel", csb)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		cell.add_child(row)
		var name_lbl := UiKit.label(String(spec[0]), &"BodyLabel")
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", INK_WARM)
		row.add_child(name_lbl)
		var key_lbl := UiKit.label("", &"KeyCapLabel", HORIZONTAL_ALIGNMENT_RIGHT)
		key_lbl.add_theme_font_size_override("font_size", 13)
		key_lbl.add_theme_color_override("font_color", INK_AMBER)
		row.add_child(key_lbl)
		_guide_grid.add_child(cell)
		_guide_caps.append({"label": key_lbl, "tpl": String(spec[1])})

	# 下半文字带：通道目的地说明 + 跳过提示
	_sub_lbl = UiKit.label("", &"BodyLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_sub_lbl.position = Vector2(180.0, 566.0)
	_sub_lbl.size = Vector2(920.0, 32.0)
	_sub_lbl.add_theme_font_size_override("font_size", 18)
	_sub_lbl.add_theme_color_override("font_color", INK_WARM)
	_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub_lbl)

	_skip_lbl = UiKit.label("按键或点按跳过", &"FootnoteLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_skip_lbl.position = Vector2(180.0, 608.0)
	_skip_lbl.size = Vector2(920.0, 24.0)
	_skip_lbl.add_theme_font_size_override("font_size", 13)
	_skip_lbl.add_theme_color_override("font_color", INK_MUTED)
	_skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skip_lbl)


func refresh_keys() -> void:
	for entry in _guide_caps:
		var lbl := entry["label"] as Label
		var tpl := String(entry["tpl"])
		if lbl != null:
			lbl.text = "[ %s ]" % KeyLabels.format(tpl)


func play(run_mode: StringName, dir: int = 0, caption: String = "",
		duration: float = 0.95, on_done: Callable = Callable()) -> void:
	_mode = run_mode
	_dir = dir if dir != 0 else (-1 if randi() % 2 == 0 else 1)
	_caption = caption
	_duration = maxf(0.15, duration)
	_elapsed = 0.0
	_on_done = on_done
	_scroll = 0.0
	_sparks.clear()
	_knight_x = 880.0 if _dir < 0 else 400.0
	refresh_keys()
	_skip_lbl.text = "Press a button or tap to skip" if LocaleCatalog.is_english() else "按键或点按跳过"
	var dir_word := "左侧通道" if _dir < 0 else "右侧通道"
	if _mode == &"control_room":
		_title_lbl.text = "前 往 桥 头 控 制 室 · 操 作 说 明"
		_sub_lbl.text = "骑士正沿%s奔跑前往控制室（设置与操作说明在此汇合）…" % dir_word
	else:
		_title_lbl.text = "载 入 游 戏 · 操 作 说 明"
		_sub_lbl.text = _caption if _caption != "" else ("骑士正沿%s奔跑前往控制室 / 锈墓…" % dir_word)
	visible = true
	_playing = true
	queue_redraw()


func corridor_dir() -> int:
	return _dir


func mode() -> StringName:
	return _mode


func is_playing() -> bool:
	return _playing


func skip() -> void:
	if not _playing:
		return
	_finish()


func _finish() -> void:
	_playing = false
	visible = false
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()


func _process(delta: float) -> void:
	if not _playing:
		return
	_elapsed += delta
	# 骑士朝 _dir（左 -1 或右 +1）奔跑 + 通道墙灯视差反向流动
	var speed := 320.0
	_knight_x = clampf(_knight_x + float(_dir) * speed * delta, 240.0, 1040.0)
	_scroll += float(_dir) * 260.0 * delta
	if randf() < delta * 18.0:
		_sparks.append({
			"pos": Vector2(_knight_x - float(_dir) * 14.0, 504.0 - randf_range(0.0, 8.0)),
			"vel": Vector2(-float(_dir) * randf_range(36.0, 92.0), -randf_range(16.0, 52.0)),
			"life": 0.45,
		})
	var alive: Array[Dictionary] = []
	for sp in _sparks:
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) > 0.0:
			sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
			alive.append(sp)
	_sparks = alive
	queue_redraw()
	if _elapsed >= _duration:
		_finish()


func _gui_input(event: InputEvent) -> void:
	if not _playing or _elapsed < 0.16:
		return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventScreenTouch) and event.is_pressed():
		accept_event()
		skip()


func _input(event: InputEvent) -> void:
	if not _playing or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if _elapsed >= 0.16 and event.is_pressed() and not event.is_echo():
		skip()


func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG_DARK)
	# 通道横断面小景窗口 (y = 316..534)
	var strip := Rect2(140.0, 316.0, 1000.0, 218.0)
	draw_rect(strip.grow(4.0), Color("#0C090B"))
	draw_rect(strip, Color("#110D10"))
	draw_rect(strip, BRASS, false, 2.0)

	# 走廊拱顶桁架与墙面提灯（随骑士奔跑反向滚动）
	var spacing := 140.0
	var phase := fposmod(-_scroll, spacing)
	for i in range(-1, 9):
		var px := strip.position.x + phase + float(i) * spacing
		if px < strip.position.x - 24.0 or px > strip.end.x + 24.0:
			continue
		# 铸铁廊柱
		draw_rect(Rect2(px - 8.0, strip.position.y + 8.0, 16.0, strip.size.y - 38.0), Color("#1C1619"))
		draw_rect(Rect2(px - 6.0, strip.position.y + 8.0, 3.0, strip.size.y - 38.0), Color("#2E2428"))
		# 廊柱顶部余烬壁灯与光锥
		draw_rect(Rect2(px - 4.0, strip.position.y + 36.0, 8.0, 12.0), Color("#FF9436", 0.85))
		var beam := PackedVector2Array([
			Vector2(px - 10.0, strip.position.y + 48.0),
			Vector2(px + 10.0, strip.position.y + 48.0),
			Vector2(px + 42.0, strip.end.y - 26.0),
			Vector2(px - 42.0, strip.end.y - 26.0),
		])
		draw_colored_polygon(beam, Color(1.0, 0.64, 0.24, 0.055))

	# 左右两端的控制室/墓厅闸门剪影与箭头门牌
	var door_left := Rect2(strip.position.x + 10.0, strip.position.y + 52.0, 56.0, 138.0)
	var door_right := Rect2(strip.end.x - 66.0, strip.position.y + 52.0, 56.0, 138.0)
	for dr in [door_left, door_right]:
		draw_rect(dr, Color("#0A0809"))
		draw_rect(dr, BRASS_DIM, false, 2.0)
	var target_door := door_left if _dir < 0 else door_right
	draw_rect(target_door.grow(-6.0), Color(0.95, 0.56, 0.20, 0.20))
	draw_rect(target_door, BRASS, false, 2.0)

	# 铁格栅走廊地面
	var floor_y := strip.end.y - 28.0
	draw_rect(Rect2(strip.position.x + 2.0, floor_y, strip.size.x - 4.0, 26.0), Color("#20181A"))
	draw_rect(Rect2(strip.position.x + 2.0, floor_y, strip.size.x - 4.0, 3.0), BRASS_DIM)

	# 骑士奔跑帧绘制
	if not _walk_frames.is_empty():
		var fi := int(floor(_elapsed * 12.0)) % _walk_frames.size()
		var tex := _walk_frames[fi]
		if tex != null:
			var ts := tex.get_size() * 1.45
			var dst := Rect2(_knight_x - ts.x * 0.5, floor_y - ts.y + 10.0, ts.x, ts.y)
			if _dir < 0:
				dst = Rect2(_knight_x + ts.x * 0.5, floor_y - ts.y + 10.0, -ts.x, ts.y)
			draw_texture_rect(tex, dst, false)

	# 脚下溅起的星火
	for sp in _sparks:
		var a := clampf(float(sp["life"]) / 0.45, 0.0, 1.0)
		FxParticles.draw_spark(self, sp["pos"] as Vector2, sp["vel"] as Vector2, 9.0, 2.2, Color(1.0, 0.72, 0.28, a))

	# 通道目标指示字
	var font := get_theme_font("font", "Label")
	if font != null:
		var tag := "◀ 前往控制室" if (_dir < 0 and _mode == &"control_room") else (
				"前往控制室 ▶" if (_dir > 0 and _mode == &"control_room") else (
				"◀ 沿左通道奔赴" if _dir < 0 else "沿右通道奔赴 ▶"))
		var tx := strip.position.x + 18.0 if _dir < 0 else strip.end.x - 160.0
		draw_string(font, Vector2(tx, strip.position.y + 32.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, INK_AMBER)
