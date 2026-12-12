extends TestCase
## 标题屏版式回归（灯标版）：菜单是左下一列刻字（行动 / 模式 / 系统 / 离开
## 四组、七行、每行 52px 触控高度；系统组三行是机器上的实体机件，见
## test_system_rows_are_machine_parts_not_text），光标是 LampCursor 那盏吊灯；右侧是旅程标尺 +
## 数据片（悬停 / Tab 展开完整档案）、
## 底部是打字机墓志与页脚；所有区块在 1280x720 / 1920x1080 / 非 16:9 窗口里互不重叠、
## 都落在内容矩形内。异形板（menu_plate.gd）仍服务暂停菜单等其它屏，这里一并守住它。

const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
const Plate := preload("res://scripts/ui/menu_plate.gd")
const MobaRunScript := preload("res://scripts/moba/moba_run.gd")
const TrialRecords := preload("res://scripts/data/trial_records.gd")
const RecapScript := preload("res://scripts/ui/ember_recap.gd")
## 骑士站在 x=640 的光柱下：菜单任何一行都不能越过这条中线。
const KEYART_CENTER := 640.0
const EXPECTED_KINDS := [MenuItem.Kind.PRIMARY, MenuItem.Kind.PRIMARY,
		MenuItem.Kind.SECONDARY, MenuItem.Kind.SECONDARY, MenuItem.Kind.SECONDARY,
		MenuItem.Kind.SECONDARY, MenuItem.Kind.GHOST]
## 三种窗口：设计尺寸、1080p、21:9 带鱼屏（非 16:9，左右留黑边）。
const WINDOWS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080)]
## 一定要互不重叠的区块（设计空间里的节点名）。
const BLOCKS := ["Masthead", "Subtitle", "Menu", "JourneyColumn", "Epitaph", "CreditBand", "UpdateNotice"]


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
	return title


func _continue_row(title: TitleScreen) -> MenuItem:
	for item in _items(title):
		if (item as MenuItem).id == TitleScreen.ID_CONTINUE:
			return item
	return null


func _items(title: TitleScreen) -> Array:
	var out := []
	for child in title.get_node("Menu").get_children():
		if child is MenuItem:
			out.append(child)
	return out


func test_menu_is_a_left_rail_with_three_tiers() -> void:
	var title: TitleScreen = await _open_title()
	var menu := title.get_node_or_null("Menu") as MenuList
	ok(menu != null, "Menu 存在")
	if menu == null:
		title.queue_free()
		return
	almost(menu.position.x, TitleScreen.RAIL_X, 0.01, "菜单按设计像素挂在左侧")
	almost(menu.position.y, TitleScreen.RAIL_TOP + MenuItem.HEIGHT, 0.01, "无档：隐藏「继续」后整列下移一行")

	var items := _items(title)
	ok(items.size() >= 7, "至少七格菜单（点燃 / 继续 / 试炼 / 竞技场 / 设置 / 说明 / 离开）")
	for i in mini(items.size(), EXPECTED_KINDS.size()):
		eq(items[i].kind, EXPECTED_KINDS[i], "第 %d 格的档位" % i)
	for item in items:
		ok(item.lamp, "灯标版式：字刻在场景上")
		ok(not item.strip, "标题屏不再铺铁条")
		ok(item.custom_minimum_size.y >= UiKit.TOUCH_MIN, "行高不低于触控下限 %.0f" % UiKit.TOUCH_MIN)
	# 三档宽度递减：行动 > 模式/系统 > 离开
	ok(items[0].custom_minimum_size.x > items[2].custom_minimum_size.x, "行动条比模式条宽")
	ok(items[2].custom_minimum_size.x > items[6].custom_minimum_size.x, "离开条最窄")

	var lamp := title.find_child("LampCursor", true, false) as TitleLampCursor
	ok(lamp != null, "光标是一盏吊灯")
	title.queue_free()
	await get_tree().process_frame


## 吊灯在机务台时，同一高度的主菜单也应在光圈之外。
func test_lamp_cursor_follows_the_selected_row() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var lamp := title.find_child("LampCursor", true, false) as TitleLampCursor
	var menu := title.get_node("Menu") as MenuList
	var board := title.world().station() as TitleMachineStation
	var ids := menu.item_ids()
	var arena := menu.items()[ids.find(TitleScreen.ID_ARENA)] as MenuItem

	menu.select(ids.find(TitleScreen.ID_ARENA), false)
	lamp.snap()
	ok(arena.lamp_light > 0.8, "灯停在主菜单时照亮选中的文字")

	menu.select(ids.find(TitleScreen.ID_CONTROLS), false)
	title._update_station_labels()
	lamp.snap()
	var target := title._world_to_design(board.lamp_anchor(TitleMachineStation.Kind.MANUAL))
	almost(lamp.lantern_y(), target.y, 1.0, "灯芯落在手册旁")
	ok(absf(lamp.lantern_y() - title.design_rect(arena).get_center().y) < TitleLampCursor.FALLOFF,
			"竞技场行的高度仍在光照距离内")
	almost(arena.lamp_light, 0.0, 0.001, "灯远离字列时，同一高度的文字不受光")
	almost(title._station_labels[TitleMachineStation.Kind.MANUAL].modulate.a, 1.0, 0.001,
			"聚焦的是实体铭牌")

	menu.select(ids.find(TitleScreen.ID_ARENA), false)
	lamp.snap()
	ok(arena.lamp_light > 0.8, "回到主菜单后恢复照明")
	title.queue_free()
	await get_tree().process_frame


## 吊灯光标在切到桥头机务台选项（设置 / 操作说明 / 离开锈墓）时必须横向摆到对应卡座旁，
## 切回左侧菜单列时再横摆回原位，同时经过招牌区时登记招牌遮挡矩形。
func test_lamp_cursor_moves_horizontally_to_service_station() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var lamp := title.find_child("LampCursor", true, false) as TitleLampCursor
	var menu := title.get_node("Menu") as MenuList
	ok(lamp != null and menu != null, "吊灯与菜单存在")
	if lamp == null or menu == null:
		title.queue_free()
		return
	menu.select(0, false)
	lamp.snap()
	var x_left := lamp.lantern_center().x
	for idx in [4, 5, 6]:
		menu.select(idx, false)
		lamp.snap()
		var x_station := lamp.lantern_center().x
		ok(x_station > x_left + 150.0,
				"选中机务台项 %d 时吊灯横移至机务台旁 (%.0f -> %.0f)" % [idx, x_left, x_station])
		ok(lamp.occluder_rect.size.x > 100.0 and lamp.occluder_rect.has_point(Vector2(x_station, lamp.occluder_rect.get_center().y)),
				"吊灯横移至机务台时链条穿过招牌后方遮挡区")
	menu.select(0, false)
	lamp.snap()
	almost(lamp.lantern_center().x, x_left, 8.0, "切回主菜单列时吊灯横摆回左侧灯轨")
	title.queue_free()
	await get_tree().process_frame


## 四组之间有空白（行动 / 模式 / 系统 / 离开）：同组紧挨，跨组隔开一道。
func test_menu_groups_are_separated() -> void:
	var title: TitleScreen = await _open_title()
	var items := _items(title)
	var rects: Array[Rect2] = []
	for item in items:
		rects.append(title.design_rect(item))
	# 无档时「继续」行隐藏：竞技场与试炼同组紧挨，组界仍在 1/3/5 之后。
	ok(not items[1].visible, "无档：「继续」行隐藏")
	var gap_in_group := rects[3].position.y - rects[2].end.y
	almost(gap_in_group, 0.0, 0.5, "同一组的两行紧挨着")
	almost(rects[2].position.y - rects[0].end.y, TitleScreen.GROUP_GAP, 0.5, "行动组之后有一道组间距")
	for boundary in [3, 5]:
		var gap := rects[boundary + 1].position.y - rects[boundary].end.y
		almost(gap, TitleScreen.GROUP_GAP, 0.5, "第 %d 行之后有一道组间距" % boundary)
	title.queue_free()
	await get_tree().process_frame


func test_rail_stays_clear_of_the_keyart_center() -> void:
	var title: TitleScreen = await _open_title()
	for item in _items(title):
		var right: float = title.design_rect(item).end.x
		ok(right < KEYART_CENTER, "菜单行右端不越过中线 (%.0f < 640)" % right)
	# 墓志在底部靠右，和左下菜单配重。
	var epitaph := title.get_node_or_null("Inscription/EpitaphRow/Epitaph") as Label
	ok(epitaph != null, "墓志存在")
	if epitaph != null:
		var box: Rect2 = title.design_rect(epitaph)
		ok(box.position.x > TitleScreen.EPITAPH_RECT.position.x - 1.0, "墓志落在墓志区内（避开左侧菜单）")
		ok(box.position.y > 360.0, "墓志在画面下半边")
		ok(box.position.x > 640.0, "墓志在右下角")
		ok(box.end.x <= 1208.0, "墓志不越过内容右缘")

	title.queue_free()
	await get_tree().process_frame


func test_plate_shapes_differ_and_states_recolour() -> void:
	var primary := Plate.plate_size(Plate.Shape.PRIMARY)
	var secondary := Plate.plate_size(Plate.Shape.SECONDARY)
	var ghost := Plate.plate_size(Plate.Shape.GHOST)
	ok(primary.x > secondary.x and secondary.x > ghost.x, "三类板宽度递减")
	ok(primary.y > secondary.y, "主行动比次行动高一档")
	almost(ghost.y, secondary.y, 0.01, "次行动与幽灵行同高")

	for shape in [Plate.Shape.PRIMARY, Plate.Shape.SECONDARY, Plate.Shape.GHOST]:
		var normal := Plate.texture(shape, Plate.State.NORMAL)
		var selected := Plate.texture(shape, Plate.State.SELECTED)
		ok(normal != null and selected != null, "板贴图生成成功")
		ok(normal != selected, "选中态换了一张板")
		ok(Plate.texture(shape, Plate.State.NORMAL) == normal, "同类板贴图有缓存")


func test_select_walks_the_menu_and_skips_disabled_rows() -> void:
	var title: TitleScreen = await _open_title()
	var menu := title.get_node("Menu") as MenuList
	menu.select(0, false)
	eq(menu.selected_id(), &"new", "第一格是点燃余烬")
	menu.select(6, false)
	eq(menu.selected_id(), &"quit", "最后一格是离开")
	# 上下键从顶部往下走，必须落在可用行上（无存档时"继续旅程"是禁用的）。
	menu.select(0, false)
	menu._step(1)
	var landed: MenuItem = menu._items[menu._index]
	ok(not landed.disabled, "上下键跳过禁用行")

	title.queue_free()
	await get_tree().process_frame


## 鼠标悬停与键盘上下键共用同一条"选中"信号：任何时刻只有一格是选中的，
## 两种输入方式看到的是同一条亮起的铁条（不出现"高亮一格、回车执行另一格"）。
func test_hover_and_keyboard_share_one_selection() -> void:
	var title: TitleScreen = await _open_title()
	var menu := title.get_node("Menu") as MenuList
	var items := _items(title)
	for i in items.size():
		var item: MenuItem = items[i]
		item.hover_requested.emit()
		await get_tree().process_frame
		var selected := 0
		for other in items:
			if other.selected:
				selected += 1
		eq(selected, 1, "hovering row %d leaves exactly one selected row" % i)
		if not item.disabled:
			eq(menu.selected_id(), _id_for(i), "hover selects the row under the mouse")
	menu.select(0, false)
	menu._step(1)
	await get_tree().process_frame
	var count := 0
	for other in items:
		if other.selected:
			count += 1
	eq(count, 1, "keyboard step also leaves exactly one selected row")
	title.queue_free()
	await get_tree().process_frame


## 菜单下标 → 菜单 id（七格顺序与 _build_rail 一致；「更新提示」不在菜单里）。
func _id_for(index: int) -> StringName:
	var ids: Array[StringName] = [&"new", &"continue", &"trial", &"arena",
			&"settings", &"controls", &"quit"]
	return ids[index] if index < ids.size() else &""


## 聚焦一行：场景里的吊灯亮一下 + 镜头轻推（火星由 UI 层负责）。
func test_menu_focus_nudges_the_live_scene() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var world := title.world()
	ok(world != null, "活景存在")
	if world == null:
		title.queue_free()
		return
	var menu := title.get_node("Menu") as MenuList
	menu.select(0, false)
	menu.select(3, false)
	await get_tree().process_frame
	ok(world._push_kick > 0.0, "聚焦时镜头有一小下推力 (%.2f)" % world._push_kick)
	ok(world._flare > 0.0, "聚焦时场景光有一次闪亮")
	title.queue_free()
	await get_tree().process_frame


