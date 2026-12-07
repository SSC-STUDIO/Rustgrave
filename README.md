# Rustgrave（锈墓）

2D 像素风 Metroidvania。你是废料堆里复燃的 **余烬骑士**，扛着过重的锯齿巨剑，在死去的机械文明地下陵墓里探索。

> **v3.1 印记系统**：每次真正踏入旅程是一枚刻度，每次倒下是一粒锈痕；刻度随真实时间
> 冷却，删档也擦不掉（存档是这一世，印记是每一世）。印记记在「行程档案」的「印记」行里
> （字标外那圈刻度线在吊牌上读起来像游离的线，已从标题屏撤下）。详见
> [docs/title-sigils.md](docs/title-sigils.md)。

本仓库是 **Godot 4 + GDScript** 的十章像素动作冒险，附完整设计文档（视觉 / GDD / 美术规格 / 程序 / 音频）。角色为像素帧动画（Fantasy Knight / Gothicvania 系敌人），环境为 ansimuz Gothicvania 素材，音效为 Kenney CC0 音频。

## 打开项目

1. 安装 [Godot 4.7+](https://godotengine.org/download)。
2. Godot 启动器里 **Import**，选本目录中的 `project.godot`。
3. 主场景为 `scenes/ui/TitleScreen.tscn`（标题屏 → 关卡 壹「腐液回廊」），按 F5 运行。

命令行（若 `godot` 在 PATH 上）：

```bat
godot --path "C:\Users\Administrator\OneDrive\Documents\My-Program\Rustgrave"
```

## 操作

| 按键 | 动作 |
| --- | --- |
| A / D 或 ← / → | 移动（沉重惯性） |
| Space | 跳跃（镶余烬核后可二段跳） |
| Shift | 冲刺（带无敌帧） |
| J 或 鼠标左键 | 挥砍。判定帧内碰到敌弹 = **弹反** |
| K 或 鼠标右键 | 同样是挥砍（给想按“弹反键”的人） |
| E | 交互（废料堆、插座台、滤芯、净化祠、锈门） |
| 1 / 2 | 把背包里第一枚锈核插入剑的 1 / 2 号插座 |
| F | 钩锁（需已镶嵌 Hookshot Tether）：钩住锚点把自己拉过缺口 |

### 移动端 / 触控

手机与带触摸屏的设备会自动显示锈色触控板（与键鼠共用同一套 InputMap）：

| 区域 | 动作 |
| --- | --- |
| 左下 ← → | 移动 |
| 右下 斩 / 跳 / 冲 / 互 | 攻击（弹反仍在判定帧）、跳跃、冲刺、交互 |
| 右下上方 钩 / 1 / 2 | 钩锁、插座 1 / 2 |
| 右上 Ⅱ | 暂停 |

纯桌面键鼠会话不显示触控板。桌面调试可设环境变量 `RUSTGRAVE_FORCE_TOUCH=1` 强制显示。世界仍是 640×360 整数倍率居中黑边；触控 UI 在 1280×720 设计层并避开刘海安全区。

弹反 **不是** 单独的格挡动作：按设计，巨剑挥砍的 active 帧打中弹丸，就会把它打回去。

## 关卡里要做什么

左：平台、跳跃、冲刺。  
中：腐液坑（积毒素；附近有滤芯）。  
右上：喷吐者，练弹反（弹回去可以打它）；地面有巡逻冲锋的碎甲者与持盾的齿轮盾卫。  
右：压力板开门 → 废料堆拿到 **熔热锻核** → 插座台或按 1/2 镶嵌 → 融化锈门 → 战前净化祠（赌博）→ 刽子手 → 炉座上的火种（续火 / 熄火）。

- **主线树（14 节点 `GameContext.LEVEL_ORDER`）**：
  - `Stage01`（废厂沉棺区，10 房封闭工业尸库，刽子手；战后炉座可选续火进 `stage02` 或熄火 `snuff` 结局）→ `Stage02`（沉水下渠）→ `Stage03`（无声圣殿）→ `Stage04`（锻模旧厂）→ `Stage04b`（室外夜雨墓园）→ `Stage05`（铸钟深井）→ `Stage06`（烬风高墙）→ `Stage07`（炉心门前，梦魇 + 还火 `give`/守炉 `keep`）→ 集齐 5 枚真名残片后进 **`Stage08_true`（炉心深处，司炉母模 → 真结局 `true_break`）**。
  - **5 条违抗裂隙支线（`Branch01..05`）**：各自产出 **`truth_1..5` 真名残片** 并解锁实时动态语音翻转与 `JournalScreen` 角色真相翻转。
- **副模式**：**回火试炼**（`TrialMenu.tscn`，Boss Rush 全 8 位首领 / Time Attack / Bare Steel，不改写战役存档）与 **余烬竞技场**（`RenderSpike.tscn` 低分像素 3D MOBA，取代已退役 `Arena_Duel.tscn`）。
- **旧档兼容**：旧版线性战役的存档在继续游戏时进入 Gauntlet 的 A1，保留角色、装备和通用进度。

第一关选择「熄火」会播放提前结局；把火种放上炉座续火不写入结局，只是答应把剑里的人带下去，进入后续章节：沉钟地窟 → 锈城街巷 → 圣殿中庭 → 齿轮工坊 → 墓园夜雨 → 钟楼 → 熔渣深渊 → 锈城城墙 → 炉心深处。主线使用单跳、冲刺和热锻；钩锁、二段跳供可选探索。钟楼有四段升降吊台和三个余烬巢。终关梦魇进入半血第二阶段，击杀后不再随死亡或继续游戏刷新。炉心之门在梦魇死后打开：还火则火稳、骑士散成铁；守炉则留下看守。两条都保存完成状态，字幕后返回标题。

## 已实现 / 仅文档

**已经能玩**

- 可变加速度移动、下落加重、余烬核门禁的二段跳、冲刺 i-frame
- 带前摇/判定/后摇的三段重斩，近战 hitbox
- 判定帧弹反投射物（判定统一在 `MeleeCombat`）；弹反减毒并点燃 2 秒共鸣
- 毒素即燃料：档位越高越锋利，满溢掉血；净化是卸武装
- 锈核共鸣：窑+系绳=熔钩，窑+余烬=爆燃斩，系绳+余烬=摆荡步
- 飞魔、幽魂、喷吐者、碎甲者、齿轮盾卫、起身骸骨、火骷髅，以及刽子手 / 梦魇两位分阶段 Boss
- 过场：Director 淡变/字幕/镜头托管（苏醒、初毒、初核、初弹反、Boss、结局）
- 像素帧动画角色：玩家 Fantasy Knight，敌人 Hell Beast / Hell Hound / Undead Executioner（`CharFrames` + `FrameAnimSprite` 逐帧驱动）
- Gothicvania 环境：无缝视差背景、远山/近山/前景分层、双皮肤平台、腐液毒池、剪影层与漂雾
- 墓园昼夜（约 20 分钟一轮）与薄雾 / 雨 / 锈雨 / 浓雾 / 余烬风；室内锁暖光；夜里点燃的余烬巢有被平台挡住的暖光
- 压力板、门、废料堆、滤芯、净化祠、锈门
- 毒素槽：满了掉血，同时驱动能力档位；滤芯/祠减毒
- 锈核背包与剑上插座（窑核 / 系绳核 / 余烬核），插入后解锁能力
- 熔热锻：镶上后可融化锈门；钩锁：钩住锚点的真实拉索运动
- 存档与余烬巢重生
- 平滑镜头 + 按移动方向的水平 look-ahead；打击停顿/震屏等打击感反馈
- 像素 UI：`assets/ui/theme_rust.tres` 统一字体/配色/9-slice 面板，字体为 Fusion Pixel（中英全覆盖）
- 标题屏菜单（开始/继续/操作说明/退出，键鼠导航 + 余烬粒子）；系统组（设置/操作说明/离开）是 TitleWorld 里桥头机务台上的三件实体机件——调校齿轮、挂在钩上的检修手册、熄火阀轮，字投影在铭牌上、随视差移动（见 `docs/title-station.md`）
- 暂停菜单、操作说明面板、死亡覆盖层
- 移动端触控板（自动检测手机/触摸屏；与键鼠共用 InputMap；Android 导出预设）
- HUD：心槽血量、分段毒素槽、剑核/袋中、交互提示、播报横幅、低血量血雾
- Kenney CC0 音效集（挥砍/受击/弹反/拾取/UI，见 `scripts/autoload/sfx.gd`）

**只在文档里（尚未做成关卡/完整技能）**

- 五生态区地图（Scrapyard / Gutterworks / Kiln / Hollow Stack / Abyssal Forge + Furnace Hub）

## 文档

| 文件 | 内容 |
| --- | --- |
| `docs/architecture.md` | 代码结构速查（Autoload、章节铺设、存档、玩家子节点） |
| `docs/level_authoring.md` | 关卡制作规则、几何检查与验证流程 |
| `docs/acceptance.md` | 测试、真实输入与截图验收记录 |
| `docs/title-start-screen-research.md` | 开始界面的市场调研、采用/不采用决定与实施映射 |
| `docs/GDD.md` | 完整中文设计文档 |
| `docs/gdd-prompt.md` | 第二步 GDD 英文 Prompt 原文 |
| `docs/visual-prompt.md` | 第一步视觉 Prompt（可喂 Midjourney/SD） |
| `docs/art-spec.md` | 第三步像素规格与 16 色 |
| `docs/programming-prompt.md` | 第四步程序 Prompt 原文 |
| `docs/audio-mood.md` | 第五步音频 Prompt |

## 目录

```
Rustgrave/
  project.godot
  README.md
  docs/
  scenes/            玩家、相机、敌人、交互、关卡、HUD、标题屏
  scripts/           分模块 GDScript（autoload / player / enemies / combat / ...）
  assets/characters/ 切好帧的角色像素动画（CharFrames 目录约定）
  assets/env/        环境贴图裁切件（Gothicvania）
  assets/fonts/      像素字体（Fusion Pixel / Jacquard 24，均 OFL）
  assets/ui/         程序化生成的像素 UI 套件 + theme_rust.tres（见 tools/gen_ui_kit.py）
  assets/external/   原始素材包与 CREDITS.md
  icon.png/.ico      游戏图标（见 tools/gen_icon.py）
  tests/             零依赖单测/集成测试
```

代码标识符为英文；GDD 与 README 为中文。

## 素材署名

完整来源与许可见 `assets/external/CREDITS.md`：

- **环境 / 敌人像素**：Luis Zuno (ansimuz) — Gothicvania Cemetery / Church / Patreon's Collection、Industrial Parallax（CC0 / 公有领域 / 免费使用）
- **玩家角色**：Nauris Amatnieks (aamatniekss) — Fantasy Knight（免费商用许可）
- **齿轮盾卫**：Kronovi (DarkPixel) — Undead Executioner（免费商用许可）
- **音效**：Kenney（CC0）；**特效帧**：CodeManu Free Pixel Effects Pack、tbbk sword slash（CC0）
- **字体**：Fusion Pixel Font（TakWolf，OFL 1.1，正文全字号）、Jacquard 24（Tyler Finck，OFL 1.1，仅离线烘 RUSTGRAVE 标题牌）
- **UI 套件**：本项目用 PIL 程序化绘制（`tools/gen_ui_kit.py`），不是 AI 生图
- **游戏图标**：同上程序化绘制（`tools/gen_icon.py`），16x16 栅格起稿后整数倍放大
- **标题屏 keyart**：本项目 AI 生成（唯一保留的 AI 图；游戏内角色/环境均为像素素材）

## 调色（基础色板）

占位/程序化元素沿用的 16 色基调（见 `scripts/data/palette.gd`）：

- `#3A3A3A` Shadow  
- `#8B4513` Rust Dark  
- `#CD5C5C` Rust Light  
- `#FF8C00` Toxic Glow  
- `#4A6B6B` Teal/Water  

世界固定在 640×360 SubViewport，窗口界面使用 1280×720 设计单位；最终按窗口可容纳的最大整数倍率居中显示，非 16:9 保留黑边。真实窗口最小 1280×720（更小的 960×540 只用于诊断截图）。世界与 UI 均使用 Nearest，字体保留自动 oversampling。

## Android 导出

项目自带 `export_presets.cfg`（Android，arm64，横屏，immersive）。**不包含**签名密钥；在本机配置 debug/release keystore。

1. 安装 [Godot 4.7+](https://godotengine.org/download) 与 [Android SDK / 一键安装](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)（编辑器 → Editor Settings → Export → Android）。
2. 打开本项目 → **Project → Export → Android**。
3. 在预设里设置 debug/release 的 Keystore（或先用编辑器自带的 debug 签名试装）。
4. **Export Project** 生成 APK/AAB，用 `adb install` 装到手机。

iOS：同套触控逻辑即可玩；正式上架需在 macOS 上另配 iOS 导出模板与 Apple 签名，本仓库未附 iOS 预设。

## Testing

Zero-dependency unit/integration suite lives in `tests/`. No GUT/plugin install required.

Linux 和 Windows 使用同一个 Python 3 入口。Windows 可用 `python` 调用。

```bash
python3 tools/run_tests.py
python3 tools/run_tests.py --case-filter=settings_test --timeout 60
python3 tools/run_tests.py --include-e2e
# Godot 不在 PATH 时，使用 --godot 指定可执行文件。
```

每次运行都会创建独立的临时存档目录，禁用自动更新检查，并保留 `stdout.log`、`stderr.log` 与 `summary.json`。超时、非零退出、引擎错误、零测试或缺少成功标记均判失败；可通过 `--artifacts-dir` 指定一个尚不存在的结果目录。首次检出项目后仍需先用编辑器或 `godot --headless --path . --import` 导入资源。

测试入口自身的验证：`python3 -m unittest discover -s tests -p test_run_tests.py`。

- Discovery is automatic: drop a file named `tests/*_test.gd`, extend `TestCase` (`tests/test_case.gd`), write methods starting with `test_`.
- Assertions: `ok(cond)`, `eq(got, expected)`, `almost(f)`. Counters inside signal lambdas must be captured as arrays (`var n := [0]`) because lambdas capture ints by value.
- Fixture helpers live on `TestCase`: `build_floor()`, `spawn_player()`, `flush(frames)`, `wait_until(pred)`.
- Heads-up: drive physics manually through public seams (`PlayerController.physics_tick`, `MeleeCombat.start_swing/tick`) instead of simulating Input; and never mix hand-fed `_process` calls with tree-resident nodes — engine idle frames interleave unpredictably in headless runs.

真实流程验收：

```bash
python3 tools/run_tests.py --cases=gauntlet_test,save_migration_test
```

该脚本只使用正常移动、跳跃、攻击、交互和菜单输入，使用独立 APPDATA 与存档。`-Campaign` 验证十章流程，`-BasicAbilities` 跳过钩锁与余烬核的装备；`-Fast` 用固定物理步长加速调试。`-ResumeSave <隔离存档>` 只用于从已有真实输入检查点复现问题，不能替代新游戏全程验收。实际通过记录见 `docs/acceptance.md`。视觉矩阵 `run_render_acceptance.ps1` 与关卡机位工具 `run_peek_live.ps1` 用于渲染检查。
