extends "res://scripts/ui/title_prop.gd"
## 亡魂巡行：对岸那条细栈桥上，几个提着灯的小剪影慢慢往炉口方向走——被炉约烧过名字的人，
## 魂还在照着旧例排队。走到右侧炉房后面就看不见了，再从左侧机房后面绕出来。
##
## 一个节点画全部亡魂（披风剪影 + 幽光的眼），一个 Glow 节点画全部提灯的暖光点
## （加色精灵，不加 PointLight2D）。数量由存档变体给（TitleWorld.prop_plan）：
## 旅程越深越多，守炉结局最多（魂还困着），还火 / 熄火结局一个也没有。

const MAX_GHOSTS := 3
## 脚线：亡魂站在对岸细栈桥的桥面上；必须等于 title_world.gd 的 FAR_DECK_Y（否则悬空）。
const FLOOR_Y := 230.0
const X_LEFT := 120.0
const X_RIGHT := 560.0
## 走路速度（像素/秒）：慢到几乎看不出在动，盯一会儿才发现位置变了。
const SPEED := 7.0
const CLOAK := Color("#1B2230")
const CLOAK_RIM := Color("#3A4660")
const EYES := Color(0.62, 0.84, 1.0)
const LAMP := Color(1.0, 0.72, 0.35)

var _count := 0
var _walk := 0.0


func set_count(n: int) -> void:
	_count = clampi(n, 0, MAX_GHOSTS)


func count() -> int:
	return _count


## 一圈的长度（亡魂从左绕到右再回到左）。
static func loop_length() -> float:
	return X_RIGHT - X_LEFT


func ghost_x(index: int) -> float:
	var length := loop_length()
	return X_LEFT + fposmod(_walk + float(index) * length / float(MAX_GHOSTS), length)


func speed() -> float:
	return SPEED * clampf(heat, 0.35, 1.0)


func _step(dt: float) -> void:
	if _count > 0:
		_walk += speed() * dt


## 第 index 个亡魂这一刻的步态（0 / 1），抬脚时身子跟着抬 1px。
func _stride(index: int) -> int:
	return int(_t * 1.8 + float(index) * 0.7) % 2


func _lamp_sway(index: int) -> float:
	return sin(_t * 1.5 + float(index) * 1.3) * 0.9