## 回火试炼入口：未解锁置灰 + 灰态说明；trial_unlocked（或第七章通关 / 结局）后点亮。
func test_trial_entry_is_gated_by_unlock_flag() -> void:
	var saved_flags := SaveData.flags.duplicate()
	var saved_ending := SaveData.ending
	var saved_path := SaveData.save_path
	var gate_path := "user://title_trial_gate_test.cfg"
	SaveData.save_path = gate_path
	if FileAccess.file_exists(gate_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gate_path))
	SaveData.flags = PackedStringArray()
	SaveData.ending = ""

	var title: TitleScreen = await _open_title()
	var items := _items(title)
	ok(items.size() >= 7, "至少七格菜单")
	eq(items[2].kind, MenuItem.Kind.SECONDARY, "回火试炼是模式组第一格（次档）")
	ok(items[2].disabled, "未解锁时回火试炼置灰")
	ok((title.get_node("Menu") as MenuList).get_child_count() > 0)
	(title.get_node("Menu") as MenuList).select(2, false)
	eq((title.get_node("Menu") as MenuList).selected_id(), &"trial", "第三格是 trial")
	ok(title.find_child("TrialLockHint", true, false) is Label, "灰态旁有解锁说明")
	ok(items[2]._note != null and items[2]._note.visible, "灰态的条上有一行解锁小字")
	eq(items[2]._note.text, "通关后解锁")
	var lock_hint := title.find_child("TrialLockHint", true, false) as Label
	ok(lock_hint.text.contains("通关主线"))
	Settings.set_locale("en", false)
	eq(items[2]._note.text, "After Gauntlet")
	Settings.set_locale("zh_CN", false)
	eq(items[2]._note.text, "通关后解锁")
	title.queue_free()
	await get_tree().process_frame

	SaveData.flags = PackedStringArray()
	SaveData.mark_flag("trial_unlocked")
	title = await _open_title()
	items = _items(title)
	ok(not items[2].disabled, "trial_unlocked 后回火试炼可点")
	ok(title.find_child("TrialLockHint", true, false) == null, "解锁后不再显示灰态说明")
	title.queue_free()
	await get_tree().process_frame

	SaveData.flags = saved_flags
	SaveData.ending = saved_ending
	if FileAccess.file_exists(gate_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gate_path))
	SaveData.save_path = saved_path


func test_trial_entry_loads_progress_from_a_cold_save() -> void:
	var saved := _begin_recap_env()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "scene", TitleScreen.LEVEL_PATH)
	cfg.set_value("story", "flags", ["stage05_done", "boss_dead"])
	eq(cfg.save(RECAP_SAVE), OK, "写入只在磁盘上存在的试炼进度")
	SaveData.data = {}
	SaveData.flags = PackedStringArray()
	var title: TitleScreen = await _open_title()
	title.skip_intro()
	var menu := title.get_node("Menu") as MenuList
	menu.select(menu.item_ids().find(TitleScreen.ID_TRIAL), false)
	menu.activate_selected()
	await get_tree().process_frame
	eq(Director.last_fade_target, TitleScreen.TRIAL_MENU, "试炼入口可从冷启动存档打开")
	ok(SaveData.has_flag("boss_dead"), "试炼页收到已通关首领进度")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


func test_quit_plays_an_exit_sequence_and_can_be_skipped() -> void:
	var title: TitleScreen = await _open_title()
	# 测试里只走动画，不真的退出进程。
	title.quit_on_finish = false
	title._on_chosen(&"quit")
	await get_tree().process_frame
	ok(title.is_quitting(), "离开锈墓先播退场动画")
	ok(not (title.get_node("Menu") as MenuList).active, "退场期间菜单不再吃输入")
	ok(title.find_child("QuitCaption", true, false) is Label, "黑幕上留着那句退场墓志")
	# 任意按键 = 立刻收尾，等人为退场动画不可接受。
	title._finish_quit()
	ok(title.quit_finished(), "退场动画可以被跳过并正常收尾")
	title.queue_free()
	await get_tree().process_frame


## 系统组是 TitleWorld 里的桥头机务台：三行菜单只是输入代理，视觉在活景里；
## 三块铭牌上的字是投影上去的 UI Label（随视差/相机呼吸整像素移动）。
func test_system_rows_are_board_proxies() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var expected := {
		&"settings": TitleMachineStation.Kind.GEAR,
		&"controls": TitleMachineStation.Kind.MANUAL,
		&"quit": TitleMachineStation.Kind.VALVE,
	}
	for item in _items(title):
		var row := item as MenuItem
		if expected.has(row.id):
			eq(row.machine_kind, int(expected[row.id]), "%s 是机务行" % row.id)
			ok(row.get_node_or_null("MachinePart") == null, "%s 不在 UI 层画机件" % row.id)
			eq(row.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s 的鼠标命中交给世界" % row.id)
			ok(row.custom_minimum_size.y >= MenuItem.HEIGHT, "%s 行高仍是触控下限" % row.id)
		else:
			eq(row.machine_kind, -1, "%s 仍是刻字行" % row.id)
	var world := title.world()
	ok(world != null, "活景存在")
	if world == null:
		title.queue_free()
		return
	var board := world.station() as TitleMachineStation
	ok(board != null, "桥头机务台存在")
	if board != null:
		eq(board.get_parent().name, "MassLeft", "机务台挂在宿主钢板上（同视差）")
		eq(title._station_labels.size(), 3, "三块铭牌各有一个投影标签")
		ok(title.get_node_or_null("StationLabels") != null, "投影标签挂在 UI 层")
	title.queue_free()
	await get_tree().process_frame


## 机务台在活景里：聚焦时齿轮换到另一帧（转得更快）；铭牌字钉在世界的锚点上。
func test_board_focus_spins_and_labels_follow() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var world := title.world()
	var board := world.station() as TitleMachineStation if world != null else null
	ok(board != null, "机务台存在")
	if board == null:
		title.queue_free()
		return
	board.set_focus(-1)
	var idle_gear := board.gear_frame()
	var idle_valve := board.valve_frame()
	board.advance(0.5)
	eq(board.gear_frame(), idle_gear, "未聚焦时齿轮静止不自转")
	eq(board.valve_frame(), idle_valve, "未聚焦时阀轮静止不自转")
	almost(board._manual_sway, 0.0, 0.0001, "未聚焦时操作说明手册静止不晃动")

	board.set_focus(0)
	board.advance(0.5)
	ok(board.gear_frame() != idle_gear, "聚焦设置时齿轮转动")
	eq(board.valve_frame(), idle_valve, "聚焦设置时不带动阀轮")
	almost(board._manual_sway, 0.0, 0.0001, "聚焦设置时不带动操作说明手册")

	var gear_after_settings := board.gear_frame()
	board.set_focus(1)
	board.advance(0.35)
	ok(absf(board._manual_sway) > 0.05, "聚焦操作说明时手册微晃")
	eq(board.gear_frame(), gear_after_settings, "聚焦操作说明时不带动齿轮")
	eq(board.valve_frame(), idle_valve, "聚焦操作说明时不带动阀轮")

	board.set_focus(2)
	board.advance(0.5)
	ok(board.valve_frame() != idle_valve, "聚焦离开时阀轮转动")
	eq(board.gear_frame(), gear_after_settings, "聚焦离开时不带动齿轮")
	almost(board._manual_sway, 0.0, 0.0001, "离开操作说明焦点后手册回正静止")
	title._update_station_labels()
	for i in 3:
		var centre := title._world_to_design(board.name_anchor(i))
		var label: Label = title._station_labels[i]
		almost(label.position.x + label.size.x * 0.5, centre.x, 1.5, "铭牌 %d 的字在锚点上" % i)
		almost(label.position.y + label.size.y * 0.5, centre.y, 1.5, "铭牌 %d 的字在中线上" % i)
	title.queue_free()
	await get_tree().process_frame


## 指针反投影：点世界里的齿轮 = 选「设置」，点阀轮 = 选「离开」；视差移动后仍命中。
func test_station_pointer_hits_world_mounts() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var world := title.world()
	var board := world.station() as TitleMachineStation if world != null else null
	ok(board != null, "机务台存在")
	if board == null:
		title.queue_free()
		return
	world.set_pointer(Vector2(1.0, 1.0))
	await get_tree().process_frame
	await get_tree().process_frame
	eq(title._station_kind_at(title._world_to_design(board.anchor(0))), 0, "指针落在齿轮上命中设置")
	eq(title._station_kind_at(title._world_to_design(board.anchor(2))), 2, "指针落在阀轮上命中离开")
	title.queue_free()
	await get_tree().process_frame


## 确认「离开锈墓」= 先把世界里的阀轮拧死（炉压灯灭、法兰泄汽），再走原来的退场。
func test_quit_closes_the_fuel_valve_before_the_exit() -> void:
	var title: TitleScreen = await _open_title()
	title.quit_on_finish = false
	var world := title.world()
	var board := world.station() as TitleMachineStation if world != null else null
	ok(board != null, "机务台存在")
	if board == null:
		title.queue_free()
		return
	ok(not board.engaged, "还没确认时阀轮是开的")
	title._on_chosen(&"quit")
	await get_tree().process_frame
	ok(board.engaged, "确认离开后阀轮拧死")
	ok(title.is_quitting(), "阀关完照常进入退场")
	title._finish_quit()
	title.queue_free()
	await get_tree().process_frame


## 退场：吊灯一盏盏熄灭，活景自己暗下去（只剩巨剑剪影），而不是被一块黑幕盖掉。
func test_quit_puts_the_lanterns_out_one_by_one() -> void:
	# 以合成进度测试灯效，剧情目录为空时不依赖旧章节。
	TitleWorld.forced_state = TitleWorld.build_state({"has_save": true,
			"scene": GameContext.LEVELS["gauntlet"], "flags": PackedStringArray(), "ending": "",
			"skin": "", "origin": "", "rank": 3})
	TitleWorld.forced_state["lit"] = 4
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	title.quit_on_finish = false
	var world := title.world()
	var before: int = world.lit_lanterns() if world != null else 0
	eq(before, 4, "合成进度点亮四盏灯")
	title._on_chosen(&"quit")
	await get_tree().process_frame
	ok(title.is_quitting(), "进入退场")
	if world != null and before > 0:
		# 第一盏在 t=0 就熄；其余按间隔逐盏熄灭。中途还剩几盏，等够时间后应当全熄。
		await get_tree().create_timer(0.2 * 0.5).timeout
		ok(world.lit_lanterns() < before or before == 1, "灯在逐盏熄灭，不是一把全灭")
		await get_tree().create_timer(0.2 * float(before) + 0.4).timeout
		eq(world.lit_lanterns(), 0, "吊灯逐盏熄灭后一盏不剩")
	title._finish_quit()
	ok(title.quit_finished(), "收尾")
	title.queue_free()
	await get_tree().process_frame


## 右侧旅程列：阶位 / 外观 / 试炼记录 / 上次章节在完整档案里（平时收起）。
func test_dossier_shows_profile_summary_with_a_save() -> void:
	var path := "user://title_dossier_test.cfg"
	SaveData.save_path = path
	SaveData.delete_save()
	SaveData.init_new_game(OriginCatalog.ORIGIN_EMBER_VANGUARD)
	SaveData.set_ember_state(4, 812, 3)
	SaveData.set_skin("skin_gothic_hero", "rune_unbroken")
	SaveData.persist_profile()
	var title: TitleScreen = await _open_title()
	ok(title.find_child("Dossier", true, false) is PanelContainer, "档案面板存在")
	var rank := title.find_child("DossierRank", true, false) as Label
	ok(rank != null and rank.text.contains("4 阶"), "阶位摘要：%s" % (rank.text if rank != null else ""))
	ok(rank != null and rank.text.contains("3"), "属性点也被显示")
	var skin := title.find_child("DossierSkin", true, false) as Label
	ok(skin != null and skin.text.contains("哥特猎手"), "当前皮肤")
	ok(title.find_child("DossierTrials", true, false) is Label, "试炼记录行存在")
	ok(title.find_child("DossierArena", true, false) is Label, "竞技场记录行存在")
	ok(title.find_child("DossierChapter", true, false) is Label, "上次行程行存在")
	ok(title.find_child("ChipRank", true, false) == null, "阶位不再折在标题上")
	ok(title.find_child("ChipSkin", true, false) == null, "外观不再折在标题上")
	var count := title.find_child("JourneyCount", true, false) as Label
	ok(count != null and count.text.contains("/"), "短注写着通关数：%s" % (count.text if count != null else ""))
	title.queue_free()
	await get_tree().process_frame
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"


func test_dossier_has_placeholders_without_a_save() -> void:
	var saved_trial_path := TrialRecords.path()
	var saved_moba_path := MobaRunScript.records_file()
	var trial_path := "user://title_trials_empty_test.cfg"
	var moba_path := "user://title_moba_empty_test.cfg"
	TrialRecords.use_file(trial_path)
	TrialRecords.delete_file()
	MobaRunScript.use_records_file(moba_path)
	MobaRunScript.delete_records()
	SaveData.save_path = "user://title_dossier_empty.cfg"
	SaveData.delete_save()
	var arena_path := "user://title_arena_records_test.cfg"
	if FileAccess.file_exists(arena_path):
		DirAccess.remove_absolute(arena_path)
	var title: TitleScreen = await _open_title()
	var rank := title.find_child("DossierRank", true, false) as Label
	ok(rank != null and rank.text.contains("尚无"), "无存档时有占位文案")
	var trials := title.find_child("DossierTrials", true, false) as Label
	ok(trials != null and trials.text.contains("未踏足"))
	var arena := title.find_child("DossierArena", true, false) as Label
	ok(arena != null and arena.text == "炉前演武", "演武模式不展示尚不存在的胜场")
	ok(title.find_child("ChipArena", true, false) == null, "竞技场不再折成芯片")
	ok(title.find_child("ChipTrials", true, false) == null, "试炼不再折成芯片")
	var legacy := ConfigFile.new()
	legacy.set_value("meta", "best_score", 90)
	legacy.set_value("meta", "runs", 3)
	legacy.save(arena_path)
	title.queue_free()
	await get_tree().process_frame
	title = await _open_title()
	arena = title.find_child("DossierArena", true, false) as Label
	ok(arena != null and arena.text == "炉前演武", "旧2.5D记录不混入演武场景")
	legacy.set_value("meta", "wins", 7)
	legacy.save(arena_path)
	title.queue_free()
	await get_tree().process_frame
	title = await _open_title()
	arena = title.find_child("DossierArena", true, false) as Label
	ok(arena != null and arena.text == "炉前演武", "旧2.5D胜场不冒充演武战绩")
	var chapter := title.find_child("JourneyChapter", true, false) as Label
	ok(chapter != null and chapter.text.contains("尚无旅程"), "旅程列的章节行有占位")
	var gauge := title.find_child("JourneyGauge", true, false) as TitleGauge
	ok(gauge != null and gauge.lit_count() == 0, "无存档时 14 个刻度全是冷的")
	eq(title._journey_count.text, "00 / 14", "冷厅也显示全部灯位")
	title.queue_free()
	await get_tree().process_frame
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	if FileAccess.file_exists(arena_path):
		DirAccess.remove_absolute(arena_path)
	TrialRecords.delete_file()
	TrialRecords.use_file(saved_trial_path)
	MobaRunScript.delete_records()
	MobaRunScript.use_records_file(saved_moba_path)


## 右侧是一列：上半短注（计数、章名、横着的 14 格）+ 中段档案摘要 + 底部回看，
## 与左下菜单块同顶同高，左右两侧视觉重量对等。
func test_journey_note_is_a_short_horizontal_rail() -> void:
	var title: TitleScreen = await _open_title()
	var column := title.find_child("JourneyColumn", true, false) as Control
	var gauge := title.find_child("JourneyGauge", true, false) as TitleGauge
	var chapter := title.find_child("JourneyChapter", true, false) as Label
	var button := title.find_child("RecapButton", true, false) as Control
	ok(column != null and gauge != null and chapter != null and button != null, "短注的四件都在")
	if column != null:
		almost(column.size.y, TitleScreen.JOURNEY_H, 0.5, "旅程列高度等于约定值")
		almost(column.position.y, TitleScreen.RAIL_TOP, 0.5, "和左下菜单同顶")
		ok(column.size.y >= 340.0, "右列拉成与菜单对等的块面（不是一条细注）")
		ok(column.size.y < 420.0, "右列仍短于墓碑，不上到字标")
	if gauge != null and chapter != null and button != null:
		ok(gauge.horizontal, "刻度是横轨")
		ok(gauge.position.y > chapter.position.y, "横轨在章名下面")
		ok(button.position.y > gauge.position.y, "回看在横轨下面")
	ok(title.get_node_or_null("Inscription/EpitaphRow/EpitaphBacking") == null, "墓志没有底板")
	ok(title.get_node_or_null("Inscription/EpitaphRow/EpitaphRule") == null, "墓志没有顶线")
	ok(title.get_node_or_null("Inscription/EpitaphRow/EpitaphNail") == null, "墓志没有钉子")
	ok(title.find_child("EpitaphShade", true, false) != null, "字后面留一块软暗斑")
	title.queue_free()
	await get_tree().process_frame


## 待机文字仍可读，聚焦「继续旅程」时提亮，离开焦点时复原。
func test_continue_focus_brightens_the_journey_note() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var menu := title.get_node("Menu") as MenuList
	var ink := title.find_child("JourneyInk", true, false) as CanvasItem
	ok(ink != null, "短注有自己的一层墨")
	if ink == null:
		title.queue_free()
		return
	menu.select(6, false)
	await get_tree().process_frame
	var dim: float = ink.modulate.a
	almost(dim, TitleScreen.JOURNEY_DIM, 0.001, "待机档案亮度稳定")
	menu.select(1, false)
	await get_tree().process_frame
	ok(ink.modulate.a > dim, "继续旅程把短注点亮")
	almost(ink.modulate.a, TitleScreen.JOURNEY_LIT, 0.001, "聚焦时亮到全亮但不溢出")
	menu.select(6, false)
	await get_tree().process_frame
	almost(ink.modulate.a, dim, 0.001, "移走焦点后回到同一亮度")
	title.queue_free()
	await get_tree().process_frame


func test_journey_rail_tracks_the_same_sparse_nests_as_the_hall() -> void:
	var saved := _begin_recap_env()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SaveData.SAVE_VERSION)
	cfg.set_value("meta", "scene", GameContext.WORLD_PATH)
	cfg.set_value("lit_nests", "paths", ["gauntlet_A1:Props/Nest", "gauntlet_A15:Props/Nest"])
	cfg.set_value("profile", "extras", {"saved_room": "A15"})
	eq(cfg.save(RECAP_SAVE), OK)
	var title := await _open_title()
	title.skip_intro()
	eq(title._journey_count.text, "02 / 14")
	eq(title._journey_chapter.text, "圣殿中庭 · A15")
	eq(title._dossier_values.Chapter.text, title._journey_chapter.text)
	eq(_continue_row(title)._note.text, title._journey_chapter.text)
	eq(title._gauge.current_index(), 6)
	for i in TitleWorld.LANTERN_COUNT:
		eq(title._gauge._done[i], i in [0, 6], "只点亮本次存档的余烬巢")
		eq(title._gauge._done[i], title.world().lanterns()[i].is_lit())
	title._look.route.room = 5
	title._refresh_dossier()
	eq(title._gauge.current_index(), -1, "未点燃的巢没有亮点")
	eq(title._journey_count.text, "02 / 14")
	title._look.route.complete = true
	eq(TitleScreen.continue_note(title.look()), "已通关")
	eq(TitleScreen.continue_hint(title.look()), TitleScreen.RECAP_HINT)
	for ending in ["keep", "snuff"]:
		title._look = TitleWorld.build_state({"has_save": true, "ending": ending})
		title._refresh_dossier()
		eq(title._journey_count.text, "14 / 14" if ending == "keep" else "00 / 14")
		eq(title._gauge.current_index(), -1)
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


