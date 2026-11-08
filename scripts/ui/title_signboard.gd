class_name TitleSignboard
extends Node2D
## 标题字标的实体：一块吊在炉厅桁架下的**锈铁镂空吊牌**。
##
## 字标本体仍是 UI 的像素贴图（要跑「锻入」着色器、要保持字体清晰），但它挂在一块
## 真正的铁架上：外框 + 立柱 + 横撑 + 斜撑，网格之间**透空**，能看见后面的炉厅。
##
## 和背景分开靠三件事（上一版太暗、和炉厅糊在一起）：
##   1. 一圈近黑外描边 + 向下的投影，铁架从背景里"浮"出来；
##   2. 铁面比背景亮一档，受光边/背光边拉开明度，锈是暖橙不是暗褐；
##   3. 构件加粗、网格放大，读成"支架"而不是一层噪点。
##
## 世界坐标：牌面 (123,23)-(517,108)，即设计层 (246,46)-(1034,216)。

const SIZE := Vector2(394.0, 85.0)
const CHAIN_X := [27.0, 367.0]
const CHAIN_TOP := -23.0

const IRON_DARK := Color("#221A1F")
const IRON := Color("#4E3E42")
const IRON_LIGHT := Color("#8A7068")
const IRON_HOT := Color("#B79A82")
const RUST_DEEP := Color("#3A1E10")
const RUST := Color("#A8551E")
const RUST_HOT := Color("#D97B2A")
const RUST_LIGHT := Color("#F0A050")
const INK := Color("#080608")

const FRAME := 8.0
const RAIL_Y := 38.0
const POSTS := [96.0, 197.0, 294.0]
## 每跨一根斜撑：true = 左上到右下，false = 右上到左下。
const DIAGS := [true, false, true]

## 开屏时整块牌子从画面上方垂下来：0 = 落位，负值 = 还在上面（世界像素）。
## 链条从固定的画面上沿垂到牌顶，牌降多低，链子就多长。
var drop := 0.0:
	set(value):
		drop = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _draw() -> void:
	# 牌子本体整体跟着 drop 下移；链子不跟着走，从固定的上沿垂下来。
	draw_set_transform(Vector2(0.0, drop))
	# 铁架构件清单：先收集，投影和本体画同一份形状。
	var bars: Array[Rect2] = []
	var diags: Array = []
	bars.append(Rect2(0, 0, SIZE.x, FRAME))                                   # 顶梁
	bars.append(Rect2(0, SIZE.y - FRAME, SIZE.x, FRAME))                      # 底梁
	bars.append(Rect2(0, 0, FRAME, SIZE.y))                                   # 左框
	bars.append(Rect2(SIZE.x - FRAME, 0, FRAME, SIZE.y))                      # 右框
	bars.append(Rect2(FRAME, RAIL_Y, SIZE.x - FRAME * 2, 6.0))                # 中横撑
	for x in POSTS:
		bars.append(Rect2(x, FRAME, 7.0, RAIL_Y - FRAME))
		bars.append(Rect2(x, RAIL_Y + 6.0, 7.0, SIZE.y - FRAME - RAIL_Y - 6.0))
	for i in POSTS.size() - 1:
		var x0: float = POSTS[i] + 7.0
		var x1: float = POSTS[i + 1]
		var flip: bool = DIAGS[i]
		# 只在横撑以上打斜撑：下半部留空，副题不被斜杆穿过。
		diags.append([Vector2(x0 if flip else x1, FRAME + 2.0),
				Vector2(x1 if flip else x0, RAIL_Y - 1.0)])
	# 透空网格里垫一层很淡的空气，让洞有"深度"但不挡背景
	draw_rect(Rect2(FRAME, FRAME, SIZE.x - FRAME * 2, SIZE.y - FRAME * 2), Color(0.0, 0.0, 0.0, 0.12))
	# 投影：整副铁架向下偏移，把牌子和后面的炉厅分开
	for bar in bars:
		draw_rect(Rect2(bar.position + Vector2(3, 4), bar.size), Color(0.0, 0.0, 0.0, 0.42))
	for d in diags:
		_diag_shadow(d[0], d[1])
	# 本体
	for bar in bars:
		_rust_bar(bar)
	for d in diags:
		_diag(d[0], d[1])
	# 吊环
	for cx in CHAIN_X:
		draw_rect(Rect2(cx - 6, -5, 12, 4), IRON_DARK)
		draw_rect(Rect2(cx - 6, -5, 12, 1), IRON_LIGHT)
		draw_rect(Rect2(cx - 2, -1, 4, 2), INK)
	# 链子：从固定的上沿垂到牌顶（牌子下降多少，链子就长多少）
	draw_set_transform(Vector2.ZERO)
	if drop > CHAIN_TOP:
		for cx in CHAIN_X:
			_draw_chain(cx, CHAIN_TOP, drop)


