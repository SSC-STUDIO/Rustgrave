# Rustgrave — Architecture Quick Map

项目使用 **Godot 4.7** 和 GDScript。世界的逻辑基准为 640×360，UI 的设计基准为 1280×720。`DisplayFit` 选择自适应、扩展或整数缩放，`PresentationMetrics.configure_world()` 计算子视口实际采样尺寸。通过 `size_2d_override` 保持碰撞、相机与输入坐标一致。

## UI layers (root window)

| Layer | Script / scene | Role |
|---|---|---|
| HUD (~10) | `scripts/ui/hud.gd` | Hearts, toxin, prompts, banners; owns PauseMenu + TouchControls |
| Touch pad (~15) | `scripts/ui/touch_controls.gd` | Mobile/touch overlay; `Input.action_press` on the same InputMap actions as keyboard. Shown when `TouchInput.wants_overlay()` (mobile / touchscreen); hidden headless and on pure desktop. Safe-area insets via `TouchInput.safe_insets_ui`. |
| Pause (~20) | `scripts/ui/pause_menu.gd` | Esc / Ⅱ; hides the touch pad while open |
| Title | `scripts/ui/title_screen.gd` | MenuList (mouse + touch hit targets ≥52px tall) |

`GameContext.ui_host()` is the presentation `UiHost` node; authored levels parent HUD there so UI stays outside the world SubViewport.

高清模式由 `DensityTextures` 选择高密度贴图和线性采样，直接呈现世界图像。像素模式才使用 `pixel_smooth.gdshader`。HUD 和菜单位于独立画布，世界材质不会改变文字和按钮颜色。

## Autoloads

Do not give autoload scripts a `class_name` — the autoload name is the API.

| Autoload | Script | Role |
|---|---|---|
| `GameEvents` | `scripts/autoload/game_events.gd` | Signal bus (`hit`, `parried`, `announcement`, `toxin_changed`, `core_acquired`, `ability_unlocked`, `ending_chosen`, …). Cross-cutting traffic goes through it; systems do not couple directly. |
| `Juice` | `scripts/autoload/juice.gd` | Hit-stop / camera punch. |
| `Sfx` | `scripts/autoload/sfx.gd` | One-shot library + looping rain / rust-rain / cemetery drone. `Sfx` / `Ambience` buses. |
| `Fx` | `scripts/autoload/fx.gd` | Particles, ember attach, death puffs. |
| `SaveData` | `scripts/autoload/save_data.gd` | `user://` save: player, inventory, persistent world, consumed paths, story `flags`, ending. |
| `Director` | `scripts/autoload/director.gd` | Fade, sequenced cutscenes, cinematic letterbox. Never touches `Engine.time_scale`. |
| `WorldClock` | `scripts/autoload/world_clock.gd` | Simulation only: `time_of_day`（20 分钟一昼夜）、`phase`、`weather`（haze / rain / fog / ember_wind / rust_rain / **clear**，每 50–110s 随机切换并按阶段加权）、`zone`、`wind_*`（风向 36–72s 随机翻转、阵风起伏）。三层细节在它上面叠：**基础态**（`weather` / `previous_weather` / `weather_blend`，只由时钟和关卡 `ambient()` 写）、**本章配方** `set_weather_profile()`（allowed / weights / hold / intensity）、**局部区域栈** `enter_weather_region()` / `leave_weather_region()`。所有表现层读的是**生效三元组**（`effective_weather()` / `weather_intensity()`），不是基础态。API：`wind_vector()` `sway_radians()` `mood_tint()` `cloud_alpha()` `ground_fog_alpha()` `fog_veil_alpha()` `wind_mote_density()` `nest_light_*()` `moon_fill_energy()` `indoor_fill_energy()`。`zone` 是栈（`enter_zone` / `leave_zone(fallback)`），室内关里挖一片露天天井也能正确进出。存档只写基础态。不创建 Sprite / Light。表现层包括 `ThemeBackdrop`、`Level01Parallax` / `WindSway` / `WindFx` / `CineFx` / `WeatherFx` / `WorldLight` / `WeatherRegion` / `AtmosphereZone`。 |

## 关卡与存档

- `GameContext` 维护关卡 ID 与场景路径。Gauntlet 是新游戏入口，25 个房间共用 `StageLevel`。其余已注册的 Stage 与 Branch 场景供试炼和已有 Stage 存档使用。
- 每个场景直接绑定一个 `StageRoomBuilder`。地图和标题通过同一个入口读取房间和出生点。`StageLevel` 负责搭建房间、恢复世界状态、更新相机与登记检查点。试炼入口、待切换房间、当房重生和存档恢复按现有优先顺序解析。
- `SaveData` 在标题的继续操作中迁移旧线性战役存档。旧角色、装备、核心、养成、旗标及结局随档保留，落点使用 A1 西侧入口。迁移沿用临时文件和备份流程，场景资源由现役注册表解析。
- `TrialRun` 管理回火试炼。标题、试炼菜单和运行时共用 `TrialCatalog` 的解锁规则。Gauntlet 的 A25 完成门在限时赛中触发结算。`MobaRun` 管理独立的 3D 余烬竞技场和战绩，两种会话都隔离战役持久化。

`CampaignRoute.snapshot()` 汇总六位首领、已访问房间、支路、区域复苏、灯位与通关旗标。`SaveData.campaign_snapshot()` 提供当前战役的数据。灯位按余烬巢所属房间映射，保留跳过的暗灯。试炼使用独立的成绩文件，`gauntlet_six` 和历史连战记录分开保存。

