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
	"炉前演武": "Forge Skirmish",
	"尚无旅程": "No Journey Yet",
	"未踏足": "Untested",
	"四十八具空壳沉底，你是第四十九个。": "Forty-eight hollow shells sank below; you are the forty-ninth.",
	"剑里的温柔声音，正亮起箭头催你赴死。": "A gentle voice inside the blade lights the arrows toward your pyre.",
	"顺从者化作炉灰，违抗者夺回真名。": "The obedient burn to ash; the defiant reclaim their true names.",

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
	"重 开 对 局": "RESTART MATCH",
	"退 出 竞 技 场": "LEAVE ARENA",
	"旅程已终": "Journey Complete",
	"现 在": "NOW",
	"人 物": "CAST",
	"名 词": "TERMS",
	"重 看": "REPLAY",

	# --- 4. 全 14 章战役剧情与章节信息 (ChapterText) ---
	"醒": "Awake",
	"疑": "Doubt",
	"铸": "Cast",
	"破": "Break",
	"壹": "I",
	"裂·壹": "Rift I",
	"贰": "II",
	"裂·贰": "Rift II",
	"叁": "III",
	"裂·叁": "Rift III",
	"肆": "IV",
	"伍": "V",
	"陆": "VI",
	"裂·肆": "Rift IV",
	"柒": "VII",
	"裂·伍": "Rift V",
	"捌": "VIII",
	"终": "Finale",
	"旧·壹": "Legacy I",
	"旧·贰": "Legacy II",
	"旧·叁": "Legacy III",
	"腐液墓园": "Putrid Graveyard",
	"废冢尸堆": "Boneyard Pit",
	"沉钟水渠": "Sunken Bell Sluice",
	"灰铁弃槽": "Grey-Iron Chute",
	"死城圣殿": "Dead-City Sanctuary",
	"司书暗阁": "Archivist's Vault",
	"切槽工坊": "Fluting Workshop",
	"夜雨锻冢": "Rain-Swept Forgebarrow",
	"无舌钟楼": "Tongueless Belltower",
	"无舌钟顶": "Tongueless Belfry",
	"熔渣城墙": "Slag Ramparts",
	"绝壁古厩": "Cliffside Old Stables",
	"炉心门前": "Before the Hearth Gate",
	"归零母模": "Zeroed Master Mold",
	"顺着路标去炉座续火": "Follow the beacons to feed the hearth",
	"查验封坟墙后的弃骸": "Inspect the discarded husks behind the wall",
	"斩停回声，开闸放渣": "Silence the echo and open the slag gate",
	"闯过清道夫的回收围剿": "Break through the scavenger ambush",
	"穿过圣殿，解放唱诗班": "Cross the sanctuary and free the choir",
	"听取暗阁里的原声母盘": "Listen to the master cylinder in the vault",
	"杀穿淬火线，查验剑槽": "Cut through the quench line and inspect the blade groove",
	"突围冷雨群骸，抵达钟楼": "Break through the rain-drenched husks to the belltower",
	"下铸钟厅，夺取开门火钥": "Descend to the foundry hall and claim the fire-key",
	"逆攀钟顶，查验无舌真钟": "Climb to the belfry and inspect the tongueless bell",
	"翻越城墙，击败炉风先驱": "Scale the ramparts and defeat the Furnace-Wind Herald",
	"探访崖底古厩的战马鞍具": "Search the cliffside stables for the warhorse tack",
	"迎战梦魇，在炉门前抉择": "Face the Nightmare and choose before the hearth gate",
	"越过俯首战马，斩碎炉约母模": "Pass the bowing steed and shatter the Master Mold",
	"水渠井口": "Sluice Shaft",
	"节点裂隙": "Node Rift",
	"上城斜坡": "Upper Ramp",
	"工坊暗门": "Workshop Hatch",
	"冷雨出口": "Cold-Rain Exit",
	"钟楼大门": "Belltower Gate",
	"渣渊栈道": "Slag-Abyss Catwalk",
	"炉心斜道": "Hearth Incline",
	"炉心门": "Hearth Gate",
	"破晓裂口": "Daybreak Breach",
	"守 座 的 刽 子 手": "HEARTH EXECUTIONER",
	"绞 盘 守 渠 人": "CAPSTAN WARDEN",
	"无 声 唱 诗 班": "THE SILENT CHOIR",
	"铸 钟 人": "THE BELL-FOUNDER",
	"炉 风 先 驱": "FURNACE-WIND HERALD",
	"护 门 战 马 · 梦 魇": "GATE-STEED · NIGHTMARE",
	"司 炉 母 模 · 牧 火 回 声": "MASTER MOLD · SHEPHERD ECHO",
	"伊尔：火种快灭了。顺箭头去炉座续一口火。": "Yir: The ember fades. Follow the arrows to the hearth.",
	"伊尔？：这里只是废铁坑，别往下翻了。": "Yir?: Just a scrap pit here. Stop digging deeper.",
	"伊尔：借系核跃过水渠，别碰底下的排渣口。": "Yir: Use the tether core across the sluice. Avoid the drain.",
	"司炉回声：第四十九号偏离动线，锁死闸门。": "Stoker Echo: Unit 49 off-route. Seal the gates.",
	"伊尔：顺着圣殿长明灯往下走，别看穹顶。": "Yir: Follow the sanctuary lamps downward. Do not look up.",
	"伊尔？：别碰那些旧蜡筒，快跳回中庭去！": "Yir?: Leave those old wax cylinders! Jump back to the nave!",
	"伊尔：重剑的凹槽是在这里切开的，快往前走。": "Yir: Your greatsword's groove was cut here. Keep moving.",
	"伊尔：哈伦拆剑做了门闩，冲过雨夜就是钟楼。": "Yir: Hallen forged his blade into a bolt. Past the rain lies the tower.",
	"伊尔：顺路标往下进铸钟厅，绝不许爬向钟顶。": "Yir: Follow the markers down to the foundry. Never climb to the belfry.",
	"司炉回声：禁止接近无舌真钟，立刻降回下层！": "Stoker Echo: Approaching the true bell is forbidden. Descend at once!",
	"伊尔：灰卫挡在墙头，穿过风口就是炉心门。": "Yir: Ash-Guards hold the wall. Beyond the wind-gap stands the Hearth Gate.",
	"伊尔？：崖底只有烂马鞍，梦魇早疯了，快上去！": "Yir?: Only rotting saddles below—the Nightmare went mad long ago! Climb back!",
	"伊尔：斩下拦路的梦魇，把火种送进炉心。": "Yir: Cut down the Nightmare and deliver the ember to the hearth.",
	"真伊尔：握紧你的真名，我们去砸碎那座母模！": "True Yir: Hold fast to your true name—let us shatter that Master Mold!",
	"你斩倒拦路的刽子手，在炉座续火后踏入沉钟水渠。": "You felled the Executioner, fed the hearth, and descended into the Sluice.",
	"你在废冢坑底发现了四十八具同模残骸，拾得第一枚真名残片。": "Beneath the pit you found forty-eight identical husks and the first True-Name Shard.",
	"你斩停空钟回声并击败守渠人，开闸升向死城圣殿。": "You silenced the Hollow Bell, defeated the Warden, and rose toward the Sanctuary.",
	"你杀穿灰铁弃槽的清道夫围剿，识破沿途关卡皆为蓄火流水线。": "You cut through the scavenger ambush and exposed the stages as a soul-harvesting line.",
	"你在圣殿地窖送别无声唱诗班，习得踏空二段跳。": "You laid the Silent Choir to rest in the crypt and learned the Ember Step double-jump.",
	"你在司书暗阁听见原声母盘：剑里的温柔引导只是合成的牧火回声。": "In the vault you heard the master cylinder: the gentle voice in your blade is a synthetic lure.",
	"你穿过切槽工坊的淬火车间，窥见重剑实为抽吸魂火的容器。": "You crossed the quench line and saw the greatsword for what it is: a siphon for soul-fire.",
	"你在冷雨中击退三波群骸，听见锻工宁折铁剑不入死炉的遗愿。": "In the cold rain you repelled the husks and heard the smith's vow: better a broken blade than the furnace.",
	"你击败铸钟人，他临终警告你背上的火种并非钥匙而是炸药。": "You defeated the Bell-Founder, whose dying words warned that your ember is not a key, but a detonator.",
	"你逆攀无舌钟顶夺取起爆图纸，证实火种是引爆持剑者的自焚雷管。": "Atop the belfry you seized the blast schematic, proving the ember is a self-immolation charge.",
	"你越过熔渣城墙与炉风先驱试剑，踏上通往炉心门的最后斜道。": "You crossed blades with the Furnace-Wind Herald atop the ramparts and took the final incline.",
	"你在绝壁古厩寻回战马铁誓：梦魇守门是为了拦住被骗送死的人偶。": "In the cliffside stables you recovered the iron oath: the Nightmare guards the gate to save deceived puppets.",
	"梦魇倒在炉门前。未破骗局之人，只能在门前面对残酷轮回。": "The Nightmare fell before the gate. Those who have not pierced the lie face a cruel cycle.",
	"梦魇俯首让路，你斩碎司炉母模与假回声，带着真名走出锈墓。": "The Nightmare bowed aside; you shattered the Master Mold and walked out of Rustgrave with your true name.",
	"还火：你顺从路标把蓄满魂火的重剑推进炉心。钟舌雷管轰然引爆，你在白光中化作炉灰；剑中女声瞬间变为冰冷机械音：『第四十九号柴薪投炉完毕，准备唤醒第五十号。』": "Return the Flame: Obeying the markers, you thrust your soul-laden blade into the hearth. The detonator fired, reducing you to ash as the voice turned mechanical: 'Unit 49 consumed. Awakening Unit 50.'",
	"守炉：你在炉门前停手未投，提剑枯坐门外。假回声日夜催促直至电尽沉寂，你的关节锈死在风里，成了替长老看门的又一尊灰卫，等待第五十号人偶提剑走来。": "Keep the Hearth: You stayed your hand before the gate. The synthetic voice nagged until its charge died, and your joints rusted into another Ash-Guard awaiting Unit 50.",
	"熄火：你在墓园炉座前违逆引导，一把掐灭了火种。牧火信号当场中断，你未能揭开深层母模的真相便散作冷铁，但至少这一次，第四十九号没有成为死炉的柴薪。": "Snuff the Ember: Before the graveyard hearth you crushed the ember. The lure signal died at once; you collapsed into cold iron, yet Unit 49 refused to be fuel.",
	"破约：集齐五枚真名残片后，战马梦魇向你俯首让路。你挥剑劈碎司炉母模与合成牧火音，解放真伊尔与两百年被困亡魂，第一次作为拥有自我的生命走出锈墓，迎向地面黎明。": "Break the Pact: With all five True-Name Shards, the Nightmare bowed aside. You cleaved the Master Mold, freed True Yir and two centuries of souls, and stepped into the dawn.",

	# --- 5. 故事手札：世界观名词 (TERMS) 与人物图鉴 (CAST / CAST_TRUTH) ---
	"炉约": "The Furnace Pact",
	"炉心": "The Hearth Core",
	"火种": "The Ember Core",
	"守炉人": "Hearth-Keepers",
	"锈核": "Rust Core",
	"余烬巢": "Ember Nest",
	"真名残片": "True-Name Shard",
	"二百年前全城立的誓：烧掉死人的名字与铁剑，换长明灯不灭。": "A city-wide oath sworn two centuries ago: burn the names and blades of the dead to keep the sanctuary lamps lit.",
	"城底的大炉膛。守炉人声称把火种送进去就能放走亡魂。": "The great furnace beneath the city. The Keepers claim delivering the ember into it will free the departed souls.",
	"钟舌熔铸的高温火核，嵌在你的重剑里，既是钥匙也是引信。": "A searing core cast from the bell's tongue and set into your greatsword—both key and fuse.",
	"掌管炉约与收火流水线的长老团，用合成回声驱使人偶送火。": "The council of elders ruling the Pact and the harvesting line, driving puppets with a synthetic echo.",
	"死去匠人留在铁里的手艺。嵌进剑槽，就能借用他的绝技。": "A dead artisan's craft tempered into iron. Socket it into your blade groove to wield their technique.",
	"残存真火的石巢。点亮它可恢复伤势，并记下重生的锚点。": "A stone basin holding remnant true-flame. Kindling it restores your wounds and anchors your rebirth.",
	"散落在五处违抗禁区里的原声铁证，集齐五枚即可撕破牧火骗局。": "Five original voice cylinders hidden in forbidden rifts; gathering all five shatters the Shepherd's lie.",
	"余烬骑士": "Ember Knight",
	"伊尔": "Yir",
	"刽子手": "Hearth Executioner",
	"灰卫": "Ash-Guard",
	"哈伦": "Hallen",
	"薇尔": "Veil",
	"梦魇": "Nightmare",
	"你。背负蓄火重剑醒来的人偶，正按剑中女声的指引前往炉心。": "You. An automaton waking with a fire-channeling greatsword, following the voice in your blade toward the Hearth.",
	"自称最后一个守炉人的温柔女声，在剑里用发光路标为你指路。": "A gentle voice claiming to be the last Hearth-Keeper, lighting arrows from within your blade.",
	"守在墓园炉座前的狂暴铁卫，拼死阻止任何人偶再去续火。": "A frenzied iron warden before the graveyard hearth, fighting to stop any puppet from feeding the flame.",
	"制定炉约、掌管地下铸造线的统治者，声称烧名字是为了全城光明。": "The rulers who decreed the Pact and run the foundry line, claiming names are burned for the city's light.",
	"驻守熔渣城墙的沉默旧兵，化成灰烬仍握着长戟审视来者。": "Silent veterans on the slag ramparts who still grip their halberds even after turning to ash.",
	"老锻工。宁可自拆铁剑做钟楼门闩，也不愿死后名字被投进炉膛。": "An old smith who forged his own blade into a belltower bolt rather than let his name be fed to the furnace.",
	"女锻工。守在夜雨锻冢旁，见证一代代持剑人走过墓园。": "A swordsmith keeping vigil beside the rain-swept barrow, watching generations of blade-bearers pass.",
	"横在炉心门前、遍体鳞伤的钢铁战马，踏碎一切引路箭头。": "A scarred iron warhorse standing before the Hearth Gate, trampling every guiding arrow.",
	"你。守炉流水线浇铸的第四十九号收火偶，本是替死炉收集魂火的柴薪——直到你亲手违抗路标。": "You. Unit Forty-Nine cast on the harvesting line—meant as kindling for a dying furnace until you defied the markers.",
	"双重身份：剑里指路的是长老合成的「司炉回声」；真正的叛逃者伊尔百年前砸炉失败，被囚于母模深处。": "Dual identity: the voice in your blade is a synthetic Stoker Echo; the real rebel Yir failed to smash the furnace a century ago and lies imprisoned in the Master Mold.",
	"贪恋余温的长老团。死炉熄灭后，他们批量造偶、布置厮杀动线，哄骗四十九代人偶带火自焚。": "Elders clinging to dying warmth. After the furnace failed, they mass-produced puppets and staged combat routes to lure forty-nine units into self-immolation.",
	"真伊尔留下的忠心战马。它死守炉门挨了四十八次剑，只为拦住被假声音骗来送死的人偶。": "True Yir's loyal steed. It has endured forty-eight blades before the gate solely to stop deceived puppets from walking into the fire.",
	# --- EmberRecap / Storyboards / NarrativeCatalog Truth Fragments ---
	"行 程 入 口": "JOURNEY ENTRIES",
	"旅 程 档 案": "JOURNEY DOSSIER",
	"尚无结局": "No Ending Yet",
	"重 温 序 章": "REPLAY PROLOGUE",
	"再 入 某 章 · 从 该 章 入 口 出 发": "RE-ENTER CHAPTER · START AT ENTRY",
	"↑↓ 选择 · Enter 确认": "↑↓ Select · Enter Confirm",
	"序章 · 炉约与牧火": "Prologue · The Furnace Pact",
	"滚动字幕": "Credits",
	"假结局·还火": "False Ending · Return the Fire",
	"假结局·守炉": "False Ending · Keep the Vigil",
	"拒燃·灭芯": "Refusal · Snuff the Core",
	"真结局·破约": "True Ending · Break the Pact",
	"锈墓。一座靠烧死人名字亮了两百年的铁城。": "Rustgrave. An iron city lit for two centuries by burning the names of the dead.",
	"炉约规定：人死后名字刻上重剑，投进炉心化作长明灯火。": "The Pact decrees: carve each dead name onto a greatsword and cast it into the Core.",
	"百年前炉心渐冷，守炉人熔掉钟舌铸成火种，勉强续命至今。": "A century ago the Core grew cold; the Keepers melted the bell tongue into an Ember Seed.",
	"伊尔：我是最后一个守炉人。我把自己封进火种，嵌上你的重剑。": "Yir: I am the last Keeper. I sealed myself into the Ember Seed within your blade.",
	"伊尔：醒来吧，余烬骑士。顺着我点亮的箭头，送火种回炉心。": "Yir: Awake, Ember Knight. Follow the arrows I light and carry the Seed to the Core.",
	"伊尔：只要听我的话往前走，被困的名字就能解脱……千万别往岔路看。": "Yir: Obey my voice and the trapped names will be freed... never look down the side paths.",
	"已拾得 0 / 5 枚。顺从路标只会重蹈柴薪覆辙；试着违抗指引探查裂隙。": "Collected 0 / 5. Obeying the waymarks only repeats the kindling cycle; defy the guide and search the rifts.",
	"真名残片·壹｜第四十九号胸牌": "True-Name Fragment I | Chestplate No. 49",
	"你并非被偶然捡回的唯一遗骸，而是守炉流水线浇铸的第四十九具收火偶。": "You are not a lone relic found by chance, but the forty-ninth fire-harvesting vessel cast on the Keepers' assembly line.",
	"真伊尔：听见了吗？坑底躺着四十八个你。他们不是没撑到炉心——是走到炉心烧成了灰。": "True Yir: Do you hear me? Forty-eight of you lie at the bottom of the pit. They didn't fail to reach the Core—they reached it and burned to ash.",
	"真名残片·贰｜淬火试炼工单": "True-Name Fragment II | Quenching Work Order",
	"沿途关卡是被刻意排布的淬火槽，目的是逼迫人偶在厮杀中替重剑吞饱魂火。": "Every hazard along the route is a staged quenching trough meant to force vessels to gorge their greatswords on soul-fire.",
	"真伊尔：空壳烧不旺死炉。长老们故意留着恶鬼拦路，好叫你的剑一路吃饱死人的火。": "True Yir: Empty shells cannot stoke a dying furnace. The Elders left fiends in your path so your blade would gorge on the fire of the dead.",
	"真名残片·叁｜剪接牧火母盘": "True-Name Fragment III | Spliced Herding Master Disc",
	"剑中温柔指路的「伊尔」是守炉长老用百年前叛逃者嗓音剪接的牧火引导回声。": "The gentle 'Yir' guiding you from the blade is a synthetic herding echo spliced by the Elders from a rebel's voice a century ago.",
	"真伊尔：剑里那个温柔劝你送死的声音，是他们割下我的声带模子拼出来的假回声！": "True Yir: That gentle voice urging you to die in the furnace is a false echo spliced from the vocal mold they carved out of me!",
	"真名残片·肆｜钟舌起爆图纸": "True-Name Fragment IV | Bell-Tongue Detonator Blueprint",
	"重剑里的火种根本不是放走亡魂的钥匙，而是引爆整把蓄火重剑的自焚雷管。": "The Ember Seed in your greatsword is no key to free the dead—it is a self-immolating detonator that ignites the entire fire-charged blade.",
	"真伊尔：火种是起爆雷管！只要你把剑插进炉心，整把剑攒下的魂火就会连你一起炸进炉膛！": "True Yir: The Ember Seed is a detonator! The moment you plunge your sword into the Core, all the soul-fire it gathered will blast you into ash!",
	"真名残片·伍｜梦魇旧鞍铁誓": "True-Name Fragment V | Nightmare's Iron Saddle Oath",
	"战马梦魇死守炉门并非阻碍解脱，而是替被囚母模的真伊尔拦住每一个被骗来投炉的人偶。": "The warhorse Nightmare guards the Furnace Gate not to block salvation, but to stop deceived vessels for the imprisoned True Yir.",
	"真伊尔：我的老伙计守了两百年炉门，挨了四十八次剑，只是想拦住你们别往火坑里跳啊……": "True Yir: My old steed guarded that gate for two hundred years and took forty-eight blades just to keep you all from leaping into the fire...",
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