func test_gauge_lights_the_cleared_chapters() -> void:
	var path := "user://title_gauge_test.cfg"
	SaveData.save_path = path
	SaveData.delete_save()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "scene", String(GameContext.LEVELS["stage03"]))
	cfg.set_value("story", "flags", ["stage01_done", "branch01_done", "stage02_done", "branch02_done"])
	cfg.save(path)
	var title: TitleScreen = await _open_title()
	var gauge := title.find_child("JourneyGauge", true, false) as TitleGauge
	ok(gauge != null, "旅程标尺存在")
	if gauge != null:
		eq(gauge.lit_count(), 0, "空剧情目录不会将旧旗标计为当前章节")
		eq(gauge.current_index(), -1, "旧场景不在当前关卡顺序中")
		var example_done: Array[bool] = [true, true, false]
		gauge.set_journey(example_done, 2)
		eq(gauge.lit_count(), 2, "标尺仍能显示新目录提供的进度")
		eq(gauge.current_index(), 2, "标尺仍能显示新目录提供的当前项")
	var chapter := title.find_child("JourneyChapter", true, false) as Label
	ok(chapter != null, "兼容存档仍有旅程标尺区块")
	title.queue_free()
	await get_tree().process_frame
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"


## Tab 固定展开完整档案；再按一次收起；悬停也能展开（这里直接走固定的那条）。
func test_tab_pins_and_unpins_the_full_dossier() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	ok(not title.dossier_open(), "默认收起")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	title._input(tab)
	ok(title.dossier_open(), "Tab 展开")
	var card := title.find_child("DossierWrap", true, false) as Control
	ok(card != null and card.visible, "档案卡可见")
	title._input(tab)
	ok(not title.dossier_open(), "再按一次收起")
	title.queue_free()
	await get_tree().process_frame


## 排版约束：左下"离开锈墓"和底部墓志在同一条中心线上（屏幕底部的两个重音）。
## 离开行仍是最后一格（中心 640）；墓志已按反馈挪到右下角，不再和它同基线。
func test_quit_row_center_and_epitaph_bottom_right() -> void:
	var title: TitleScreen = await _open_title()
	var menu := title.get_node("Menu") as MenuList
	var epitaph := title.get_node_or_null("Inscription/EpitaphRow/Epitaph") as Label
	ok(epitaph != null, "墓志句存在")
	if epitaph != null:
		var quit_item: MenuItem = menu.items()[menu.items().size() - 1]
		var quit_center := title.design_rect(quit_item).get_center().y
		var ep := title.design_rect(epitaph)
		almost(quit_center, TitleScreen.QUIT_CENTER_Y, 1.0, "离开行中心仍是设计里的 640")
		ok(ep.position.x > 640.0 and ep.position.y > 650.0, "墓志在右下角 %s" % ep)
		ok(ep.end.y <= 688.0, "墓志不压页脚")
		ok(ep.end.x <= 988.0, "墓志避开右下角的版本按钮")
	title.queue_free()
	await get_tree().process_frame


## 重叠防线：展开的档案卡（含底注）必须停在墓志上方、停在菜单右侧、停在字标下方。
func test_no_overlap_between_dossier_and_epitaph() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var dossier := title.find_child("Dossier", true, false) as Control
	var epitaph := title.get_node_or_null("Inscription/EpitaphRow/Epitaph") as Control
	var foot := title.find_child("DossierHint", true, false) as Control
	var wash := title.find_child("DossierWash", true, false) as Control
	ok(dossier != null and epitaph != null, "档案与墓志都存在")
	if dossier != null and epitaph != null:
		var panel_rect := title.design_rect(dossier)
		var ep_rect := title.design_rect(epitaph)
		ok(panel_rect.end.y <= ep_rect.position.y + 1.0,
				"档案底 %.0f 不越过墓志顶 %.0f" % [panel_rect.end.y, ep_rect.position.y])
		var menu_rect := title.design_rect(title.get_node("Menu") as Control)
		ok(panel_rect.position.x >= menu_rect.end.x, "档案卡在菜单右侧")
		var logo_rect := title.design_rect(title.find_child("Subtitle", true, false) as Control)
		ok(panel_rect.position.y >= logo_rect.end.y, "档案卡在字标副题下方")
		var board := title.world().signboard().get_node("BoardBody") as Node2D
		var crest_bottom := title._world_to_design(board.to_global(TitleSignboard.SIZE)).y
		var wash_rect := title.design_rect(wash)
		ok(wash_rect.position.y > crest_bottom, "档案衬底从整块铁架下方开始")
		ok(wash_rect.encloses(panel_rect), "衬底超出档案文字的四边")
		var journey_rect := title.design_rect(title.get_node("JourneyColumn") as Control)
		almost(panel_rect.position.x, journey_rect.position.x, 0.5, "展开后与旅程列同左缘")
		almost(panel_rect.end.x, journey_rect.end.x, 0.5, "展开后与旅程列同右缘")
		ok(foot != null and panel_rect.encloses(title.design_rect(foot)), "档案收起按钮完整落在档案内")
	ok(title.get_node("FooterShade").get_index() < title.get_node("Inscription").get_index(),
			"底部遮光只压熔河，不盖在墓志文字上")
	title.queue_free()
	await get_tree().process_frame


