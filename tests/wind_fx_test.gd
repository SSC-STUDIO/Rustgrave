extends TestCase
## Wind is visible: dust / leaf flecks enter from the upwind edge and cross the view.


func setup() -> void:
	WorldClock.reset()
	WorldClock.menu_hold = false
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)


func teardown() -> void:
	WorldClock.reset()


func test_motes_enter_upwind_and_cross_the_view() -> void:
	WorldClock.wind_heading = 1.0
	WorldClock._heading_target = 1.0
	WorldClock._snap_wind_speed()
	var fx := WindFx.new()
	add_child(fx)
	var rect := Rect2(Vector2(1000, 100), Vector2(640, 360))
	var mote := fx.spawn_mote(rect)
	ok(mote != null)
	if mote == null:
		return
	eq(WindFx.wind_heading(), 1.0)
	ok(mote.position.x < rect.position.x, "an east wind spawns motes just off the west edge")
	ok(mote.position.y > rect.position.y and mote.position.y < rect.end.y, "motes spawn inside the view height")
	ok(is_finite(mote.position.x) and is_finite(mote.position.y), "motes spawn at smooth finite coordinates")
	var x0 := mote.position.x
	mote._process(0.2)
	ok(mote.position.x > x0, "motes travel downwind")
	ok(mote.modulate.a > 0.0 and mote.modulate.a < 0.8, "motes fade in, never opaque")
	for i in 120:
		mote._process(0.1)
	ok(mote.is_queued_for_deletion(), "motes free themselves once past the far edge")
	WorldClock.wind_heading = -1.0
	WorldClock._heading_target = -1.0
	WorldClock._snap_wind_speed()
	var west := fx.spawn_mote(rect)
	ok(west.position.x > rect.end.x, "a west wind spawns motes off the east edge")
	west._process(0.2)
	ok(west.position.x < rect.end.x + WindFx.EDGE_PAD, "and they travel west")


func test_gale_moves_motes_faster_than_a_breeze() -> void:
	WorldClock.wind_heading = 1.0
	WorldClock._heading_target = 1.0
	WorldClock.set_weather(WorldClock.Weather.HAZE, true)
	WorldClock._snap_wind_speed()
	var fx := WindFx.new()
	add_child(fx)
	var rect := Rect2(Vector2.ZERO, Vector2(640, 360))
	var a := fx.spawn_mote(rect)
	a._speed_k = 1.0
	var ax := a.position.x
	a._process(0.5)
	var breeze := a.position.x - ax
	WorldClock.set_weather(WorldClock.Weather.EMBER_WIND, true)
	WorldClock._snap_wind_speed()
	var b := fx.spawn_mote(rect)
	b._speed_k = 1.0
	var bx := b.position.x
	b._process(0.5)
	ok(b.position.x - bx > breeze * 1.3, "ember wind carries dust noticeably faster")


func test_emitter_caps_count_and_respects_zone() -> void:
	var fx := WindFx.new()
	add_child(fx)
	var rect := Rect2(Vector2.ZERO, Vector2(640, 360))
	for i in WindFx.MAX_MOTES + 6:
		fx.spawn_mote(rect)
	ok(fx.mote_count() == WindFx.MAX_MOTES + 6, "spawn_mote itself is uncapped; the tick is")
	fx._headless = false
	WorldClock.set_zone(WorldClock.Zone.INDOORS)
	var before := fx.mote_count()
	fx._process(2.0)
	eq(fx.mote_count(), before, "indoors the emitter adds nothing")
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)
	WorldClock.set_weather(WorldClock.Weather.EMBER_WIND, true)
	WorldClock._snap_wind_speed()
	fx._process(2.0)
	eq(fx.mote_count(), before, "the tick never exceeds MAX_MOTES")
	for child in fx.get_children():
		child.free()
	fx._process(1.0)
	ok(fx.mote_count() > 0, "outdoors in a gale the tick does spawn")
	ok(fx.mote_count() <= WindFx.MAX_MOTES)


