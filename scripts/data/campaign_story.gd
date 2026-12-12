extends RefCounted
## Narrative v5. CampaignMigration translates the old A22 treaty reward into A23.
const Route := preload("res://scripts/data/campaign_route.gd")
const EVIDENCE := {
	"A4": ["《断腕降兵名册》", "Roll of the Surrendered",
			"残缺的军籍铁牌，记录着百年前和约签署次日被秘密处决的降卒姓名，证明「大捷」始于屠杀。", "The roll names the prisoners executed the day after the treaty was signed."],
	"A9": ["《暗渠封闸密令》", "Sealed Sluice Order",
			"盖有王室蜡印的铅板公文，写明「凡参与深炉运料之民夫，战毕一律封渠勿留生口」。", "A royal seal orders the sluice closed on the workers who fed the furnace."],
	"A14": ["《涂改的凯旋祈祷书》", "Altered Victory Prayer",
			"前半页赞颂和平安定，撕开糊死的夹层，背面却是当年王室下令「销毁和约正本、重修史册」的真实祷文。", "Beneath the hymn lies an order to destroy the treaty and rewrite the record."],
	"A18": ["《活祭熔炉配料单》", "Furnace Ledger",
			"发黑的铜蚀工单，冰冷地将「生铁、炭灰、活俘三百」并列记作「王室神兵铸造配比」。", "Iron, ash and three hundred captives appear on the same list of materials."],
	"A23": ["《撕毁的和约残片》", "Broken Treaty",
			"被焦黑熔渣半包裹的百年前停战盟约残角，印证整场百年灾厄始于背信弃义的一念之恶。", "The charred edge of the armistice still bears the royal seal."],
}
const WAKE := {
	1: "铁锈又在矿道里蔓延了。提起剑——别带恨意。",
	7: "腐液漫过靴底了。记住——借它磨刃，莫让它吞心。",
	12: "这里的烛火很暖，祷词却冷得像铁。",
	17: "原来百年前的铸兵线，从未真正停过。",
	22: "最后一段路了。收起畏惧，也收起杀意。",
}
const CROSSING := {
	7: "外厂的刑斧停下了。沿着暗渠往下走——铁锈正从更深的地方渗上来。",
	12: "沉水的闸门已经打开。前方是旧王陵的大圣殿，那里藏着最响亮的谎言。",
	17: "虚假的圣咏已经寂灭。听见深井里的敲击声了吗？那是百年前活祭的炉火。",
	22: "罪钟碎裂，所有被抹去的名字都在向上升起。前方，便是整场百年战争的心脏。",
}
const MOTTO := {
	1: "人们逃进先祖的矿陵求活，却不知道这里堆满的正是百年前埋下的罪骨。",
	7: "暗渠里流淌的不是地下水，而是百年前被锁在闸后的瘀血与沉默。",
	12: "百年来圣殿日夜高歌胜利，直到铁锈封住每一张歌颂谎言的嘴。",
	17: "每一把锋利过头的剑、每一口响彻王都的大钟，炉膛里都曾有人喊过自己的名字。",
	22: "路的尽头没有王座，只有一座替百年罪恶跳动的巨炉。",
}
const WHISPER := {
	6: "放下武器者……亦须伏诛……",
	11: "闸门不可开……无人准许上岸……",
	16: "……荣光归于王座……荣光遮蔽一切罪孽……",
	21: "火还不够旺……再添些名字进去，大钟就能盖过哭声了！",
}
const JUDGMENT := {
	6: "处刑者之壳已破。斩斧止息，降卒之名重归静默。",
	11: "锁链崩断，沉水闸开。暗渠之下，再无被掩埋的呼救。",
	16: "假面碎落，伪颂止息。神明不听粉饰的赞歌，只听真名的哭诉。",
	21: "重锤落地，罪钟龟裂。炉灰中浮起的不再是铁水，而是被偷走百年的姓名。",
	24: "它不是罪魁，只是百年战争里最沉重的一道伤痕。铁骨卸下——去吧，你终于可以停下奔跑了。",
	25: "母炉崩解，百年的铁锈终于停止生长。该安息的归于长眠，该承罪的付清代价。",
}
const EPITAPHS := [
	"他们以为赢了，罪行就会被胜利掩盖。",
	"大战结束了，神罚才刚刚落下。",
	"曾把战争强加给别人，便要在血肉里重复战争。",
	"人们把这里当避难所，也默认了它是最终归处。",
	"畏光、落皮、锈骨生疮——时间与铁锈从体内啃穿了一切。",
	"心怀杀意者，杀不死血肉里的战争。",
	"破开锈壳，归还名字，平息罪念。",
	"让该安息的安息，让该承罪的承罪。",
	"每一盏亮起的灯，都替一个无名者留住了归途。",
	"借腐液磨刃可以，别让腐液替你挥剑。",
	"送剑链响了一百年，该有人让它停下来了。",
	"无尘之刃落下时，神明垂怜才会降临。",
]

static func relic(id: String, description := false) -> String:
	return EVIDENCE[id][int(LocaleCatalog.is_english()) + (2 if description else 0)]


static func ending_name(kind: String) -> String:
	if kind == "keep":
		return "The Last Watch" if LocaleCatalog.is_english() else "守炉余火"
	return "Mercy and Names" if LocaleCatalog.is_english() else "垂怜与归名"


static func verdict(nests: Variant, evidence: Variant) -> String:
	if Route.nests(nests).count(true) < Route.NEST_ROOMS.size():
		return "rest"
	for id in EVIDENCE:
		if not evidence.has(id):
			return "rest"
	return "keep"
