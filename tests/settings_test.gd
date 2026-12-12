extends TestCase
## Settings autoload: persistence, corrupt-file fallback, key rebinding, volume.
## Redirects the settings file and restores live InputMap / buses afterwards.

const TEST_PATH := "user://rustgrave_test_settings.cfg"

var _old_path := ""


func setup() -> void:
	_old_path = Settings.save_path
	Settings.save_path = TEST_PATH
	_remove(TEST_PATH)
	_remove(TEST_PATH + ".tmp")
	Settings.load_settings()


func teardown() -> void:
	Settings.reset_keys(false)
	Settings.save_path = _old_path
	Settings.load_settings()
	_remove(TEST_PATH)
	_remove(TEST_PATH + ".tmp")


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_defaults_without_a_file() -> void:
	ok(not Settings.load_settings(), "no file means defaults, not success")
	almost(Settings.shake_scale, 1.0)
	almost(Settings.flash_scale, 1.0)
	almost(Settings.volume_percent(&"Sfx"), 100.0)
	almost(Settings.volume_percent(&"Music"), 80.0)


func test_round_trip_keeps_volume_comfort_and_extra() -> void:
	Settings.set_volume_percent(&"Sfx", 35.0)
	Settings.set_shake_scale(0.25)
	Settings.set_flash_scale(0.0)
	Settings.set_value(&"hints_on", false)
	Settings.save_settings()
	ok(FileAccess.file_exists(TEST_PATH), "settings written")
	ok(not FileAccess.file_exists(TEST_PATH + ".tmp"), "temp file renamed away")
	Settings.shake_scale = 1.0
	Settings.flash_scale = 1.0
	Settings.set_volume_percent(&"Sfx", 100.0, false)
	ok(Settings.load_settings(), "valid file loads")
	almost(Settings.volume_percent(&"Sfx"), 35.0)
	almost(Settings.shake_scale, 0.25)
	almost(Settings.flash_scale, 0.0)
	eq(Settings.value(&"hints_on", true), false)


func test_corrupt_file_falls_back_to_defaults() -> void:
	# Syntactically valid but meaningless / empty files must not leak into the settings.
	# (A truly unparsable file makes ConfigFile log an engine error; the fallback path
	# is the same because load() simply returns non-OK.)
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("[meta]\nversion=\"nonsense\"\n[audio]\nSfx=\"loud\"\n")
	file.close()
	ok(not Settings.load_settings(), "garbage version rejected")
	almost(Settings.volume_percent(&"Master"), 100.0)
	almost(Settings.shake_scale, 1.0)
	file = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.close()
	ok(not Settings.load_settings(), "empty file rejected")
	var foreign := ConfigFile.new()
	foreign.set_value("meta", "version", 99)
	foreign.set_value("audio", "Sfx", 5.0)
	foreign.save(TEST_PATH)
	ok(not Settings.load_settings(), "foreign version rejected")
	almost(Settings.volume_percent(&"Sfx"), 100.0)


func test_out_of_range_values_are_clamped() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", Settings.VERSION)
	cfg.set_value("audio", "Sfx", 900.0)
	cfg.set_value("audio", "Music", -4.0)
	cfg.set_value("comfort", "shake", 7.0)
	cfg.save(TEST_PATH)
	ok(Settings.load_settings())
	almost(Settings.volume_percent(&"Sfx"), 100.0)
	almost(Settings.volume_percent(&"Music"), 0.0)
	almost(Settings.shake_scale, 1.0)


func test_non_finite_live_values_fall_back_to_safe_defaults() -> void:
	for number in [NAN, INF, -INF]:
		Settings.set_volume_percent(&"Music", number, false)
		Settings.set_shake_scale(number, false)
		Settings.set_flash_scale(number, false)
		almost(Settings.volume_percent(&"Music"), 80.0)
		almost(Settings.shake_scale, 1.0)
		almost(Settings.flash_scale, 1.0)
		var idx := AudioServer.get_bus_index(&"Music")
		ok(is_finite(AudioServer.get_bus_volume_db(idx)), "audio server receives finite dB")