func test_density_sets_live_target_and_retires_excess() -> void:
	var fx := WindFx.new()
	add_child(fx)
	fx._headless = false
	WorldClock.wind_heading = 1.0
	WorldClock.wind_speed = 0.28
	WorldClock.gust = 1.0
	var breeze_target := roundi(WindFx.MAX_MOTES * WorldClock.wind_mote_density())
	fx._process(10.0)
	eq(fx.mote_count(), breeze_target, "a breeze fills only its proportional target")
	WorldClock.wind_speed = 0.8
	var gale_target := roundi(WindFx.MAX_MOTES * WorldClock.wind_mote_density())
	fx._process(10.0)
	eq(fx.mote_count(), gale_target, "strong wind fills a larger target")
	ok(gale_target > breeze_target and gale_target <= WindFx.MAX_MOTES)
	WorldClock.wind_speed = 0.2
	var low_target := roundi(WindFx.MAX_MOTES * WorldClock.wind_mote_density())
	fx._process(0.1)
	var retiring := 0
	for child in fx.get_children():
		var mote := child as WindFx.Mote
		if mote != null and mote.is_retiring():
			retiring += 1
			mote._process(WindFx.MOTE_FADE_OUT + 0.01)
	eq(retiring, gale_target - low_target, "excess motes fade away when density falls")
	eq(fx.mote_count(), low_target, "settled count follows the reduced density")


func test_motes_tumble_follow_gusts_and_keep_world_pixels_aligned() -> void:
	WorldClock.wind_heading = 1.0
	WorldClock.wind_speed = 0.5
	WorldClock.gust = 0.7
	var fx := WindFx.new()
	fx.position = Vector2(0.37, 0.28)
	add_child(fx)
	var mote := fx.spawn_mote(Rect2(Vector2.ZERO, Vector2(640, 360)))
	mote._speed_k = 1.3
	mote._spin_rate = 2.0
	eq(mote.global_position, mote.global_position.round(), "spawn aligns in world space even under an offset parent")
	var before := mote._pos.x
	var angle := mote._poly.rotation
	mote._process(0.1)
	var breeze := mote._pos.x - before
	ok(mote._poly.rotation != angle, "the polygon tumbles")
	eq(mote.global_position, mote.global_position.round(), "movement stays on the world pixel grid")
	WorldClock.gust = 1.25
	before = mote._pos.x
	mote._process(0.1)
	ok(mote._pos.x - before > breeze, "stronger gusts increase this mote's speed")


func test_motes_vary_in_size_and_headless_emitter_stays_empty() -> void:
	var fx := WindFx.new()
	add_child(fx)
	if DisplayServer.get_name() == "headless":
		fx._process(10.0)
		eq(fx.mote_count(), 0, "headless processing does not spawn motes")
	var smallest := INF
	var largest := 0.0
	for i in WindFx.MAX_MOTES:
		var mote := fx.spawn_mote(Rect2(Vector2.ZERO, Vector2(640, 360)))
		smallest = minf(smallest, mote._poly.scale.x)
		largest = maxf(largest, mote._poly.scale.x)
	ok(smallest >= 0.7 and largest <= 1.35, "sizes stay inside the intended range")
	ok(largest - smallest > 0.01, "individual motes vary in size")


func test_frozen_clock_holds_existing_motes_and_emitter() -> void:
	var fx := WindFx.new()
	add_child(fx)
	fx._headless = false
	var mote := fx.spawn_mote(Rect2(Vector2.ZERO, Vector2(640, 360)))
	var pos := mote.global_position
	var age := mote._t
	var angle := mote._poly.rotation
	var before_count := fx.mote_count()
	WorldClock.menu_hold = true
	fx._process(1.0)
	mote._process(1.0)
	eq(fx.mote_count(), before_count, "a frozen emitter neither spawns nor retires motes")
	eq(mote.global_position, pos, "frozen motes do not move")
	eq(mote._t, age, "frozen motes do not age")
	eq(mote._poly.rotation, angle, "frozen motes do not tumble")
