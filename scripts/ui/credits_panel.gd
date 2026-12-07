class_name CreditsPanel
extends CanvasLayer
## 制作成员页：标题屏页脚左侧「制作成员」打开的模态铁牌。
## 名录来自 CreditsRoster（与结局滚动字幕同一份）；每人一张小卡：
## 铁框照片（4:5）+ 名字 + 另一语言的名字 + 学校（学生）+ 分工。人多了自动换行，再多就在牌内滚动。

signal closed

const Modal := preload("res://scripts/ui/ui_modal.gd")
const ObjectKit := preload("res://scripts/ui/ui_object.gd")
const CARD_SIZE := Vector2(820.0, 610.0)
const MEMBER_W := 232.0
const PHOTO_SIZE := Vector2(156.0, 195.0)

## 照片外的一圈铁框：暗铁底、锈色内线，四角各一颗铆钉；聚焦/悬停时内线烧成余烬色。
class PortraitFrame:
	extends Control
	const IRON_DARK := Color("#1A1418")
	const IRON := Color("#3C343C")
	const RUST := Color(0.55, 0.30, 0.14, 0.9)
	var lit := false:
		set(value):
			if lit == value:
				return
			lit = value
			queue_redraw()
	var initial := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# 没有照片：铁牌上压一个姓氏首字。
		if initial != "":
			draw_rect(r.grow(-6.0), Color(0.09, 0.07, 0.08))
			var font := get_theme_default_font()
			if font != null:
				var fs := 72
				var w := font.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(font, Vector2((size.x - w) * 0.5, size.y * 0.5 + fs * 0.35), initial,
						HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.55, 0.36, 0.22, 0.9))
		draw_rect(r, IRON_DARK, false, 6.0)
		draw_rect(r.grow(-3.0), IRON, false, 2.0)
		draw_rect(r.grow(-6.0), UiKit.EMBER if lit else RUST, false, 1.0)
		for c in [Vector2(4.0, 4.0), Vector2(size.x - 4.0, 4.0),
				Vector2(4.0, size.y - 4.0), Vector2(size.x - 4.0, size.y - 4.0)]:
			draw_circle(c, 2.6, Color(0.30, 0.24, 0.22))
			draw_circle(c - Vector2(0.6, 0.6), 1.2, Color(0.62, 0.52, 0.46) if not lit else UiKit.EMBER)


var _root: Control
var _shell: Dictionary = {}
var _grid: HFlowContainer
var _close_button: Button
var _members: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	PresentationMetrics.bind_layer(self)


func _build() -> void:
	_shell = Modal.build(self, {
		"kicker": "锈 墓 · R U S T G R A V E",
		"title": "制 作 成 员",
		"object": ObjectKit.Kind.BOARD,
		"size": CARD_SIZE,
		"hint": "谢谢每一位把火添进炉里的人",
		"back": "Esc 返回",
	})
	_root = _shell["root"] as Control
	_root.theme = UiKit.extras_theme()
	var body := _shell["body"] as Control

	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.add_theme_constant_override("separation", 10)
	body.add_child(column)

	var scroll := ScrollContainer.new()
	scroll.name = "MemberScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var pad := MarginContainer.new()
	pad.name = "ScrollPad"
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 4)
	scroll.add_child(pad)

	_grid = HFlowContainer.new()
	_grid.name = "Members"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_grid.add_theme_constant_override("h_separation", 40)
	_grid.add_theme_constant_override("v_separation", 18)
	pad.add_child(_grid)

	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "返 回"
	_close_button.theme_type_variation = &"SettingsButton"
	_close_button.custom_minimum_size = Vector2(200.0, UiKit.TOUCH_MIN)
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.mouse_entered.connect(_close_button.grab_focus)
	_close_button.pressed.connect(close)
	buttons.add_child(_close_button)

	set_members(CreditsRoster.members())


## 换一份名录（测试 / 以后的动态名单用）；默认就是 CreditsRoster.MEMBERS。
func set_members(list: Array[Dictionary]) -> void:
	_members = list.duplicate()
	_rebuild_cards()


func _rebuild_cards() -> void:
	if _grid == null:
		return
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var english := LocaleCatalog.is_english()
	for member in _members:
		_grid.add_child(_member_card(member, english))


