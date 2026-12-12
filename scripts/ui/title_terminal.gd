extends Control
## Close-up of the bridge computer. The pause screen keeps the portable panel.
## All four pages use the actual SettingsScreen widgets, focus links and signals.

const SHELL := preload("res://assets/hd/title/terminal_shell.webp")
const GLASS := preload("res://assets/shaders/title_terminal.gdshader")
# The physical case fills this fraction of the UI at the end of the tracking shot.
const MATCH_SCALE := 0.54
const FACE := Rect2(146, 54, 908, 548)
const INK := Color("#BAF2CC")
const DIM := Color("#7DB79B")
const AMBER := Color("#FFD18C")
const LINE := Color("#519073", 0.50)
const BLOCK := Color("#0A2922")
const ACTIVE := Color("#A7EEBF")
const ROW_Y := 194.0
const ROW_H := 277.0
const LEFT := 200.0
const WIDTH := 800.0

var _ui: Control
var _tube: ShaderMaterial
var _header: Label
var _status: Label
var _cue: Label
var _scroll: ScrollContainer
var _audio: Control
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
	frame.size = Vector2(1200, 700)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_tube = _glass(false)
	_ui = Control.new()
	_ui.size = frame.size
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_ui.draw.connect(_draw_rails)
	_header = _text(Rect2(248, 74, 420, 42), 25, INK)
	_status = _text(Rect2(685, 76, 315, 40), 15, DIM, true)
	_cue = _text(Rect2(826, 480, 170, 34), 14, AMBER, true)
	s._book_tabs.add_theme_constant_override("separation", 8)
	for tab in s._tab_buttons:
		_button(tab)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(100, 52)
		tab.add_theme_font_size_override("font_size", 19)
	_place(s._book_tabs, Rect2(LEFT, 126, WIDTH, 52))
	_place(s._page_host, Rect2(LEFT, ROW_Y, WIDTH, ROW_H))
	_place(s._hint, Rect2(LEFT + 4, 478, 620, 38))
	s._hint.add_theme_font_size_override("font_size", 15)
	s._hint.add_theme_color_override("font_color", DIM)
	s._hint.max_lines_visible = 2
	s._hint.clip_text = true
	_place(s._book_footer, Rect2(LEFT + 270, 520, WIDTH - 270, 52))
	for b in [s._back, s._reset_keys, s._switch_controls_btn]:
		_button(b)
		b.custom_minimum_size = Vector2(182, 52)
		b.add_theme_font_size_override("font_size", 16)
	_place(s._switch_controls_btn, Rect2(LEFT, 520, 200, 52))
	s._switch_controls_btn.visible = s._open_controls_cb.is_valid()
	_audio = Control.new()
	_audio.name = "Monitor"
	_audio.position = Vector2(LEFT + 493, ROW_Y)
	_audio.size = Vector2(307, ROW_H)
	_audio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_audio)
	var meters := s._book_column.find_child("ControlRoomMeters", true, false) as Control
	meters.reparent(_audio, false)
	meters.position = Vector2(8, 2)
	meters.size = Vector2(291, 64)
	s._output_meter.reparent(_audio, false)
	s._output_meter.position = Vector2(0, 71)
	s._output_meter.size = Vector2(307, 206)
	s._output_meter.bezel = null
	for id in s._row_plates:
		_restyle_row(s, id)
	for page in s._pages:
		var scroll := page.get_parent() as ScrollContainer
		var bar := scroll.get_v_scroll_bar()
		bar.add_theme_stylebox_override("scroll", _style(BLOCK))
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
	mat.set_shader_parameter("overlay", overlay)
	rect.material = mat
	add_child(rect)
	return mat


func _text(bounds: Rect2, points: int, col: Color, right := false) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.add_theme_color_override("font_color", col)
	label.add_theme_font_size_override("font_size", points)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	_ui.add_child(label)
	return label


func _draw_rails() -> void:
	var x := LEFT
	for h in [10, 20, 30, 16, 24, 10]:
		_ui.draw_rect(Rect2(x, 95.0 - h * 0.5, 3.0, h), ACTIVE)
		x += 6.0
	for y in [117.0, 185.0, 476.0]:
		_ui.draw_line(Vector2(LEFT, y), Vector2(LEFT + WIDTH, y), LINE)
		_ui.draw_rect(Rect2(LEFT, y - 1, 6, 3), DIM)
		_ui.draw_rect(Rect2(LEFT + WIDTH - 6, y - 1, 6, 3), DIM)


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
		sb.set_border_width_all(1)
		sb.border_color = border
	sb.set_corner_radius_all(3)
	return sb


