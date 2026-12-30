# Rustgrave · 锈墓

**[浏览器试玩 · 旧版 0.2.0](https://39.103.57.85:8443/download/rustgrave/play/)**　·　[Windows 与 Linux 下载](https://39.103.57.85:8443/download/rustgrave/)　·　[运行重制版](#运行重制版)　·　[校验下载](#校验下载)

从矿厂点亮第一座余烬巢，借吊篮横渡熔渣渠，在铸铁刑庭迎战处刑者。挥剑也能弹反，时机就在攻击落下的那一刻。

![锈墓重制版实机画面，骑士站在崩裂圣水池的彩窗与烛台前](.github/images/holy-pool.webp)

*Rustgrave is a side-scrolling action game built in Godot. [Play the earlier pixel-art demo](https://39.103.57.85:8443/download/rustgrave/play/) with a keyboard, or run the remake from source to explore the painted foundry shown above.*

| 版本 | 从哪里开始 |
| --- | --- |
| [网页版和桌面版 0.2.0](https://39.103.57.85:8443/download/rustgrave/) | 旧版像素画面。在标题页选「点燃余烬」，确认角色和装备后出发。网页初次加载约 100 MB，建议使用电脑键盘。 |
| 当前源码 · 重制版 | 在炉厅选「第一幕」，探索铸造厂的 6 间主线和 5 间支线。另有断桥闸室和崩裂圣水池两间独立样板。 |

## 运行重制版

用 [Godot](https://godotengine.org/download/) 导入根目录的 `project.godot`，等资源导入完成后按 **F5**。项目使用 Godot 4.7.2 制作，也已在 Godot 4.8 验证过第一幕入口。也可以从项目目录运行 `godot --path .`。

**A / D** 移动，**空格** 跳跃，**Shift** 冲刺，**J** 挥剑或弹反，**E** 交互，**H** 隐藏界面。按 **F2** 前往断桥闸室，**F3** 看上图的圣水池，**F1** 回到矿厂。

[第一幕路线和机关](docs/painted-foundry/README.md#地形机关与行动路线) · [定稿剧本](docs/story.md) · [原画清单](docs/painted-foundry/masters.json) · [素材署名与许可](assets/external/CREDITS.md)

## 校验下载

<details>
<summary>0.2.0 压缩包的 SHA-256 校验值</summary>

运行下载的游戏前，请用 PowerShell 的 `Get-FileHash` 或 Linux 的 `sha256sum` 计算压缩包的 SHA-256，与本页对应的值逐字对照。

```text
d72a233945f8a43308cbf04de2cb1e78c9c2265656042ac211f62e2272bd4c24 *Rustgrave-0.2.0-windows-x86_64.zip
254d037792c8af53d7ab0d93f93adc9b70f420b018b9b98105cb9378adc8a29b *Rustgrave-0.2.0-linux-x86_64.zip
df997f58a8da1a4eadf51f24777dd40fd71ade61f87d1b4b1285688cf7b99cdd *Rustgrave-0.2.0-web.zip
```

</details>

<details>
<summary>旧版战役、操作和开发说明（历史存档）</summary>

以下为清理基线之前的工程记录。旧版关卡、试炼、操作与探针不代表重制分支的开放范围。

> **v3.1 印记系统**：每次真正踏入旅程是一枚刻度，每次倒下是一粒锈痕；刻度随真实时间
> 冷却，删档也擦不掉（存档是这一世，印记是每一世）。印记记在「行程档案」的「印记」行里
> （字标外那圈刻度线在吊牌上读起来像游离的线，已从标题屏撤下）。详见
> [docs/title-sigils.md](docs/title-sigils.md)。

项目使用 **Godot 4.7+ 和 GDScript**。Gauntlet 是 25 房间的主战役，另有回火试炼和 3D 余烬竞技场。

## 打开项目

1. 安装 [Godot 4.7+](https://godotengine.org/download)。
2. Godot 启动器里 **Import**，选本目录中的 `project.godot`。
3. 在编辑器按 F5 进入标题。新游戏从 Gauntlet 的 A1 西侧开始。

也可以从项目目录启动。

```bash
godot --path .
```

## 操作

| 按键 | 动作 |
| --- | --- |
| A / D 或 ← / → | 移动（沉重惯性） |
| Space | 跳跃（镶余烬核后可二段跳） |
| Shift | 冲刺（带无敌帧） |
| J 或 鼠标左键 | 挥砍。判定帧内碰到敌弹 = **弹反** |
| K 或 鼠标右键 | 同样是挥砍（给想按“弹反键”的人） |
| E | 交互、点燃余烬巢、开启终门 |
| M | 打开路线图，预览和交换锈核 |
| Q / R | 使用第一或第二个已装备的技能 |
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

纯桌面键鼠会话不显示触控板。桌面调试可设环境变量 `RUSTGRAVE_FORCE_TOUCH=1` 强制显示。触控 UI 使用 1280×720 设计坐标，并避开屏幕安全区。

弹反与挥砍共用判定。让剑刃在攻击生效时击中来袭的弹丸，就能把它打回去。

## 战役与模式

- **Gauntlet** 串联五区、25 房、六位首领、14 处余烬巢和五条挑战支路。击败 A25 首领后，在终门互动并保存，进入旅程总结。
- **回火试炼** 通关后可挑战六首领连战、单场练习、限时疾行和禁核锈行。试炼成绩独立保存。
- **余烬竞技场** 从标题进入，使用独立 3D 场景和战绩文件。
- **旧档兼容** 在标题选择继续时，已退役的线性关卡存档迁往 Gauntlet 的 A1 西侧，保留角色、装备和通用进度。已注册的 Stage 和 Branch 存档可继续所在关卡。

## 已实现 / 仅文档

**已经能玩**

- 可变加速度移动、下落加重、余烬核门禁的二段跳、冲刺 i-frame
- 带前摇/判定/后摇的三段重斩，近战 hitbox
- 判定帧弹反投射物（判定统一在 `MeleeCombat`）；弹反减毒并点燃 2 秒共鸣
- 毒素即燃料：档位越高越锋利，满溢掉血；净化是卸武装
- 锈核共鸣：窑+系绳=熔钩，窑+余烬=爆燃斩，系绳+余烬=摆荡步
- 六位战役首领依次为处刑者、绞盘守卫、缄默唱诗班、铸钟师、梦魇和熔炉之母。九个波次房在增援到齐并清场后解锁。
- 逐帧角色动画由 `CharFrames` 与 `FrameAnimSprite` 驱动。高清模式下，部分角色通过同一张铁、铜、骨石、靛蓝布图集补充表面纹理。
- 场景通过机械运转、炉火、彩窗、环境音与标题吊灯呈现战役进度。支持分层兼容布景。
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

[战役路线、试炼规则与贴图审查](docs/campaign-polish.md) 记录现役 Gauntlet 的操作与验收流程。早期章节设计可供旧存档维护时参考。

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
- **原创贴图** 本轮用 GPT Image 2.6 高质量档制作支路余烬、圣殿彩窗和角色表面图集。资源来源见 [CREDITS](assets/external/CREDITS.md)。

## 调色（基础色板）

占位/程序化元素沿用的 16 色基调（见 `scripts/data/palette.gd`）：

- `#3A3A3A` Shadow  
- `#8B4513` Rust Dark  
- `#CD5C5C` Rust Light  
- `#FF8C00` Toxic Glow  
- `#4A6B6B` Teal/Water  

世界采用 640×360 逻辑坐标，界面按 1280×720 设计。设置提供自适应、扩展视野和整数缩放。高清模式随窗口调整采样密度，像素模式保留最近邻采样。常规桌面窗口最小为 1280×720。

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

运行战役换房、旧档迁移和试炼结算回归。

```bash
python3 tools/run_tests.py --cases=gauntlet_test,save_migration_test,trial_catalog_test,trial_mode_test,trial_integration_test
```

在有图形显示的环境中检查标题场景和渲染耗时。

```bash
godot --path . res://scenes/tools/TitlePeek.tscn -- --out=user://title_peek --variants=cold,act2,keep --sizes=1280x720 --shots=idle
godot --path . res://scenes/tools/FrameCostProbe.tscn -- --level=gauntlet --room=A25
```

关卡加载、测试与诊断入口见 [架构说明](docs/architecture.md)。

</details>
