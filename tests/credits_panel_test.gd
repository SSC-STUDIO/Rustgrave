extends TestCase
## 制作成员：CreditsRoster 名录 → 标题屏页脚「制作成员」按钮 → CreditsPanel 模态卡；
## 结局滚动字幕也带上同一份名录。

const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
const Storyboards := preload("res://scripts/data/storyboards.gd")


func setup() -> void:
	Director._set_lock(false)
	TitleWorld.forced_state = {}


func teardown() -> void:
	TitleWorld.forced_state = {}


func _open_title() -> TitleScreen:
	var packed := load(TITLE_SCENE) as PackedScene
	var title := packed.instantiate() as TitleScreen
	add_child(title)
	await get_tree().process_frame
	await get_tree().process_frame
	title.skip_intro()
	return title


func _find_member(name_zh: String) -> Dictionary:
	for m in CreditsRoster.members():
		if String(m.get("name_zh", "")) == name_zh:
			return m
	return {}


func test_roster_has_chen_runsen_and_wang_zanyuan_with_photos_and_school() -> void:
	eq(CreditsRoster.members().size(), 2, "名录目前包含两位开发成员")
	for spec in [
		{"name_zh": "陈润森", "name_en": "Chen Runsen", "school": "杨思高级中学"},
		{"name_zh": "王赞媛", "name_en": "", "school": "杨思高级中学"},
	]:
		var zh := String(spec["name_zh"])
		var m := _find_member(zh)
		ok(not m.is_empty(), "名录里有 %s" % zh)
		if m.is_empty():
			continue
		var photo := String(m.get("photo", ""))
		ok(ResourceLoader.exists(photo), "%s 的照片资源存在: %s" % [zh, photo])
		ok(load(photo) is Texture2D, "%s 的照片能作为贴图载入" % zh)
		eq(CreditsRoster.school_of(m), String(spec["school"]), "%s 所属学校为杨思高级中学" % zh)
		eq(CreditsRoster.display_name(m, false), zh, "%s 中文界面显示中文名" % zh)
		if String(spec["name_en"]) != "":
			eq(CreditsRoster.display_name(m, true), String(spec["name_en"]), "%s 英文界面显示英文名" % zh)
			eq(CreditsRoster.secondary_name(m, false), String(spec["name_en"]), "%s 中文界面第二行显示英文名" % zh)


func test_display_name_falls_back_between_languages() -> void:
	var zh_only := {"name_zh": "测试", "name_en": ""}
	eq(CreditsRoster.display_name(zh_only, true), "测试", "无英文名时英文界面退回中文名")
	eq(CreditsRoster.secondary_name(zh_only, false), "", "无英文名时中文界面不写第二行")
	var both := {"name_zh": "测试", "name_en": "Test"}
	eq(CreditsRoster.display_name(both, true), "Test")
	eq(CreditsRoster.secondary_name(both, true), "测试")
	eq(CreditsRoster.secondary_name(both, false), "Test")
	eq(CreditsRoster.role_of({}), CreditsRoster.DEFAULT_ROLE, "缺分工时写默认分工")


func test_credits_scroll_includes_roster_and_school() -> void:
	var shots := Storyboards.shots(Storyboards.CREDITS)
	if shots.is_empty():
		ok(Storyboards.CREDITS_LINES.is_empty(), "没有分镜时片尾字幕也为空")
		ok(not CreditsRoster.members().is_empty(), "独立制作成员名录仍然可用")
		return
	var lines: Array = shots[0].get("scroll", [])
	ok(lines.has("制 作 成 员"), "滚动字幕带「制作成员」标题")
	var has_chen := false
	var has_wang := false
	for line in lines:
		var text := String(line)
		if text.contains("陈润森") and text.contains("Chen Runsen") and text.contains("杨思高级中学"):
			has_chen = true
		if text.contains("王赞媛") and text.contains("杨思高级中学"):
			has_wang = true
	ok(has_chen, "滚动字幕里有陈润森 · Chen Runsen · 杨思高级中学")
	ok(has_wang, "滚动字幕里有王赞媛 · 杨思高级中学")


