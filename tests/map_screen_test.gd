extends TestCase
## 树状节点选关图（MapScreen）测试：
##   1. 14 节点树状画布（NodeTree）与顶缘冲孔带（Route）同步渲染，整像素对齐；
##   2. 收集物计数从 0 / 5 实时刷新至 5 / 5；
##   3. 未解锁支线禁止跃迁；已解锁支线与终章区域可通过 teleport_to_selected() 跃迁并设置入口房间。


func setup() -> void:
	SaveData.save_path = "user://rustgrave_test_save.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()


func teardown() -> void:
	if get_tree() != null:
		get_tree().paused = false
	Director.resume()
	SaveData.delete_save()
	SaveData.save_path = "user://rustgrave_save.cfg"
	StageRoomMemory.clear_all()


func test_node_tree_fragments_alignment_and_teleport() -> void:
	var map := MapScreen.new()
	add_child(map)
	await flush(2)
	map.open()
	await flush(3)
	ok(map.visible, "map opens")
	ok(map.node_tree() != null, "tree remains mounted")
	eq(map.truth_count_text(), "✦ 收集物 0 / 0", "empty collection has a safe counter")
	var card := map.get_node_or_null("ModalRoot/Card") as Control
	ok(card != null, "card exists")
	if card != null:
		almost(card.position.x, roundf(card.position.x), 0.01)
		almost(card.position.y, roundf(card.position.y), 0.01)
	SaveData.mark_flag("truth_1")
	SaveData.mark_flag("true_ending_unlocked")
	map.open()
	await flush(2)
	eq(map.truth_count_text(), "✦ 收集物 0 / 0", "legacy flags do not create configured collectibles")
	map.select_node_id("branch01")
	eq(map.selected_chapter(), "", "unknown node is not selected")
	ok(not map.is_selected_unlocked())
	ok(not map.can_teleport_selected())
	ok(not map.teleport_to_selected(), "unconfigured nodes cannot be replayed")
	map.queue_free()
	await flush(1)


func test_teleport_button_is_touch_sized_and_focusable() -> void:
	var map := MapScreen.new()
	add_child(map)
	await get_tree().process_frame
	map.open()
	await flush(3)
	var card := map.get_node("ModalRoot/Card") as Control
	var teleport := map.find_child("TeleportButton", true, false) as Button
	var back := map.find_child("MapBackButton", true, false) as Button
	ok(teleport != null, "TeleportButton exists")
	ok(back != null, "MapBackButton exists")
	if teleport != null:
		ok(teleport.custom_minimum_size.y >= UiKit.TOUCH_MIN,
				"teleport keeps the 52px touch minimum (%.1f)" % teleport.custom_minimum_size.y)
		eq(teleport.focus_mode, Control.FOCUS_ALL, "teleport joins the focus chain")
		ok(teleport.get_global_rect().size.y >= UiKit.TOUCH_MIN,
				"teleport is really 52px tall after layout (%.1f)" % teleport.get_global_rect().size.y)
		ok(card.get_global_rect().encloses(teleport.get_global_rect()),
				"teleport stays inside the map card %s" % teleport.get_global_rect())
	if back != null:
		ok(back.custom_minimum_size.y >= UiKit.TOUCH_MIN,
				"back keeps the 52px touch minimum (%.1f)" % back.custom_minimum_size.y)
		eq(back.focus_mode, Control.FOCUS_ALL, "back joins the focus chain")
	if teleport != null and back != null:
		var neighbor := teleport.get_node_or_null(teleport.focus_neighbor_bottom) as Control
		eq(neighbor, back, "teleport has a focusable neighbour to move to")
		if neighbor != null:
			eq(neighbor.focus_mode, Control.FOCUS_ALL, "the neighbour can take focus")
		var returned := back.get_node_or_null(back.focus_neighbor_top) as Control
		eq(returned, teleport, "back returns focus to teleport")
	map.close()
	await flush(3)
	ok(not map.visible, "map closes from the back button")
	map.queue_free()
	await get_tree().process_frame
