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


func _stride_phase(index: float) -> float:
	return _t * 3.6 + index * 1.15


func _lamp_sway(index: int) -> float:
	return sin(_t * 1.5 + float(index) * 1.3) * 1.2


func _draw() -> void:
	for i in _count:
		var gx := ghost_x(i)
		var gy := FLOOR_Y
		var ph := _stride_phase(float(i))
		var bob := sin(ph) * 0.65 - 0.35
		var lean := 1.4 + sin(ph * 0.5) * 0.45
		var sway := _lamp_sway(i) * 0.75
		var cloak_body := Color(0.075, 0.095, 0.135, 0.84)
		var cloak_fold := Color(0.14, 0.175, 0.23, 0.68)
		var moon_rim := Color(0.36, 0.46, 0.60, 0.55)
		var warm_rim := em(Color(0.92, 0.44, 0.16, 0.24 * clampf(heat, 0.15, 1.0)))
		# Tall, gaunt stooped gothic penitent wraith silhouette in tattered shroud (dark-fantasy proportions)
		var robe := PackedVector2Array([
			Vector2(gx + lean + 0.6, gy - 26.8 + bob),
			Vector2(gx + lean + 2.8, gy - 24.4 + bob),
			Vector2(gx + lean + 3.4, gy - 20.8 + bob),
			Vector2(gx + 4.4, gy - 16.5 + bob),
			Vector2(gx + 4.2 + sway * 0.12, gy - 7.5 + bob * 0.3),
			Vector2(gx + 3.8, gy - 0.8),
			Vector2(gx + 1.4, gy - 3.0),
			Vector2(gx - 0.8, gy - 0.6),
			Vector2(gx - 3.6, gy - 2.8),
			Vector2(gx - 5.2 - sway * 0.15, gy - 1.2),
			Vector2(gx - 4.4, gy - 10.5 + bob * 0.4),
			Vector2(gx - 3.6, gy - 18.8 + bob),
			Vector2(gx - 1.4 + lean * 0.4, gy - 24.0 + bob),
		])
		draw_colored_polygon(robe, cloak_body)
		# Draped vertical mantle folds & weathered shoulder capelet
		var cape := PackedVector2Array([
			Vector2(gx + lean * 0.5 - 1.6, gy - 22.8 + bob),
			Vector2(gx + lean + 2.6, gy - 22.0 + bob),
			Vector2(gx + 4.0, gy - 14.2 + bob),
			Vector2(gx + 0.4, gy - 12.6 + bob),
			Vector2(gx - 3.8, gy - 14.5 + bob),
		])
		draw_colored_polygon(cape, cloak_fold)
		# Crisp cool skylight rim along back of hood & hunched shoulders; subtle warm rim facing furnace
		draw_polyline(PackedVector2Array([
			Vector2(gx - 3.6, gy - 18.6 + bob),
			Vector2(gx - 1.4 + lean * 0.4, gy - 24.0 + bob),
			Vector2(gx + lean + 0.6, gy - 26.8 + bob),
			Vector2(gx + lean + 2.8, gy - 24.4 + bob),
		]), moon_rim, 0.75, true)
		draw_line(Vector2(gx + 3.8, gy - 16.0 + bob), Vector2(gx + 3.9, gy - 4.0), warm_rim, 0.8, true)
		# Deep shadowed hood recess + faint pinpoint spectral eye glow (subtle, never cartoonish)
		var hood_void := PackedVector2Array([
			Vector2(gx + lean + 0.2, gy - 23.8 + bob),
			Vector2(gx + lean + 2.5, gy - 22.2 + bob),
			Vector2(gx + lean + 1.8, gy - 19.8 + bob),
			Vector2(gx + lean - 0.8, gy - 20.2 + bob),
		])
		draw_colored_polygon(hood_void, Color(0.02, 0.025, 0.04, 0.94))
		FxParticles.draw_glow(self, Vector2(gx + lean + 1.0, gy - 21.6 + bob), 2.1,
				em(Color(EYES.r, EYES.g, EYES.b, 0.72)))
		# Thin gnarled staff / outstretched sleeve holding a small iron censer lantern
		var hand := Vector2(gx + 5.2, gy - 15.8 + bob)
		var lan := Vector2(gx + 6.0 + sway, gy - 9.8 + bob * 0.5)
		draw_line(Vector2(gx + 2.4, gy - 17.6 + bob), hand, cloak_fold, 1.1, true)
		draw_line(hand, lan + Vector2(0.0, -2.0), Color(0.28, 0.32, 0.40, 0.82), 0.65, true)
		var frame := PackedVector2Array([
			lan + Vector2(0.0, -2.1), lan + Vector2(1.5, -0.8), lan + Vector2(1.2, 2.2),
			lan + Vector2(0.0, 2.9), lan + Vector2(-1.2, 2.2), lan + Vector2(-1.5, -0.8),
		])
		draw_colored_polygon(frame, Color(0.08, 0.07, 0.08, 0.95))
		FxParticles.draw_glow(self, lan + Vector2(0.0, 0.5), 4.6, em(Color(LAMP.r, LAMP.g, LAMP.b, 0.82)))
		FxParticles.draw_glow(self, lan + Vector2(0.0, 0.5), 2.0, Color(1.0, 0.95, 0.78, 0.92))
		# Trailing tattered mist wisps dissolving off cloak hem
		for k in 2:
			var wph := fposmod(_t * 0.45 + float(i) * 0.37 + float(k) * 0.5, 1.0)
			var wx := gx - 2.5 - wph * 5.0 + sin(_t * 1.4 + float(k) * 2.1 + float(i)) * 1.2
			var wy := gy - 5.0 - float(k) * 9.0 - wph * 4.5
			FxParticles.draw_glow(self, Vector2(wx, wy), 5.5 + wph * 4.0,
					Color(0.45, 0.60, 0.78, 0.16 * (1.0 - wph)))


func _draw_overlay() -> void:
	var lamp := clampf(0.42 + heat * 0.38, 0.0, 0.85)
	for i in _count:
		var gx := ghost_x(i)
		var ph := _stride_phase(float(i))
		var bob := sin(ph) * 0.65 - 0.35
		var sway := _lamp_sway(i) * 0.75
		var flick := 0.86 + 0.14 * sin(_t * 21.0 + float(i) * 1.7)
		var at := Vector2(gx + 6.0 + sway, FLOOR_Y - 9.3 + bob * 0.5)
		_glow_at(at, 26.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.42 * lamp * flick))
		_glow_at(at, 10.0, Color(1.0, 0.90, 0.62, 0.44 * lamp * flick))


# --- 测试 / 工具用 ------------------------------------------------------------

func walked() -> float:
	return _walk