func _button(b: Button) -> void:
	for decoration in b.get_children():
		if decoration is CanvasItem:
			decoration.hide()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _style(BLOCK, LINE))
	b.add_theme_stylebox_override("hover", _style(Color("#23503F"), DIM))
	b.add_theme_stylebox_override("pressed", _style(ACTIVE))
	b.add_theme_stylebox_override("hover_pressed", _style(ACTIVE))
	b.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, AMBER))
	for key in ["font_color", "font_focus_color", "font_hover_color"]:
		b.add_theme_color_override(key, INK)
	for key in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, BLOCK)
	b.add_theme_constant_override("outline_size", 0)


func _restyle_row(s: SettingsScreen, id: StringName) -> void:
	var plate: Control = s._row_plates[id]
	var row := plate.get_parent() as Control
	plate.hide()
	if s._row_accents.has(id):
		s._row_accents[id].hide()
	var highlight := Panel.new()
	highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highlight.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_child(highlight)
	row.move_child(highlight, 0)
	_rows[id] = highlight
	focus_row(id, false)
	row.custom_minimum_size = Vector2(468 if s.BUS_NAMES.has(id) else 778, 64)
	var label := row.find_child("Name", true, false) as Label
	_names[id] = [label, label.text]
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 18)
	label.custom_minimum_size.x = 106 if s.BUS_NAMES.has(id) else 230
	if s._display_choices.has(id):
		var opt: OptionButton = s._display_choices[id]
		opt.fit_to_longest_item = false
		opt.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		opt.add_theme_constant_override("h_separation", 14)
		opt.custom_minimum_size.y = 52.0
		opt.add_theme_stylebox_override("normal", _style(BLOCK))
		for state in ["focus", "hover", "pressed"]:
			opt.add_theme_stylebox_override(state, _style(Color("#214234"), LINE))
		return
	var cell: Control = s._value_cells[id]
	cell.self_modulate.a = 0.0
	var value := cell.get_node("Value") as Label
	value.add_theme_font_size_override("font_size", 19)
	value.add_theme_color_override("font_color", AMBER)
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
	var bars := 32
	var w := slider.size.x / float(bars)
	var end := slider.ratio * (slider.size.x - 10.0) + 5.0
	for i in bars:
		var lit := (float(i) + 0.5) / bars <= slider.ratio
		slider.draw_rect(Rect2(i * w, slider.size.y * 0.5 - 6, w - 2, 12), ACTIVE if lit else Color("#32594A"))
	slider.draw_rect(Rect2(end - 2, slider.size.y * 0.5 - 11, 4, 22), AMBER)


func focus_row(id: StringName, focused: bool) -> void:
	if _rows.has(id):
		var sb := _style(Color("#244D3B") if focused else Color("#0C241F", 0.64))
		if focused:
			sb.border_width_left = 4
			sb.border_color = AMBER
		_rows[id].add_theme_stylebox_override("panel", sb)


func set_page(s: SettingsScreen) -> void:
	_audio.visible = s._tab == s.TAB_AUDIO
	s._page_host.size.x = 468.0 if _audio.visible else WIDTH
	_scroll = s._pages[s._tab].get_parent() as ScrollContainer
	_update_cue()


func _update_cue() -> void:
	if not is_instance_valid(_scroll):
		return
	var bar := _scroll.get_v_scroll_bar()
	_cue.text = SettingsScreen.scroll_cue(bar.value, bar.max_value - bar.page)


func translate_panel(s: SettingsScreen) -> void:
	var en := LocaleCatalog.is_english()
	_header.text = "BRIDGE TERMINAL" if en else "桥头控制室    /    设置"
	_status.text = "RG–04     •     ONLINE" if en else "RG–04     •     已连接"
	s._back.text = "Exit  [Esc]" if en else "退出终端   [Esc]"
	for id in _names:
		if s._key_buttons.has(id):
			continue
		var entry: Array = _names[id]
		var title := String(entry[1])
		var english := {"resolution":"Resolution", "display_fit":"Scaling", "stage_quality":"Quality · next room",
			"vsync":"VSync", "locale":"Language", "assist_incoming":"Damage taken", "assist_parry":"Parry window",
			"assist_toxin":"Toxin rate", "subtitle_speed":"Subtitle speed", "text_scale":"Text scale"}
		if id == &"stage_quality":
			title = "画质 · 换房生效"
		entry[0].text = english.get(String(id), LocaleCatalog.translate(title)) if en else title
	for id in s._toggles:
		s._sync_toggle(id)
	for id in [&"display_fit", &"vsync", &"stage_quality"]:
		var choice: OptionButton = s._display_choices[id]
		var options := [["Adaptive", "Expanded", "Integer pixels"], ["Off", "On"], ["Detail · 1440p", "Fast · 720p"]] if en else [["等比自适应", "扩展视野", "整数像素"], ["关", "开"], ["精细 · 1440p", "流畅 · 720p"]]
		var labels: Array = options[[&"display_fit", &"vsync", &"stage_quality"].find(id)]
		for i in labels.size():
			choice.set_item_text(i, labels[i])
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