func test_footer_button_opens_and_closes_credits_panel() -> void:
	var title: TitleScreen = await _open_title()
	var button := title.find_child("CreditsButton", true, false) as Button
	ok(button != null, "页脚有「制作成员」按钮")
	ok(button.get_parent().name == "CreditBand", "按钮挂在页脚 CreditBand 下")
	var panel := title.credits_panel()
	ok(panel != null, "标题屏建好了成员页")
	ok(not title.credits_open(), "默认不打开")
	title.open_credits()
	await get_tree().process_frame
	await get_tree().process_frame
	ok(title.credits_open(), "按钮打开成员页")
	ok(title.sub_screen_open(), "成员页算作模态：菜单暂停")
	eq(panel.member_count(), CreditsRoster.members().size(), "每位成员一张卡")

	for spec in [
		{"node": "Member_chen_runsen", "name": "陈润森", "second": "Chen Runsen"},
		{"node": "Member_wang_zanyuan", "name": "王赞媛", "second": ""},
	]:
		var card := panel.find_child(String(spec["node"]), true, false) as Control
		ok(card != null, "%s 卡片在" % spec["name"])
		if card != null:
			ok(card.find_child("Photo", true, false) is TextureRect, "%s 卡片上有照片" % spec["name"])
			eq((card.find_child("Name", true, false) as Label).text, String(spec["name"]), "%s 卡片写中文名" % spec["name"])
			var sec := card.find_child("SecondaryName", true, false) as Label
			if String(spec["second"]) != "":
				ok(sec != null and sec.text == String(spec["second"]), "%s 卡片写英文名" % spec["name"])
			else:
				ok(sec == null, "%s 无英文名时不写空行" % spec["name"])
			var school := card.find_child("School", true, false) as Label
			ok(school != null and school.text.contains("杨思高级中学") and school.text.contains("学生"),
					"%s 卡片写明杨思高级中学 · 学生" % spec["name"])
			var role := card.find_child("Role", true, false) as Label
			ok(role != null and role.text == CreditsRoster.DEFAULT_ROLE, "%s 卡片显示分工" % spec["name"])

	var scroll := panel.find_child("MemberScroll", true, false) as ScrollContainer
	ok(scroll != null, "成员滚动容器存在")
	if scroll != null:
		var vbar := scroll.get_v_scroll_bar()
		ok(vbar == null or not vbar.visible, "两位成员在面板内完整排开，不出现竖向裁剪/滚动条")

	panel.close()
	await get_tree().create_timer(0.8).timeout
	ok(not title.credits_open(), "Esc / 返回 关闭成员页")
	ok(not title.sub_screen_open(), "关闭后菜单恢复")
	title.queue_free()
	await get_tree().process_frame


func test_credits_button_and_panel_localize_and_fit_text_scales() -> void:
	var original_locale := Settings.locale()
	var original_scale := Settings.assist(&"text_scale")
	var title: TitleScreen = await _open_title()
	for scale_f in [0.85, 1.0, 1.35]:
		Settings.set_value(&"text_scale", scale_f, false)
		await get_tree().process_frame
		var btn := title.find_child("CreditsButton", true, false) as Button
		ok(btn != null, "字号 %.2f 下 CreditsButton 存在" % scale_f)
		if btn != null:
			var rect := title.design_rect(btn)
			ok(TitleScreen.FOOTER_RECT.encloses(rect),
					"CreditsButton 在字号 %.2f 时完整落在页脚带内: %s" % [scale_f, rect])
	Settings.set_locale("en", false)
	await get_tree().process_frame
	var btn_en := title.find_child("CreditsButton", true, false) as Button
	eq(btn_en.text, "CREDITS", "英文界面页脚按钮切为 CREDITS")
	title.open_credits()
	await get_tree().process_frame
	var panel := title.credits_panel()
	var chen_card := panel.find_child("Member_chen_runsen", true, false)
	ok(chen_card != null, "英文界面下陈润森卡片存在")
	if chen_card != null:
		eq((chen_card.find_child("Name", true, false) as Label).text, "Chen Runsen", "英文界面主名显示 Chen Runsen")
		eq((chen_card.find_child("SecondaryName", true, false) as Label).text, "陈润森", "英文界面副名显示陈润森")
		var school := chen_card.find_child("School", true, false) as Label
		ok(school != null and school.text.contains("Yangsi High School") and school.text.contains("Student"),
				"英文界面学校写明 Yangsi High School · Student")
	Settings.set_locale(original_locale, false)
	Settings.set_value(&"text_scale", original_scale, false)
	title.queue_free()
	await get_tree().process_frame
