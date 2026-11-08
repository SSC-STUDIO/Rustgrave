# Rustgrave · Steam 高品质化路线图与工程计划

> 目标：将《Rustgrave（锈墓）》打磨并发行成为 **Steam 高品质商业级 2D 像素银河城游戏**。
> 优先级原则：一切决策围绕**商店页品质、玩家评测口碑、1.0 正式版完成度**展开，优先做减法与聚焦。

---

## 1. 六大关键差距评估

| 优先级 | 关键差距 | 现状与证据 |
| :--- | :--- | :--- |
| **1** | **从未经过真人试玩验证** | `docs/overhaul-v3.md`「未验证项」记录：真人战斗手感、手柄握持手感、实机混音与性能均未经过真人盲测，仅靠自动化脚本跑通。 |
| **2** | **零本地化（仅硬编码中文）** | 全仓无 `tr()` 调用，所有 UI、剧情、提示均写死中文脚本。缺少英文等于放弃 Steam 最大语言市场与评测基本盘。 |
| **3** | **美术辨识度与 AI 披露合规** | 场景与角色大量使用极常见的免费包（Gothicvania / Fantasy Knight），各章色调割裂；标题 Keyart 与重绘使用了 AI 生成，上架 Steam 必须在内容调查中披露。 |
| **4** | **程序生成配乐与通用音效** | BGM 由 `tools/gen_audio_music.py` 程序生成，音效来自 Kenney 通用 CC0 包，缺乏银河城核心的音乐氛围与巨剑重量感。 |
| **5** | **范围分散（3D 竞技场冲淡主线）** | 2D 像素银河城内塞入了约 1.7 万行代码的 3D MOBA 竞技场与 3D 标题实验，并为此将全项目渲染器切到了 `Forward+`。 |
| **6** | **缺少 Steamworks 接入与发布工程** | 无成就、无云存档、无 Steam Input / Overlay 自动暂停；桌面版需关闭自建服裸 IP 自动更新检查。 |

---

## 2. 分阶段路线图（P0 – P5）

### P0 · 收拾地基（已完成核心改造）
- **消除默认键位冲突**：`project.godot` 中 `interact`（E）与 `skill_2`（原为 E，现改为 **R**）解耦，并在 `tests/settings_test.gd` 增加全可改键动作（`Settings.REBINDABLE`）默认键盘与手柄绑定唯一性回归测试。
- **Steam / 商店构建关闭自建更新检查**：`scripts/autoload/update_service.gd` 新增 `is_managed_store_build()` 门控（检测 `OS.has_feature("steam")` 或 `SteamAppId` / `SteamGameId` 环境变量），桌面导出预设配置 `custom_features="steam"`，确保 Steam 构建绝不请求外部裸 IP。
- **清理界面开发态文案**：将标题屏档案栏、页脚与竞技场模式标签中的 `"3D场景试演"` / `"3D 竞技场 · 炉城试演"` 统一替换为符合世界观的 `"炉前演武"` / `"余烬竞技场 · 炉城演武"`。
- **仓库卫生与换行规范**：新增 `.gitattributes` 统一全仓文本文件为 `LF`、二进制资产为 `binary`，消除跨 Windows / Linux 检出时 940+ 文件的 CRLF 假修改噪声。
- *排查澄清记录*：验收截图中的「+」号实为余烬巢炉火上方的世界内像素标记（非系统鼠标十字光标泄露）；顶部「Tab 目标 · 天气 · Esc 暂停」实为 `HintService` 每存档仅触发一次、持续 3.6 秒的情境教学提示（非常驻开发横幅）。

### P1 · 聚焦与真人试玩（2–4 周）
- **本地试玩遥测记录器（已落地）**：`scripts/data/playtest_telemetry.gd`（挂载于 `EmberSigils.telemetry`，无头测试默认静音），自动向 `user://playtest_telemetry.jsonl` 记录章节进入/通关耗时、64×64 像素网格聚类的死亡热区（`death_hotspots`）、Boss 战每次尝试的存活时长/最高阶段/惜败时 Boss 最低剩余血量比，以及流失停留点（见 `tests/playtest_telemetry_test.gd`）。
- **剥离支线模式**：将 3D MOBA 竞技场（`scripts/moba/`、`scenes/moba/`）与 3D 标题实验（`scripts/title3d/`、`assets/title3d/`）归档至独立分支，从 1.0 主线移出。
- **评估渲染器回退**：主线纯 2D 化后，评估将渲染器从 `Forward+` 切回 `Compatibility`，扩大核显与掌机兼容面。
- **前 3 章垂直切片（Demo）与真人录屏盲测**：集中打磨第 1–3 章作为可公开试玩的垂直切片，邀请 5–10 名目标玩家盲测并收集 `user://playtest_telemetry.jsonl` 数据，迭代跳跃/挥砍手感、引导与难度曲线。

