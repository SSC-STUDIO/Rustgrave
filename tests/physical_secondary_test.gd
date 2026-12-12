extends TestCase
## 实物化不能破坏选章、已见提示与当前键位，也不能让书页跨过中缝。
## 当前物理材质基线是 HD 锻铁插片（ui_inset_dark_hd.png）+ 浅墨，
## 旧断言里的羊皮纸冲孔/深墨坐标已随材质迁移升级，检查强度不变。

const Objects := preload("res://scripts/ui/ui_object.gd")

var _flags_before: PackedStringArray
var _save_path_before: String


func _contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance()
	var lb := b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func setup() -> void:
	_flags_before = SaveData.flags.duplicate()
	_save_path_before = SaveData.save_path
	SaveData.save_path = "user://physical_secondary_%d.cfg" % Time.get_ticks_usec()
	SaveData.flags.clear()


func teardown() -> void:
	SaveData.flags = _flags_before
	SaveData.save_path = _save_path_before
	Director.resume()
	get_tree().paused = false


func test_controls_four_papers_preserve_bound_keys_and_scroll_input() -> void:
	var screen := ControlsPanel.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var grid := screen.get_node("ModalRoot/Card/Content/Body/Scroll/Column/Grid") as GridContainer
	eq(grid.get_child_count(), 4, "four independently laid out sheets")
	var viewport := screen.get_node("ModalRoot/Card/Content/Body/Scroll") as ScrollContainer
	for note in grid.get_children():
		ok(note is PanelContainer, "each group owns its paper panel")
		var style: StyleBox = (note as PanelContainer).get_theme_stylebox("panel")
		ok(style is StyleBoxTexture, "paper uses the cached material texture")
		ok((style as StyleBoxTexture).modulate_color.a > 0.99, "paper does not reveal menu text underneath")
		var pin := note.get_node_or_null("PaperPin")
		ok(pin != null, "each paper has a real installed brass pin")
		if pin != null:
			var center: Vector2 = pin.call("pin_center")
			var sheet_style := style as StyleBoxTexture
			# 统一锻铁插片没有旧纸的固定冲孔；黄铜销钉铆在九宫格插片顶栏正中，
			# 跟随卡片宽度居中（旧基线依赖 paper.png 里 x=204 的冲孔）。
			eq(String(sheet_style.texture.get_meta(&"source_path", sheet_style.texture.resource_path)),
					"res://assets/ui/unified/ui_inset_dark_hd.png",
					"paper uses the authored forged-inset surface")
			eq(sheet_style.texture_margin_left, sheet_style.texture_margin_right,
					"forged inset slices stay symmetric")
			eq(center, Vector2(note.size.x * 0.5, 16.0).snapped(Vector2(2, 2)),
					"pin sits on the centre of the nine-sliced inset top rail")
			ok(center.x > 16.0 and center.x < note.size.x - 16.0, "pin remains inside the paper contour")
		ok(note.position.y + note.size.y <= viewport.size.y,
				"all four sheets fit the initial instruction viewport: %s within %s" % [note.get_rect(), viewport.size])
		var inner := note.get_node("Inner") as VBoxContainer
		# The paper's transparent/deckled contour extends 16 design pixels from
		# its rectangle. Another 24 keeps 12 real pixels clear at half UI scale.
		var face := Rect2(Vector2(16.0, 16.0), note.size - Vector2(32.0, 32.0))
		ok(inner.position.x >= face.position.x + 24.0, "ink leaves real paper space at the left torn edge")
		ok(inner.position.y >= face.position.y + 24.0, "headings sit below the paper's top edge")
		ok(inner.position.x + inner.size.x <= face.end.x - 24.0, "keycaps leave real paper space at the right edge")
		ok(inner.position.y + inner.size.y <= face.end.y - 24.0, "last lines remain above the paper's bottom edge")
		for row in inner.get_children():
			var keys := row.get_node_or_null("Keys") as HBoxContainer
			if keys != null:
				ok(keys.position.x + keys.size.x <= row.size.x + 1.0, "keycaps remain inside their paper row")
				eq((row.get_node("Action") as Label).get_theme_font_size("font_size"), 24,
						"descriptions keep their readable 24px type")
	almost(grid.get_child(0).size.x, grid.get_child(1).size.x, 1.0, "both paper columns have equal width")
	eq(screen.key_text(1), KeyLabels.label(&"jump"), "paper prints the live jump binding")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	(screen.get_node("ModalRoot") as Control).gui_input.emit(wheel)
	ok(screen.visible, "wheel scrolling does not dismiss the instructions")
	screen.close()
	await get_tree().process_frame
	ok(not screen.visible, "Esc close contract still reaches hidden state")
	screen.queue_free()
	await get_tree().process_frame


