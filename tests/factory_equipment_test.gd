extends TestCase

const EQUIPMENT := preload("res://scripts/levels/factory_equipment.gd")
const LAYOUT := preload("res://scripts/levels/stages/stage01_graveyard.gd")


func test_suspended_walkway_chains_meet_real_platforms_and_overhead_rail() -> void:
	var host := Node2D.new()
	add_child(host)
	var layout := LAYOUT.new()
	add_child(layout)
	layout.build_room(host, "S2_BRIDGE")
	var dressing := EQUIPMENT.decorate(layout, host, "S2_BRIDGE", 1024)
	var supports: Array = dressing.platform_supports
	eq(supports.size(), 6, "three service platforms have paired suspension")
	for support in supports:
		var platform := host.get_node("Platforms/" + String(support["platform"])) as SolidPlatform
		eq(support["kind"], "chain")
		eq(support["top"].y, 76, "chain starts at the lower I-beam")
		eq(support["bottom"].y, platform.position.y, "chain joins the real platform surface")
		ok(support["bottom"].x > platform.position.x and support["bottom"].x < platform.position.x + platform.size.x)
	ok(dressing.find_children("*", "CollisionObject2D", true, false).is_empty(), "dressing never blocks the teaching route")
	ok(not dressing.is_in_group("grounded"), "rear construction uses its own exact anchors")
	eq(EQUIPMENT.decorate(layout, host, "S2_BRIDGE", 1024), dressing, "decoration does not duplicate on a second call")
	host.queue_free()
	layout.queue_free()
	await flush(1)


func test_coolant_room_has_connected_pump_discharge_and_return() -> void:
	var host := Node2D.new()
	add_child(host)
	var layout := LAYOUT.new()
	add_child(layout)
	var dressing := EQUIPMENT.decorate(layout, host, "S2", 960)
	eq(dressing.get_meta("room_function"), "coolant_drainage")
	var pump := dressing.get_node("CoolantPump") as Sprite2D
	ok(pump.texture != null, "locally authored drain pump loads")
	eq(pump.get_meta("feet"), Vector2(224, 320), "pump sits on the solid west bank")
	eq(dressing.pipe_routes[1][-1], Vector2(288, 336), "outlet empties into the west coolant trough")
	eq(dressing.pipe_routes[2][-1].y, 104, "return reaches the common header")
	ok(dressing.z_index < 0, "factory structures remain behind actors and warnings")
	host.queue_free()
	layout.queue_free()
	await flush(1)