## 一根锈铁：黑描边 → 铁面 → 受光边/背光边 → 锈斑/锈水 → 铆钉。
func _rust_bar(rect: Rect2) -> void:
	# 外描边（含 1px 膨胀），把构件从背景里切出来
	draw_rect(Rect2(rect.position - Vector2(1, 1), rect.size + Vector2(2, 2)), INK)
	draw_rect(rect, IRON_DARK)
	# 受光的上缘 + 背光的下缘
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1)), IRON_HOT)
	draw_rect(Rect2(rect.position + Vector2(0, 1), Vector2(rect.size.x, 1)), IRON)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 1), Vector2(rect.size.x, 1)), INK)
	# 锈斑 / 锈水
	var steps := int(maxf(rect.size.x, rect.size.y))
	for i in steps:
		var t := float(i) + 1.0
		var x := rect.position.x + fposmod(t * 7.0, maxf(rect.size.x, 1.0))
		var y := rect.position.y + fposmod(t * 11.0, maxf(rect.size.y, 1.0))
		var r := _hash(int(x) * 31 + int(y) * 17)
		if r < 0.26:
			draw_rect(Rect2(x, y, 2, 1), RUST)
		elif r < 0.40:
			draw_rect(Rect2(x, y, 1, 2), RUST_HOT)
		elif r < 0.47:
			draw_rect(Rect2(x, y, 2, 1), RUST_DEEP)
		elif r < 0.55:
			draw_rect(Rect2(x, y, 1, 1), IRON_LIGHT)
		elif r < 0.60:
			draw_rect(Rect2(x, y, 1, 1), RUST_LIGHT)
	# 锈水：从下缘垂一两道，亮一档，别和背景的暗锈混在一起
	for k in 2:
		var sx := rect.position.x + fposmod(float(k) * 53.0 + rect.size.x * 0.37, maxf(rect.size.x, 1.0))
		var drip := 3.0 + fposmod(rect.position.x + float(k) * 7.0, 5.0)
		draw_rect(Rect2(sx, rect.end.y, 1, drip), Color(RUST_HOT, 0.75))
	# 铆钉
	if rect.size.x > 40.0 and rect.size.y <= 10.0:
		var n := int(rect.size.x / 42.0)
		for k in n:
			var bx := rect.position.x + 12.0 + float(k) * 42.0
			draw_rect(Rect2(bx, rect.position.y + rect.size.y * 0.5 - 1.0, 2, 2), IRON_HOT)


func _diag(a: Vector2, b: Vector2) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	if steps <= 0:
		return
	for i in steps + 1:
		var t := float(i) / float(steps)
		var p := a.lerp(b, t).round()
		var r := _hash(int(p.x) * 13 + int(p.y) * 7)
		var col := IRON
		if r < 0.34:
			col = RUST
		elif r < 0.46:
			col = RUST_HOT
		elif r < 0.52:
			col = IRON_HOT
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 4)), INK)
		draw_rect(Rect2(p, Vector2(3, 3)), col)
		if r > 0.94:
			draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 3)), Color(RUST_DEEP, 0.8))


func _diag_shadow(a: Vector2, b: Vector2) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	if steps <= 0:
		return
	for i in steps + 1:
		var p := a.lerp(b, float(i) / float(steps)).round() + Vector2(3, 4)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 4)), Color(0.0, 0.0, 0.0, 0.42))


func _hash(n: int) -> float:
	var v := n * 1103515245 + 12345
	v = (v >> 13) ^ v
	return float(v & 0xFFFF) / 65535.0


func _draw_chain(x: float, top: float, bottom: float) -> void:
	var y := top
	var i := 0
	while y < bottom:
		var h := minf(9.0, bottom - y)
		draw_rect(Rect2(x - 4, y - 1, 8, h + 2), Color(0, 0, 0, 0.45))
		if i % 2 == 0:
			draw_rect(Rect2(x - 3, y, 6, 1), IRON_HOT)
			draw_rect(Rect2(x - 3, y + 1, 1, h - 2), IRON_LIGHT)
			draw_rect(Rect2(x + 2, y + 1, 1, h - 2), IRON_DARK)
			draw_rect(Rect2(x - 3, y + h - 1, 6, 1), IRON_DARK)
		else:
			draw_rect(Rect2(x - 1, y, 3, h), IRON_LIGHT)
			draw_rect(Rect2(x - 1, y, 1, h), IRON_HOT)
			draw_rect(Rect2(x + 2, y, 1, h), IRON_DARK)
		y += h
		i += 1
