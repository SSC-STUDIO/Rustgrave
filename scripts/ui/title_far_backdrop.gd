extends Node2D
## 第二座桥后面的远景：只画"结构线"，不铺大面积暗色块。
## 之前这里铺了一块 430×44 的暗墙板 + 一根横贯旧管道，在炉厅中间读成一条黑糊糊的拖痕
## （用户："这黑黑一拖是什么"）。现在改成细线墙缝/壁龛/细柱/细链，压暗但不结块。

const DARK := Color(0.045, 0.036, 0.036, 0.55)
const DARK_SOFT := Color(0.06, 0.048, 0.045, 0.28)
const IRON := Color(0.12, 0.10, 0.095, 0.55)
const RUST := Color(0.26, 0.12, 0.05, 0.35)
const RUST_L := Color(0.40, 0.20, 0.09, 0.22)
const WARM := Color(0.90, 0.42, 0.16, 0.035)


func _ready() -> void:
	name = "FarBackdrop"


func _draw() -> void:
	# 远处炉门的暖光（只是空气感，不画实体块）
	draw_circle(Vector2(255.0, 238.0), 46.0, WARM)
	# 墙缝：竖向细线 + 两道横向砖缝（细，低透明）
	var x := 152.0
	var seam_i := 0
	while x < 578.0:
		draw_rect(Rect2(x, 192.0, 1.0, 46.0), DARK_SOFT)
		if seam_i % 2 == 0:
			draw_rect(Rect2(x + 1.0, 198.0, 1.0, 3.0), DARK)
		x += 34.0
		seam_i += 1
	draw_rect(Rect2(150.0, 206.0, 430.0, 1.0), DARK_SOFT)
	draw_rect(Rect2(150.0, 222.0, 430.0, 1.0), DARK_SOFT)
	# 壁龛：一排小拱洞，洞里一点极暗的暖色
	x = 176.0
	while x < 560.0:
		draw_rect(Rect2(x, 210.0, 5.0, 8.0), DARK)
		draw_rect(Rect2(x + 1.0, 209.0, 3.0, 1.0), DARK)
		if int(x) % 3 == 0:
			draw_rect(Rect2(x + 2.0, 214.0, 1.0, 2.0), Color(0.55, 0.28, 0.10, 0.20))
		x += 48.0
	# 三根细柱（不要柱头大块，只留 3px 柱身和一道锈边）
	for cx in [204.0, 356.0, 508.0]:
		draw_rect(Rect2(cx, 194.0, 3.0, 44.0), IRON)
		draw_rect(Rect2(cx + 2.0, 198.0, 1.0, 34.0), RUST)
		draw_rect(Rect2(cx, 193.0, 3.0, 1.0), DARK)
	# 两条细链从上方垂到墙前
	for chain_x in [246.0, 442.0]:
		var y := 168.0
		var k := 0
		while y < 218.0:
			draw_rect(Rect2(chain_x + (1.0 if k % 2 == 0 else 0.0), y, 1.0, 3.0), Color(0.10, 0.085, 0.08, 0.6))
			y += 6.0
			k += 1
	# 一条很细的旧管道（2px，不与墙同色）
	draw_rect(Rect2(150.0, 229.0, 430.0, 2.0), Color(0.08, 0.065, 0.06, 0.45))
	draw_rect(Rect2(150.0, 229.0, 430.0, 1.0), RUST_L)
	for px in [214.0, 366.0, 520.0]:
		draw_rect(Rect2(px, 227.0, 2.0, 6.0), IRON)
