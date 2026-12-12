extends Control
## The bridge computer and its close-up share the same casting and glass.
## The four pages keep SettingsScreen's native controls, focus and signals.

const SHELL := preload("res://assets/hd/title/terminal_shell.webp")
const GLASS := preload("res://assets/shaders/title_terminal.gdshader")
const FONT := preload("res://assets/fonts/terminal_type.ttf")
const CASE_SIZE := Vector2(1024, 700)
const MATCH_SCALE := 0.54
const FACE := Rect2(146, 54, 732, 548)
const INK := Color("#A3F5A9")
const DIM := Color("#76BC82")
const PAPER := Color("#092214")
const SELECT := Color("#1A4528")
const ROW_Y := 194.0
const ROW_H := 277.0
const LEFT := 192.0
const WIDTH := CASE_SIZE.x - LEFT * 2
const HINTS := [
	"← → 调节音量   自动保存",
	"回车选择   ← → 调节强度",
	"回车改键   冲突时自动互换",
	"延长弹反窗口可降低难度",
]
const HINTS_EN := [
	"← → Volume   Auto-save",
	"Enter Select   ← → Adjust",
	"Enter Rebind   Conflicts swap",
	"Lower damage to ease combat",
]

var _ui: Control
var _tube: ShaderMaterial
var _header: Label
var _status: Label
var _cue: Label
var _scroll: ScrollContainer
var _names := {}
var _rows := {}
var _boot_tween: Tween


func setup(s: SettingsScreen) -> void:
	name = "Terminal"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := TextureRect.new()
	frame.texture = SHELL
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.size = CASE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_tube = _glass(false)
	_ui = Control.new()
	_ui.size = CASE_SIZE
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_ui.draw.connect(_draw_rules)
	_header = _text(Rect2(LEFT, 77, WIDTH - 120, 40), 24, INK)
	_status = _text(Rect2(LEFT + WIDTH - 120, 77, 120, 40), 24, DIM, true)
	_cue = _text(Rect2(LEFT + WIDTH - 156, 482, 156, 36), 18, DIM, true)
	s._book_tabs.add_theme_constant_override("separation", 0)
	for tab in s._tab_buttons:
		_button(tab, 24)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(100, 52)
	_place(s._book_tabs, Rect2(LEFT, 126, WIDTH, 52))
	_place(s._page_host, Rect2(LEFT, ROW_Y, WIDTH, ROW_H))
	_place(s._hint, Rect2(LEFT, 482, WIDTH, 36))
	_type(s._hint, 18, DIM)
	s._hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	s._hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	s._hint.max_lines_visible = 1
	s._hint.clip_text = true
	_place(s._book_footer, Rect2(LEFT + 214, 520, WIDTH - 214, 52))
	for b in [s._back, s._reset_keys, s._switch_controls_btn]:
		_button(b, 20)
		b.custom_minimum_size = Vector2(192, 52)
	_place(s._switch_controls_btn, Rect2(LEFT, 520, 192, 52))
	s._switch_controls_btn.visible = s._open_controls_cb.is_valid()
	# The portable mixer stays in the hidden folio. Stop sampling the needles too.
	s._output_meter.hide()
	for id in s._row_plates:
		_restyle_row(s, id)
	for page in s._pages:
		var scroll := page.get_parent() as ScrollContainer
		var bar := scroll.get_v_scroll_bar()
		bar.add_theme_stylebox_override("scroll", _style(PAPER))
		for key in ["grabber", "grabber_highlight", "grabber_pressed"]:
			bar.add_theme_stylebox_override(key, _style(DIM))
		bar.custom_minimum_size.x = 6
		bar.value_changed.connect(_update_cue.unbind(1))
		bar.changed.connect(_update_cue)
	_glass(true)
	set_page(s)
	translate_panel(s)


func _glass(overlay: bool) -> ShaderMaterial:
	var rect := ColorRect.new()
	rect.position = FACE.position
	rect.size = FACE.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = GLASS
	mat.set_shader_parameter("face_size", FACE.size)
	mat.set_shader_parameter("overlay", overlay)
	rect.material = mat
	add_child(rect)
	return mat


func _type(item: Control, points: int, col: Color) -> void:
	item.add_theme_font_override("font", FONT)
	item.add_theme_font_size_override("font_size", points)
	item.add_theme_color_override("font_color", col)
	item.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	item.add_theme_constant_override("outline_size", 0)


