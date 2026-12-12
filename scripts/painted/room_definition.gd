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
	"A2": {"title":"装卸坡道", "district":"铸造厂", "kit":"iron", "y":278, "crop":32,
		"profile":[[0, 136, 229, 229], [136, 395, 229, 278], [395, 1024, 278, 278]],
		"goal":"沿坡下行，收回装卸台上的窑核", "reward":"窑核", "landmark":"卸货铁道", "feature":"铆接坡梁",
		"pit":"窑炉进料井", "entry":"装卸台最后一车煤还在。车上的人去了哪里？"},
	"A3": {"title":"陵墓外廊", "district":"铸造厂", "kit":"glass", "y":253, "crop":29,
		"profile":[[0, 205, 291, 291], [205, 372, 291, 253], [372, 842, 253, 253], [842, 1024, 253, 274]],
		"goal":"在石像下试着弹反，找到系绳核", "reward":"系绳核", "landmark":"守陵石像", "feature":"墓室拱券",
		"pit":"陵寝地窖", "entry":"墙上凿开的旧墓穴里，又塞进了新棺。"},
	"A4": {"title":"熔渣双岛", "district":"铸造厂", "kit":"water", "y":270, "crop":6,
		"profile":[[0, 420, 270, 270], [600, 1024, 270, 270]],
		"goal":"在左岸启动渡架，查找军籍铁牌", "reward":"断腕降兵名册", "landmark":"熔渣瀑布", "feature":"两岸岩基",
		"pit":"排渣渠", "entry":"炉渣沿两座岛之间的旧河床流走。登记台在对岸。"},
	"A5": {"title":"刑场前廊", "district":"铸造厂", "kit":"iron", "y":284, "crop":29,
		"profile":[[0, 198, 248, 248], [198, 332, 248, 284], [332, 837, 284, 284], [837, 957, 284, 260], [957, 1024, 260, 260]],
		"goal":"点燃余烬巢，解开两道封锁", "reward":"门禁记录", "landmark":"囚车登记处", "feature":"闸门基座",
		"pit":"刑场暗沟", "entry":"门簿只记进场的人数。出场一栏，整页都是空的。"},
	"A6": {"title":"铸铁刑庭", "district":"铸造厂", "kit":"glass", "y":293, "crop":25,
		"profile":[[0, 226, 264, 264], [226, 423, 264, 293], [423, 1024, 293, 293]],
		"goal":"击破锈壳，替降卒归名", "reward":"刑庭名牌", "landmark":"铸铁落锤", "feature":"环庭石基",
		"pit":"环形排水沟", "entry":"放下武器者……亦须伏诛……"},
	"B1": {"title":"运煤坡道", "district":"铸造厂", "kit":"iron", "y":270, "crop":28,
		"profile":[[0, 90, 295, 295], [90, 220, 295, 270], [220, 1024, 270, 270]],
		"goal":"沿运煤线找到制动杆", "reward":"制动销", "landmark":"山腹煤栈", "feature":"斜井撑架",
		"pit":"煤筛", "entry":"车上装满煤，却不见赶车人。沿斜轨找找制动杆。"},
	"B2": {"title":"风箱间", "district":"铸造厂", "kit":"water", "y":270, "crop":32,
		"profile":[[0, 138, 239, 239], [138, 254, 239, 270], [254, 920, 270, 270], [920, 1024, 270, 244]],
		"goal":"关闭两座风箱的压力阀", "reward":"风箱阀", "landmark":"主风道", "feature":"风室基座",
		"pit":"回风口", "entry":"工人将两侧风箱错开了半拍，免得炉火断气。"},
	"B3": {"title":"浇口井", "district":"铸造厂", "kit":"iron", "y":270, "crop":5,
		"profile":[[0, 269, 214, 270], [269, 400, 270, 270], [532, 756, 270, 270], [756, 962, 270, 305], [962, 1024, 305, 305]],
		"goal":"启动冷却台，赶在复热前通过", "reward":"铸模锁", "landmark":"浇注井壁", "feature":"浇口墩",
		"pit":"铁水井", "entry":"浇铸工把检修台藏在了模具下。退火时才能站人。"},
	"B4": {"title":"锻工食堂", "district":"铸造厂", "kit":"glass", "y":272, "crop":44,
		"profile":[[0, 235, 272, 272], [235, 310, 272, 256], [310, 386, 256, 272], [386, 1024, 272, 272]],
		"goal":"穿过倒塌的长桌，查阅灶台上的交班簿", "reward":"交班簿", "landmark":"封死的炉灶", "feature":"食堂砖拱",
		"pit":"烟道", "entry":"一桌人的汤碗都摆好了，炉门却从外面砌死了。"},
	"B5": {"title":"铆工名册室", "district":"铸造厂", "kit":"glass", "y":285, "crop":19,
		"profile":[[0, 257, 285, 285], [257, 408, 285, 252], [408, 616, 252, 252], [616, 802, 252, 217], [802, 1024, 217, 217]],
		"goal":"核对两排工牌，开启归档柜", "reward":"铆工铜印", "landmark":"名册柜", "feature":"档案高台",
		"pit":"防潮夹层", "entry":"一班工匠交回了工牌。他们的名字却还挂在夜班栏。"},
}

static func level(id: String, x: float) -> float:
	if id == "A9" and x >= 740:
		return 315
	if id == "A14" and x >= 703:
		return 286 - 21 * clampi(1+floori((x-703)/64),1,3)
	for segment in DATA[id].get("profile",[]):
		if x>=segment[0] and x<=segment[1]:
			return lerpf(segment[2],segment[3],inverse_lerp(segment[0],segment[1],x))
	return DATA[id].y

static func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var shapes := []
	for id in DATA:
		var spec: Dictionary = DATA[id]
		if spec.has("profile"):
			var end := 0
			var height: int = spec.profile[0][2]
			var gaps := []
			for span in spec.profile:
				if span[0]>end:
					gaps.append(Vector2(end,span[0]))
				if span[0]<end or span[2]!=height or span[1]-span[0]<60 or absf(float(span[3]-span[2])/(span[1]-span[0]))>.30:
					errors.append(id+" disconnected or steep grade")
				end = span[1]
				height = span[3]
			if end!=1024 or spec.profile in shapes or gaps!={"A4":[Vector2(420,600)],"B3":[Vector2(400,532)]}.get(id,[]):
				errors.append(id+" repeated profile or unserved opening")
			shapes.append(spec.profile)
			continue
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