func test_invalid_config_numbers_use_defaults() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", Settings.VERSION)
	cfg.set_value("audio", "Music", "loud")
	cfg.set_value("audio", "Sfx", Vector2.ONE)
	cfg.set_value("comfort", "shake", "none")
	cfg.set_value("comfort", "flash", false)
	eq(cfg.save(TEST_PATH), OK)
	ok(Settings.load_settings())
	almost(Settings.volume_percent(&"Music"), 80.0)
	almost(Settings.volume_percent(&"Sfx"), 100.0)
	almost(Settings.shake_scale, 1.0)
	almost(Settings.flash_scale, 1.0)


func test_malformed_pad_tokens_do_not_change_bindings() -> void:
	var before := Settings.pad_bindings_for(&"jump")
	for token in ["btn:", "btn:garbage", "btn:0:extra", "btn:-1", "btn:999",
			"btn:01", "axis:bad:1", "axis:0:1:extra", "axis:0:0", "axis:999:1",
			"axis:-1:1", "axis:0:+1", "axis:0:1junk"]:
		eq(Settings.rebind_pad_action(&"jump", token, false), &"reserved", token)
		ok(Settings.decode_pad_token(token) == null, "invalid decode: " + token)
		eq(Settings.pad_bindings_for(&"jump"), before, "bindings unchanged")


func test_valid_pad_token_boundaries_decode() -> void:
	for token in ["btn:0", "btn:%d" % (JOY_BUTTON_MAX - 1),
			"axis:0:-1", "axis:%d:1" % (JOY_AXIS_MAX - 1)]:
		var event := Settings.decode_pad_token(token)
		ok(event != null, token)
		if event != null:
			eq(Settings.encode_pad_event(event), token)


func test_repeated_save_replaces_existing_file() -> void:
	Settings.set_volume_percent(&"Music", 20.0, false)
	ok(Settings.save_settings())
	Settings.set_volume_percent(&"Music", 65.0, false)
	ok(Settings.save_settings(), "rename replaces existing settings")
	ok(Settings.load_settings())
	almost(Settings.volume_percent(&"Music"), 65.0)
	ok(not FileAccess.file_exists(TEST_PATH + ".tmp"))


func test_volume_reaches_the_audio_server() -> void:
	var idx := AudioServer.get_bus_index(&"Sfx")
	ok(idx >= 0, "Sfx bus exists")
	Settings.set_volume_percent(&"Sfx", 50.0, false)
	almost(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.5, 0.01)
	Settings.set_volume_percent(&"Sfx", 0.0, false)
	ok(AudioServer.is_bus_mute(idx), "zero mutes the bus")
	Settings.set_volume_percent(&"Sfx", 100.0, false)
	ok(not AudioServer.is_bus_mute(idx))


func test_rebind_replaces_only_the_first_key() -> void:
	var before := InputMap.action_get_events(&"move_left").size()
	# Q 现在是 active skill 1 的默认键：改 move_left 到 Q 会触发交换。
	eq(Settings.rebind_action(&"move_left", KEY_Q, false), &"skill_1",
			"Q 已被 skill_1 占用，改键走交换而不是留两个动作抢同一个键")
	eq(Settings.key_for(&"move_left"), int(KEY_Q))
	eq(InputMap.action_get_events(&"move_left").size(), before, "arrow-key alias kept")
	var probe := InputEventKey.new()
	probe.physical_keycode = KEY_Q
	probe.pressed = true
	ok(InputMap.event_is_action(probe, &"move_left"), "Q now moves left")
	var old := InputEventKey.new()
	old.physical_keycode = KEY_A
	old.pressed = true
	ok(not InputMap.event_is_action(old, &"move_left"), "A no longer moves left")


func test_rebind_to_a_taken_key_swaps_instead_of_leaving_a_hole() -> void:
	var jump_key := Settings.key_for(&"jump")
	var dash_key := Settings.key_for(&"dash")
	eq(Settings.rebind_action(&"jump", dash_key, false), &"dash", "swap reported")
	eq(Settings.key_for(&"jump"), dash_key)
	eq(Settings.key_for(&"dash"), jump_key, "dash took jump's old key")
	for action in Settings.REBINDABLE:
		ok(Settings.key_for(action) > 0, "%s still bound" % action)