## 主要区块（字标 / 副题 / 菜单 / 旅程列 / 墓志 / 页脚 / 更新按钮）在三种窗口里互不重叠，
## 并且都落在窗口内容矩形里。UI 设计空间永远是 1280x720，窗口只改变缩放与留边，
## 所以这里把每个窗口的变换套上再量物理像素。
func test_blocks_do_not_overlap_and_stay_inside_at_three_window_shapes() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var notice := title.find_child("UpdateNotice", true, false) as Control
	if notice != null:
		notice.visible = true         # 有新版本时它也要有自己的位置
	await get_tree().process_frame
	for win in WINDOWS:
		var metrics := PresentationMetrics.calculate(win)
		var xf: Transform2D = metrics["ui_transform"]
		title.position = xf.origin
		title.scale = xf.get_scale()
		await get_tree().process_frame
		var root_scale := Vector2(win) / Vector2(PresentationMetrics.UI_SIZE)
		var content: Rect2 = metrics["physical_rect"]
		var rects := {}
		for block in BLOCKS:
			var node := title.find_child(block, true, false) as Control
			if node == null:
				ok(false, "区块 %s 存在 (%s)" % [block, win])
				continue
			var gxf := node.get_global_transform()
			var a: Vector2 = gxf * Vector2.ZERO
			var b: Vector2 = gxf * node.size
			var phys := Rect2(a * root_scale, (b - a) * root_scale).abs()
			rects[block] = phys
			ok(content.grow(0.6).encloses(phys), "%s 落在内容矩形内 @%s %s vs %s" % [block, win, phys, content])
		var names := rects.keys()
		for i in names.size():
			for j in range(i + 1, names.size()):
				var ra: Rect2 = rects[names[i]]
				var rb: Rect2 = rects[names[j]]
				ok(not ra.grow(-0.6).intersects(rb.grow(-0.6)), "%s 与 %s 不重叠 @%s" % [names[i], names[j], win])
	title.queue_free()
	await get_tree().process_frame


## 墓志是慢速打字机：开屏结束时第一句已经整句"在"了（不停在打字中途）；
## 之后每次轮换才逐字打出来。
func test_epitaph_first_line_is_complete_after_the_intro() -> void:
	var title: TitleScreen = await _open_title()
	eq(title.epitaph_line(), TitleScreen.EPITAPH, "第一句是 EPITAPH")
	var label := title.get_node("Inscription/EpitaphRow/Epitaph") as Label
	eq(label.text, TitleScreen.EPITAPH, "标签里就是这一句")
	title._skip_intro()
	# A8：跳/播完开屏 = 第一句整句可见 + 进入停留，不再从 0 打字。
	eq(label.visible_characters, -1, "开屏落位后第一句整句可见")
	eq(title._ep_phase, 2, "第一句进入停留阶段，不是打字中")
	title._ep_lines = PackedStringArray([TitleScreen.EPITAPH, "测试轮换文字"])
	# 停留够久 -> 淡出 -> 换下一句（下一句才从 0 开始逐字打）。
	title._update_epitaph(TitleScreen.EPITAPH_HOLD + 0.01)
	title._update_epitaph(TitleScreen.EPITAPH_FADE + 0.01)
	ok(title.epitaph_line() != TitleScreen.EPITAPH, "轮到下一句")
	eq(label.text, title.epitaph_line(), "标签跟着换句")
	eq(label.visible_characters, 0, "下一句从 0 开始")
	title._ep_t = 0.0
	title._update_epitaph(TitleScreen.EPITAPH_CHAR * 3.0 + 0.001)
	eq(label.visible_characters, 3, "后续轮换仍走打字机：打了三个字")
	title._update_epitaph(TitleScreen.EPITAPH_CHAR * 40.0)
	eq(label.visible_characters, -1, "整句打完")
	title.queue_free()
	await get_tree().process_frame


func test_large_text_keeps_epitaph_and_progress_note_readable() -> void:
	var previous_scale := Settings.assist(&"text_scale")
	Settings.set_value(&"text_scale", 0.85, false)
	var title := await _open_title()
	title._skip_intro()
	Settings.set_value(&"text_scale", 1.35, false)
	await get_tree().process_frame
	var epitaph := title.get_node("Inscription/EpitaphRow/Epitaph") as Label
	var rect := title.design_rect(epitaph)
	var epitaph_font := epitaph.get_theme_font(&"font")
	var epitaph_width := epitaph_font.get_string_size(epitaph.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			epitaph.get_theme_font_size(&"font_size")).x
	ok(epitaph.text == TitleScreen.EPITAPH and epitaph_width < rect.size.x, "大字号首句完整可见")
	almost(rect.end.x, TitleScreen.EPITAPH_RECT.end.x, 0.5, "墓志右缘仍避开版本提示")
	var row := _continue_row(title)
	var label := row._label
	var title_font := label.get_theme_font(&"font")
	var title_width := title_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label.get_theme_font_size(&"font_size")).x
	ok(row._note.position.x >= label.position.x + title_width + MenuItem.NOTE_INLINE_GAP - 0.1,
			"存档短注给实际字尾留出间隙")
	Settings.set_value(&"text_scale", previous_scale, false)
	title.queue_free()
	await get_tree().process_frame


# ------------------------------------------------------------ 回看余烬 ----

const RECAP_SAVE := "user://title_recap_test.cfg"


## 把 SaveData 指到一个临时存档路径，并清空内存里的旗标 / 结局 / 已读档数据
## （标题冷启动时它们还没读档，但同一个测试进程里前面的用例可能留下内存态）。
func _begin_recap_env() -> Dictionary:
	var saved := {"path": SaveData.save_path, "flags": SaveData.flags.duplicate(),
			"ending": SaveData.ending, "data": SaveData.data.duplicate(true)}
	SaveData.save_path = RECAP_SAVE
	SaveData.flags = PackedStringArray()
	SaveData.ending = ""
	SaveData.data = {}
	if FileAccess.file_exists(RECAP_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECAP_SAVE))
	if FileAccess.file_exists(RECAP_SAVE + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECAP_SAVE + ".bak"))
	return saved


func _end_recap_env(saved: Dictionary) -> void:
	if FileAccess.file_exists(RECAP_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECAP_SAVE))
	if FileAccess.file_exists(RECAP_SAVE + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECAP_SAVE + ".bak"))
	SaveData.save_path = String(saved["path"])
	SaveData.flags = saved["flags"]
	SaveData.ending = String(saved["ending"])
	SaveData.data = saved.get("data", {})


func _write_recap_save(ending: String, flags: Array) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "scene", String(GameContext.LEVELS["stage04"]))
	if ending != "":
		cfg.set_value("meta", "ending", ending)
	cfg.set_value("player", "origin", "ember_vanguard")
	cfg.set_value("story", "flags", flags)
	cfg.save(RECAP_SAVE)


## 直接写一份存档（自定义场景路径 / 损坏内容用）。
func _write_raw_save(scene: String, ending: String = "", flags: Array = []) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "scene", scene)
	if ending != "":
		cfg.set_value("meta", "ending", ending)
	cfg.set_value("player", "origin", "ember_vanguard")
	cfg.set_value("story", "flags", flags)
	cfg.save(RECAP_SAVE)


## 有结局时菜单行写着「回看余烬」：选它必须打开总结页，而不是直接读档进关。
func test_continue_row_with_an_ending_opens_the_recap_page() -> void:
	var saved := _begin_recap_env()
	_write_recap_save("give", [StoryFlow.done_flag("stage01"), StoryFlow.done_flag("stage02")])
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var items := _items(title)
	ok(_continue_row(title)._text.contains("回 看 余 烬"), "有结局：这一行写「回看余烬」")
	eq(items[0], _continue_row(title), "有存档：「继续」排第一格")
	ok(title._continue_opens_recap, "写着回看，行为就是回看")
	var menu := title.get_node("Menu") as MenuList
	title._on_chosen(TitleScreen.ID_CONTINUE)
	await get_tree().process_frame
	ok(title.recap_open(), "选「回看余烬」打开总结页")
	ok(not title._started, "没有直接读档进关")
	ok(not menu.active, "总结页开着：左下菜单不吃输入")
	var recap = title.recap_page()
	eq(recap.heading_text(), "结局 · 还火", "回看页显示已保存的结局")
	var expected := 0
	for id in ["stage01", "stage02"]:
		var available := NarrativeCatalog.NODE_ORDER.has(id)
		eq(recap.row_ids().has(StringName("chapter_" + id)), available, "只列出目录中已通关的旧章节")
		if available:
			expected += 1
	eq(recap.count_text(), TitleScreen.RecapScript.count_line(expected), "回看页计数与再入列表一致")
	eq(recap._count.visible, not NarrativeCatalog.NODE_ORDER.is_empty(), "空目录隐藏无意义的零分母")
	ok(recap.row_ids().has(&"continue"), "总结页里仍有「继续旅程」")
	ok(not recap.row_ids().has(&"chapter_stage03"), "没通关的章不列")
	recap.close()
	await get_tree().process_frame
	ok(not title.recap_open(), "Esc / 返回关掉总结页")
	ok(menu.active, "菜单重新吃输入")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


## 没有结局时「继续旅程」仍然是直接读档；旅程列里的「回看余烬」按钮随时能开同一页。
func test_without_an_ending_continue_stays_a_load_and_the_button_opens_the_page() -> void:
	var saved := _begin_recap_env()
	_write_recap_save("", [StoryFlow.done_flag("stage01")])
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	ok(not title._continue_opens_recap, "没结局：继续就是继续")
	ok(_continue_row(title)._text.contains("继 续 旅 程"), "行文案是继续旅程")
	eq((title.get_node("Menu") as MenuList).selected_id(), TitleScreen.ID_CONTINUE, "有存档：默认停在「继续」")
	var button := title.find_child("RecapButton", true, false) as Button
	ok(button != null, "旅程列里有回看按钮")
	button.pressed.emit()
	await get_tree().process_frame
	ok(title.recap_open(), "按钮打开总结页")
	var recap = title.recap_page()
	eq(recap.heading_text(), "尚无结局")
	eq(recap.count_text(), TitleScreen.RecapScript.count_line(int(NarrativeCatalog.NODE_ORDER.has("stage01"))))
	ok(recap.row_ids().has(&"continue"), "有存档就有继续旅程")
	recap.close()
	await get_tree().process_frame
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


## 再入某章的落点是该章入口出生点，不再是写死的 (176, 240)。
func test_chapter_entry_spawns_come_from_the_levels() -> void:
	for id in GameContext.LEVELS:
		var layout := GameContext.create_stage_layout(id) as StageRoomBuilder
		eq(TitleScreen.chapter_entry_spawn(id), layout.spawn_for_room(layout.default_room(), "west"), id)
		layout.free()

## ID_ARENA 以前没有分支（按了没反应）：现在走 MobaRun.start()，和试炼入口同样的待遇。
func test_arena_entry_dispatches_to_the_arena_run() -> void:
	var title: TitleScreen = await _open_title()
	title.quit_on_finish = false
	var started := [0]
	title.arena_start = func() -> bool:
		started[0] += 1
		return true
	var menu := title.get_node("Menu") as MenuList
	title._on_chosen(TitleScreen.ID_ARENA)
	await get_tree().process_frame
	eq(started[0], 1, "确认竞技场格会调用 MobaRun.start 一次")
	ok(not menu.active, "进场期间菜单不再吃输入")
	# 再按（进场动画里重复确认）不会重复开局：菜单已不接收
	title.queue_free()
	await get_tree().process_frame

	# 开局失败（例如竞技场没就绪）：菜单要还给玩家，而不是卡死。
	title = await _open_title()
	title.arena_start = func() -> bool: return false
	title._on_chosen(TitleScreen.ID_ARENA)
	await get_tree().process_frame
	ok((title.get_node("Menu") as MenuList).active, "失败时菜单重新可用")
	title.queue_free()
	await get_tree().process_frame


## 默认接线：同一竞技场菜单进入3D场景，不启动旧大厅或2D世界视口。
func test_arena_entry_default_wiring_starts_a_real_run() -> void:
	var saved_world := GameContext.pending_world_path
	var title: TitleScreen = await _open_title()
	title._on_chosen(TitleScreen.ID_ARENA)
	await get_tree().process_frame
	ok(MobaRunScript.active(), "3D竞技场会话已经拉起")
	eq(GameContext.pending_world_path, saved_world, "3D入口不改战役世界路径")
	eq(Director.last_fade_target, MobaRunScript.SCENE, "直接进入3D场景")
	MobaRunScript.abandon()
	GameContext.pending_world_path = saved_world
	title.queue_free()
	await flush(4)
	Director.choice_hold = false
	Director._fading = false


## 墓志和右下"回看余烬"条不能压在一起：水平方向必须留出安全缝。
func test_epitaph_clears_recap_button() -> void:
	var title: TitleScreen = await _open_title()
	var epitaph := title.get_node_or_null("Inscription/EpitaphRow/Epitaph") as Control
	var recap := title.find_child("RecapButton", true, false) as Control
	ok(epitaph != null and recap != null, "墓志与回看条都存在")
	if epitaph != null and recap != null:
		title._update_epitaph(TitleScreen.EPITAPH_CHAR * 40.0)
		var ep := title.design_rect(epitaph)
		var rc := title.design_rect(recap)
		ok(not ep.intersects(rc),
				"墓志与回看条不相交（%s vs %s）" % [ep, rc])
	title.queue_free()
	await get_tree().process_frame