## 贴图与回归入口

- `StagePerspective` 在 Forward+ 与 Mobile 下使用 `Stage3DBackdrop`，兼容渲染使用分层布景。两条路径都以相同的区域进度驱动彩窗亮度。
- `FrameAnimSprite.apply_surface()` 为需要细化的角色绑定共享材质。画面采集与离线贴图审查见 [战役与美术说明](campaign-polish.md)。

- `DensityTextures` 负责解析原始、HD 与 4K 贴图、保持逻辑尺寸并缓存仍有引用的纹理。角色帧和标题景物共用伴生图查找。项目运行时需要读取更新的 PNG 源文件时，由 `RawTexture` 提供直读，发行包使用导入资源。
- `python3 tools/run_tests.py` 启动隔离的 Godot 测试。`--cases=gauntlet_test,save_migration_test` 验证现役房间与旧档。`--include-e2e` 加入端到端用例。
- `scenes/tools/FrameCostProbe.tscn` 记录渲染回调间隔、CPU process、physics 和绘制调用。用 `--level=title` 或 `--level=gauntlet --room=A25` 选择场景，重复 `--x` 采样多个机位。

- `TitlePeek.tscn` 与 `StoryShots.tscn` 共用临时存档和标题变体。`tools/open_asset_review.sh` 启动素材审查，清单与缩略图按需生成，人工标记保存在 `review/marks-export.json`。

## Lighting

Night is a cold corridor (`mood_tint` ≈ 30–40% luminance). Lights carve warm pools; HUD / pause / Director stay on isolated canvases.

| Node | Script | Role |
|---|---|---|
| `WorldLight` | `scripts/world/world_light.gd` | 本地灯光使用 `follow` 选择余烬巢、室内补光、炉心或场景配置。 |
| `EmberNest/NestLight` + `Halo` | planted by the nest | Lit fire only: warm pool + additive glow sprite. Unlit = energy 0. |
| `DisplayFit` | `scripts/ui/display_fit.gd` | Keeps the pixel-safe integer presentation and saved window dimensions. Not an Autoload. |
| `MoonFill` | `Level01Parallax` | 墓园的弱方向光，室内由 `WorldClock` 降至零。 |
| `ForgeHeart/HeartLight` | `forge_heart.gd` | Residual heat after `unlock()`. |

`SolidPlatform` 和 `GearPlatform` 挂载 `LightOccluder2D`。`ThemeBackdrop` 管理各主题的背景层与着色，`Level01Parallax` 管理墓园的雾、天光与月光。`WorldLight` 根据区域更新室内灯的强度与半径，并沿用同一混合模式。`WeatherFx` 缓存地面和水面范围，通过世界视口坐标定位落点。

## Player (`scenes/player/Player.tscn`)

| Child node | Script | Role |
|---|---|---|
| root `CharacterBody2D` | `player/player.gd` | Orchestrates children each frame |
| `PlayerController` | `player/player_controller.gd` | Heavy-momentum locomotion, dash/jump gating. Drives any body via `physics_tick(body, delta, move_scale)` |
| `Health` | `player/health.gd` | HP pool with i-frames & death latch |
| `ToxinMeter` | `player/toxin_meter.gd` | Sludge exposure → overflow ticks |
| `RustCoreInventory` | `player/rust_core_inventory.gd` | Pouch/socket ability cores |
| `MeleeCombat` (`Node2D`) | `combat/melee_combat.gd` | Slash state machine: windup → active (== parry window) → recovery |
| `Visual/Greatsword` | `player/greatsword.gd` | 锈蚀锯齿巨剑表现层（`tools/gen_greatsword.py` 烘焙的 1x 像素贴图）。背扛在身后、绕握柄轻微摆动；挥砍 / 死亡时淡出让位给帧动画自带的剑与 `SlashArc`。开场由 `OpeningCinematic` 显式管理（插在土里，起身后再上背）。 |
| `HookshotTether` | `player/hookshot_tether.gd` | Grapple + heat-forge melt hook |
| `Resonance` | `player/resonance.gd` | Dual-core combo window after a parry |

## Combat

- `melee_combat.gd` — on ACTIVE frames a per-idle-frame sweep feeds overlapping projectiles into `Projectile.deflect()` (bounces them home at their source). Parry is not a separate action.
- `hitbox.gd` / `hurtbox.gd` — thin tagged volumes (layers: world 1, player 2, enemy 4, player_hitbox 8, projectile 16, hurtbox 32, interact 64).

## Data

- `data/ability_ids.gd`, `data/ability_catalog.gd`, `data/rust_core.gd` — immutable core definitions (kiln ⇒ Heat Forge, tether ⇒ Hookshot Tether, ember ⇒ Ember Step).

## 存档快照

`SaveData.persist_progress()` 将玩家状态、装备、已消耗物品、机关、首领旗标、检查点、天气与结局写入同一快照。存档记录当前注册的关卡资源路径，`GamePresentation` 负责加载关卡并管理显示。

## 夜色暖调（默认开）

`GamePresentation` 在世界图上方叠一层 `+8%` 暖加色（`Color(1.0, 0.82, 0.64, 0.08)`，`BLEND_MODE_ADD`），
压掉墓园夜景的紫味，只影响画面、不碰光照/材质/HUD。开发对比用
`RUSTGRAVE_WARM_NIGHT=0` 关闭；对比图见 `screenshots/night_compare.png`。
