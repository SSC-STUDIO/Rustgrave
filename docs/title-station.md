# 桥头机务台：标题屏系统菜单的实体化（v4）

> 取代 [`title-machine-bank.md`](./title-machine-bank.md)（那是把机件画在 UI 层的版本）。
> 本文记录这一版为什么这么做、机器长在哪、光/影/视差怎么接、以及验收证据。

---

## 1. 上一版为什么像贴纸

不是画风问题，是**图层问题**：

- 机件画在 1280×720 的 `TitleScreen` UI 画布上；炉厅的暗部、点光、遮挡、视差全在
  640×360 的 `TitleWorld` SubViewport 里。`CanvasModulate` 按 canvas 生效，UI 画布
  既没有环境暗部、也没有任何 `PointLight2D`（`title_sigil_ring.gd` 的「UI 层光源预算
  为 0」就是这条约束）。所以机件永远是「没被这盏灯照到」的亮度。
- 机件挂在一根 UI 画的竖管上：竖管上下都不接任何真实管线；齿轮压在锅炉末端与
  碎石之间，不是任何一块平面。
- 没有接触阴影、没有遮挡体、没有前后关系；亮是靠 UI 加色光晕假装的。
- 名字是 UI 字 + 1px 引线，不是机器上的铭牌。

结论：**要融合，先把机件搬进有光的那张画布。**

## 2. 调研结论（本次）