## T1: 菜单可读性暗斑存在，且中心和边缘严格停在画面中线（x=640）左侧。
func test_menu_shade_exists_and_stays_left_of_midline() -> void:
	var title: TitleScreen = await _open_title()
	var shade := title.find_child("MenuShade", true, false) as Control
	ok(shade != null, "MenuShade 节点存在")
	if shade != null:
		var rect := title.design_rect(shade)
		var center_x := rect.position.x + rect.size.x * 0.5
		ok(center_x < KEYART_CENTER, "MenuShade 中心在屏幕中线左侧 (%.1f < 640)" % center_x)
		ok(rect.end.x <= KEYART_CENTER, "MenuShade 右边缘在中线左侧 (%.1f <= 640)" % rect.end.x)
		ok(rect.position.x >= 0.0, "MenuShade 落在屏幕内")
		var menu := title.get_node_or_null("Menu") as Control
		if menu != null:
			ok(shade.get_index() < menu.get_index(), "MenuShade 在菜单底层渲染")
		ok(shade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "MenuShade 忽略鼠标事件")
	title.queue_free()
	await get_tree().process_frame


## T2: 锁定说明贴在试炼题字右侧、同一行内，不与其他菜单行相交，也不越过画面中线。
func test_lock_tag_exists_and_does_not_intersect_other_rows() -> void:
	var saved_flags := SaveData.flags.duplicate()
	var saved_ending := SaveData.ending
	var saved_path := SaveData.save_path
	var gate_path := "user://title_lock_tag_test.cfg"
	SaveData.save_path = gate_path
	if FileAccess.file_exists(gate_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gate_path))
	SaveData.flags = PackedStringArray()
	SaveData.ending = ""

	var title: TitleScreen = await _open_title()
	var tag := title.find_child("LockTag", true, false) as Control
	ok(tag != null, "锁定提示 LockTag 节点存在")
	if tag != null:
		ok(tag.visible, "未解锁时 LockTag 可见")
		var tag_rect := title.design_rect(tag)
		var items := _items(title)
		var trial: MenuItem = items[2]
		var trial_rect := title.design_rect(trial)
		ok(tag_rect.position.y >= trial_rect.position.y - 1.0, "锁定说明与试炼行同一行")
		ok(tag_rect.end.y <= trial_rect.end.y + 1.0, "锁定说明不落到下一行")
		ok(tag_rect.position.x > trial_rect.position.x + 80.0, "锁定说明在题字右侧")
		ok(tag_rect.end.x < 640.0, "锁定说明停在画面中线左侧 (%.0f)" % tag_rect.end.x)
		for item in items:
			if item.id == &"trial":
				continue
			var item_rect: Rect2 = title.design_rect(item)
			ok(not tag_rect.intersects(item_rect),
					"LockTag 不与菜单行 %s 重叠 (tag=%s, row=%s)" % [item.id, tag_rect, item_rect])
	title.queue_free()
	await get_tree().process_frame

	SaveData.flags = saved_flags
	SaveData.ending = saved_ending
	if FileAccess.file_exists(gate_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gate_path))
	SaveData.save_path = saved_path


## T3: 灯笼光标放大至 3x (36x51) 且光晕扩大。
func test_lamp_cursor_dimensions_and_halo() -> void:
	var title: TitleScreen = await _open_title()
	var lamp := title.find_child("LampCursor", true, false) as TitleLampCursor
	ok(lamp != null, "LampCursor 存在")
	if lamp != null:
		var body := lamp.get_node_or_null("Lantern") as Control
		ok(body != null, "Lantern 灯身节点存在")
		if body != null:
			# 灯身尺寸从真实贴图的逻辑帧推导：HD 重绘后原生帧 12×17 → 17×17，
			# 标题 UI 按 TitleLampCursor.SCALE 整数放样；不再写死像素时代的老宽度。
			var body_tex: Texture2D = (body as TextureRect).texture
			ok(body_tex != null, "灯身持有真实贴图")
			if body_tex != null:
				var frame := body_tex.get_size()
				ok(frame.x > 0.0 and frame.y > 0.0, "灯身贴图有非零逻辑帧")
				almost(body.custom_minimum_size.x, frame.x * TitleLampCursor.SCALE, 0.5,
						"灯身宽度 = 原生帧 %.0fpx × %.0f 倍放样" % [frame.x, TitleLampCursor.SCALE])
				almost(body.custom_minimum_size.y, frame.y * TitleLampCursor.SCALE, 0.5,
						"灯身高度 = 原生帧 %.0fpx × %.0f 倍放样" % [frame.y, TitleLampCursor.SCALE])
				# HD 重绘约束：源图集必须是逻辑帧的高密度版本（≥ 8×），不是旧 1x 像素。
				var sheet: Texture2D = (body_tex as AtlasTexture).atlas if body_tex is AtlasTexture else body_tex
				var source := DensityTextures.source_path(sheet)
				var hd_path := DensityTextures.hd_path(source)
				ok(hd_path != "", "吊灯有 HD 重绘制图集（%s）" % source)
				if hd_path != "":
					var hd_image := Image.load_from_file(ProjectSettings.globalize_path(hd_path))
					ok(hd_image != null and not hd_image.is_empty()
							and hd_image.get_width() >= int(frame.x) * 8
							and hd_image.get_height() >= int(frame.y) * 8,
							"HD 图集是原生帧的 8 倍以上密度（%s）" % 									(str(hd_image.get_size()) if hd_image != null else "<load failed>"))
		var halo := lamp.get_node_or_null("Halo") as TextureRect
		ok(halo != null, "Halo 光晕节点存在")
		if halo != null:
			ok(halo.size.x >= 200.0, "光晕尺寸扩大 (%.0f >= 200)" % halo.size.x)
			ok(halo.material is CanvasItemMaterial, "光晕使用材质")
			if halo.material is CanvasItemMaterial:
				eq((halo.material as CanvasItemMaterial).blend_mode,
						CanvasItemMaterial.BLEND_MODE_ADD, "光晕材质为加色模式")
			ok(halo.modulate.r > halo.modulate.b, "光晕色调为暖色")
	title.queue_free()
	await get_tree().process_frame


## T5: 页脚渐变暗斑（截止在熔河上方）+ 导航提示；致谢行按用户要求整行删除，不再出现在标题上。
func test_footer_shade_has_no_credits_line() -> void:
	var original_scale := Settings.assist(&"text_scale")
	Settings.set_value(&"text_scale", 1.0, false)
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var shade := title.find_child("FooterShade", true, false) as Control
	ok(shade != null, "FooterShade 节点存在")
	if shade != null:
		ok(shade.position.y <= 660.0, "暗渐变顶端截止在熔河上方 (y=%.0f <= 660)" % shade.position.y)
		ok(shade.position.y + shade.size.y >= 716.0, "暗渐变覆盖整个页脚高度")
		ok(shade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "FooterShade 忽略鼠标事件")
	var credits := title.find_child("Credits", true, false)
	ok(credits == null, "底部署名行已删除（用户明确要求，不再出现在标题上）")
	var hint := title.find_child("FooterHint", true, false) as Label
	ok(hint != null, "导航提示存在")
	if hint != null:
		ok(hint.text != "", "页脚仍然给操作提示")
		var hint_rect := title.design_rect(hint)
		ok(hint_rect.position.x >= TitleScreen.FOOTER_RECT.position.x + 640.0,
				"导航提示停在页脚右侧（x=%.0f）" % hint_rect.position.x)
	Settings.set_value(&"text_scale", original_scale, false)
	title.queue_free()
	await get_tree().process_frame


## 光源预算：UI 层不增加任何 PointLight2D，TitleWorld 光源不超过预算 9。
func test_ui_light_budget_has_zero_point_lights() -> void:
	var title: TitleScreen = await _open_title()
	var ui_lights: Array[Node] = []
	var world := title.find_child("TitleWorld", true, false)
	for light in title.find_children("*", "PointLight2D", true, false):
		if world == null or not world.is_ancestor_of(light):
			ui_lights.append(light)
	eq(ui_lights.size(), 0, "TitleScreen UI 层中不新增任何 PointLight2D 节点 (当前 %d)" % ui_lights.size())
	if world != null and world.has_method(&"light_count"):
		ok(world.light_count() <= TitleWorld.MAX_LIGHTS, "TitleWorld 光源不超过预算 %d (当前 %d)" % [TitleWorld.MAX_LIGHTS, world.light_count()])
	title.queue_free()
	await get_tree().process_frame


## R3: 标题屏开屏时间线顺延与推镜完成同步，总长 <= 3.0s
func test_title_screen_intro_timing_and_skip_integration() -> void:
	var title: TitleScreen = await _open_title()
	ok(TitleScreen.LOGO_AT >= TitleWorld.DOLLY_TIME - 0.1,
			"字标锻入时间 (%.2f) 与推镜落位 (1.6s) 同步" % TitleScreen.LOGO_AT)
	ok(TitleScreen.MENU_AT > TitleScreen.LOGO_AT,
			"菜单在字标锻入后落位 (MENU_AT=%.2f > LOGO_AT=%.2f)" % [TitleScreen.MENU_AT, TitleScreen.LOGO_AT])
	# 校验开屏总时长 <= 3.0s
	var menu_rows_count := 0
	for child in title.get_node("Menu").get_children():
		if child is MenuItem:
			menu_rows_count += 1
	var expected_total := TitleScreen.MENU_AT + TitleScreen.MENU_STAGGER * float(menu_rows_count) + TitleScreen.MENU_LAND + 0.1
	ok(expected_total <= 3.0, "标题开屏总时长 (%.2f) <= 3.0s" % expected_total)
	var world := title.world()
	if world != null:
		# 测试 title.skip_intro() 会同步联动 world.skip_intro()
		title.skip_intro()
		eq(world._dolly, Vector2.ZERO, "标题跳过开屏联动活景 _dolly 归零")
		for layer in world.parallax_layers():
			eq(layer.position, layer.position.round(), "标题跳过后视差层全部对齐整像素")
	title.queue_free()
	await get_tree().process_frame


func test_any_pressed_input_skips_intro_without_starting_a_run() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	var accept := InputEventKey.new()
	accept.keycode = KEY_ENTER
	accept.pressed = true
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	for event in [key, accept, mouse, pad]:
		var title: TitleScreen = await _open_title()
		ok(title.intro_playing(), "按键前仍在播放开屏")
		title._input(event)
		ok(not title.intro_playing(), "按下键盘、鼠标或手柄会立即跳过")
		ok(not title._started, "跳过本身不启动游戏")
		if title.world() != null:
			eq(title.world()._dolly, Vector2.ZERO, "输入跳过同步清除推镜")
		title.queue_free()
		await get_tree().process_frame


func test_footer_labels_fit_at_every_supported_text_scale() -> void:
	var original_scale := Settings.assist(&"text_scale")
	for text_scale in [0.85, 1.0, 1.35]:
		Settings.set_value(&"text_scale", text_scale, false)
		var title: TitleScreen = await _open_title()
		title.skip_intro()
		# Also exercise the live path used when returning from settings.
		Settings.set_value(&"text_scale", 1.35 if text_scale < 1.35 else 0.85, false)
		Settings.set_value(&"text_scale", text_scale, false)
		await flush(3)
		for node_name in ["FooterHint"]:
			var label := title.get_node("CreditBand/" + node_name) as Label
			var rect := title.design_rect(label)
			ok(TitleScreen.FOOTER_RECT.encloses(rect),
					"%s 在字体比例 %.2f 时完整落在页脚带内：%s" % [node_name, text_scale, rect])
			ok(rect.end.y <= PresentationMetrics.UI_SIZE.y, "%s 不超过窗口底边" % node_name)
			ok(label.get_theme_font_size(&"font_size") <= 16, "%s 页脚字号不超过 16px" % node_name)
		title.queue_free()
		await get_tree().process_frame
	Settings.set_value(&"text_scale", original_scale, false)


func test_journey_note_rows_do_not_overlap_at_any_text_scale() -> void:
	var original_scale := Settings.assist(&"text_scale")
	var title: TitleScreen = await _open_title()
	title.skip_intro()
	var ink := title.get_node("JourneyColumn/JourneyInk") as Control
	var node_names := ["JourneyHeader", "JourneyCount", "JourneyChapter", "JourneyGauge", "RecapButton"]
	for text_scale in [0.85, 1.0, 1.35]:
		Settings.set_value(&"text_scale", text_scale, false)
		await flush(3)
		var bounds := title.design_rect(ink)
		var rectangles: Array[Rect2] = []
		for node_name in node_names:
			var node := ink.get_node(node_name) as Control
			var rect := title.design_rect(node)
			rectangles.append(rect)
			ok(bounds.encloses(rect), "%s 在字号比例 %.2f 时落在旅程短注内" % [node_name, text_scale])
		for i in rectangles.size():
			for j in range(i + 1, rectangles.size()):
				ok(not rectangles[i].intersects(rectangles[j]),
						"字号比例 %.2f 时 %s 和 %s 不重叠" % [text_scale, node_names[i], node_names[j]])
	title.queue_free()
	await get_tree().process_frame
	Settings.set_value(&"text_scale", original_scale, false)


# ------------------------------------------------------- continue row (A1/A3) ----