func test_journal_directory_turns_to_seen_lesson_without_crossing_gutter() -> void:
	HintService.mark_seen(&"swing")
	HintService.mark_seen(&"dash")
	var screen := TutorialRecall.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	eq(screen.entry_count(), 2, "journal lists only the two seen lessons")
	var split := screen.get_node("ModalRoot/Card/Content/Body/Split") as HBoxContainer
	var directory := split.get_node("Scroll") as ScrollContainer
	var page := split.get_node("Card") as PanelContainer
	ok(directory.position.x + directory.size.x < page.position.x, "directory and lesson leave a real gutter")
	ok(absf((directory.position.x + directory.size.x + page.position.x) * 0.5 - split.size.x * 0.5) <= 2.0,
			"the two columns align with the book spine")
	var menu := directory.get_node("List") as MenuList
	for item in menu.items():
		ok((item as MenuItem).ink, "lesson navigation uses ink on paper")
	menu.select(1, false)
	var heading := page.get_node("Lesson/LessonTitle") as Label
	var body := page.get_node("Lesson/LessonBody") as Label
	eq(heading.text, "冲刺", "moving the directory selects the matching lesson")
	eq(body.text, KeyLabels.format(String(HintService.CATALOG[&"dash"]["text"])), "lesson uses current bound key text")
	screen.close()
	screen.queue_free()
	await get_tree().process_frame


func test_map_punch_selection_keeps_chapter_dossier_in_sync() -> void:
	var screen := MapScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await get_tree().process_frame
	var route := screen.get_node("ModalRoot/Card/Content/Body/Column/Route") as Control
	var order := ChapterText.order()
	var geometry := MapScreen.RouteRail.geometry(route.size.x, order.size())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var index := mini(1, order.size() - 1)
	click.position = Vector2(geometry.x + float(maxi(index, 0)) * geometry.y, MapScreen.RAIL_NODE_Y)
	route.call("_gui_input", click)
	var plate := screen.get_node("ModalRoot/Card") as Control
	if index >= 0:
		eq(screen.selected_chapter(), order[index], "a punched chapter can be selected by mouse")
		var hole: Vector2 = route.call("hole_center", index)
		ok(route.global_position.y + hole.y <= plate.global_position.y + 80.0,
				"interactive chapter holes occupy the plate's top edge")
		eq(route.call("hole_at_position", click.position), index, "painted hole and mouse target share one centre")
		eq(route.call("hole_at_position", click.position + Vector2(0.0, 50.0)), -1,
				"clicking the act engraving below a hole does not select it")
		click.position += Vector2(0.0, 50.0)
		route.call("_gui_input", click)
		eq(screen.selected_chapter(), order[index], "clicking outside the chapter hole keeps selection")
		ok(bool(route.call("selected_hole_is_burning")), "selection heats the actual punched hole")
	else:
		eq(screen.selected_chapter(), "", "empty chapters have no selection")
		eq(route.call("hole_at_position", click.position), -1, "empty route has no clickable hole")
		ok(not bool(route.call("selected_hole_is_burning")), "empty route has no burning selection")
	var dossier := screen.get_node("ModalRoot/Card/Content/Body/Column/Middle/Dossier") as PanelContainer
	ok(dossier.get_theme_stylebox("panel") is StyleBoxTexture, "dossier is a paper attachment")
	var pins := dossier.get_node("Pins")
	var pin_positions: Array[Vector2] = pins.call("pin_positions")
	eq(pin_positions.size(), 4, "chapter paper has four visible metal nails")
	for pin in pin_positions:
		ok(Rect2(Vector2(12.0, 12.0), dossier.size - Vector2(24.0, 24.0)).has_point(pin),
				"paper nails are seated inside the real paper contour")
	var chapter := dossier.get_node("DossierBox/ChapterName") as Label
	eq(chapter.text, ChapterText.name_of(order[index]) if index >= 0 else "", "pinned chapter note follows route selection")
	# 旧基线是深墨压羊皮纸（luminance < 0.2）；HD 锻铁面改成浅墨压深底，
	# 可读性约束升级为与台面基色的双向对比度 ≥ 4.5。
	ok(_contrast(Objects.PAL["parchment_base"], chapter.get_theme_color("font_color")) >= 4.5,
			"chapter note uses readable ink on the forged-iron paper")
	screen.close()
	screen.queue_free()
	await get_tree().process_frame


## 操作说明要覆盖新增玩法：技能施法语义、3D 竞技场键位、触控板对等键。
func test_controls_document_arena_and_skill_parity() -> void:
	var screen := ControlsPanel.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await flush(4)
	var skill_row := screen.find_child("Row6", true, false)
	var touch_row := screen.find_child("Row11", true, false)
	ok(skill_row != null and touch_row != null, "skill and touch rows exist")
	if skill_row != null:
		var skill_text := (skill_row.get_node("Action") as Label).text
		ok(skill_text.contains("无敌"), "skill row documents the cast iframe: %s" % skill_text)
	if touch_row != null:
		var touch_text := (touch_row.get_node("Action") as Label).text
		ok(touch_text.contains("触控") or touch_text.contains("钩"), "touch row stays documented: %s" % touch_text)
	var hint := screen.find_child("Hint", true, false) as Label
	ok(hint != null, "footer hint exists")
	if hint != null:
		ok(hint.text.contains("竞技场"), "footer documents the 3D arena keys: %s" % hint.text)
		ok(hint.text.contains("Q/R"), "footer documents arena hero skills: %s" % hint.text)
		ok(hint.text.contains("Esc"), "footer documents arena pause: %s" % hint.text)
		ok(hint.text.contains("技/图/装"), "footer documents the touch parity keys: %s" % hint.text)
	screen.close()
	await flush(2)
	screen.queue_free()
	await flush(1)
