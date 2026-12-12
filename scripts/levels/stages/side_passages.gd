extends RefCounted

const Side := preload("res://scripts/data/side_routes.gd")
const F := ChapterLayout.FLOOR_Y
const SKINS := ["iron", "moss", "stone", "iron", "basalt"]
const PITS := {3: Vector2(304, 528), 6: Vector2(320, 576), 8: Vector2(352, 608),
		11: Vector2(336, 480), 14: Vector2(368, 592), 19: Vector2(336, 624), 23: Vector2(304, 688)}
const WAVES := {
	4: [["scrapper", "skeleton"], ["skeleton", "spitter"]],
	9: [["spitter", "flying_demon"], ["gear_shield", "scrapper"]],
	13: [["ghost", "skeleton"], ["ghost", "spitter"], ["gear_shield", "ghost"]],
	18: [["scrapper", "scrapper"], ["gear_shield", "flying_demon"], ["ghost", "gear_shield"]],
	24: [["gear_shield", "spitter"], ["ghost", "flying_demon"], ["gear_shield", "gear_shield", "scrapper"]],
}


static func entrance(b: StageRoomBuilder, host: Node2D, zone: int) -> void:
	var first := Side.first(zone)
	var label := "B%d · %s" % [first, Side.label(first)]
	b.arch_gate(host, "SidePassage", Vector2(Side.DOORS[zone], F), label, "B%d" % first)
	b.guide_arrow(host, "SideSign", Vector2(Side.DOORS[zone], F - 81), GuideArrow.Dir.DOWN, "B%d" % first)


static func complete(_room: String, _spawn: String, _stage: String, n: int) -> void:
	if SaveData.campaign_read_only() or not SaveData.record_campaign_room("excursions", "B%d" % n):
		return
	var xp: int = Side.XP[Side.district(n)]
	EmberProgress.award_xp(xp, &"excursion")
	GameEvents.announcement.emit("%s · +%d XP" % [Side.label(n), xp])