### P2 · 本地化（可与 P1 并行）
- **多语言基座与全 14 章战役双语词表（已落地）**：新增 `scripts/data/locale_catalog.gd` 与标准格式词表 `assets/locale/en.csv`，接入 `Settings.locale()` / `Settings.set_locale()` 与 Godot `TranslationServer`；`KeyLabels` 全部 12 个可改键动作/键帽、`TitleScreen` / `SettingsScreen` / `ControlsPanel` / `PauseMenu` 核心词条，以及 `ChapterText` 全 14 章战役（8 主线 + 5 裂隙支线 + 1 真结局终章）标题、目标、苏醒词、Boss 名、回顾与 4 大结局概述均已支持中英切换且默认中文 100% 兼容旧有用例（见 `tests/localization_test.gd`）。
- **设置页可视化语言切换与实时重排（已落地）**：在 `SettingsScreen`「画面」页挂载 `locale` 语言选择框（`简体中文` / `English`），切换后无需重启即可实时刷新 `TitleScreen`、`SettingsScreen`、`PauseMenu` 与 `ControlsPanel` 文案及版式。
- **手札图鉴、真名残片、回看余烬与分镜双语化（已落地）**：将故事手札（`JournalScreen`）中的世界观名词表（`TERMS`）、人物图鉴与真相翻转描述（`CAST` / `CAST_TRUTH`）、5 枚真名残片（`NarrativeCatalog.fragment_spec`）、回看余烬总结页（`EmberRecap`）及分镜标题（`Storyboards`）全部接入双语词表并通过回归测试。

### P3 · 美术与音频辨识度（周期最长）
- **统一全章色板与明度层级**：规范前景可交互层与远景视差层的明度/饱和度对比，解决章节间风格割裂。
- **替换高频公共素材**：优先重绘/定制主角（现为 Fantasy Knight）、高频杂兵与 Gothicvania 紫砖背景。
- **原创配乐与重量感音效**：外包或授权 10 首场景主题曲与 Boss 曲替换程序生成音乐；为巨剑挥砍、受击、弹反制作多层叠加音效并在真实耳机/音箱上完成混音。

### P4 · Steam 平台接入与发布工程
- **Steamworks 平台门面层与成就/Rich Presence/Overlay 暂停（已落地基座）**：新增 `scripts/data/steam_platform.gd`（挂载于 `EmberSigils.steam`，见 `tests/steam_platform_test.gd`）：
  - 统一监听 `GameEvents` 自动解锁 14 项核心成就（第 1–3 章踏入、3 位 Boss 击杀、首次弹反、首次违抗、首枚与全 3 枚真名残片收集、4 结局达成），落盘 `user://steam_achievements.cfg` 并在 GodotSteam 在场时自动上报 `setAchievement` / `storeStats`。
  - 自动随章节进入与 Boss 战同步 Steam Rich Presence（`setRichPresence("status", ...)`）。
  - 实现 `on_steam_overlay_toggled(active)` 呼出 Steam Overlay 时自动暂停游戏，且关闭 Overlay 时绝不误解除玩家原先已打开的暂停菜单。
  - 定义 `SteamPlatform.cloud_save_files()` 云存档同步白名单，并在 `project.godot` 启用 `config/use_custom_user_dir=true` 与 `config/custom_user_dir_name="Rustgrave"` 固定跨平台 Auto-Cloud 路径。
- **Steam Deck 与手柄体验适配（已落地核心体验）**：验证 `1280×800`（16:10）视口整数居中与上下对称黑边（`PresentationMetrics`）；在 `KeyLabels` 中实现手柄输入时自动隐藏系统鼠标光标（`should_hide_mouse_cursor()`）、移动或点击鼠标时立即恢复显示。
- **SteamPipe 发布管线（已落地）**：新增 `tools/build_steam_release.sh`（支持 `--check-only` 预检、双平台 `custom_features="steam"` 导出、VDF 渲染与 `steamcmd` 自动上传）及 `tools/steampipe/*.vdf` 模板。

### P5 · 商店页与上线运营
- **商店页中英文案与 AI 披露合规文档（已就绪）**：详见 `docs/steam-store-copy.md`（含中英双语短简介、关于本游戏、核心特色、系统配置需求、Steam AI 内容调查 Pre-Generated 必填披露中英文模板，以及胶囊图与黄金 5 秒预告片规格清单）。
- **发售节奏**：完成 Steam Direct 缴纳后尽早上架 Coming Soon 页面积累愿望单（满足 30 天冷却期与至少 2 周展示期），携第 1–3 章 Demo 参加 Steam Next Fest（新品节），最终提交 1.0 正式版审核。
