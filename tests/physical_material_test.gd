extends TestCase
## 实物化不能把界面做坏：当前基线是 HD 锻铁台面（assets/ui/unified/ui_*_hd.png）
## 配浅墨，而不是已退役的羊皮纸 + 深墨像素画。断言相应升级，强度不降：
## 仍然验证可读对比度、九宫格切片、作者资源与真实尺寸。

const Objects := preload("res://scripts/ui/ui_object.gd")

## 浅色字压在深色锻铁台面上；旧基线是深墨压在羊皮纸上。
const SURFACE_KEYS := [&"HeadLabel", &"BodyLabel", &"FootnoteLabel", &"MenuItemLabel"]


func _luminance(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()


func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_paper_theme_has_ink_without_scene_font_outline_and_reuses_cache() -> void:
	# 名称保留旧用例身份；"paper theme" 现在是锻铁台面主题。
	for kind in [Objects.Kind.LEDGER, Objects.Kind.JOURNAL, Objects.Kind.LETTER]:
		var theme := Objects.surface_theme(kind)
		eq(theme, Objects.surface_theme(kind))
		var surface: Color = Objects.PAL["parchment_base"]
		ok(_luminance(surface) < 0.05, "smoked-iron surface stays dark (%.3f)" % _luminance(surface))
		for type in SURFACE_KEYS:
			eq(theme.get_constant("outline_size", type), 0)
			var ink := theme.get_color("font_color", type)
			ok(_luminance(ink) > _luminance(surface),
					"%s ink stays lighter than the iron surface" % type)
			var contrast := _contrast(surface, ink)
			ok(contrast >= 4.5, "%s ink contrast on the iron page is %.2f" % [type, contrast])
			almost(theme.get_color("font_shadow_color", type).a, 0.0, 0.001)


func test_setting_ink_and_controls_stay_on_their_respective_pages() -> void:
	var settings := SettingsScreen.new()
	add_child(settings)
	settings.open()
	await flush(3)
	var card := settings.get_node("ModalRoot/Card") as Control
	var slider := settings.slider_for(&"Master")
	var name_label := slider.get_parent().get_node("Name") as Label
	var spine := card.global_position.x + card.size.x * 0.5
	ok(name_label.get_global_rect().position.x > spine + 12.0,
			"setting names and values share the right folio")
	ok(slider.get_global_rect().position.x > spine + 12.0)
	# 旧基线要求"深墨"（luminance < 0.22）；HD 台面改成深底浅字，
	# 可读性约束改为与台面基色的双向对比度 ≥ 4.5。
	ok(_contrast(Objects.PAL["parchment_base"], name_label.get_theme_color("font_color")) >= 4.5,
			"setting names use readable ink on the iron page")
	ok(settings.get_node("ModalRoot/SceneCopy") is BackBufferCopy)
	ok(settings.get_node("ModalRoot/SceneBlur").material is ShaderMaterial)
	var tabs := settings.get_node("ModalRoot/Card/Content/Body/Column/Tabs") as HBoxContainer
	for i in 4:
		var tab := tabs.get_child(i) as Button
		ok(tab.get_global_rect().position.y < card.global_position.y,
				"the clickable cloth bookmark emerges above the book")
		ok(tab.get_global_rect().end.y > card.global_position.y,
				"the cloth bookmark remains tucked into the page")
		tab.pressed.emit()
		eq(settings.current_tab(), i, "the cloth itself changes the active folio")
		await flush(2)
		for item in settings.get_node("ModalRoot/Card/Content/Body/Column/Pages").find_children("Name", "Label", true, false):
			var entry := item as Label
			if entry.is_visible_in_tree():
				eq(entry.get_line_count(), 1, "setting name stays on one ink line: " + entry.text)
	settings.show_tab(SettingsScreen.TAB_KEYS)
	await flush(2)
	var page := settings.get_node("ModalRoot/Card/Content/Body/Column/Pages") as Control
	ok(page.get_global_rect().position.x > spine + 12.0,
			"all four tabs keep their editable entries on the right page")
	settings.close()
	settings.queue_free()
	await flush(1)


func test_baked_object_materials_bind_to_the_authored_surfaces() -> void:
	# 当前所有权材质：HD 重绘的统一锻铁实物面（旧基线是 assets/ui/objects/*.png 1x 像素图）。
	var expected := {
		Objects.Kind.BOARD: ["ui_board_hd.png", Vector2(768.0, 512.0), 28.0],
		Objects.Kind.LEDGER: ["ui_ledger_hd.png", Vector2(768.0, 512.0), 28.0],
		Objects.Kind.PLATE: ["ui_plate_hd.png", Vector2(768.0, 512.0), 28.0],
		Objects.Kind.JOURNAL: ["ui_journal_hd.png", Vector2(768.0, 512.0), 28.0],
		Objects.Kind.LETTER: ["ui_letter_hd.png", Vector2(512.0, 512.0), 24.0],
	}
	for kind in expected:
		var sb := Objects.style_box(kind, Vector2(420.0, 300.0))
		ok(sb is StyleBoxTexture, "kind %d returns a textured material shell" % kind)
		if sb is StyleBoxTexture:
			var sheet := sb as StyleBoxTexture
			var tex := sheet.texture
			ok(tex != null, "kind %d binds a real authored texture" % kind)
			if tex != null:
				var name: String = expected[kind][0]
				var want_size: Vector2 = expected[kind][1]
				var want_slice: float = expected[kind][2]
				eq(String(tex.get_meta(&"source_path", tex.resource_path)),
						"res://assets/ui/unified/" + name,
						"kind %d consumes the authored %s surface" % [kind, name])
				eq(tex.get_size(), want_size, "kind %d preserves the authored HD dimensions" % kind)
				# 九宫格切片必须对称且按 authored margin 走，拉伸时四角不会变形。
				eq(sheet.texture_margin_left, sheet.texture_margin_right,
						"kind %d keeps symmetric horizontal slices" % kind)
				eq(sheet.texture_margin_top, sheet.texture_margin_bottom,
						"kind %d keeps symmetric vertical slices" % kind)
				eq(sheet.texture_margin_left, want_slice,
						"kind %d keeps the authored nine-slice margin" % kind)
				var image := tex.get_image()
				ok(image.get_used_rect().size.x > 0 and image.get_used_rect().size.y > 0,
						"kind %d material has non-empty authored pixels" % kind)


func test_notes_outer_carrier_is_clear_while_paper_and_light_are_baked() -> void:
	# 旧基线：notes 外载纸透明、四张纸由程序画出，所以断言"没有第五张纸"。
	# 新基线：四张操典纸和暂停菜单行程签共用同一张烘焙锻铁插片材质
	# （ui_inset_dark_hd.png），不再有透明外载纸；改为钉住这张 authored 材质
	# 与它自己的内边距，并保留"光洗是克制的覆盖层"检查。
	const FORGED_INSET := "res://assets/ui/unified/ui_inset_dark_hd.png"
	var tag := Objects.journey_tag_style_box()
	ok(tag != null and tag.texture != null, "journey tag has a baked material")
	if tag != null and tag.texture != null:
		eq(String(tag.texture.get_meta(&"source_path", tag.texture.resource_path)), FORGED_INSET,
				"journey tag uses the authored forged inset")
		eq(tag.texture.get_size(), Vector2(512.0, 512.0))
		eq(tag.texture_margin_left, tag.texture_margin_right,
				"journey tag slices stay symmetric")
	var notes := Objects.style_box(Objects.Kind.NOTES, Vector2(420.0, 300.0))
	ok(notes.texture != null, "notes outer carrier has a baked material")
	if notes.texture != null:
		eq(String(notes.texture.get_meta(&"source_path", notes.texture.resource_path)), FORGED_INSET,
				"the four instruction sheets share the authored forged inset")
		eq(notes.texture.get_size(), Vector2(512.0, 512.0))
		var notes_img := notes.texture.get_image()
		eq(notes_img.get_used_rect(), Rect2i(Vector2i.ZERO, notes_img.get_size()),
				"each sheet sits on a real baked inset, not an empty carrier")
		eq(notes.texture_margin_left, 24.0, "notes keep the authored nine-slice margin")
		eq(notes.content_margin_left, 32.0, "notes keep their own content inset")
	var wash := Objects.light_wash(Objects.Kind.LEDGER, Vector2(320.0, 240.0))
	var wash_image := wash.texture.get_image()
	var max_alpha := 0.0
	for y in wash_image.get_height():
		for x in wash_image.get_width():
			max_alpha = maxf(max_alpha, wash_image.get_pixel(x, y).a)
	ok(max_alpha <= 0.14, "baked material light wash remains a restrained overlay (%.3f)" % max_alpha)
	wash.queue_free()
	await flush(1)
