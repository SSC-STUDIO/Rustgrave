# 锈墓 · 三处遗址

> 本页记录三房样板阶段。当前开放房间、远景分辨率、操作与性能见[第一幕制作与验收](../painted-foundry/README.md)。

本次交付覆盖清理、纯 2D 基础系统和三个独立样板。剧本以 [第五版《审判归名》](../story.md) 为准，和原工作目录文件的 SHA-256 均为 `9f69f1b29d7cdea2077a964df6affb2c7b2b5814ae2b6042a272ce17848f5f0f`。本阶段开放 A1、A9、A14。其余 49 个房间等待样板确认。战役路线图只定义了连接关系。

## 试玩

在安装 Godot 4.7.2 的电脑上运行下列命令。在炉厅选择「关卡样板」即可进入。发行包需要 Godot 运行时。

```sh
godot --main-pack /mnt/data/Rustgrave-Painted.pck
```

默认 A / D 或左右方向键移动，空格跳跃，Shift 冲刺，E 交互。F1、F2、F3 分别切换样板，H 切换界面，退格键重试，Esc 返回炉厅。可以在查阅遗物后走到房间最右边按 E 切换到下一处样板，最后一处会返回炉厅。使用快捷键选房会重置本房机关，标题旁的菱形表示曾查阅该处遗物。操作提示随设置中的交互键变化。

`user://painted_review.cfg` 只记录样板阅读与点火。角色存档接口重定向到 `user://rustgrave_sample.cfg`。正式存档迁移目前关闭，结束试玩不会推进主线。保留原有独立竞技场和共享角色、标题、字体、声音、剧情与 UI 资源。试炼暂未开放。

## 三条路线

### A1　沉棺矿厂

矿厂工人原本沿同一条平地走到炉膛、绞盘和登记台，棺架通过后排机轨转运。荒废后炉火熄灭，账册只有编号。冷蓝天窗和左侧矿井井架标出入口，铁灯与炉火引导玩家。靠近余烬巢点火，在绞盘启动吊运，观察棺架升起、横移与落座，到右端查阅运棺簿。

- 全段地面标高 286。铸铁面板落在铆接桁架与立柱上。门架两端立柱与斜撑把轨道荷载传到作业面下的基础。
- 吊车沿横梁运行 234 个逻辑单位。双吊索从 164 收至 67，再放回接收台。绳长、重力、加速度和阻尼共同决定残摆。运棺周期 9 秒，货物走后排，玩家不站在货物上。
- 第一幕以炉膛低频、悬链声和机械落座声为主。苏醒独白来自剧本。运棺簿是这间样板的环境叙事，不占五份罪证。

### A9　断桥闸室

水工需要跨过正在排水的渠口操作右岸阀门。地形从桥面标高 264 单向下降至检修侧室 315。壁面大闸、泄水口、锈蚀标尺和水中铜牌说明封渠事件。石墩上架设可开启桥叶，河道在两座桥墩之间保持通畅。

- 左岸桥轴在 (414, 264)，初始角度为 −56°。桥长 172，放平后右端落在 (586, 264)。碰撞体与桥面共用旋转变换。链条越过导轮，配重位移为放索长度的一半。受力通过轴座、桥托和两岸砌体传到桥墩。
- 先降桥，再过桥开阀。水面从约 298 下降到 339，露出下层。过早落入积水会被送回岸边，吊桥保持已放下。落差 51，高于普通跳跃。开启热锻、熔断锁栓后查阅《暗渠封闸密令》。为独立体验这一支路，样板预装主线 A2 才取得的窑核。
- 湿石脚步、滴水、回声、桥链和落水声随场景触发。流动、倒影、波纹和漂浮物使用轻量动画与着色器。尚无完整水动力或通用浮力求解。

### A14　崩裂圣水池

旧圣堂将吊灯维护绞盘放在池边，净礼池上的石拱曾连接礼拜席和高处祭台。长期侵蚀使拱面开裂。玫瑰窗、烛台和悬灯为三种光源。升起吊灯后连续跑过水池，跳上右侧祭台查阅《涂改的凯旋祈祷书》。

- 吊灯由顶部滑轮与卷扬索悬挂，2.8 秒收索。灯环具有同步运动的碰撞区，光源随灯体移动。
- 池口 430 至 560 由三段拱石连接两侧砌体。接触后先出现裂纹，0.74 秒后失稳，向相邻段每段延迟 0.30 秒。脱落时解除支承碰撞并按重力下坠。过桥后不会凭空长回。失足后通过检查点重试恢复。
- 右侧祭台起于 703，三道石阶每级高 21、向内退 64。每级砌满到下层，顶面标高依次为 265、244、223。无需二段跳。声场以长尾殿堂混响、吊链和石裂声为主。

## 美术与分层验收

使用给定视频的制作流程和本作无 UI 炉厅作为构图与材质参考。样板共调用外部生图 10 次，耗尽本轮额度。三幅远景、三张建筑套件、三张地面套件与一张交互道具图的提示词和 SHA-256 见 [masters.json](masters.json)。原图在交付目录的 masters。未启用本地模型，未切换本地 LLM 服务。机关另用可复现的绘制程序制作，16 个构件重新输出后与入库文件逐字节相同。