func _text(bounds: Rect2, points: int, col: Color, right := false) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	_type(label, points, col)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	_ui.add_child(label)
	return label


func _draw_rules() -> void:
	for y in [120.0, 184.0, 476.0]:
		_ui.draw_rect(Rect2(LEFT, y, WIDTH, 2), Color(DIM, 0.64))


func _place(item: Control, bounds: Rect2) -> void:
	item.reparent(_ui, false)
	item.set_anchors_preset(Control.PRESET_TOP_LEFT)
	item.custom_minimum_size = Vector2.ZERO
	item.position = bounds.position
	item.size = bounds.size


func _style(fill: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	if border.a > 0:
		sb.set_border_width_all(2)
		sb.border_color = border
	return sb


func _button(b: Button, points: int) -> void:
	for decoration in b.get_children():
		if decoration is CanvasItem:
			decoration.hide()
	_type(b, points, INK)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", _style(SELECT))
	b.add_theme_stylebox_override("pressed", _style(INK))
	b.add_theme_stylebox_override("hover_pressed", _style(INK))
	b.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, DIM))
	for key in ["font_focus_color", "font_hover_color"]:
		b.add_theme_color_override(key, INK)
	for key in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, PAPER)


func _choice(opt: OptionButton) -> void:
	_button(opt, 24)
	opt.fit_to_longest_item = false
	opt.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	opt.custom_minimum_size.y = 52.0
	opt.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	opt.add_theme_constant_override("modulate_arrow", 1)
	opt.add_theme_constant_override("h_separation", 14)
	var menu := opt.get_popup()
	menu.add_theme_font_override("font", FONT)
	# Leave space below the first row for all nine desktop resolutions.
	menu.add_theme_font_size_override("font_size", 20)
	menu.add_theme_stylebox_override("panel", _style(PAPER, DIM))
	menu.add_theme_stylebox_override("hover", _style(INK))
	menu.add_theme_color_override("font_color", INK)
	menu.add_theme_color_override("font_hover_color", PAPER)
	menu.add_theme_constant_override("v_separation", 7)
	for i in menu.item_count:
		menu.set_item_as_radio_checkable(i, false)


func _restyle_row(s: SettingsScreen, id: StringName) -> void:
	var plate: Control = s._row_plates[id]
	var row := plate.get_parent() as Control
	plate.hide()
	s._row_accents[id].hide()
	var cursor := Label.new()
	cursor.name = "Cursor"
	cursor.text = ">"
	cursor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cursor.set_anchors_preset(Control.PRESET_FULL_RECT)
	cursor.add_theme_stylebox_override("normal", _style(SELECT))
	_type(cursor, 24, INK)
	row.add_child(cursor)
	row.move_child(cursor, 0)
	_rows[id] = cursor
	cursor.hide()
	row.custom_minimum_size = Vector2(WIDTH - 16, 64)
	var label := row.find_child("Name", true, false) as Label
	_names[id] = [label, label.text]
	_type(label, 24, INK)
	label.custom_minimum_size.x = 140 if s.BUS_NAMES.has(id) else 240
	if s._display_choices.has(id) or s._key_buttons.has(id):
		label.custom_minimum_size.x = 320
	if s._display_choices.has(id):
		_choice(s._display_choices[id])
		return
	var cell: Control = s._value_cells[id]
	cell.self_modulate.a = 0.0
	cell.custom_minimum_size.x = 84
	var value := cell.get_node("Value") as Label
	_type(value, 24, INK)
	if s._key_buttons.has(id):
		s._value_labels[id] = value
	if s._sliders.has(id):
		row.get_node("Ticks").hide()
		var slider: HSlider = s._sliders[id]
		for key in ["slider", "grabber_area", "grabber_area_highlight"]:
			slider.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		var blank := GradientTexture2D.new()
		blank.width = 10
		blank.height = 10
		blank.gradient = Gradient.new()
		blank.gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.TRANSPARENT])
		for key in ["grabber", "grabber_highlight", "grabber_disabled"]:
			slider.add_theme_icon_override(key, blank)
		slider.draw.connect(_draw_slider.bind(slider))