static func build(b: StageRoomBuilder, h: Node2D, n: int) -> void:
	var z := Side.district(n)
	var id := "B%d" % n
	var w := Side.width(n)
	var skin: String = SKINS[z]
	var pit: Vector2 = PITS.get(n, Vector2.ZERO)
	b.room_box(h, w, true, skin, -64, pit, Vector2.ZERO, false)
	if pit != Vector2.ZERO:
		b.toxin_pit(h, "Sump", pit.x, pit.y, 32, skin)
	var start := n == Side.first(z)
	var finish := n % Side.LENGTH == 0
	var back := b.touch_gate_west(h, Side.home(n) if start else "B%d" % (n - 1), "passage" if start else "east")
	var ahead := b.touch_gate_east(h, Side.home(n) if finish else "B%d" % (n + 1), "passage" if finish else "west")
	if finish:
		ahead.gate_triggered.connect(complete.bind(n))
	var arrow := b.guide_arrow(h, "RouteEast", Vector2(w - 98, F - 56), GuideArrow.Dir.RIGHT,
			Side.home(n) if finish else "", not WAVES.has(n))
	if WAVES.has(n):
		var waves := []
		for group in WAVES[n]:
			var wave := []
			for i in group.size():
				var air: bool = group[i] in ["flying_demon", "ghost"]
				var x: int = [280, w - 268, w >> 1][i]
				wave.append({"kind": group[i], "pos": Vector2(x, F - 76 if air else F)})
			waves.append(wave)
		b.wave_arena(h, "Watch", id, 128, w - 128, waves, "", "", {}, [back, ahead], [arrow])
		return
	# The lower route remains reversible without any specific socket loadout.
	match n:
		1:
			b.conveyor(h, "CoalRun", Vector2(224, F - 24), 272, -46)
			b.enemy(h, "Sifter", "scrapper", Vector2(614, F))
		2:
			b.cyclic(h, "Vent", Vector2(304, F), "steam")
			b.step(h, "Bypass", Vector2(420, F - 32), 136, skin)
			b.cyclic(h, "Jet", Vector2(652, F), "steam", {"phase": 0.48})
		3:
			b.step(h, "Ladle", Vector2(344, F - 28), 64, skin)
			b.collapsing(h, "Spill", Vector2(446, F - 32), 64, "iron_float")
			b.hook(h, "Hook", Vector2(422, F - 128))
		5:
			b.step(h, "Desk", Vector2(312, F - 28), 144, skin)
			b.destructible(h, "Ledger", &"ember_cache", Vector2(384, F - 28))
			b.enemy(h, "Watchman", "skeleton", Vector2(596, F))
		6:
			for k in 3:
				b.step(h, "Weir%d" % k, Vector2(332 + 86 * k, F - 24 - 16 * (k % 2)), 56, skin)
			b.force_zone(h, "Runoff", Rect2(328, F - 100, 240, 60), "water", Vector2(34, 0))
		7:
			b.step(h, "Ruler", Vector2(208, F - 28), 96, skin)
			b.step(h, "Shelf", Vector2(344, F - 56), 112, skin)
			b.plate_door(h, "Gauge", Vector2(400, F - 56), Vector2(622, F - 64))
		8:
			b.force_zone(h, "Tide", Rect2(272, F - 97, 448, 64), "water", Vector2(-44, 0), {"gust_period": 4.2, "gust_duty": 0.48})
			b.step(h, "Island", Vector2(406, F - 28), 128, skin)
			b.enemy(h, "Gull", "flying_demon", Vector2(766, F - 88))
		10:
			b.pendulum(h, "Bucket", Vector2(398, F - 176), 153, {"swing_deg": 42.0})
			b.step(h, "Lip", Vector2(656, F - 32), 112, skin)
			b.destructible(h, "WellCache", &"ember_cache", Vector2(712, F - 32))
		11:
			b.candle_bridge(h, "Light", Vector2(362, F - 30), 92, Vector2(273, F))
			b.enemy(h, "Chandler", "ghost", Vector2(596, F - 72))
		12:
			for i in 5:
				b.step(h, "Stair%d" % i, Vector2(200 + 118*i, F - 28*(3 - absi(i-2))), 88, skin)
			b.destructible(h, "Prayer", &"ember_cache", Vector2(480, F - 84))
		14:
			b.step(h, "Pedestal", Vector2(240, F - 28), 88, skin)
			b.candle_bridge(h, "Vigil", Vector2(362, F - 56), 113, Vector2(288, F - 28))
			b.collapsing(h, "Seal", Vector2(512, F - 32), 80, "stone_float")
			b.hook(h, "VaultHook", Vector2(472, F - 144))
		15:
			b.plate_door(h, "Choir", Vector2(329, F), Vector2(546, F - 64))
			b.enemy(h, "Usher", "gear_shield", Vector2(680, F))
		16:
			for i in 2:
				b.conveyor(h, "Rail%d" % i, Vector2(208 + i*368, F - 28), 256, 66 - i*127, "iron_float", {"flip_period": 3.8})
			b.enemy(h, "Wisp", "ghost", Vector2(524, F - 88))
		17:
			for i in 2:
				b.pendulum(h, "Bob%d" % i, Vector2(321 + i*302, F - 194), 168, {"swing_deg": 39.0, "phase": 0.32*i})
		19:
			for i in 3:
				b.collapsing(h, "Lift%d" % i, Vector2(344 + i*97, F - 26 - 20*(i%2)), 76, "iron_float", {"shake_time": 0.82})
			b.hook(h, "Spindle", Vector2(480, F - 144))
		20:
			b.cyclic(h, "Toll", Vector2(310, F), "bell")
			b.cyclic(h, "Echo", Vector2(604, F), "bell", {"phase": 0.38})
			b.step(h, "Brake", Vector2(400, F - 32), 112, skin)
		21:
			b.enemy(h, "Guard", "gear_shield", Vector2(324, F))
			b.step(h, "Post", Vector2(480, F - 28), 138, skin)
			b.enemy(h, "Lookout", "spitter", Vector2(548, F - 28))
		22:
			for i in 3:
				b.cyclic(h, "Valve%d" % i, Vector2(274 + i*242, F), "flame", {"phase": i*0.3, "reach": 44.0})
		23:
			b.step(h, "Bank", Vector2(344, F - 26), 72, skin)
			b.conveyor(h, "Sled", Vector2(448, F - 52), 110, 40, "basalt_float")
			b.step(h, "Flood", Vector2(590, F - 26), 72, skin)
			b.hook(h, "Lug", Vector2(512, F - 158))
		25:
			b.cyclic(h, "Embers", Vector2(310, F), "slag")
			b.pendulum(h, "Weight", Vector2(554, F - 184), 161, {"swing_deg": 36.0})
			b.enemy(h, "LastWatch", "gear_shield", Vector2(816, F))
			b.destructible(h, "LastCache", &"ember_cache", Vector2(944, F))
