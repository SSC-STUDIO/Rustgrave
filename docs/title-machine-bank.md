# 标题屏机务组：把「设置」做成场景里的齿轮（已取代）

> **已被 [`title-station.md`](./title-station.md) 取代。** 这一版把机件画在 UI 层，
> 不受炉厅的 `CanvasModulate`/点光/遮挡/视差影响，实测「像贴纸」，已把机件搬进
> `TitleWorld` 的桥头机务台。本文只保留为历史记录。

> 对应改动：标题屏左下菜单的**系统组**（设置 / 操作说明 / 离开锈墓）从三行刻字
> 变成炉厅机器上的三件实体机件。版式、行序、触控区、导航与其它四行不变。
> 相关文档：[`title-live-scene.md`](./title-live-scene.md)（活景与版式）、
> [`title-start-screen-research.md`](./title-start-screen-research.md)（市场调研与取舍）。

---

## 1. 为什么改

原来的左下菜单是七行同样重量的刻字。系统组的三行（设置 / 操作说明 / 离开）和
「继续旅程 / 点燃余烬」一样大，却既不推进旅程、也不解释世界 —— 它们只是界面。
而标题屏本身就是一台正在运转的机器：齿轮、吊灯、炉门、吊链都在动，菜单却和它
没有关系。

所以这一轮只动系统组：**让设置真的是一枚装在水管上的调校齿轮，操作说明是一本
挂在钩上的检修手册，离开锈墓是一只熄火阀轮。** 行动的四个入口仍是刻字 —— 字是
界面，机件是场景，两者的分工在画面里读得出来。

## 2. 画成什么样

```
                      ┌─ 刻名（16px，随辅助字号，常态 78% 透明）
                      │
   ║  ┌────┐          │
   ║  │ ⚙  │── ● ──── 设 置
   ║  └────┘
   ║  ┌────┐          │
   ║  │ ▤  │── ● ──── 操 作 说 明
   ║  └────┘
   ║  ┌────┐          │
   ║  │ ✛  │── ● ──── 离 开 锈 墓
   ║  └────┘
   │
 燃料管（MachineBank）+ 三个卡箍
```

- **燃料管**：`MachineBank` 是标题屏里的一层控件（`Rect2(108, 480, 24, 196)`），
  一根从机器里竖起来的铁管、三道卡箍、管口法兰、几粒铆钉与一道锈。它把三件机件
  串成同一台机器，而不是三枚浮在墙上的图标。
- **机件**：`TitleMachinePart`，52×52（正好一行），严格按 **2px 一格**作画 ——
  活景是 640×360 放大两倍，机件和场景的像素一样粗。
  - 设置 = **调校齿轮**：10 齿 5 辐，预烘 16 帧覆盖 72°，换帧旋转（不旋转精灵）。
    待机 4°/s，被灯照到 44°/s（确认时 120°/s 的速度留给以后从齿轮进入的子页）；
    轴心有一粒随灯亮起的余烬。
  - 操作说明 = **检修手册**：钩环 + 两节链 + 铆接铁板，风里轻摆 ±1~2px；
    刻痕三行和右下火漆随灯温变暖。
  - 离开锈墓 = **熄火阀轮**：5 辐手轮 + 阀体 + 炉压灯 + 燃料管。被灯照到时
    26°/s；确认离开时 210°/s 拧死，炉压灯熄、法兰口泄出白汽，然后才走原来的
    逐盏灭灯退场。
- **刻名**：机件右边 192px 处，16px（菜单题字是 24px）。常态 alpha 0.78，被灯照到
  才到 1.0；机件与刻名之间是一段冲压引线加一颗铆钉。没有焦点时，这一组看上去
  只是墙上的三件机器，读得出名字但不抢戏。
- **吊灯光标不动**：灯仍停在 x 72~108，正好在机件左边；选中系统项时灯照在机件上，
  而不是照在一行字上。

## 3. 不变的约束

| 约束 | 取值 | 说明 |
|---|---|---|
| 行高 | 52px | 触控下限 `UiKit.TOUCH_MIN`，机件不缩小命中区 |
| 行序 | 继续 / 点燃 / 试炼 / 竞技场 / 设置 / 说明 / 离开 | 与 `MenuList`、测试、手柄路径一致 |
| 行宽 | 344 / 304 / 248 | `STRIP_WIDTH`，系统组仍是 SECONDARY / GHOST |
| 离开行中心 | y = 640 | 与墓志同基线（`test_quit_aligns_with_epitaph`） |
| 命中区 | 整行（72~376） | 机件 `MOUSE_FILTER_IGNORE`，点齿轮与点整行等价 |
| 字号 | 16 × `text_scale` | 85 / 100 / 135% 都经 `refresh_machine_type()` 重设 |

