class_name LocaleCatalog
extends RefCounted
## P2 多语言词表注册器（中英双语基座）：将中文源文案映射到英文 `Translation` 并注册进 `TranslationServer`。
##
## 设计说明：
##   · 默认语言为 `"zh_CN"`，此时 `TranslationServer.translate(s)` 原样返回中文 `s`，
##     与全仓现有 1400+ 条中文断言测试 100% 兼容；
##   · 当 `Settings.set_locale("en")` 切换到英文时，`TranslationServer.translate(s)`
##     与 `Object.tr(s)` 自动返回本表注册的英文词条；
##   · 同时维护 `assets/locale/en.csv` 供外部译者与校对工具读取。

const LOCALE_ZH := "zh_CN"
const LOCALE_EN := "en"
const SUPPORTED: PackedStringArray = [LOCALE_ZH, LOCALE_EN]

const EN_TABLE := {
	# --- 1. 键位与输入动作 (KeyLabels) ---
	"向左移动": "Move Left",
	"向右移动": "Move Right",
	"跳跃": "Jump",
	"冲刺": "Dash",
	"挥砍": "Attack",
	"交互": "Interact",
	"镶入 1 号插座": "Socket Core 1",
	"镶入 2 号插座": "Socket Core 2",
	"钩锁": "Hookshot",
	"主动技能 1": "Skill 1",
	"主动技能 2": "Skill 2",
	"地图": "Map",
	"空格": "Space",
	"回车": "Enter",
	"退格": "Bksp",
	"十字上": "D-Up",
	"十字下": "D-Down",
	"十字左": "D-Left",
	"十字右": "D-Right",
	"左摇杆左": "LS Left",
	"左摇杆右": "LS Right",
	"左摇杆上": "LS Up",
	"左摇杆下": "LS Down",
	"右摇杆左": "RS Left",
	"右摇杆右": "RS Right",
	"右摇杆上": "RS Up",
	"右摇杆下": "RS Down",

	# --- 2. 标题屏与主菜单 (TitleScreen) ---
	"锈 墓 · 余 烬 骑 士": "RUSTGRAVE · EMBER KNIGHT",
	"继 续 旅 程": "CONTINUE",
	"回 看 余 烬": "RECAP EMBER",
	"点 燃 余 烬": "KINDLE EMBER",
	"回 火 试 炼": "TRIALS",
	"余 烬 竞 技 场": "ARENA",
	"设 置": "SETTINGS",
	"操 作 说 明": "CONTROLS",
	"离 开 锈 墓": "LEAVE",
	"点燃余烬 · 选出身，开始新的旅程": "Kindle Ember · Choose origin & begin",
	"继续旅程 · 回到上次的余烬巢": "Continue · Return to last Ember Nest",
	"回火试炼 · 单场挑战，刷新最佳成绩": "Trials · Boss & combat challenges",
	"余烬竞技场 · 炉城演武，推塔与挥剑": "Arena · Single-lane forge skirmish",
	"设置 · 音量、画面、键位与辅助": "Settings · Audio, display, keys & assist",
	"操作说明 · 当前键位与手柄按键": "Controls · Keyboard & gamepad bindings",
	"离开锈墓 · 退出游戏": "Leave · Quit to desktop",
	"回看余烬 · 翻看行程，重温序章与结局": "Recap Ember · Review your journey & endings",
	"↑↓ 选择 · Enter 确认 · Tab/Y 档案": "↑↓ Select · Enter Confirm · Tab/Y Dossier",
	"余 烬 熄 灭。": "THE EMBER FADES.",
	"旅程仍在继续。": "The journey continues.",
	"旅 程": "Journey",
	"档 案": "Archive",
	"行 程 档 案": "Journey Archive",
	"阶 位": "Rank",
	"外 观": "Appearance",
	"试 炼": "Trials",
	"竞 技 场": "Arena",
	"印 记": "Sigils",
	"成 长": "Progression",
	"余 烬 阶 位": "Ember Rank",
	"当 前 外 观": "Appearance",
	"上 次 行 程": "Last Journey",
	"尚无印记": "No sigils",
	"第 %d 次点燃": "Kindled %d times",
	" · 殁于%s": " · Fell at %s",
	"炉厅记得 · 你已点燃 %d 次": "The forge remembers %d kindlings.",
	"上次殁于%s · %s": "Last fell at %s · %s",
	"有 新 版 本 · 查 看": "UPDATE AVAILABLE",
	"制 作 成 员": "CREDITS",
	"制作成员 · 认识做这款游戏的人": "Credits · Meet the people who made this game",
	"谢谢每一位把火添进炉里的人": "Thanks to everyone who fed the forge",
	"开发成员": "Developer",
	"杨思高级中学": "Yangsi High School",
	"学生": "Student",
	"Esc 返回": "Esc Back",
	"结局 · %s": "%s",
	"尚无存档": "No save",
	"继续上次旅程": "Resume journey",
	"%s章 · %02d/%02d": "%s · %02d/%02d",
	"继续旅程 · 尚无存档，先点燃余烬": "Kindle Ember to start a journey",
	"继续旅程 · %s · %02d/%02d": "Continue · %s · %02d/%02d",
	"点燃余烬 · 以余烬骑士的身份启程": "Kindle Ember · Begin as the Ember Knight",
	"%s后解锁": "After %s",
	"回火试炼 · 通关%s后解锁": "Trials · Unlock after %s",
	"通关%s或任一结局后解锁「回火试炼」": "Trials unlock after %s or any ending.",
	"存档读不出来 · 已保留原文件，可点燃余烬": "Could not read the save. The original file is still available.",
	"无法载入目的地，请重试。": "Could not load the destination. Try again.",
	"保存失败，请重试；原有旅程已保留。": "Could not save. Try again. Your previous journey was kept.",
	"炉前演武": "Forge Skirmish",
	"尚无旅程": "No Journey Yet",
	"未踏足": "Untested",

	# --- 3. 设置与通用 UI (SettingsScreen / PauseMenu) ---
	"声 音": "AUDIO",
	"画 面": "DISPLAY",
	"键 位": "KEYS",
	"辅 助": "ASSIST",
	"主音量": "Master",
	"音乐": "Music",
	"音效": "SFX",
	"氛围": "Ambience",
	"全屏": "Fullscreen",
	"像素平滑": "Pixel Smoothing",
	"教学提示": "Tutorial Hints",
	"震屏强度": "Screen Shake",
	"闪光强度": "Flash Intensity",
	"返 回": "Back",
	"恢复默认": "Reset Defaults",
	"恢复默认键位": "Reset Keys",
	"行 程 暂 停": "JOURNEY PAUSED",
	"暂 停": "PAUSED",
	"回 到 锈 墓": "RESUME",
	"角 色 与 装 备": "LOADOUT",
	"地 图": "MAP",
	"故 事": "JOURNAL",
	"教 程 回 看": "TUTORIALS",
	"返 回 标 题": "QUIT TO TITLE",
	"重 开 本 场": "RETRY TRIAL",
	"退 出 试 炼": "EXIT TRIAL",
	"继 续": "RESUME",
	"结 束": "END",
	"选 择": "CHOOSE",
	"重 开 对 局": "RESTART MATCH",
	"退 出 竞 技 场": "LEAVE ARENA",
	"旅程已终": "Journey Complete",
	"现 在": "NOW",
	"人 物": "CAST",
	"名 词": "TERMS",
	"重 看": "REPLAY",

	# --- 4. 通用名称；剧情词条待新剧本接入 ---
	"锈核": "Rust Core",
	"余烬巢": "Ember Nest",
	"余烬骑士": "Ember Knight",
	"蓝方": "Blue",

	# --- EmberRecap / Storyboards / NarrativeCatalog Truth Fragments ---
	"行 程 入 口": "JOURNEY ENTRIES",
	"旅 程 档 案": "JOURNEY DOSSIER",
	"尚无结局": "No Ending Yet",
	"重 温 序 章": "REPLAY PROLOGUE",
	"再 入 某 章 · 从 该 章 入 口 出 发": "RE-ENTER CHAPTER · START AT ENTRY",
	"↑↓ 选择 · Enter 确认": "↑↓ Select · Enter Confirm",
	"滚动字幕": "Credits",

	# --- 6. 回火试炼 (TrialCatalog / TrialMenu / TrialResults / TrialHud) ---
	"Boss 连战": "Boss Rush",
	"限时疾行": "Time Attack",
	"禁核锈行": "Bare Steel",
	"按已通关顺序，一场接一场": "One cleared boss after another",
	"满编锈核，抢在时限内跑到出口": "Full cores—reach the exit before the clock runs out",
	"不带锈核与补给，只剩一把锈剑": "No cores, no supplies—just one rusted blade",
	"只打已通关的 Boss，一场接一场": "Fight only cleared bosses, back to back",
	"每胜一场回复 1 点生命，不补满": "Recover 1 HP per victory—never a full heal",
	"死亡即整场从头再来，死亡数计入评级": "Death restarts the run; deaths count toward your rank",
	"在已通关的节点里任选一章": "Pick any cleared chapter",
	"计时从落地说起，到推开终房出口为止": "Timer runs from landing to pushing the final exit",
	"热锻 / 钩锁 / 余烬步三枚锈核固定镶满，路上无补给": "Kiln, Tether and Ember-Step cores fixed; no resupply",
	"剑鞘空着：没有锈核能力，也没有补给": "Empty sheath: no core powers and no supplies",
	"计时与限时疾行同口径，评级更苛刻": "Same clock as Time Attack, harsher rank thresholds",
	"试炼": "Trials",
	"回火试炼": "Tempered Trials",
	"全 部 Boss": "ALL BOSSES",
	"%d 场连战": "%d-match gauntlet",
	"生命 %d": "HP %d",
	"无锈核": "No Cores",
	"锈核 %s": "Cores %s",
	"袋:%s": "Bag: %s",
	"窑核": "Kiln Core",
	"系核": "Tether Core",
	"余烬核": "Ember Core",
	"热锻": "Kiln",
	"余烬步": "Ember Step",
	"每场回复 1 HP": "Heal 1 HP per match",
	"计时到出口": "Timer to the exit",
	"%s章": "Chapter %s",
	"通关%s，或走完任一结局后解锁": "Clear %s or finish any ending to unlock",
	"守门首领 · 铸铁巨像": "Gate Boss · Iron Colossus",
	"钟形首领 · 钟鸣": "Bell Boss · Resonance",
	"绞盘首领": "Winch Boss",
	"浮空首领": "Floating Boss",
	"重锤首领": "Hammer Boss",
	"飞行首领": "Flying Boss",
	"战马首领": "Warhorse Boss",
	"机械首领": "Mechanical Boss",
	"锈 墓 · 试 炼 场": "RUSTGRAVE · TRIAL GROUNDS",
	"←→ 赛道 · ↑↓ 目标 · Enter 开始": "←→ Track · ↑↓ Target · Enter Start",
	"Esc 返回标题": "Esc Back to Title",
	"试 炼 目 标": "TRIAL TARGETS",
	"试 炼 卷 宗": "TRIAL DOSSIER",
	"规 则": "RULES",
	"开 始 试 炼": "START TRIAL",
	"尚 未 解 锁": "LOCKED",
	"试炼尚未解锁。\n通关%s（%s）或走完任一结局后，这里会亮起来。": "Trials are locked.\nClear %s (%s) or finish any ending to light this up.",
	"还没有可以连战的 Boss。\n先推进主线，让 Boss 倒下一次。": "No bosses to chain yet.\nAdvance the campaign and defeat a boss first.",
	"还没有已通关的章节。\n先在战役里打通一章，再回来计时。": "No cleared chapters yet.\nClear a chapter in the campaign, then come back.",
	"记 录 · 尚 无": "RECORD · NONE",
	"记 录 · ": "RECORD · ",
	"固 定 装 载 · ": "FIXED LOADOUT · ",
	"· 已登记 %d 位 Boss": "· %d bosses registered",
	"回 火 试 炼 · 结 算": "TRIALS · RESULTS",
	"试 炼 判 决": "TRIAL VERDICT",
	"Esc 回标题": "Esc to Title",
	"用 时": "TIME",
	"统 计": "STATS",
	"再 来 一 次": "RETRY",
	"换 条 赛 道": "CHANGE TRACK",
	"回 标 题": "TO TITLE",
	"死亡 %d": "Deaths %d",
	"第 %d/%d 场": "Match %d/%d",
	"无 伤": "NO HIT",
	"首 次 通 过": "FIRST CLEAR",
	"新 纪 录 ！  之 前 最 佳 · ": "NEW RECORD!  PREVIOUS BEST · ",
	"最 佳 记 录 · ": "BEST RECORD · ",
	"首 通": "FIRST",
	"新 纪 录": "NEW RECORD",
	"试炼尚未解锁": "Trials locked",
	"回 火 试 炼 · %s": "TEMPERED TRIALS · %s",
	"余烬熄灭 · 重试中…": "Ember out · retrying...",
	"Esc 暂停": "Esc Pause",

	# --- 7. 3D 余烬竞技场 (MobaHud / ArenaPause) ---
	"锈誓": "Rust-Oath",
	"蓝方水晶 %d / %d": "Blue Crystal %d / %d",
	"锈誓水晶 %d / %d": "Rust-Oath Crystal %d / %d",
	"%s水晶 %d / %d": "%s Crystal %d / %d",
	"%s塔 %d / %d": "%s Tower %d / %d",
	"%s塔 已毁": "%s Tower destroyed",
	"余烬骑士 %d / %d": "Ember Knight %d / %d",
	"锈誓骑士 %d / %d": "Rust-Oath Knight %d / %d",
	"锈誓骑士": "Rust-Oath Knight",
	"余烬骑士阵亡 · 等待复活": "Ember Knight down · awaiting revival",
	"余烬骑士阵亡 · %s 后复活": "Ember Knight down · revives in %s",
	"第 %d 波 · 兵线交战中": "Wave %d · lane fighting",
	"首波 %s": "First wave %s",
	"第 %d 波 · 下一波 %s": "Wave %d · next %s",
	"%s攻破%s水晶": "%s destroyed the %s crystal",
	"锈誓推进中": "RUST-OATH PUSHING",
	"等待模拟核心": "Waiting for sim core",
	"R 重开 · Esc 返回": "R Rematch · Esc Back",
	"R 重开 · Esc 暂停": "R Rematch · Esc Pause",
	"余烬竞技场 · 炉城演武": "EMBER ARENA · FORGE SKIRMISH",
	"返回标题": "Back to Title",
	"再 战": "REMATCH",
	"胜 %d · 负 %d": "Wins %d · Losses %d",
	"连胜 %d": "Streak %d",
	"最快 %s": "Fastest %s",
	"就绪": "Ready",
	"余烬冲击": "Ember Burst",
	"铁壁格挡": "Iron Guard",
	"暂无对战记录": "No matches yet",
	"场": "Arena",
	"%s塔": "%s Tower",

	# --- 8. 地图页 (MapScreen) ---
	"←→↑↓ 选节点 · Enter 跃迁重玩 · ✦ = 收集物": "←→↑↓ Select node · Enter travel/replay · ✦ = Collectible",
	"Esc / M 返回": "Esc / M Back",
	"地 图 · 节 点 树": "MAP · NODE TREE",
	"✦ 收集物 %d / %d": "✦ Collectibles %d / %d",
	"已过 %d / %d 章": "Cleared %d / %d chapters",
	"当前区域剖面暂不可用": "Room cross-section unavailable here",
	"返 回  [Esc / M]": "BACK [Esc / M]",
	"已通关": "Cleared",
	"当前节点": "Current Node",
	"可跃迁": "Travelable",
	"未解锁": "Locked",
	"房间门": "Room Gate",
	"你": "You",
	"余烬巢 %d / %d 已点燃": "Ember Nests %d / %d lit",
	"出口 封锁": "Exit sealed",
	"出口 已开": "Exit open",
	"支线节点": "Branch Node",
	"特殊节点": "Special Node",
	"主线节点": "Main Node",
	"%s 幕 · %s · %s": "Act %s · %s · %s",
	"✦ %s（已拾取）": "✦ %s (collected)",
	"✧ 此处藏有【收集物】": "✧ A collectible is hidden here",
	"？？ 此处有一条隐藏路线": "?? A hidden route leads here",
	"✦ 条件已满足 · 通路已开启": "✦ Requirements met · Route open",
	"需收集指定物品（当前 %d）": "Collect the required items (now %d)",
	"当 前 所 在": "YOU ARE HERE",
	"已 通 关": "CLEARED",
	"可 跃 迁": "TRAVELABLE",
	"未 解 锁": "LOCKED",
	"目 标 · ": "OBJECTIVE · ",
	"满足收集条件后可进入该节点。": "Meet the collection requirements to enter this node.",
	"尚未解锁此路线。": "This route is not unlocked yet.",
	"尚未抵达此节点。": "This node is not reachable yet.",
	"试 炼 / 竞 技 中 不 可 跃 迁": "NO TRAVEL DURING TRIALS / ARENA",
	"重 返 本 节 起 点  [Enter]": "RETURN TO NODE START [Enter]",
	"跃 迁 至 此 节 点  [Enter]": "TRAVEL TO THIS NODE [Enter]",
	"节 点 未 解 锁": "NODE LOCKED",
	"房 %s": "Room %s",

	# --- 9. 暂停菜单卷宗 (PauseMenu dossier) ---
	"现 况": "STATUS",
	"章 节": "CHAPTER",
	"目 标": "OBJECTIVE",
	"剑 与 巢": "BLADE & NESTS",
	"锈 核": "CORES",
	"余 烬 巢": "EMBER NESTS",
	"显 示": "DISPLAY",
	"视 口": "VIEWPORT",
	"剑核随时可在插座台换装 · 进度在余烬巢刻录": "Swap cores at any socket stand · progress is recorded at Ember Nests",
	"已刻录 %d 处": "%d recorded",
	"剑 %d/%d · 囊 %d": "Blade %d/%d · Bag %d",
	"Esc 继续": "Esc Resume",
}

static var _registered := false


static func ensure_registered() -> void:
	if _registered:
		return
	_registered = true
	var en := Translation.new()
	en.locale = LOCALE_EN
	var zh := Translation.new()
	zh.locale = LOCALE_ZH
	for src in EN_TABLE:
		var k := StringName(src)
		en.add_message(k, String(EN_TABLE[src]))
		zh.add_message(k, String(src))
	TranslationServer.add_translation(en)
	TranslationServer.add_translation(zh)


static func normalize_locale(raw: String) -> String:
	var clean := raw.strip_edges().to_lower()
	if clean.begins_with("en"):
		return LOCALE_EN
	return LOCALE_ZH


static func is_english() -> bool:
	return TranslationServer.get_locale().to_lower().begins_with("en")


static func translate(raw: String) -> String:
	if raw.is_empty():
		return ""
	ensure_registered()
	if not is_english():
		return raw
	return String(TranslationServer.translate(StringName(raw)))