func test_reserved_keys_are_refused() -> void:
	var before := Settings.key_for(&"jump")
	eq(Settings.rebind_action(&"jump", KEY_ESCAPE, false), &"reserved")
	eq(Settings.rebind_action(&"jump", KEY_ENTER, false), &"reserved")
	eq(Settings.key_for(&"jump"), before)
	eq(Settings.rebind_action(&"ui_cancel", KEY_Q, false), &"reserved", "unknown action refused")


func test_bindings_persist_and_reset_restores_defaults() -> void:
	var default_attack := Settings.default_key_for(&"attack")
	Settings.rebind_action(&"attack", KEY_L)
	Settings.reset_keys(false)
	eq(Settings.key_for(&"attack"), default_attack)
	Settings.rebind_action(&"attack", KEY_L)
	Settings.load_settings()
	eq(Settings.key_for(&"attack"), int(KEY_L), "binding survives a reload")
	Settings.reset_keys()
	Settings.load_settings()
	eq(Settings.key_for(&"attack"), default_attack, "reset persisted")


func test_slider_drags_coalesce_into_one_delayed_write() -> void:
	_remove(TEST_PATH)
	for i in 40:
		Settings.set_volume_percent(&"Music", float(i))
	ok(not FileAccess.file_exists(TEST_PATH), "nothing is written while the slider is still moving")
	await get_tree().create_timer(0.7, true, false, true).timeout
	ok(FileAccess.file_exists(TEST_PATH), "one write lands shortly after the last change")
	var cfg := ConfigFile.new()
	eq(cfg.load(TEST_PATH), OK)
	almost(float(cfg.get_value("audio", "Music", -1.0)), 39.0, 0.01, "the final value is what got written")


## 设置页必须把持久化过的每一项都摆出来：四条总线、震屏 / 闪光、全屏 / 平滑、
## 教学提示，以及全部可改键动作。
func test_settings_screen_exposes_every_persisted_option() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	for bus in Settings.VOLUME_BUSES:
		ok(screen.slider_for(bus) != null, "声音页有 %s 滑条" % String(bus))
	ok(screen.slider_for(&"shake") != null, "震屏强度滑条")
	ok(screen.slider_for(&"flash") != null, "闪光强度滑条")
	ok(screen.toggle_for(SettingsScreen.OPT_FULLSCREEN) != null, "全屏开关")
	ok(screen.toggle_for(SettingsScreen.OPT_SMOOTHING) != null, "像素平滑开关")
	ok(screen.toggle_for(HintService.SETTING_ENABLED) != null, "教学提示开关")
	screen.show_tab(SettingsScreen.TAB_KEYS)
	for action in Settings.REBINDABLE:
		ok(screen.key_button_for(action) != null, "键位页有 %s" % String(action))
	var sfx_slider := screen.slider_for(&"Sfx")
	ok(sfx_slider != null, "Sfx 滑条存在")
	if sfx_slider != null:
		ok(sfx_slider.has_theme_stylebox_override("slider"), "滑条覆盖墨线轨道样式")
		ok(sfx_slider.has_theme_icon_override("grabber"), "滑条覆盖黄铜珠手柄图标")
		var grabber_icon := sfx_slider.get_theme_icon("grabber")
		ok(grabber_icon != null, "滑条手柄图标存在")
		if grabber_icon != null:
			eq(grabber_icon.get_size(), Vector2(14.0, 14.0), "黄铜珠图标尺寸符合规范 (14x14)")
	screen.queue_free()
	await get_tree().process_frame


## 滑条拖动只改内存；关闭 / 停手后由设置页 flush 落盘，且持久化格式不变。
func test_settings_screen_slider_flushes_to_the_same_config_file() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	var slider := screen.slider_for(&"Sfx")
	ok(slider != null, "Sfx slider exists")
	if slider != null:
		slider.value = 45.0
		await get_tree().process_frame
		almost(Settings.volume_percent(&"Sfx"), 45.0, 0.01, "slider reaches Settings live")
		screen.flush()
		var cfg := ConfigFile.new()
		eq(cfg.load(TEST_PATH), OK, "settings file stays readable")
		almost(float(cfg.get_value("audio", "Sfx", -1.0)), 45.0, 0.01,
				"slider value persisted in the audio section")
		eq(int(cfg.get_value("meta", "version", 0)), Settings.VERSION, "version unchanged")
	screen.queue_free()
	await get_tree().process_frame