## 「继续旅程」行的行内注与页脚说明：无档 / 有档 / 有结局 / 章节认不出，四种都说真话。
## 行内注是 10px、不撑高 52px 行；无档时禁用行再压暗一档（描边保留）。
func test_continue_row_note_and_hint_are_honest() -> void:
	var saved := _begin_recap_env()
	# 1) 冷启动：没有存档
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var item := _continue_row(title)
	ok(not item.visible, "无档：「继续」行不占位")
	eq(TitleScreen.continue_note(title.look()), "尚无存档", "无档：行内注写「尚无存档」")
	eq(TitleScreen.continue_hint(title.look()), "继续旅程 · 尚无存档，先点燃余烬", "无档：页脚说先点燃余烬")
	ok(item.disabled, "无档：「继续旅程」置灰")
	ok(item._note != null and item._note.visible, "行内注可见")
	eq(item._note.text, "尚无存档", "行内注就是这句")
	eq(item._note.get_theme_font_size("font_size"), 10, "行内注 10px 小字")
	almost(title.design_rect(item).size.y, MenuItem.HEIGHT, 0.5, "小注不撑高行：仍是 52px")
	ok(item._label.get_theme_color("font_color").a <= 0.6,
			"无档时禁用行再压暗一档 (alpha %.2f <= 0.6)" % item._label.get_theme_color("font_color").a)
	ok(item._label.get_theme_constant("outline_size") >= 1, "描边保留，压暗仍可读")
	ok(not (title._recap_button as Control).visible, "无档：旅程列的「回看余烬」不出现")
	title.queue_free()
	await get_tree().process_frame

	# 2) 有档无结局：章节 + 进度
	_write_recap_save("", [StoryFlow.done_flag("stage01"), StoryFlow.done_flag("stage02")])
	title = await _open_title()
	title._skip_intro()
	item = _continue_row(title)
	var look := title.look()
	eq(String(look.get("chapter_id", "")), "stage04", "存档停在第四幕（stage04）")
	var expected_note := "%s章 · %02d/%02d" % [ChapterText.number_of("stage04"),
			int(look.get("cleared", 1)), ChapterText.order().size()]
	eq(TitleScreen.continue_note(look), expected_note, "有档：行内注写章节 + 进度")
	eq(item._note.text, expected_note, "行内注同步到菜单行")
	eq(TitleScreen.continue_hint(look), "继续旅程 · %s · %02d/%02d" % [ChapterText.name_of("stage04"),
			int(look.get("cleared", 1)), ChapterText.order().size()], "有档：页脚写章节 + 进度")
	ok(not item.disabled, "有档：继续可点")
	ok((title._recap_button as Control).visible, "有档无结局：旅程列的「回看余烬」是唯一回看入口")
	title.queue_free()
	await get_tree().process_frame

	# 3) 有结局：结局名 + 回看说明；旅程列按钮收起（菜单行就是一步入口）
	_write_recap_save("give", [StoryFlow.done_flag("stage01")])
	title = await _open_title()
	title._skip_intro()
	item = _continue_row(title)
	look = title.look()
	eq(TitleScreen.continue_note(look), "结局 · 还火", "有结局：行内注写结局名")
	eq(TitleScreen.continue_hint(look), TitleScreen.RECAP_HINT, "有结局：页脚是回看说明")
	ok(item._text.contains("回 看 余 烬"), "有结局：行文案是回看余烬")
	ok(not (title._recap_button as Control).visible, "有结局：旅程列表按钮不再重复出现")
	title.queue_free()
	await get_tree().process_frame

	# 4) 有档但章节认不出：继续上次旅程
	_write_raw_save("res://scenes/levels/RemovedLevel.tscn")
	title = await _open_title()
	title._skip_intro()
	look = title.look()
	eq(String(look.get("chapter_id", "")), "", "认不出的场景没有章节 id")
	eq(TitleScreen.continue_note(look), "继续上次旅程", "认不出章节：行内注不猜")
	eq(TitleScreen.continue_hint(look), TitleScreen.MENU_HINTS[TitleScreen.ID_CONTINUE],
			"认不出章节：页脚退回旧说明")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


## A3：继续读档失败（损坏存档）—— 不开始、不淡出、不删文件；菜单保留，页脚说清楚。
func test_continue_load_failure_keeps_the_menu_and_the_file() -> void:
	var saved := _begin_recap_env()
	if FileAccess.file_exists(RECAP_SAVE + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RECAP_SAVE + ".bak"))
	var file := FileAccess.open(RECAP_SAVE, FileAccess.WRITE)
	file.store_string("this is not a config file\n[[[ broken ]]]\n")
	file.close()
	ok(SaveData.has_save(), "损坏的存档文件仍然被检测到（has_save）")
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var menu := title.get_node("Menu") as MenuList
	title._on_chosen(TitleScreen.ID_CONTINUE)
	await get_tree().process_frame
	ok(not title._started, "读档失败：没有开始游戏（_started 仍 false）")
	ok(menu.active, "读档失败：菜单保留可操作")
	ok(not title.character_select_screen().is_open(), "读档失败：没有误开角色选择")
	eq(title.footer_hint_text(), TitleScreen.LOAD_FAILED_HINT,
			"读档失败：页脚说「存档读不出来 · 已保留原文件，可点燃余烬」")
	ok(FileAccess.file_exists(RECAP_SAVE), "读档失败：原存档文件没有被删除")
	ok(not title.is_quitting(), "读档失败：没有进入退场")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


# ------------------------------------------------------ quit guard (A4) --------

## 退场跳过：只认"按下"；宽限期内的按下/松开都不跳；宽限期后按下立即收尾。
func test_quit_ignores_release_and_grants_a_grace_window() -> void:
	var title: TitleScreen = await _open_title()
	title.quit_on_finish = false
	title._skip_intro()
	title._on_chosen(TitleScreen.ID_QUIT)
	await get_tree().process_frame
	ok(title.is_quitting(), "进入退场")
	var key_up := InputEventKey.new()
	key_up.keycode = KEY_ENTER
	key_up.pressed = false
	var key_down := InputEventKey.new()
	key_down.keycode = KEY_ENTER
	key_down.pressed = true
	# 选中「离开锈墓」的那次按下，以及它的 release：都不该跳过退场。
	title._unhandled_input(key_up)
	ok(not title.quit_finished(), "release 不能跳过退场（旧 bug）")
	title._unhandled_input(key_down)
	ok(not title.quit_finished(), "宽限期内的按下也不跳（不是拒绝服务）")
	# 宽限期过后：新的按下立即收尾。
	title._time += title.quit_skip_grace + 0.01
	var later := InputEventKey.new()
	later.keycode = KEY_SPACE
	later.pressed = true
	title._unhandled_input(later)
	ok(title.quit_finished(), "宽限期过后的按下立即收尾")
	title.queue_free()
	await get_tree().process_frame

	# 宽限为 0 时：release 仍然永远不跳过（只认按下），按下立即收尾。
	title = await _open_title()
	title.quit_on_finish = false
	title._skip_intro()
	title.quit_skip_grace = 0.0
	title._on_chosen(TitleScreen.ID_QUIT)
	await get_tree().process_frame
	title._unhandled_input(key_up)
	ok(not title.quit_finished(), "宽限为 0 时 release 也不跳")
	title._unhandled_input(key_down)
	ok(title.quit_finished(), "宽限为 0 时按下立即收尾")
	title.queue_free()
	await get_tree().process_frame


# ------------------------------------------------- modal arbitration (A5) -----

## 模态仲裁：总结页开着时其它弹窗/档案/确认不能叠上来；打开时释放 GUI 焦点，
## 旅程列两个辅助按钮暂时不收焦点，关闭后恢复。
func test_modals_arbitrate_and_restore_aux_focus() -> void:
	var saved := _begin_recap_env()
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var recap_button := title.find_child("RecapButton", true, false) as Button
	var notice := title.find_child("UpdateNotice", true, false) as Button
	ok(recap_button != null and notice != null, "回看按钮与更新按钮都在")
	eq(recap_button.focus_mode, Control.FOCUS_ALL, "平时回看按钮收焦点")
	eq(notice.focus_mode, Control.FOCUS_ALL, "平时更新按钮收焦点")
	# 先把焦点放到回看按钮上，验证打开模态会释放它。
	recap_button.grab_focus()
	await get_tree().process_frame
	var had_focus := title.get_viewport().gui_get_focus_owner() == recap_button
	title.open_recap()
	ok(title.recap_open(), "总结页打开")
	eq(title._recap_button.focus_mode, Control.FOCUS_NONE, "总结页开着：回看按钮不收焦点")
	eq(notice.focus_mode, Control.FOCUS_NONE, "总结页开着：更新按钮不收焦点")
	if had_focus:
		eq(title.get_viewport().gui_get_focus_owner(), null, "打开模态时释放了 GUI 焦点")
	# 叠窗仲裁：确认信 / 更新提示 / 档案都不许叠在总结页上。
	title.open_confirm()
	ok(not title.confirm_open(), "总结页开着时覆盖确认不叠上来")
	title._open_update_prompt()
	ok(not title._update_prompt.is_open(), "总结页开着时更新提示不打开")
	title._toggle_dossier_pinned()
	ok(not title.dossier_open(), "总结页开着时点按/手柄不展开档案")
	title.recap_page().close()
	await get_tree().process_frame
	ok(not title.recap_open(), "总结页关闭")
	eq(title._recap_button.focus_mode, Control.FOCUS_ALL, "关闭后回看按钮恢复焦点")
	eq(notice.focus_mode, Control.FOCUS_ALL, "关闭后更新按钮恢复焦点")
	# 确认信同样仲裁并恢复。
	title.open_confirm()
	ok(title.confirm_open(), "确认信打开")
	eq(title._recap_button.focus_mode, Control.FOCUS_NONE, "确认信开着：回看按钮不收焦点")
	title.close_confirm()
	await get_tree().process_frame
	ok(not title.confirm_open(), "确认信关闭")
	eq(title._recap_button.focus_mode, Control.FOCUS_ALL, "确认信关闭后回看按钮恢复焦点")
	eq(notice.focus_mode, Control.FOCUS_ALL, "确认信关闭后更新按钮恢复焦点")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


## A5：总结页 / 确认信关闭后，页脚说明回到当前焦点行（而不是停在被弹窗打断的那句）。
func test_footer_hint_returns_after_closing_a_modal() -> void:
	var saved := _begin_recap_env()
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var menu := title.get_node("Menu") as MenuList
	menu.select(3, false)   # 余烬竞技场
	await get_tree().process_frame
	var expected := title.footer_hint_text()
	eq(expected, TitleScreen.MENU_HINTS[TitleScreen.ID_ARENA], "焦点行是竞技场说明")
	title.open_recap()
	await get_tree().process_frame
	title._on_recap_attention(true)
	eq(title.footer_hint_text(), TitleScreen.RECAP_HINT, "回看悬停会临时改写页脚")
	title.recap_page().close()
	await get_tree().process_frame
	eq(title.footer_hint_text(), expected, "关掉总结页后页脚回到当前焦点行")
	title.open_confirm()
	await get_tree().process_frame
	title._set_footer_hint("被打断的说明")
	eq(title.footer_hint_text(), "被打断的说明")
	title.close_confirm()
	await get_tree().process_frame
	eq(title.footer_hint_text(), expected, "关掉确认信后页脚回到当前焦点行")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


# ------------------------------------------------- journey shade (B1/A2) ------

## 旅程短注垫了一块静态羽化衬底（比注大一圈）；回看条 30/14px，
## 基础小字 13px；高亮只推墨层 alpha，暗斑不跟着呼吸。
func test_journey_shade_tokens_and_static_layer() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var shade := title.find_child("JourneyShade", true, false) as Control
	ok(shade != null, "JourneyShade 存在")
	var ink := title.find_child("JourneyInk", true, false) as CanvasItem
	ok(ink != null, "JourneyInk 存在")
	if shade != null and ink != null:
		var rect := title.design_rect(shade)
		ok(rect.encloses(title.design_rect(ink)), "衬底超出文字范围，羽化区不切入文字")
		ok(rect.position.x > KEYART_CENTER and rect.end.x <= 1280.0, "衬底不遮暗桥心、不伸出画面")
		eq(shade.mouse_filter, Control.MOUSE_FILTER_IGNORE, "暗斑不吃鼠标")
		almost(TitleScreen.JOURNEY_H, 396.0, 0.01, "右列与菜单同顶、同块高度 396")
		almost(TitleScreen.JOURNEY_LIT, 1.0, 0.001, "亮态 1.0")
		almost(TitleScreen.RecapStrip.HEIGHT, 30.0, 0.01, "回看条高 30")
		eq(TitleScreen.RecapStrip.FONT_SIZE, 14, "回看条 14px")
		var chapter := title.find_child("JourneyChapter", true, false) as Label
		eq(chapter.get_theme_font_size("font_size"), 13, "短注基础小字 13px")
		var shade_alpha := shade.modulate.a
		(title.get_node("Menu") as MenuList).select(1, false)
		await get_tree().process_frame
		ok(ink.modulate.a > TitleScreen.JOURNEY_DIM, "焦点在「继续」时短注点亮")
		almost(shade.modulate.a, shade_alpha, 0.0001, "暗斑是静态的，不跟高亮呼吸")
	title.queue_free()
	await get_tree().process_frame


