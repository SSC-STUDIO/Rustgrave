extends RefCounted
## Room IDs survive layout changes. The preview deliberately exposes only complete
## rooms through a separate picker. It never treats a sample jump as a story exit.
const PREVIEW := true
const SAMPLE_ROOMS := ["A1", "A9", "A14"]
const FOUNDRY := ["A1","A2","A3","A4","A5","A6","B1","B2","B3","B4","B5"]
const AVAILABLE := FOUNDRY + ["A9","A14"]
const CAMPAIGN_LENGTH := 25
const DETOURS := [
	{"start": "A2", "first": 1, "last": 5, "exit": "A5"},
	{"start": "A7", "first": 6, "last": 10, "exit": "A10"},
	{"start": "A12", "first": 11, "last": 15, "exit": "A15"},
	{"start": "A17", "first": 16, "last": 20, "exit": "A20"},
	{"start": "A22", "first": 21, "last": 25, "exit": "A23"},
]
const EVIDENCE_ROOMS := ["A4", "A9", "A14", "A18", "A23"]


static func campaign_ids() -> PackedStringArray:
	var result := PackedStringArray()
	for prefix in ["A", "B"]:
		for n in range(1, CAMPAIGN_LENGTH + 1):
			result.append("%s%d" % [prefix, n])
	return result


static func trial_ids() -> PackedStringArray:
	return PackedStringArray(["T1", "T2"])


static func is_campaign_room(id: String) -> bool:
	if id.length() < 2 or id.left(1) not in ["A", "B"]:
		return false
	var n := id.substr(1).to_int()
	return n >= 1 and n <= CAMPAIGN_LENGTH and id.substr(1) == str(n)


static func is_playable(id: String) -> bool:
	if PREVIEW:
		return id in AVAILABLE
	return is_campaign_room(id) or id in trial_ids()


## Reversible map edges, independent of room-local battle locks. Opening the far
## shortcut requires a visit to its main-route end. Thus a first-time visitor can
## always backtrack but cannot bypass the fights and core pickups on the spine.
static func neighbors(id: String, visited: PackedStringArray = [], allow_detours := true) -> PackedStringArray:
	var result := PackedStringArray()
	if not is_campaign_room(id):
		return result
	var n := id.substr(1).to_int()
	var main := id.begins_with("A")
	if main:
		if n > 1:
			result.append("A%d" % (n - 1))
		if n < CAMPAIGN_LENGTH:
			result.append("A%d" % (n + 1))
	if not allow_detours:
		return result
	for route in DETOURS:
		if id == route.start:
			result.append("B%d" % route.first)
		elif id == route.exit:
			result.append("B%d" % route.last)
		elif not main and route.first <= n and n <= route.last:
			result.append(route.start if n == route.first else "B%d" % (n - 1))
			if n < route.last:
				result.append("B%d" % (n + 1))
			elif route.exit in visited:
				result.append(route.exit)
	return result