func _draw() -> void:
	for i in _count:
		var gx := roundf(ghost_x(i))
		var gy := FLOOR_Y
		var stride := _stride(i)
		var bob := -float(stride)
		var sway := roundf(_lamp_sway(i))
		# 兜帽：尖顶 + 斜肩，帽檐压出阴影
		draw_rect(Rect2(gx - 3.0, gy - 27.0 + bob, 6.0, 2.0), CLOAK)
		draw_rect(Rect2(gx - 4.0, gy - 25.0 + bob, 8.0, 5.0), CLOAK)
		draw_rect(Rect2(gx - 4.0, gy - 25.0 + bob, 8.0, 1.0), CLOAK_RIM)
		draw_rect(Rect2(gx - 5.0, gy - 21.0 + bob, 10.0, 1.0), CLOAK_RIM)
		# 肩与袍身：上宽下窄，右侧留一道朝月的冷边
		draw_rect(Rect2(gx - 6.0, gy - 20.0 + bob, 12.0, 5.0), CLOAK)
		draw_rect(Rect2(gx - 5.0, gy - 15.0 + bob, 10.0, 9.0), CLOAK)
		draw_rect(Rect2(gx - 5.0, gy - 20.0 + bob, 1.0, 13.0), CLOAK_RIM)
		draw_rect(Rect2(gx + 4.0, gy - 20.0 + bob, 1.0, 14.0), Color(CLOAK_RIM.r * 1.3, CLOAK_RIM.g * 1.3, CLOAK_RIM.b * 1.3))
		# 袍摆：撕开的缺口（三步错落），不是一块平底
		draw_rect(Rect2(gx - 6.0, gy - 6.0 + bob, 12.0, 2.0), CLOAK)
		draw_rect(Rect2(gx - 6.0, gy - 4.0, 3.0, 2.0), CLOAK)
		draw_rect(Rect2(gx - 1.0, gy - 4.0, 4.0, 2.0), CLOAK)
		draw_rect(Rect2(gx + 4.0, gy - 3.0, 2.0, 1.0), CLOAK)
		# 兜帽深处：两点幽光 + 帽内阴影
		draw_rect(Rect2(gx - 3.0, gy - 23.0 + bob, 6.0, 3.0), Color(0.05, 0.07, 0.11))
		draw_rect(Rect2(gx - 1.0, gy - 22.0 + bob, 1.0, 2.0), em(EYES))
		draw_rect(Rect2(gx + 2.0, gy - 22.0 + bob, 1.0, 2.0), em(EYES))
		# 脚：两步轮换
		if stride == 0:
			draw_rect(Rect2(gx - 4.0, gy - 2.0, 3.0, 2.0), CLOAK)
			draw_rect(Rect2(gx + 2.0, gy - 2.0, 3.0, 2.0), CLOAK)
		else:
			draw_rect(Rect2(gx - 3.0, gy - 2.0, 3.0, 2.0), CLOAK)
			draw_rect(Rect2(gx + 3.0, gy - 2.0, 3.0, 2.0), CLOAK)
		# 提灯：手臂 + 短链 + 灯笼（会轻轻摆）
		draw_rect(Rect2(gx + 4.0, gy - 19.0 + bob, 3.0, 1.0), CLOAK_RIM)
		draw_rect(Rect2(gx + 6.0, gy - 18.0 + bob, 1.0, 8.0), CLOAK_RIM)
		var lx := gx + 5.0 + sway
		var ly := gy - 10.0 + bob
		draw_rect(Rect2(lx + 1.0, ly, 1.0, 1.0), CLOAK_RIM)
		draw_rect(Rect2(lx, ly + 1.0, 4.0, 1.0), CLOAK_RIM)
		draw_rect(Rect2(lx, ly + 2.0, 4.0, 4.0), em(LAMP))
		draw_rect(Rect2(lx + 1.0, ly + 3.0, 2.0, 2.0), Color(1.0, 0.93, 0.68))
		draw_rect(Rect2(lx, ly + 6.0, 4.0, 1.0), CLOAK_RIM)
		# 帽顶一缕魂丝：随风轻摆、往上淡出
		for k in 2:
			var ph := fposmod(_t * 0.6 + float(i) * 0.37 + float(k) * 0.5, 1.0)
			var wx := gx + sin(_t * 1.1 + float(k) * 2.0) * 1.5
			var wy := gy - 29.0 + bob - ph * 6.0
			draw_rect(Rect2(roundf(wx), roundf(wy), 1.0, 1.0),
					Color(0.55, 0.7, 0.85, 0.45 * (1.0 - ph)))


func _draw_overlay() -> void:
	var lamp := clampf(0.55 + heat * 0.45, 0.0, 1.0)
	for i in _count:
		var gx := roundf(ghost_x(i))
		var bob := -float(_stride(i))
		var sway := roundf(_lamp_sway(i))
		var flick := 0.82 + 0.18 * sin(floorf(_t * 10.0) * 2.3 + float(i) * 1.7)
		var at := Vector2(gx + 7.0 + sway, FLOOR_Y - 7.0 + bob)
		_glow_at(at, 52.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.66 * lamp * flick))
		_glow_at(at, 16.0, Color(1.0, 0.9, 0.6, 0.55 * lamp * flick))
		_glow_rect(Rect2(at.x - 1.0, at.y - 1.0, 4.0, 4.0), Color(1.0, 0.92, 0.65, 0.85 * lamp))


# --- 测试 / 工具用 ------------------------------------------------------------

func walked() -> float:
	return _walk
