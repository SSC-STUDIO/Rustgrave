extends TestCase

const GAUNTLET := preload("res://scenes/levels/Gauntlet.tscn")
const Route := preload("res://scripts/data/campaign_route.gd")
const Side := Route.Side
var _previous: String


func setup() -> void:
	_previous = SaveData.save_path
	SaveData.save_path = "user://side_test.cfg"
	SaveData.delete_save()
	StageRoomMemory.clear_all()
	ok(SaveData.init_new_game())


func teardown() -> void:
	Director.abort()
	SaveData.delete_save()
	SaveData.save_path = _previous
	StageRoomMemory.clear_all()


func test_all_optional_rooms_return_to_the_original_district() -> void:
	var stage := GAUNTLET.instantiate() as StageLevel
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var ids := stage.layout.room_ids()
	eq(ids.size(), 50)
	for bad in ["B26", "B0", "B01", "b4", "A26", "B3a", "B-1", "1"]:
		eq(Route.set_number(bad), 0)
	for zone in Side.HOSTS.size():
		var n := Side.first(zone)
		var home := Side.home(n)
		stage.load_room_immediate(home)
		var door := stage.get_node("Props/SidePassage") as RoomGate
		var theme := stage.layout.theme()
		eq(door.mode, RoomGate.Mode.INTERACT)
		eq(door.target_room, "B%d" % n)
		eq(stage.layout.spawn_for_room(home, "passage"), door.position)
		for i in Side.LENGTH:
			var id := "B%d" % (n + i)
			stage.load_room_immediate(id)
			await flush(1)
			eq(stage.current_room_id, id)
			eq(stage.layout.theme(), theme)
			eq(Route.number(id), 0)
			eq(Route.anchor(id), Side.HOSTS[zone])
			eq(stage.layout.east_limit(), Side.width(n + i))
			var left := home if i == 0 else "B%d" % (n + i - 1)
			var right := home if i == 4 else "B%d" % (n + i + 1)
			var west := stage.get_node("Props/GateWest_" + left) as RoomGate
			var east := stage.get_node("Props/GateEast_" + right) as RoomGate
			eq(west.target_room, left)
			eq(east.target_room, right)
			eq(west.target_spawn, "passage" if i == 0 else "east")
			eq(east.target_spawn, "passage" if i == 4 else "west")
			eq(stage.has_node("Arenas/Watch"), n + i in Side.ARENAS)
			var bounds := Rect2(0, -80, Side.width(n + i), 480)
			var issues := LevelSanity.check(stage, bounds)
			eq(issues.size(), 0, "%s: %s" % [id, issues])
			if i == 4:
				var before := SaveData.ember_xp
				for attempt in 2:
					east.gate_triggered.emit(home, "passage", "")
				eq(SaveData.ember_xp, before + Side.XP[zone])
	eq(SaveData.campaign_rooms("excursions").size(), 5)
	eq(SaveData.campaign_snapshot().excursions, 5)
	eq(SaveData.campaign_snapshot().rewards.size(), 0)
	eq(SaveData.campaign_rooms("route_rewards").size(), 0)
	eq(SaveData.campaign_rooms("visited_rooms").size(), 31)


func test_side_door_save_continue_map_and_exit() -> void:
	var stage := GAUNTLET.instantiate() as StageLevel
	stage.instant_room_transitions = true
	add_child(stage)
	stage.load_room_immediate("A7")
	var gate := stage.get_node("Props/SidePassage") as RoomGate
	gate.interact(stage.get_node("Player"))
	ok(await wait_until(func(): return stage.current_room_id == "B6", 90))
	eq(SaveData.get_extra("saved_room"), "B6")
	stage.queue_free()
	await flush(2)
	StageRoomMemory.clear_all()
	var resumed := GAUNTLET.instantiate() as StageLevel
	resumed.instant_room_transitions = true
	add_child(resumed)
	await flush(2)
	eq(resumed.current_room_id, "B6")
	eq(SaveData.campaign_snapshot().room_id, "B6")
	var map := MapScreen.new()
	add_child(map)
	map.open()
	await flush(3)
	var panel := map.find_child("CampaignMap", true, false)
	eq(panel._selected, 31)
	eq(panel._passages[0].text, "B6")
	ok(panel._detail.text.contains("A7"))
	panel._rooms[21].pressed.emit()
	eq(panel._zone, 4)
	eq(resumed.current_room_id, "B6")
	map.close()
	await flush(2)
	resumed.request_room_transition("A7", "passage")
	ok(await wait_until(func(): return resumed.current_room_id == "A7", 90))
	eq(resumed.current_spawn_tag, "passage")
	eq(resumed.get_node("Player").position.x, float(Side.DOORS[1]))