func _draw_slider(slider: HSlider) -> void:
	# One cell per 5% volume step. Other ranges keep their exact numeric readout.
	const CELLS := 20
	var mid := slider.size.y * 0.5
	var pitch := floorf((slider.size.x - 28.0) / CELLS)
	var start := (slider.size.x - pitch * CELLS) * 0.5
	for x in [start - 12, slider.size.x - start + 10]:
		var side := 1 if x < start else -1
		slider.draw_rect(Rect2(x, mid - 13, 2, 26), DIM)
		for y in [mid - 13, mid + 11]:
			slider.draw_rect(Rect2(x + side * 2, y, 4, 2), DIM)
	if slider.min_value > 0:
		# Multipliers have different lower bounds. Show the current position on a scale.
		var marker := roundi(slider.ratio * (CELLS - 1))
		for i in CELLS:
			var x := floorf(start + (i + 0.5) * pitch)
			if i == marker:
				slider.draw_rect(Rect2(x - 4, mid - 10, 8, 20), INK)
			else:
				slider.draw_rect(Rect2(x - 2, mid - 2, 4, 4), DIM)
		return
	var filled := roundi(slider.ratio * CELLS)
	for i in CELLS:
		var x := start + i * pitch
		if i < filled:
			slider.draw_rect(Rect2(x + 1, mid - 9, pitch - 2, 18), INK)
		else:
			slider.draw_rect(Rect2(x + floorf(pitch * 0.5) - 2, mid - 2, 4, 4), DIM)


func focus_row(id: StringName, focused: bool) -> void:
	if _rows.has(id):
		_rows[id].visible = focused


func set_page(s: SettingsScreen) -> void:
	_status.text = "%02d/%02d" % [s._tab + 1, s._pages.size()]
	_scroll = s._pages[s._tab].get_parent() as ScrollContainer
	_update_cue()


func _update_cue() -> void:
	if not is_instance_valid(_scroll):
		return
	var bar := _scroll.get_v_scroll_bar()
	_cue.text = SettingsScreen.scroll_cue(bar.value, bar.max_value - bar.page)


func fit_hint(hint: Label) -> void:
	# Long binding notices can borrow the scroll legend's space.
	var text_width := FONT.get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_cue.visible = text_width < WIDTH - _cue.size.x


func translate_panel(s: SettingsScreen) -> void:
	var en := LocaleCatalog.is_english()
	_header.text = "RG-04  BRIDGE SETUP" if en else "RG-04  桥头控制室"
	s._back.text = "[Esc] Exit" if en else "[Esc] 退出终端"
	s._switch_controls_btn.text = "[Tab] Controls" if en else "[Tab] 操作说明"
	var english := {"resolution":"Resolution", "display_fit":"Scaling", "stage_quality":"Quality (next room)",
		"vsync":"VSync", "locale":"Language", "assist_incoming":"Damage taken", "assist_parry":"Parry window",
		"assist_toxin":"Toxin rate", "subtitle_speed":"Subtitle speed", "text_scale":"Text scale"}
	for id in _names:
		if s._key_buttons.has(id):
			continue
		var entry: Array = _names[id]
		var title := String(entry[1])
		if id == &"stage_quality":
			title = "画质（换房生效）"
		entry[0].text = english.get(String(id), LocaleCatalog.translate(title)) if en else title
	for id in s._toggles:
		s._sync_toggle(id)
	var options := {
		&"display_fit": ["Adaptive", "Expanded", "Integer pixels"] if en else ["等比自适应", "扩展视野", "整数像素"],
		&"vsync": ["Off", "On"] if en else ["关", "开"],
		&"stage_quality": ["Detail 1440p", "Fast 720p"] if en else ["精细 1440p", "流畅 720p"],
	}
	for id in options:
		if not s._display_choices.has(id):
			continue
		var choice: OptionButton = s._display_choices[id]
		for i in options[id].size():
			choice.set_item_text(i, options[id][i])
	_update_cue()


func set_power(amount: float) -> void:
	_tube.set_shader_parameter("power", amount)
	_ui.modulate.a = smoothstep(0.68, 1.0, amount)


func boot(animate: bool) -> void:
	if _boot_tween != null:
		_boot_tween.kill()
	# The desk tube is already lit when the native controls take over.
	set_power(1.0)
	if animate:
		_ui.modulate.a = 0.0
		_boot_tween = create_tween()
		_boot_tween.tween_property(_ui, "modulate:a", 1.0, 0.25)