场景由原生 Node2D、Sprite2D、CanvasTexture、2D 灯光、遮挡体、2D 物理和禁用 3D 的世界视口组成。可行走面、承重构件、栏杆和碰撞一致跟随世界坐标。远景、后廊、悬挂物、前景相对相机移动率分别为 0.29、0.56、0.73 和 1.22。近柱接近玩家时淡出。

在 1280×720 的三个固定机位分别保存完整原景、无变化对照、关闭动态光、逐层移除和逐层单独显示。另有每房一张 HUD 截图，共 210 张 PNG。定格时停止动画并把布料和远处泄水的顶点、纹理扰动固定在原位。两次未改动画面的对照必须一致。任一 RGB 通道差异达到 8 级且覆盖面积超过 0.08% 才列为可见，最终还需结合图像确认用途。

| 区域 | 三机位有效层数 | 有效层最小变化面积 | 核心辨识点 |
|---|---|---|---|
| A1 | 9 / 9 / 9 | 0.363% | 天井矿架、连续铁桁架、后排吊车 |
| A9 | 9 / 9 / 9 | 0.710% | 圆闸、铰接桥、大落差侧室 |
| A14 | 9 / 9 / 9 | 0.725% | 玫瑰窗、断拱、阶梯祭台 |

计入的九层依次是地标远景、后廊、管线或祭器、悬挂物、承重结构、行走铺面、临边护栏、现场遗物、前景构架。照明器具单列，机关、角色、界面、法线、反射、光效、粒子均未计数。视图的文件编号从 00 起，视频显示序号从 01 起。三处同机位灰阶缩略图的两两相关系数在 −0.043 至 0.252 之间，只用来排查重复构图。

## 工程记录

清理基准 `7a7aae23`，标签 `baseline/pre-2d-campaign-rebuild`，重制分支 `codex/painted-2d-campaign`。原工作目录保留在原分支。隔离后复核的 995 份文件起初一致，收尾复核发现原目录又有三处标题相关变动，涉及 title_world.gd、title_machine_station.gd 和 title_render_test.gd。保留在原处，未同步进本次导出。清理索引见 [campaign-reset.txt](../campaign-reset.txt)。试导出发现的 50 份旧厅堂模型另由 `243a3efc` 清除。交付 PCK 的运行时来自 `8adfba19`。性能采样所用 PCK 来自 `4273cac3`，两者的游戏运行文件仅差一行标题页脚提示。

角色仍使用共享 Player 与输入映射，回放只发出输入。调试片段另行移动相机或叠加由真实物理形状读取的碰撞轮廓。视频首次录制后微调过界面字号、菜单提示长度和环境声分组。自动路线均检测查阅成功且出口可交互。未进行 52 房通关、60 分钟连续游玩、实体移动端、完整战斗或全部旧关卡测试。迭代只开放三处，未将试炼或未制作的战役房间包装为可玩内容。

## 复查方法

在本项目根目录运行。截图和性能回放需要图形环境。命令使用隔离的用户目录，避免把自动验收过程写入玩家配置。

```sh
export RUSTGRAVE_NO_UPDATE_CHECK=1
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --path . --import
godot --headless --path . --script res://tests/check_painted_migration.gd
godot --headless --path . res://tests/run_tests.tscn -- --cases=painted_campaign_save_test,campaign_story_test
godot --headless --path . --fixed-fps 60 --script res://tests/check_painted_devices.gd
godot --headless --path . --script res://tests/check_painted_switches.gd
godot --headless --path . --fixed-fps 60 --script res://tools/painted_entry.gd
for id in A1 A9 A14; do
  godot --path . res://scenes/tools/PaintedReplay.tscn -- --sample="$id" --mode=play
done
dir="$(mktemp -d)"
godot --path . --resolution 1280x720 --windowed res://scenes/tools/PaintedReview.tscn -- --all --out="$dir"
python3 tools/layer_summary.py "$dir"
python3 tools/painted_gallery.py "$dir"
```

`play` 走正常路线，`clean` 隐藏 UI，A9 另测检修室淹水，`collision` 叠加碰撞，`layers` 逐层装入。录屏用独立目录的 Godot MovieWriter，项目视口设为 1920×1080，使用 `--fixed-fps 60 --write-movie 绝对路径.avi`，随后以 FFmpeg 编码。性能复查去掉所有固定步长和录制参数。

```sh
godot --windowed --disable-vsync --resolution 1920x1080 --main-pack /mnt/data/Rustgrave-Painted.pck \
  --script "$PWD/tools/painted_entry.gd" -- --sample=A9 --mode=perf --readback
godot --windowed --disable-vsync --resolution 2560x1440 --main-pack /mnt/data/Rustgrave-Painted.pck \
  --script "$PWD/tools/painted_entry.gd" -- --sample=A9 --mode=perf --readback --low
```

`tools/art/prepare_painted_rooms.py` 和 `tools/art/generate_mechanism_art.py` 可复现房间贴图和机械构件，`tools/art/painted_audio.py` 可重新生成房间声音。图像分析与素材重建使用 Pillow、NumPy 和 SciPy。交付截图目录的 `index.html` 可离线展开查看。