## 4. 实现位置

| 文件 | 作用 |
|---|---|
| `scripts/ui/title_machine_part.gd` | 三件机件的绘制、换帧、被灯照到的转速与关阀状态 |
| `scripts/ui/menu_item.gd` | `machine_kind` / `_build_machine_row()` / `_draw_machine_plate()` / `refresh_machine_type()`；`set_lamp_light()` 转发给机件 |
| `scripts/ui/menu_list.gd` | `machine_kinds`：id → `TitleMachinePart.Kind`，在 `add_child` 之前写进行 |
| `scripts/ui/title_screen.gd` | `MACHINE_ROWS`、`MachineBank` 背景层、`_machine_row()`；`_quit_sequence()` 先 `engage()` 阀轮 |
| `tools/gen_title_controls.py` | 预烘 `control_gear.png` / `control_valve.png`（复用 `title_px` 的锈色阶与斜面着色） |
| `assets/title/control_gear.png` | 16 帧 38px，72° 周期（10 齿 / 5 辐） |
| `assets/title/control_valve.png` | 16 帧 34px，72° 周期（5 辐手轮） |

生成命令：

```bash
python tools/gen_title_controls.py
```

## 5. 输入与无障碍

- 键鼠 / 手柄 / 触屏走的是同一条行选中与确认路径，没有新增输入分支。
- 机件只做慢转、轻摆和柔光，不新增闪屏或强震动；`flash_scale` / `shake_scale`
  的行为不变。
- 刻名参与 `text_scale`：`TitleScreen._refresh_text_layout()` 会调用每一行的
  `refresh_machine_type()`；135% 下刻名变大但仍落在左侧列里（不过中线），
  引线按实际字宽重画。
- 禁用行（试炼未解锁）不受影响；系统三行永远可用。

## 6. 测试

`tests/title_screen_test.gd` 新增三条：

1. `test_system_rows_are_machine_parts_not_text`：三行各有对应机件、机件不吃鼠标、
   刻名比题字小、常态压暗、机件挂在 `MachineBank` 上。
2. `test_focused_machine_part_spins_faster`：被灯照到后齿轮换帧（转得更快）。
3. `test_quit_closes_the_fuel_valve_before_the_exit`：确认离开后阀轮 `engaged`，
   并且照常进入退场。

跑法（与其它标题回归一起）：

```bash
godot --headless --path . res://tests/run_tests.tscn -- --case-filter=title_screen_test
```

## 7. 验收截图

（`screenshots/` 是本地工具产物，不入库。）

| 图 | 内容 |
|---|---|
| `screenshots/peek/machine-bank/ship/before-after-1280.png` | 改造前后左下角 2× 对比 |
| `screenshots/peek/machine-bank/ship/live_cold_idle_1280x720.png` | 冷档空闲：三件机件常态，刻名压暗 |
| `screenshots/peek/machine-bank/ship/live_cold_focus_settings_1280x720.png` | 灯停在齿轮上（设置） |
| `screenshots/peek/machine-bank/ship/live_cold_focus_quit_1280x720.png` | 灯停在阀轮上（离开锈墓） |
| `screenshots/peek/machine-bank/ship/live_cold_idle_1920x1080.png` | 1920×1080（UI 1.5×） |
| `screenshots/peek/machine-bank/scale135/crop.png` | 135% 辅助字号下的刻名 |

## 8. 已知限制

- 机件画在 **UI 层**（1280×720 设计层），不参与活景的鼠标视差与 `PointLight2D`；
  它靠同色阶、2px 栅格和加色光晕与场景对齐。要更彻底地"入景"，下一步是把
  `TitleMachinePart` 搬进 `TitleWorld`（640×360），再用 `canvas_transform`
  把热区对回设计层 —— 这会牵动 `TitleLampCursor` 的落点与截图工具，另立项。
- 齿轮/阀轮的帧表是新资产（`control_*.png`），和厅里的大齿轮同一套生成器与
  色阶，但不是同一张图。