# ------------------------------------------------- confirm letter (B3) --------

## 确认信：羊皮纸上的 kicker/正文/提示/返回用深墨、标题深锈；蜡封按钮 48px 正对火漆，
## 上方有 12px 墨色"按住火漆 · 确认覆盖"；确认覆盖行压暗、取消仍是默认主行动。
func test_confirm_letter_ink_and_seal_inset() -> void:
	var saved := _begin_recap_env()
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	title.open_confirm()
	await get_tree().process_frame
	ok(title.confirm_open(), "确认信打开")
	var root := title._confirm_shell["root"] as Control
	ok(root != null, "确认信根节点存在")
	for node_name in ["Kicker", "Hint", "Back", "ConfirmBody"]:
		var label := root.find_child(node_name, true, false) as Label
		ok(label != null, "%s 存在" % node_name)
		if label != null:
			eq(label.get_theme_color("font_color"), TitleScreen.LETTER_INK, "%s 用深墨" % node_name)
	var title_label := root.find_child("Title", true, false) as Label
	ok(title_label != null, "标题存在")
	if title_label != null:
		eq(title_label.get_theme_color("font_color"), TitleScreen.LETTER_RUST, "标题保持深锈")
	var seal_button := root.find_child("SealButton", true, false) as Button
	ok(seal_button != null, "蜡封按钮存在")
	var hint := root.find_child("SealHint", true, false) as Label
	ok(hint != null, "蜡封上方有可见操作说明")
	if seal_button != null and hint != null:
		almost(seal_button.size.x, 48.0, 0.5, "蜡封按钮 48px")
		almost(seal_button.size.y, 48.0, 0.5, "蜡封按钮 48px 高")
		eq(hint.text, TitleScreen.SEAL_HOLD_LABEL, "说明文案是「按住火漆 · 确认覆盖」")
		eq(hint.get_theme_font_size("font_size"), 12, "说明 12px")
		eq(hint.get_theme_color("font_color"), TitleScreen.LETTER_INK, "说明用深墨")
		ok(hint.position.y + hint.size.y <= seal_button.position.y,
				"说明在蜡封按钮上方 (%.0f <= %.0f)" % [hint.position.y + hint.size.y, seal_button.position.y])
		var dressing := title._confirm_shell["dressing"] as Node2D
		ok(dressing != null, "信笺蜡封绘制层存在")
		if dressing != null:
			var center: Vector2 = dressing.call("seal_center")
			almost(seal_button.position.x + seal_button.size.x * 0.5, center.x, 1.0, "按钮中心对齐蜡封中心 x")
			almost(seal_button.position.y + seal_button.size.y * 0.5, center.y, 1.0, "按钮中心对齐蜡封中心 y")
	ok(title._confirm_overwrite_item != null, "确认覆盖行存在")
	if title._confirm_overwrite_item != null:
		ok(title._confirm_overwrite_item.tint.r <= 0.87,
				"确认覆盖行压暗（tint %.2f <= 0.87）" % title._confirm_overwrite_item.tint.r)
	var keep_item := title._confirm_menu.items()[0] as MenuItem
	ok(keep_item.selected, "取消仍是默认选中项（安全出口）")
	ok(not (title._confirm_overwrite_item as MenuItem).selected, "默认不选中确认覆盖")
	title.close_confirm()
	await get_tree().process_frame
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


## B3：火漆按住 0.45s 才确认；按住中途松手取消（不开角色选择）；按满了才进选人。
func test_seal_hold_cancels_early_and_completes() -> void:
	var saved := _begin_recap_env()
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	title.open_confirm()
	await get_tree().process_frame
	var char_select := title.character_select_screen()
	ok(title.confirm_open() and not char_select.is_open(), "确认信开着，角色选择还没开")
	# 短按：按下 -> 进到一半 -> 松开。不开选人，信笺仍开着。
	title._confirm_seal_button.button_down.emit()
	title._update_seal_hold(0.2)
	var mid := title.seal_hold_progress()
	ok(mid > 0.0 and mid < 1.0, "按住中段有进度 (%.2f)" % mid)
	title._confirm_seal_button.button_up.emit()
	ok(not char_select.is_open(), "没按满松手：不打开角色选择")
	ok(title.confirm_open(), "没按满松手：信笺仍然开着")
	almost(title.seal_hold_progress(), 0.0, 0.01, "松手清空按住进度")
	# 长按：按住满 0.45s -> 真的确认。
	title._begin_seal_hold()
	title._update_seal_hold(TitleScreen.SEAL_HOLD_TIME + 0.02)
	await get_tree().process_frame
	ok(not title.confirm_open(), "按满后确认信收起")
	ok(not char_select.is_open(), "按满后直接启程（唯一角色，不再打开角色选择）")
	ok(bool(title.get("_started")), "唯一角色：新旅程已开始")
	title.queue_free()
	await get_tree().process_frame
	_end_recap_env(saved)


# ------------------------------------------------- text scale layout (C2) -----

## 85/100/135% 三档字号：字标/副题/菜单/旅程/墓志/页脚互不重叠且都在内容矩形内；
## 135% 档案卡内容最小高不超过卡身；副题行高、墓志底边也跟着重排。
func test_title_blocks_do_not_overlap_at_three_text_scales() -> void:
	var original_scale := Settings.assist(&"text_scale")
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var notice := title.find_child("UpdateNotice", true, false) as Control
	if notice != null:
		notice.visible = true
	var blocks := ["Masthead", "Subtitle", "Menu", "JourneyColumn", "Epitaph", "CreditBand"]
	var content := Rect2(Vector2.ZERO, PresentationMetrics.UI_SIZE)
	var masthead_column := title.find_child("MastheadColumn", true, false) as Control
	for text_scale in [0.85, 1.0, 1.35]:
		Settings.set_value(&"text_scale", text_scale, false)
		await flush(3)
		var rects := {}
		for block in blocks:
			var node := title.find_child(block, true, false) as Control
			ok(node != null, "区块 %s 存在 @%.2f" % [block, text_scale])
			if node == null:
				continue
			var rect := title.design_rect(node)
			rects[block] = rect
			ok(content.grow(0.6).encloses(rect),
					"%s 落在内容矩形内 @%.2f：%s" % [block, text_scale, rect])
		var names := rects.keys()
		for i in names.size():
			for j in range(i + 1, names.size()):
				var ra: Rect2 = rects[names[i]]
				var rb: Rect2 = rects[names[j]]
				ok(not ra.grow(-0.6).intersects(rb.grow(-0.6)),
						"%s 与 %s 不重叠 @%.2f" % [names[i], names[j], text_scale])
		# 字标列底边跟着副题行高，但停在菜单顶（RAIL_TOP）上方。
		if masthead_column != null:
			var col := title.design_rect(masthead_column)
			ok(col.end.y <= TitleScreen.RAIL_TOP, "字标列底不压菜单顶 @%.2f (%.0f)" % [text_scale, col.end.y])
		# 墓志：字号封顶 26、底边停在 EPITAPH_RECT 的下沿（右下角）。
		var epitaph := title.find_child("Epitaph", true, false) as Control
		ok(epitaph.get_theme_font_size("font_size") <= 26, "墓志字号封顶 26 @%.2f" % text_scale)
		almost(title.design_rect(epitaph).end.y, TitleScreen.EPITAPH_RECT.end.y, 1.0,
				"墓志底边停在右下角条底 @%.2f" % text_scale)
		# 档案卡：大字号收紧行距，内容不超过卡身。
		var dossier := title.find_child("Dossier", true, false) as Control
		var contents := title._dossier_contents as Control
		if contents != null and dossier != null:
			var sep: int = contents.get_theme_constant("separation")
			eq(sep, 4 if text_scale >= 1.3 else 8, "档案卡行距 @%.2f" % text_scale)
			var min_h: float = contents.get_combined_minimum_size().y
			var body_h := TitleScreen.CARD_RECT.size.y - 44.0
			ok(min_h <= body_h + 0.5,
					"%.2f 档案内容最小高 %.0f <= 卡身 %.0f" % [text_scale, min_h, body_h])
			ok(dossier.size.y <= body_h + 0.5, "%.2f 档案卡身没被内容撑大 (%.0f)" % [text_scale, dossier.size.y])
	Settings.set_value(&"text_scale", original_scale, false)
	title.queue_free()
	await get_tree().process_frame


# --------------------------------------------- dossier input parity (C3) ------

## 档案三路径：点按旅程短注（触屏）/ 手柄 Y / Tab 都能开合；点按区不盖「回看余烬」，
## 不抢键盘焦点；页脚默认提示写明 Tab/Y。
func test_dossier_input_parity_gamepad_and_touch() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	ok(not title.dossier_open(), "默认收起")
	var tap := title.find_child("JourneyButton", true, false) as Button
	ok(tap != null, "旅程短注有点按区")
	if tap != null:
		eq(tap.mouse_filter, Control.MOUSE_FILTER_STOP, "点按区收鼠标/触屏")
		eq(tap.focus_mode, Control.FOCUS_NONE, "点按区不抢 Tab / 键盘焦点")
		var recap := title.find_child("RecapButton", true, false) as Control
		if recap != null:
			ok(tap.position.y + tap.size.y <= recap.position.y + 0.5,
					"点按区不盖「回看余烬」按钮")
		tap.pressed.emit()
		await get_tree().process_frame
		ok(title.dossier_open(), "点按旅程短注展开档案（触屏路径）")
		tap.pressed.emit()
		await get_tree().process_frame
		ok(not title.dossier_open(), "再点一下收起")
	# 手柄 Y
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	(title.get_node("Menu") as MenuList).active = true
	title._input(pad)
	await get_tree().process_frame
	ok(title.dossier_open(), "手柄 Y 展开档案")
	title._input(pad)
	await get_tree().process_frame
	ok(not title.dossier_open(), "再按 Y 收起")
	# Tab 仍是键盘路径
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	title._input(tab)
	await get_tree().process_frame
	ok(title.dossier_open(), "Tab 仍然展开档案")
	title._dossier_pinned = false
	title._set_dossier_open(false)
	eq(TitleScreen.FOOTER_DEFAULT, "↑↓ 选择 · Enter 确认 · Tab/Y 档案", "页脚默认提示写明 Tab/Y")
	title.queue_free()
	await get_tree().process_frame


# ------------------------------------------------- menu cursor / lamp (A7) ----