## Bindings live on the right folio. The scroll viewport stays on paper and
## every row can be brought fully into that viewport without crossing the spine.
func test_settings_key_grid_fits_inside_the_card() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	screen.show_tab(SettingsScreen.TAB_KEYS)
	# Compare the fully scrolled rows after the card has landed on whole pixels.
	if screen._root.has_meta("_tween"):
		var intro := screen._root.get_meta("_tween") as Tween
		if intro != null and intro.is_running():
			await intro.finished
	await get_tree().process_frame
	var card := screen.get_node_or_null("ModalRoot/Card") as Control
	var grid := screen.find_child("KeyGrid", true, false) as GridContainer
	ok(card != null, "settings card exists")
	ok(grid != null, "key grid exists")
	if card != null and grid != null:
		var card_rect := card.get_global_rect()
		var body_width := card_rect.size.x - 68.0
		ok(grid.get_combined_minimum_size().x <= body_width,
				"key grid fits the card content width (%.0f <= %.0f)"
				% [grid.get_combined_minimum_size().x, body_width])
		var grid_rect := grid.get_global_rect()
		var scroll := grid.get_parent().get_parent() as ScrollContainer
		ok(card_rect.encloses(scroll.get_global_rect()), "binding viewport stays on paper")
		ok(scroll.clip_contents, "long binding list is clipped by the right folio")
		ok(scroll.global_position.x > card_rect.get_center().x, "bindings use the right page")
		for action in Settings.REBINDABLE:
			var button := screen.key_button_for(action)
			if button != null:
				scroll.ensure_control_visible(button)
				await get_tree().process_frame
				ok(scroll.get_global_rect().encloses(button.get_global_rect()),
						"%s row can be read and edited completely on the right page" % String(action))
	screen.queue_free()
	await get_tree().process_frame


## 键盘 / 手柄焦点：页内第一行 ↑ 回本页标签，页脚 ↑ 回当前页最后一行；
## 页尾 ↓ 到「返回」，键位页的「恢复默认」与「返回」用 ←→ 相连。
func test_settings_focus_chain_links_tabs_pages_and_footer() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await get_tree().process_frame
	var first := screen.first_control()
	ok(first != null, "声音页有第一焦点")
	if first != null:
		ok(not first.focus_neighbor_top.is_empty(), "第一行有 ↑ 邻居")
		var tab := first.get_node_or_null(first.focus_neighbor_top)
		ok(tab is Button, "第一行 ↑ 回到标签")
		if tab is Button:
			eq((tab as Button).theme_type_variation, &"TabButton", "回到的是本页标签")
	var back := screen.back_button()
	ok(back != null, "页脚有返回按钮")
	if back != null:
		ok(not back.focus_neighbor_top.is_empty(), "返回按钮有 ↑ 邻居")
		var last := back.get_node_or_null(back.focus_neighbor_top)
		ok(last != null and last.is_visible_in_tree(), "返回 ↑ 回到当前页最后一行")
	screen.close()
	screen.queue_free()
	await get_tree().process_frame


func test_sound_meters_follow_the_mix_and_rest_when_hidden() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	screen.open()
	await flush(3)
	var meter = screen.find_child("StereoPeakMeter", true, false)
	ok(meter.is_processing())
	ok(screen._page_host.get_global_rect().encloses(meter.get_global_rect()))
	for bus in Settings.VOLUME_BUSES:
		ok(screen._meter_bars.has(bus))
	screen.slider_for(&"Ambience").value = 35.0
	eq(screen._meter_vals[&"Ambience"].text, "35%")
	Settings.set_shake_scale(0.8, false)
	almost(screen._meter_bars[&"Ambience"].ratio, 0.35)
	Settings.set_volume_percent(&"Ambience", 55.0, false)
	eq(screen._meter_vals[&"Ambience"].text, "55%")
	meter._follow_peaks(Vector2(-18.0, 3.0), 2.0)
	eq(meter.levels, Vector2(-18.0, 0.0))
	meter._follow_peaks(Vector2(-80.0, -80.0), 0.25)
	eq(meter.levels, Vector2(-26.0, -8.0))
	meter._follow_peaks(Vector2(-INF, NAN), 2.0)
	eq(meter.levels, Vector2(-48.0, -48.0))
	screen.show_tab(SettingsScreen.TAB_DISPLAY)
	ok(not meter.is_processing())
	screen.queue_free()
	await get_tree().process_frame


