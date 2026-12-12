extends RefCounted
## Intervals are masonry bearing surfaces. A moving span occupies each open gap.
const DATA := {
	"A1": {"title":"沉棺矿厂", "district":"铸造厂", "kit":"iron", "y":286,
		"banks":[Vector2(0,1024)], "goal":"点燃余烬巢，启动运棺机", "reward":"运棺簿",
		"landmark":"矿井吊运线", "feature":"承重铁桁架", "pit":"运棺机基坑"},
	"A9": {"title":"断桥闸室", "district":"底层渠道", "kit":"water", "y":264,
		"banks":[Vector2(0,414),Vector2(586,740),Vector2(740,1024)], "goal":"放下吊桥，在对岸寻找密令", "reward":"暗渠封闸密令",
		"landmark":"渠底闸门", "feature":"泄水桥墩", "pit":"蓄水池"},
	"A14":{"title":"崩裂圣水池", "district":"圣殿中庭", "kit":"glass", "y":286,
		"banks":[Vector2(0,430),Vector2(560,1024)], "goal":"升起吊灯，穿过碎裂的圣水池", "reward":"涂改的凯旋祈祷书",
		"landmark":"玫瑰花窗", "feature":"石砌扶拱", "pit":"圣水池"},
}

static func level(id: String, x: float) -> float:
	if id == "A9" and x >= 740:
		return 315
	if id == "A14" and x >= 703:
		return 286 - 21 * clampi(1+floori((x-703)/64),1,3)
	return DATA[id].y

static func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var shapes := []
	for id in DATA:
		var spec: Dictionary = DATA[id]
		if spec.banks.front().x != 0 or spec.banks.back().y != 1024 or spec.banks in shapes:
			errors.append(id+" missing or duplicated load path")
		shapes.append(spec.banks)
		for bank: Vector2 in spec.banks:
			if bank.x >= bank.y or bank.y-bank.x < 88:
				errors.append(id+" unsafe bearing width")
		if spec.banks.size() > 1:
			var opening := Vector2(spec.banks[0].y, spec.banks[1].x)
			if opening != (Vector2(414,586) if id == "A9" else Vector2(430,560)):
				errors.append(id+" unsupported mechanical span")
	return errors
