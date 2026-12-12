extends RefCounted
## Optional round trips, separate from the five evidence pickups and main bosses.
const HOSTS := [2, 7, 12, 17, 22]
const DOORS := [150, 285, 670, 685, 458]
const LENGTH := 5
const ROOMS := [
	["运煤坡道", "Coal incline", 832],
	["风箱间", "Bellows", 912],
	["浇口井", "Sprue pit", 864],
	["锻工食堂", "Mess hall", 960],
	["铆工名册", "Riveters’ register", 800],
	["溢流窟", "Overflow cave", 928],
	["水尺廊", "Gauge gallery", 848],
	["逆潮涵洞", "Undertow", 1008],
	["滤网沉池", "Settling tanks", 896],
	["旧井台", "Old wellhead", 944],
	["司烛室", "Chandler", 800],
	["祷词螺阶", "Prayer stair", 976],
	["失声席", "Empty choir", 880],
	["蜡封库", "Wax archive", 928],
	["无名侧殿", "Nameless chapel", 864],
	["铸坯轨道", "Billet rail", 1056],
	["复摆厅", "Double pendulum", 944],
	["检钟台", "Tuning loft", 864],
	["断索升降井", "Broken hoist", 992],
	["报时阁", "Carillon", 912],
	["焦土驿站", "Cinder station", 896],
	["泄压阀阵", "Relief valves", 1040],
	["淬火长槽", "Quench run", 1008],
	["回燃机廊", "Flashback gallery", 960],
	["最后的炭仓", "Last coal bunker", 1088],
]
const ARENAS := [4, 9, 13, 18, 24]
const XP := [35, 40, 45, 50, 60]


static func number(id: String) -> int:
	if not id.begins_with("B"):
		return 0
	var n := id.to_int()
	return n if n > 0 and n <= ROOMS.size() and id == "B%d" % n else 0


static func district(n: int) -> int:
	@warning_ignore("integer_division")
	return (n - 1) / LENGTH


static func first(zone: int) -> int:
	return zone * LENGTH + 1


static func label(n: int) -> String:
	return ROOMS[n - 1][int(LocaleCatalog.is_english())]


static func width(n: int) -> int:
	return ROOMS[n - 1][2]


static func home(n: int) -> String:
	return "A%d" % HOSTS[district(n)]


static func goal(n: int) -> String:
	var en := LocaleCatalog.is_english()
	if n % LENGTH == 0:
		return ("Return to %s →" if en else "东门返回 %s →") % home(n)
	return ("Explore %d/5 →" if en else "探索 %d/5 →") % ((n - 1) % LENGTH + 1)