## A7：可点的菜单行是手形光标、禁用行是箭头（在 _refresh 里同步）；
## 选中行下划线是这一行字的真实宽度（不再是写死的 148px 上限）。
func test_menu_rows_use_hand_cursor_and_lamp_underline() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var items := _items(title)
	for i in items.size():
		if items[i].machine_kind >= 0:
			# 机务行的鼠标命中在世界里的机务台上，UI 行本身不收鼠标。
			eq(items[i].mouse_default_cursor_shape, Control.CURSOR_ARROW, "第 %d 行（机务）不收鼠标" % i)
			continue
		var expected := Control.CURSOR_ARROW if items[i].disabled else Control.CURSOR_POINTING_HAND
		eq(items[i].mouse_default_cursor_shape, expected, "第 %d 行光标形状（禁用=%s）" % [i, items[i].disabled])
	# 禁用行改状态后光标跟着变（_refresh 同步，不是构造时定死）。
	var continue_item := items[1] as MenuItem
	ok(continue_item.disabled, "无档时继续行是禁用的")
	continue_item.disabled = false
	eq(continue_item.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "解禁后变手形")
	continue_item.disabled = true
	eq(continue_item.mouse_default_cursor_shape, Control.CURSOR_ARROW, "再禁用变回箭头")
	# 用允许的最大字号覆盖下划线比旧上限更长的情况。
	var original_scale := Settings.assist(&"text_scale")
	Settings.set_value(&"text_scale", 1.35, false)
	var menu := title.get_node("Menu") as MenuList
	menu.select(3, false)
	await get_tree().process_frame
	var arena := items[3] as MenuItem
	var font := arena._label.get_theme_font(&"font")
	var font_size := arena._label.get_theme_font_size(&"font_size")
	var text_w := 0.0
	if font != null:
		text_w = font.get_string_size(arena._label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	ok(text_w > 148.0, "竞技场行的字比旧上限 148px 长 (%.0f)" % text_w)
	almost(arena.underline_span(), text_w, 1.0, "选中下划线等于整行字的宽度")
	title.queue_free()
	await get_tree().process_frame
	Settings.set_value(&"text_scale", original_scale, false)


func test_wide_title_raster_and_station_hit_use_the_same_content_rect() -> void:
	var title: TitleScreen = await _open_title()
	title.skip_intro()
	var win := get_tree().root
	var original_size := win.size
	var original_fit := DisplayFit.get_fit_mode()
	win.size = Vector2i(2560, 1080)
	DisplayFit.apply_fit_mode(DisplayFit.FitMode.EXPAND)
	await get_tree().process_frame
	eq(title._world_viewport.size, Vector2i(1920, 1080), "宽窗口按标题的 16:9 内容区渲染")
	eq(title._world_viewport.size_2d_override, Vector2i(640, 360), "场景保持原构图")
	var target := title._world_to_design(title.world().station().anchor(0))
	var press := InputEventScreenTouch.new()
	press.position = title.get_global_transform_with_canvas() * target
	press.pressed = true
	title._input(press)
	ok(title._settings.visible, "触屏坐标经过宽窗口留边后能打开设置")
	var terminal := title.world().control_room_stage() as TitleControlRoomStage
	press.position = title.get_global_transform_with_canvas() * title._world_to_design(
			terminal.to_global(TitleControlRoomStage.BOARD_RECT.get_center()))
	title._input(press)
	ok(title._settings.visible and not title._controls.visible, "终端接管触摸，不能点穿到挂图")
	title._settings._switch_controls_btn.pressed.emit()
	ok(title._controls.visible and not title._settings.visible, "终端按钮能切到挂图")
	press.position = title.get_global_transform_with_canvas() * title._world_to_design(
			terminal.to_global(TitleControlRoomStage.EXIT_ARCH_RECT.get_center()))
	title._input(press)
	ok(not title.sub_screen_open(), "触屏点拱门退回标题")
	title.queue_free()
	await get_tree().process_frame
	win.size = original_size
	DisplayFit.apply_fit_mode(original_fit)


func test_fallback_menu_keeps_system_rows_clickable() -> void:
	var title := (load(TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	title.live_scene_enabled = false
	add_child(title)
	title.skip_intro()
	var menu := title.get_node("Menu") as MenuList
	var settings_row := menu.items()[menu.item_ids().find(TitleScreen.ID_SETTINGS)] as MenuItem
	eq(settings_row.machine_kind, -1, "静态背景回退使用普通设置行")
	eq(settings_row.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "设置行可点按")
	settings_row.activated.emit()
	ok(title._settings.visible and not title._settings.is_control_room_mode(), "设置以独立面板打开")
	title.queue_free()
	await get_tree().process_frame


func test_fast_control_room_switch_restores_archive_and_menu_selection() -> void:
	var title: TitleScreen = await _open_title()
	title.skip_intro()
	var menu := title.get_node("Menu") as MenuList
	menu.select(menu.item_ids().find(TitleScreen.ID_SETTINGS), false)
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = title._journey_button.get_global_transform_with_canvas() * Vector2(20.0, 20.0)
	title._input(tap)
	ok(title.dossier_open(), "触摸旅程栏展开档案")
	title._on_chosen(TitleScreen.ID_SETTINGS)
	ok(not title._card.visible and not title._station_label_host.visible, "进控制室时隐藏所有标题文字")
	for _i in 3:
		title._switch_to_controls_in_control_room()
		ok(title._controls.visible and not title._settings.visible, "说明页独占输入")
		title._switch_to_settings_in_control_room()
		ok(title._settings.visible and not title._controls.visible, "设置页独占输入")
	title._settings.close()
	ok(menu.active and title._card.visible, "退出控制室后恢复主菜单和已展开的档案")
	eq(menu.selected_id(), TitleScreen.ID_SETTINGS, "退出后仍选中原机务项")
	title.queue_free()
	await get_tree().process_frame


func test_destination_failure_unlocks_title_and_ignores_other_paths() -> void:
	var title: TitleScreen = await _open_title()
	title.skip_intro()
	var menu := title.get_node("Menu") as MenuList
	var missing := "res://scenes/levels/MissingTitleDestination.tscn"
	ok(not title._prepare_launch(missing), "资源缺失时停留在标题")
	eq(title.footer_hint_text(), TitleScreen.SCENE_FAILED_HINT, "显示载入失败原因")
	title._begin_launch(TitleScreen.LEVEL_PATH)
	Director.scene_load_failed.emit(missing)
	ok(title._started and not menu.active, "其它场景的失败不会打断此次载入")
	Director.scene_load_failed.emit(TitleScreen.LEVEL_PATH)
	ok(not title._started and menu.active and title._journey.visible, "目的地失败后恢复标题与输入")
	title.queue_free()
	await get_tree().process_frame


## A6：版本提示按钮右对齐页脚右缘（x = 1208 - 宽），高 22，不压导航提示。
func test_update_notice_is_right_aligned_in_the_footer() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var notice := title.find_child("UpdateNotice", true, false) as Control
	ok(notice != null, "版本提示按钮存在")
	var hint := title.find_child("FooterHint", true, false) as Control
	if notice != null:
		notice.visible = true
		var rect := title.design_rect(notice)
		almost(rect.size.y, 22.0, 0.5, "版本提示高 22")
		almost(rect.end.x, TitleScreen.FOOTER_RECT.end.x, 0.5, "右对齐页脚右缘 1208")
		almost(rect.position.y, 661.0, 0.5, "停在页脚带上方")
		if hint != null:
			ok(rect.position.x > title.design_rect(hint).position.x,
					"不压导航提示（提示从 %.0f 起）" % title.design_rect(hint).position.x)
	title.queue_free()
	await get_tree().process_frame


func test_settings_and_controls_integrate_into_control_room() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var world := title._world
	ok(world != null, "Live TitleWorld 存在")
	ok(not world.is_in_control_room(), "初始不在控制室态")

	title._on_chosen(TitleScreen.ID_SETTINGS)
	await get_tree().process_frame
	ok(world.is_in_control_room(), "打开设置后进入桥头控制室态")
	eq(world.control_room_mode(), &"settings", "控制室模式为 settings")
	ok(world.station().control_room_open, "桥头机务台点亮控制室信号")

	var settings := title._settings
	ok(settings != null and settings.visible, "设置台面板已打开")
	if settings != null:
		ok(settings.is_control_room_mode(), "设置台绑定了控制室模式")
		var terminal := settings.find_child("Terminal", true, false) as Control
		var meters := settings.find_child("ControlRoomMeters", true, false) as Control
		ok(terminal != null and terminal.is_visible_in_tree(), "控制室使用显像管终端")
		ok(meters != null and not meters.is_visible_in_tree(), "字符终端不重复显示便携混音表")
		ok(settings.slider_for(&"Master").is_visible_in_tree() and not settings._output_meter.is_processing())
		var open_ctrl := settings.find_child("OpenControlsButton", true, false) as Button
		ok(open_ctrl != null and open_ctrl.visible, "设置台提供切入操作说明挂图按钮")
		if open_ctrl != null:
			open_ctrl.emit_signal("pressed")
			await get_tree().process_frame

	ok(world.is_in_control_room(), "切换挂图时仍保持在桥头控制室里")
	eq(world.control_room_mode(), &"controls", "控制室模式切为 controls")
	ok(title._controls != null and title._controls.visible, "操作说明挂图已打开")
	if title._controls != null:
		var open_set := title._controls.find_child("OpenSettingsButton", true, false) as Button
		ok(open_set != null and open_set.visible, "挂图模式提供切回古董终端按钮")
		if open_set != null:
			open_set.emit_signal("pressed")
			await get_tree().process_frame
	eq(world.control_room_mode(), &"settings", "控制室模式回到 settings")
	if settings != null and settings.visible:
		settings.close()
		await get_tree().process_frame
	ok(not world.is_in_control_room(), "关闭控制室面板后退出控制室检视态")
	ok(not world.station().control_room_open, "机务台控制室信号熄灭")
	title.queue_free()
	await get_tree().process_frame


func test_control_room_run_direction() -> void:
	var title: TitleScreen = await _open_title()
	title._skip_intro()
	var world := title._world

	title._on_chosen(TitleScreen.ID_CONTROLS)
	await get_tree().process_frame
	ok(world.is_in_control_room(), "点击操作说明同样进入桥头控制室")
	eq(world.control_room_mode(), &"controls", "从操作说明进入时控制室模式为 controls")
	ok(world.control_room_stage() != null and world.control_room_stage().visible, "进入控制室时左侧实景大厅显影")
	ok(world.corridor_run_dir() == -1 or world.corridor_run_dir() == 1, "通道奔跑方向为左(-1)或右(+1)")
	eq(world.control_room_mode(), &"controls", "操作说明进入后控制室模式为 controls")
	if title._controls != null:
		var cue := title._controls.find_child("ControlRoomHeaderCue", true, false) as Control
		ok(cue != null and cue.visible, "操作说明挂图显示控制室同厅骑士指示牌")
		var c_veil := title._controls.find_child("Veil", true, false) as ColorRect
		ok(c_veil != null and c_veil.color.a <= 0.01, "挂图模式撤除弹窗暗纱幕以露出现场")
		var c_card := title._controls._shell.get("card") as Control
		ok(c_card != null and c_card.position.x >= 450.0 and c_card.size.x <= 800.0, "操作说明贴合右侧控制室壁面非弹窗")
		# 点击左侧实景古董终端热区，直接切入古董电脑设置台
		title._on_control_room_scene_click(Vector2(102.0 * 2.0, 215.0 * 2.0))
		await get_tree().process_frame
		ok(title._settings.visible and not title._controls.visible, "点按左侧实景古董终端直接切至设置台")
		var s_veil := title._settings.find_child("Veil", true, false) as ColorRect
		ok(s_veil != null and s_veil.color.a > 0.7, "操作终端时房间退入暗处")
		var s_card := title._settings._shell.get("card") as Control
		eq(s_card.get_rect().get_center(), Vector2(640, 360), "终端在设计画面中心")
		eq(s_card.size, SettingsScreen.Terminal.CASE_SIZE)
		var face := SettingsScreen.Terminal.FACE
		almost(face.size.x / face.size.y, 4.0 / 3.0, 0.005, "显像区为传统 4:3")
		eq(face.get_center().x, s_card.size.x * 0.5, "玻璃在两侧旋钮之间居中")
		eq(Vector2(SettingsScreen.Terminal.SHELL.get_size()), s_card.size * 2, "机壳按原始比例绘制")
		ok(not title._on_control_room_scene_click(Vector2(60, 430)), "终端后方的拱门不能点穿")
		ok(title._settings.visible and world.is_in_control_room(), "仍在操作终端")
		title._settings.close()
		await get_tree().process_frame
		ok(not title._settings.visible and not world.is_in_control_room(), "退出终端返回桥上")

	title._on_chosen(TitleScreen.ID_SETTINGS)
	await get_tree().process_frame
	ok(world.is_in_control_room(), "点击设置同样进入同一个桥头控制室")
	eq(world.control_room_mode(), &"settings", "从设置进入时控制室模式为 settings")
	var room := world.control_room_stage() as TitleControlRoomStage
	var diagonal := SettingsScreen.Terminal.FACE.size.length() * room.DESK_SCALE
	almost(diagonal, 20.0, 0.5, "桌上屏幕对角线约为骑士身高的四分之一")
	almost(room.CASE.size.x * room.scale.x * 2, SettingsScreen.TERMINAL_SIZE.x * SettingsScreen.Terminal.MATCH_SCALE, 0.01, "推镜和全屏机壳宽度相接")
	ok(room._knight_root.scale.x < 0.0, "骑士站在电脑右边朝左")
	eq(room._power, 1.0, "设置打开时已经通电")
	title._settings.close()
	await get_tree().process_frame
	ok(not room.visible and not title.sub_screen_open(), "回桥后清除室内镜头和输入锁")

	title.queue_free()
	await get_tree().process_frame


func test_station_labels_sync_with_plaques() -> void:
	var title: TitleScreen = await _open_title()
	var keyart := title._keyart
	var labels_host := title._station_label_host
	ok(keyart != null and labels_host != null, "底板活景与牌面文字宿主均已建立")
	var board: TitleMachineStation = title._world.station() if title._world != null else null
	ok(board != null, "桥头机务台已挂载")
	if board != null:
		ok(board._nameplate_tex != null and board._mount_tex != null,
				"机务台底板与卡座使用高精贴图而非裸色块")
	if keyart != null and labels_host != null:
		keyart.modulate.a = 0.45
		title._update_station_labels()
		almost(labels_host.modulate.a, 0.45, 0.01, "机械牌文字透明度与底板活景实时同步")
		eq(labels_host.visible, keyart.visible, "机械牌文字显隐与底板活景一致")
	title._skip_intro()
	await get_tree().process_frame
	if keyart != null and labels_host != null:
		almost(keyart.modulate.a, 1.0, 0.01, "跳过开场后活景显现")
		almost(labels_host.modulate.a, 1.0, 0.01, "跳过开场后牌面文字同步完整显现")
		title._fade_title_menu(0.0)
		await get_tree().process_frame
		almost(labels_host.modulate.a, 1.0, 0.01, "主菜单淡隐时不剥离机械牌面上的雕刻文字")
	title.queue_free()
	await get_tree().process_frame