- Godot 2D 光与影按 **viewport 分辨率**计算；`PointLight2D` + `LightOccluder2D`
  才是「被这盏灯照到 / 挡住」的机制；`CanvasModulate` 是每个 canvas 一份的。
  [Godot 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- 落地感最便宜的一招是**接触阴影**：每个物体下方一层约 1/8 黑的软影。
  [Cobo: pixel-art sprites in a lit world](https://cobomakesgames.com/blog/pixel-art-sprites-in-a-lit-world/)
- 抠图感来自**均匀描边**：轮廓颜色要落进受光/背光色阶（sel-out）。
  [the-pixel.art: selective outlining](https://the-pixel.art/articles/selective-outlining-selout-pixel-art/)
- 参考：Dead Space 的世界不因菜单暂停；Frostpunk 的法令书、Tunic 的手册是「物体
  承担信息」；Firewatch 用最少的 UI 保住空间感。
  [Dead Space HUD](https://www.gfinityesports.com/article/the-unsung-hero-of-dead-space-why-diegetic-hud-design-is-crucial-for-ultimate-immersion)、
  [Firewatch UI](https://www.gamedeveloper.com/design/how-firewatch-s-ui-enhances-player-immersion)、
  [Tunic manual](https://blog.playstation.com/2022/09/21/the-creation-of-tunics-invaluable-in-game-manual)
- **不抄**：整屏书页/手册覆盖（Frostpunk/Tunic 是屏幕空间）、不可暂停的 3D 全息。

**融合判据**（验收逐条点名）：同 canvas 的环境光；真实点光；接触阴影；前后遮挡；
同层视差；真实安装件与管线；同一口时钟/机械后果。

## 3. 机器长在哪

三枚小卡座直接铆在桥头机械台阶与墩台上，而不是一块盖住场景的大板：

| 部件 | world | design | 宿主 |
|---|---|---|---|
| 机务台整体 | (160,250)-(240,330) | (320,500)-(480,660) | 机务块右缘 + 墩台 + 桥头 |
| 齿轮卡座（设置） | 中心 (178,260) | (356,520) | 机务块/墩台立面 |
| 手册卡座（操作说明） | 中心 (178,286) | (356,572) | 同上 |
| 阀轮卡座（离开锈墓） | 中心 (178,320) | (356,640) | 墩台 |
| 铭牌槽 ×3 | x 194..234 | x 388..468 | 卡座右侧 |
| 蒸汽管 | x 193..196, y 248..330 | x 386..392, y 496..660 | 接既有蒸汽嘴 (186..202,244..259) |
| 工作灯 | 灯头 (150,300) | (300,600) | 板左缘鹅颈灯 |
| 压力表 | (216,296) 起 14×14 | (432,592) 起 28×28 | 板右下 |

- 三个卡座的 world y **正好是三行菜单行的中心**（260/286/320），所以键盘上下移动时，
  灯与名字自然落在对应的机器上。
- 机务台是 `MassLeft` 的子节点（depth 1.0），和宿主钢板一起视差移动；不再出现
  「UI 机件钉死、背景滑走」的相对漂移。
- 管线接的是 `mass_left` 里**本来就有的蒸汽嘴**，阀轮不是一根断头管。

## 4. 光、影、视差

- **工作灯**：第 9 盏 `PointLight2D`，world (150,300)，range 120，暖白，随炉温呼吸、
  聚焦时增亮；**不投影**。原因：桥面遮挡体（`BridgeShadow`，y 268..277）在灯的
  上方，开启阴影会把整块台面吃掉；这盏灯是「设备照明」，接地交给接触阴影与烘焙
  受光边。`MAX_LIGHTS` 8→9，文档与测试同步。
- **接触阴影**：每个卡座下方一张软影（`glow.png`，低 alpha），随灯光能量淡入。
- **自发光**：灯罩的加色光晕乘 `lift = 1/环境色`，在冷/熄灭档仍读得出；熄灭档
  （`heat <= 0.08`）只留 22% 的余温，板面随 `CanvasModulate` 一起暗下去。
- **视差**：机务台在 `MassLeft` 内，指针视差 ±9 world px、相机呼吸 ±1 world px 都
  和宿主同相；铭牌字每帧用世界→设计的投影跟随，整像素取整。
- **回退**：若 9 灯帧耗超标，去工作灯、保留世界层 + 接触阴影 + 烘焙受光边（融合
  仍成立），预算回到 8。

## 5. 交互

- **键盘/手柄**：七行顺序、禁用规则、52px 行高不变；三个机务行是**纯输入代理**
  （不画、不收鼠标），视觉在世界里。
- **鼠标/触屏**：`TitleScreen._station_kind_at()` 把设计层指针反投影到 world，
  命中三个卡座或铭牌；悬停选行，点击 `MenuList.activate_selected()` 走确认。
- **吊灯**：机器行选中时，UI 吊灯横摆到卡座投影（`TitleLampCursor.set_target_override`），
  光晕降到 35%，照明交给工作灯。
- **确认**：设置 = 齿轮先咬合 0.25s 再开书（`_on_chosen` 原路径）；说明 = 手册翻页；
  离开 = 阀轮 `engage()` 拧死 → 表针落零 → 泄汽 → 炉门暗 → 吊灯逐盏灭（原退场）。
- **状态**：表针 = `state.lit`（通关章数 0..14）；齿轮转速 = 幕次；阀位 = 结局
  （`snuff` 关、`cold` 冷、`give/keep/true_break` 开）；熄灭档灯灭、板暗。

## 6. 文字

- 三块铭牌上是三个 UI `Label`（`StationLabels`），每帧投影到 `station.name_anchor(kind)`。
- 15px × `text_scale`（85/100/135%），常态 α 0.55，聚焦 1.0；无描边，1px 刻痕阴影。
- 投影整像素取整；指针视差/相机呼吸下与铜牌保持 ±1px。
- 四行行动字、右侧旅程列、墓志、页脚不动。

## 7. 美术

- 卡座/板/管/表是程序化绘制（矢量，任意密度都锐）；齿轮/阀轮是预烘帧表
  `station_gear.png` / `station_valve.png`：1×（30px 帧） + 4× QHD（120px 帧，
  `assets/qhd/title/`），由 `tools/art/gen_title_station.py` 生成，运行时走
  `DensityTextures`，和厅里其它 QHD 贴图同一密度。
- 机件按 2px 栅格与世界同色阶（IRON / RUST / BRASS）；轮廓不是均匀黑边，受光边
  用亮一档的铁色。
- 未做：把卡座/板烘进 `mass_left`（会动 QHD、且当前 QHD 与 1× 有 3.7% 差异）。
  现在板是运行时程序化绘制，宿主钢板保持原样；这是本轮已知取舍。

## 8. 测试

`tests/title_screen_test.gd`：
- `test_system_rows_are_board_proxies`：三行是代理、UI 不再画机件、机务台挂在
  `MassLeft`、三块铭牌标签存在。
- `test_board_focus_spins_and_labels_follow`：聚焦换帧；铭牌字投影在锚点 ±1.5px。
- `test_station_pointer_hits_world_mounts`：指针视差下反投影命中齿轮/阀轮。
- `test_quit_closes_the_fuel_valve_before_the_exit`：退场前 `engaged`。
- `test_menu_rows_use_hand_cursor_and_lamp_underline`：机务行不收鼠标，光标交给世界。

预算：`MAX_LIGHTS = 9`；`node_count` 仍 ≤150（世界预算测试）；UI 层 0 点光。

## 9. 验收截图

（`screenshots/` 为本地工具产物，不入库。）

| 图 | 内容 |
|---|---|
| `screenshots/peek/station/v7/live_cold_focus_settings_1280x720.png` | 灯停在齿轮上 |
| `screenshots/peek/station/v7/live_cold_idle_1280x720.png` | 冷档空闲 |
| `screenshots/peek/station/v7/live_cold_focus_quit_1280x720.png` | 灯停在阀轮上 |

## 10. 已知限制

- 工作灯不投影（桥面遮挡体的问题）；「齿轮阴影在钢板上爬」这一条没做成，接地靠
  接触阴影与受光边。若以后把灯移到桥面以下、或给灯单独的 `shadow_item_cull_mask`
  与只挡自己的薄遮挡体，可以补上。
- 铭牌字是 UI（为了辅助字号），不是烘进贴图的字；它在世界之上，但会跟着视差
  整像素移动、并被铜牌承托。
- 卡座/板是运行时绘制，没有烘进 `mass_left`；宿主贴图的「安装垫/烟熏」没做，
  因为一改 `mass_left` 就要重烘 QHD（当前 QHD 与 1× 已有 3.7% 差异）。
- 9 灯的性能需在目标机跑 `FrameCostProbe -Level title` 复核；不达标按 §4 回退。