func test_settings_rack_follows_focus_and_indicates_scroll_direction() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	screen.bind_control_room()
	screen.open()
	# Popup windows and page controls share design coordinates at full zoom.
	if screen._dock_tween != null and screen._dock_tween.is_running():
		await screen._dock_tween.finished
	await flush(3)
	var terminal := screen._terminal
	eq(terminal._scroll.name, &"AudioPageScroll")
	ok(screen.slider_for(&"Music").is_visible_in_tree(), "音量行可见")
	ok(not screen._output_meter.is_visible_in_tree() and not screen._output_meter.is_processing(), "终端停用指针表")
	ok(not terminal._scroll.get_v_scroll_bar().visible, "四条音量在同一屏内")
	eq(terminal._status.text, "01/04")
	eq(screen._value_labels[&"Music"].get_theme_font("font"), terminal.FONT)
	for widget in [screen._book_tabs, screen._page_host, screen._hint, screen._switch_controls_btn, terminal._cue]:
		ok(terminal.FACE.encloses(widget.get_rect()), "%s 不超出玻璃" % widget.name)
	ok(screen._book_tabs.get_rect().end.y < screen._page_host.position.y, "标题栏不能遮住第一行")
	ok(terminal.FACE.encloses(screen._book_footer.get_rect()), "退出按钮在玻璃区域内")
	eq(SettingsScreen.scroll_cue(0, 0), "")
	screen.show_tab(SettingsScreen.TAB_DISPLAY)
	await flush(3)
	var bar := terminal._scroll.get_v_scroll_bar()
	var limit := bar.max_value - bar.page
	ok(limit > 0, "画面页还有下方选项")
	ok(terminal._cue.text.ends_with("↓"), "顶端可向下滚动")
	ok(screen._row_plates[&"resolution"].focused, "首个下拉框有焦点边框")
	var choice := screen.choice_for(&"resolution")
	choice.show_popup()
	await flush(3)
	var menu := choice.get_popup()
	var glass := Rect2(terminal._ui.global_position + terminal.FACE.position, terminal.FACE.size)
	ok(glass.encloses(Rect2(menu.position, menu.size)), "整个分辨率列表都在玻璃内")
	menu.hide()
	await flush(2)
	screen.slider_for(&"flash").grab_focus()
	await flush(3)
	ok(terminal._cue.text.ends_with("↑"), "底端可向上滚动")
	ok(terminal._rows[&"flash"].is_visible_in_tree() and not terminal._rows[&"resolution"].visible, "光标跟随闪光强度")
	ok(screen._page_host.get_global_rect().encloses(screen.slider_for(&"flash").get_global_rect()), "闪光强度滑杆在页内")
	ok(not screen._row_plates[&"resolution"].focused and screen._row_plates[&"flash"].focused, "焦点转移到闪光强度")
	screen.show_tab(SettingsScreen.TAB_KEYS)
	await flush(3)
	eq(terminal._scroll.name, &"KeysPageScroll")
	ok(screen._reset_keys.is_visible_in_tree(), "键位页显示恢复默认")
	eq(terminal._status.text, "03/04")
	ok(not screen._output_meter.is_processing(), "键位页不采样")
	ok(not screen._switch_controls_btn.get_rect().intersects(screen._book_footer.get_rect()), "操作说明不和退出重叠")
	ok(terminal.FACE.encloses(screen._book_footer.get_rect()), "恢复键位和退出均保留在屏内")
	screen.show_tab(SettingsScreen.TAB_ASSIST)
	await flush(3)
	ok(screen.first_control().has_focus(), "切至辅助页后聚焦第一行")
	ok(not screen._reset_keys.is_visible_in_tree(), "辅助页不显示恢复键位")
	screen.queue_free()
	await get_tree().process_frame