func _member_card(member: Dictionary, english: bool) -> Control:
	var scale_f := Settings.assist(&"text_scale")
	var name_size := mini(roundi(22.0 * scale_f), 25)
	var meta_size := mini(roundi(13.0 * scale_f), 15)

	var card := VBoxContainer.new()
	card.name = "Member_%s" % String(member.get("id", member.get("name_zh", "")))
	card.custom_minimum_size = Vector2(MEMBER_W, 0.0)
	card.add_theme_constant_override("separation", 3)
	card.mouse_filter = Control.MOUSE_FILTER_PASS

	var holder := Control.new()
	holder.name = "PortraitHolder"
	holder.custom_minimum_size = PHOTO_SIZE
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(holder)

	var frame := PortraitFrame.new()
	frame.name = "Frame"
	var tex := _load_photo(String(member.get("photo", "")))
	if tex != null:
		var photo := TextureRect.new()
		photo.name = "Photo"
		photo.texture = tex
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		photo.clip_contents = true
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.position = Vector2(6.0, 6.0)
		photo.size = PHOTO_SIZE - Vector2(12.0, 12.0)
		holder.add_child(photo)
	else:
		frame.initial = String(member.get("name_zh", member.get("name_en", "?"))).left(1)
	frame.size = PHOTO_SIZE
	holder.add_child(frame)
	card.mouse_entered.connect(func() -> void: frame.lit = true)
	card.mouse_exited.connect(func() -> void: frame.lit = false)

	# 名字区固定最低高度：有/无第二语言名时，下方的学校和分工行仍然平齐。
	var name_block := VBoxContainer.new()
	name_block.name = "NameBlock"
	name_block.custom_minimum_size = Vector2(0.0, 56.0)
	name_block.alignment = BoxContainer.ALIGNMENT_CENTER
	name_block.add_theme_constant_override("separation", 1)
	name_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_block)

	var name_label := UiKit.label(CreditsRoster.display_name(member, english), &"SubHeadLabel",
			HORIZONTAL_ALIGNMENT_CENTER)
	name_label.name = "Name"
	name_label.add_theme_font_size_override("font_size", name_size)
	name_label.modulate = UiKit.FORGED_IVORY
	name_block.add_child(name_label)
	var second := CreditsRoster.secondary_name(member, english)
	if second != "":
		var second_label := UiKit.label(second, &"TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
		second_label.name = "SecondaryName"
		second_label.add_theme_font_size_override("font_size", meta_size)
		second_label.modulate = UiKit.FORGED_ASH
		name_block.add_child(second_label)

	var school := CreditsRoster.school_of(member)
	if school != "":
		var school_text := "%s · %s" % [LocaleCatalog.translate(school), LocaleCatalog.translate("学生")]
		var school_label := UiKit.label(school_text, &"TinyLabel", HORIZONTAL_ALIGNMENT_CENTER)
		school_label.name = "School"
		school_label.add_theme_font_size_override("font_size", meta_size)
		school_label.modulate = UiKit.FORGED_ASH
		card.add_child(school_label)

	var role_label := UiKit.label(LocaleCatalog.translate(CreditsRoster.role_of(member)),
			&"TinyStrongLabel", HORIZONTAL_ALIGNMENT_CENTER)
	role_label.name = "Role"
	role_label.add_theme_font_size_override("font_size", meta_size)
	role_label.modulate = UiKit.EMBER_ASH
	card.add_child(role_label)
	return card


static func _load_photo(path: String) -> Texture2D:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# 刚放进来、编辑器还没导入的图：直接读文件，开发时也能看到。
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func open() -> void:
	if visible:
		return
	_refresh_locale()
	visible = true
	(_shell.get("play_intro") as Callable).call()
	GameContext.suppress_gameplay_input()
	UiKit.sfx(&"ui_select")
	if _close_button != null:
		_close_button.grab_focus.call_deferred()


func close() -> void:
	Modal.close_panel(self, _shell, closed)


func is_open() -> bool:
	return visible


func member_count() -> int:
	return _grid.get_child_count() if _grid != null else 0


func _refresh_locale() -> void:
	var tr_map := {
		"Kicker": "锈 墓 · R U S T G R A V E",
		"Title": "制 作 成 员",
	}
	var header := _root.find_child("Header", true, false)
	if header != null:
		for key in tr_map:
			var label := header.get_node_or_null(String(key)) as Label
			if label != null:
				label.text = LocaleCatalog.translate(String(tr_map[key]))
	var hint := _shell.get("hint") as Label
	if hint != null:
		hint.text = LocaleCatalog.translate("谢谢每一位把火添进炉里的人")
	var back := _shell.get("back") as Label
	if back != null:
		back.text = LocaleCatalog.translate("Esc 返回")
	if _close_button != null:
		_close_button.text = LocaleCatalog.translate("返 回")
	_rebuild_cards()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
