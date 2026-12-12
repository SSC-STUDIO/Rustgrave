extends RefCounted
## Shared by room construction, the field guide, music and the title save preview.
const Side := preload("res://scripts/data/side_routes.gd")
const BOSS_ROOMS := [6, 11, 16, 21, 24, 25]
const NEST_ROOMS := [1, 5, 6, 7, 10, 12, 15, 17, 18, 19, 20, 22, 23, 24]
const ARENA_ROOMS := [3, 5, 8, 10, 13, 15, 19, 20, 23]
const SECTIONS := [
	{"name": "铸造厂", "en": "Foundry", "from": 1, "to": 6, "track": &"workshop"},
	{"name": "底层渠道", "en": "Channels", "from": 7, "to": 11, "track": &"undercroft"},
	{"name": "圣殿中庭", "en": "Cathedral", "from": 12, "to": 16, "track": &"cathedral"},
	{"name": "钟楼", "en": "Belfry", "from": 17, "to": 21, "track": &"bell_tower"},
	{"name": "熔炉核心", "en": "Furnace", "from": 22, "to": 25, "track": &"core"},
]
const BOSSES := {
	6: ["处刑者", "Executioner", &"boss_executioner", "executioner"],
	11: ["绞盘守卫", "Capstan Warden", &"boss_capstan", "capstan_warden"],
	16: ["缄默唱诗班", "Silent Choir", &"boss_choir", "silent_choir"],
	21: ["铸钟师", "Bell Founder", &"boss_bell_founder", "bell_founder"],
	24: ["梦魇", "Nightmare", &"boss_nightmare", "nightmare_boss"],
	25: ["熔炉之母", "Furnace Mother", &"boss_furnace_mother", "furnace_mother"],
}


static func number(id: String) -> int:
	var n := int(id.trim_prefix("A"))
	return n if n >= 1 and n <= 25 and id == "A%d" % n else 0


static func anchor(id: String) -> int:
	var n := Side.number(id)
	return Side.HOSTS[Side.district(n)] if n else number(id)


static func set_number(id: String) -> int:
	var n := Side.number(id)
	return 25 + n if n else number(id)


static func section_index(n: int) -> int:
	for i in SECTIONS.size():
		if n <= int(SECTIONS[i].to):
			return i
	return SECTIONS.size() - 1


static func section(n: int) -> String:
	var row: Dictionary = SECTIONS[section_index(n)]
	return row.en if LocaleCatalog.is_english() else row.name


static func boss(n: int) -> String:
	return BOSSES[n][int(LocaleCatalog.is_english())] if BOSSES.has(n) else ""


static func snapshot(flags: Variant, paths: Variant, extras: Variant, rank: int) -> Dictionary:
	var data: Dictionary = extras if extras is Dictionary else {}
	var lit := nests(paths)
	var visited := room_list(data.get("visited_rooms", []), true)
	var rewards := room_list(data.get("route_rewards", []))
	var excursions := 0
	var finished := room_list(data.get("excursions", []), true)
	for zone in Side.HOSTS.size():
		if finished.has("B%d" % ((zone + 1) * Side.LENGTH)):
			excursions += 1
	var id := str(data.get("saved_room", ""))
	var room := anchor(id)
	var restored: Array[bool] = []
	for section_data in SECTIONS:
		restored.append(flags.has("a%d_boss_dead" % section_data.to))
	return {"lamps": lit, "lit": lit.count(true), "bosses": boss_count(flags),
			"excursions": excursions, "visited": visited, "rewards": rewards, "room": room, "room_id": id if room else "", "restored": restored,
			"complete": flags.has("gauntlet_cleared"), "rank": rank}


static func room_list(raw: Variant, include_side := false) -> PackedStringArray:
	var ids := PackedStringArray()
	if raw is Array or raw is PackedStringArray:
		for value in raw:
			if (number(str(value)) != 0 or (include_side and Side.number(str(value)) != 0)) and not ids.has(str(value)):
				ids.append(str(value))
	return ids


static func nests(paths: Variant) -> Array[bool]:
	if not (paths is Array or paths is PackedStringArray):
		paths = []
	var result: Array[bool] = []
	for n in NEST_ROOMS:
		var lit := false
		for path in paths:
			if str(path).begins_with("gauntlet_A%d:" % n):
				lit = true
				break
		result.append(lit)
	return result


static func boss_count(flags: Variant) -> int:
	var count := 0
	for n in BOSS_ROOMS:
		if flags.has("a%d_boss_dead" % n):
			count += 1
	return count


static func progress_line(flags: Variant, lit: int, rewards: int, excursions := 0) -> String:
	var template := "Bosses %d/6   Nests %d/14   Relics %d/5   Detours %d/5" if LocaleCatalog.is_english() else "首领 %d/6   余烬巢 %d/14   罪证 %d/5   岔路 %d/5"
	return template % [boss_count(flags), lit, rewards, excursions]