## 切页后焦点必须落进新页：否则焦点还留在上一页已隐藏的控件上，整个页面
## 一个高亮都没有（鼠标点标签页 / 肩键换页 / 工具截图都会这样）。
func test_show_tab_moves_focus_into_the_new_page() -> void:
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	for tab in [SettingsScreen.TAB_DISPLAY, SettingsScreen.TAB_KEYS, SettingsScreen.TAB_AUDIO]:
		screen.show_tab(tab)
		await get_tree().process_frame
		await get_tree().process_frame
		eq(screen.current_tab(), tab, "tab %d is current" % tab)
		var first := screen.first_control()
		ok(first != null, "tab %d has a first control" % tab)
		if first != null:
			ok(first.has_focus(), "focus lands on the first row of tab %d" % tab)
			ok(first.is_visible_in_tree(), "the focused row is visible (no focus on a hidden page)")
	# 鼠标悬停走的是同一个可见选中信号：悬停行拿焦点。
	screen.show_tab(SettingsScreen.TAB_AUDIO)
	await get_tree().process_frame
	var slider := screen.slider_for(&"Master")
	ok(slider != null, "master volume slider exists")
	if slider != null:
		slider.mouse_entered.emit()
		await get_tree().process_frame
		ok(slider.has_focus(), "hovering a settings row focuses it (gold row, same as keyboard)")
	screen.close()
	screen.queue_free()
	await get_tree().process_frame


## 改键后，设置页的键帽和操作说明的键位列都要立刻跟着换 —— 不经重开界面，
## 玩家不会看到"设置里写成 Q、操作说明还写着空格"的两套说法。
func test_rebinding_refreshes_every_key_label() -> void:
	var previous_device := KeyLabels.device()
	# A preceding controller action may leave pad prompts active. Exercise the
	# real keyboard capture, which also selects keyboard prompts for both views.
	KeyLabels.set_device(KeyLabels.DEVICE_GAMEPAD)
	var screen := SettingsScreen.new()
	add_child(screen)
	await get_tree().process_frame
	screen.show_tab(SettingsScreen.TAB_KEYS)
	await get_tree().process_frame
	await get_tree().process_frame
	var controls := ControlsPanel.new()
	add_child(controls)
	await get_tree().process_frame
	var old := Settings.key_for(&"jump")
	eq(screen.key_cap_text(&"jump"), KeyLabels.label(&"jump"),
			"settings key page starts on the bound key")
	eq(controls.key_text(1), KeyLabels.label(&"jump"),
			"controls panel starts on the bound key")
	screen.begin_capture(&"jump")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	ok(screen.handle_capture_event(key), "keyboard rebind is captured from the active pad view")
	eq(KeyLabels.device(), KeyLabels.DEVICE_KEYBOARD, "keyboard capture switches prompt device")
	await get_tree().process_frame
	eq(screen.key_cap_text(&"jump"), "Q", "settings key page refreshes live after a rebind")
	eq(controls.key_text(1), "Q", "controls panel refreshes live after a rebind")
	Settings.rebind_action(&"jump", old, false)
	await get_tree().process_frame
	eq(screen.key_cap_text(&"jump"), KeyLabels.label(&"jump"), "the restored binding is shown")
	screen.queue_free()
	controls.queue_free()
	await get_tree().process_frame
	KeyLabels.set_device(previous_device)


## 所有可改键动作的出厂默认键盘与手柄绑定必须两两互不冲突（例如 interact 与 skill_2
## 不能同时落到 E 键，否则按 E 交互会同时触发技能 2）。
func test_default_rebindable_actions_have_unique_bindings() -> void:
	Settings.reset_keys(false)
	var seen_keys: Dictionary = {}
	var seen_pads: Dictionary = {}
	for action in Settings.REBINDABLE:
		var k := Settings.default_key_for(action)
		ok(k > 0, "%s has a default keyboard key" % String(action))
		ok(not seen_keys.has(k),
				"%s default key (%d) does not collide with %s"
				% [String(action), k, String(seen_keys.get(k, &""))])
		seen_keys[k] = action
		var p := Settings.default_pad_for(action)
		ok(not p.is_empty(), "%s has a default gamepad binding" % String(action))
		ok(not seen_pads.has(p),
				"%s default pad (%s) does not collide with %s"
				% [String(action), p, String(seen_pads.get(p, &""))])
		seen_pads[p] = action
	eq(Settings.default_key_for(&"interact"), int(KEY_E), "interact defaults to E")
	eq(Settings.default_key_for(&"skill_2"), int(KEY_R), "skill_2 defaults to R")

