extends Control
## Chapter cards, boss name plates and the compact ability card. Fixed 640x360 composition.
## The opening itself is the real cemetery, not a drawn slide.
##
## 章节卡不只是标题：地平线上有一条剪影带（远山 + 钟楼/城墙的轮廓，按 id 取），
## 一粒余烬从剪影后面升起来 —— 「新的一章在脚下」不用字幕说。Boss 名号卡在副标题
## 下加一枚相数刻度，二阶段换刻度，玩家抬头就知道对手升级了。能力卡不压暗世界，
## 只报名那个新动词；三者共用同一张 640×360 画布。

const FONT := preload("res://assets/fonts/NotoSerifCJKsc-Regular.otf")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const BANNER_PATH := "res://assets/ui/unified/ui_boss_banner_hd.png"
const INK := Color("100e18")
const RUST := Color("975336")
const EMBER := Color("ffc174")
const PALE := Color("f5dfbd")
## 每章的远山剪影高度（0..1，相对 360）。没有条目就用默认一排。
const SKYLINE := {
	"chapter": [0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00],
}
## Boss 名号上的相数刻度（一 / 二）。空 = 一颗。
var phase_marks: int = 1

var shot := ""
var age := 0.0
var heading := ""
var subheading := ""
## Boss 名号卡上沿的一行白话（ChapterText.boss_intro，如「守 座 的 人」）。空 = 不画。
var kicker := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = DensityTextures.preferred_canvas_filter()


func _draw() -> void:
	if shot == "ability":
		draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(640, 360))
		_ability_card()
		return
	if shot != "chapter" and shot != "boss":
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / Vector2(640, 360))
	_card()


func _motes(falling: bool) -> void:
	for i in 52:
		var speed := 5.0 + float(i % 7) * 1.7
		var x := fposmod(float(i * 137) + age * (2 + i % 3), 660.0) - 10.0
		var y := fposmod(float(i * 79) + age * speed * (1 if falling else -1), 294.0) + 28.0
		var bright := (sin(age * 1.6 + i) + 1.0) * 0.5
		var tint := Color(0.8, 0.68, 0.62, 0.18 + bright * 0.25) if falling else Color(1.0, 0.53, 0.24, 0.15 + bright * 0.55)
		if falling:
			FxParticles.draw_ash(self, Vector2(x, y), age * 0.8 + float(i),
					Vector2(3.6, 2.5) if i % 9 == 0 else Vector2(2.4, 1.8), i, tint)
		else:
			FxParticles.draw_spark(self, Vector2(x, y), Vector2(0.25, -1.0),
					4.2 if i % 9 == 0 else 2.8, 1.4, tint)


func _card() -> void:
	var boss := shot == "boss"
	draw_rect(Rect2(0, 0, 640, 360), Color(0.035, 0.02, 0.04, 0.08 if boss else 0.52))
	if not boss:
		_skyline()
	# Boss 名号卡和章节卡一样**居中**：以前 Boss 版把中心放在 410/640 想给左上
	# 血槽让位，结果整块卡偏右、读起来像没对齐（用户反馈）。战斗是实时进行的，
	# 卡面在 y≈49–128 的顶部带，居中并不压住脚部、地面危险或攻击预警。
	var y := 82.0 if boss else 142.0
	var center_x := 320.0
	var banner_rect := Rect2(80.0, y - 48.0, 480.0, 96.0)
	var banner := GlassKit._tex(BANNER_PATH)
	if banner != null:
		draw_texture_rect(banner, banner_rect, false)
	else:
		draw_rect(banner_rect, INK)
		draw_rect(banner_rect, RUST, false, 1.0)
	if boss and kicker != "":
		# 卡面上沿的白话一行：名号是游戏的腔调，这一行告诉玩家「这位是谁」。
		_center_text(kicker, y - 19.0, 9,
				Color(EMBER.r, EMBER.g, EMBER.b, 0.90 * smoothstep(0.1, 0.7, age)), center_x)
	_center_text(subheading, y - 6.0, 10, UiKit.FORGED_ASH, center_x)
	_center_text(heading, y + 17.0, 21, PALE, center_x)
	if boss:
		_phase_marks(center_x, y + 23.0)
		_motes(false)


## 章节卡的地平线：一排低矮的山脊剪影，底部坐在卡面下缘之外，
## 只留一线起伏；一粒余芯从山脊后慢慢升上来。纯装饰，不接任何游戏状态。
func _skyline() -> void:
	var factor := smoothstep(0.0, 1.2, age)
	if factor <= 0.01:
		return
	var base_y := 360.0
	var ridge := PackedVector2Array([Vector2(0, base_y)])
	var steps := 48
	for i in range(steps + 1):
		var x := 640.0 * float(i) / float(steps)
		var h := (26.0 + sin(float(i) * 0.3) * 9.0 + sin(float(i) * 0.103 + 1.4) * 13.0) * factor
		h = maxf(4.0, h)
		ridge.append(Vector2(x, base_y - h))
	ridge.append(Vector2(640, base_y))
	draw_colored_polygon(ridge, Color(0.02, 0.012, 0.03, 0.9))
	# 余芯：沿一条竖线从山脊后浮起，到卡面高度就淡出去。
	var lift := fposmod(age * 26.0, 190.0)
	var ember_y := 360.0 - 10.0 - lift
	var ember_x := 320.0
	var ember_a := clampf(1.0 - lift / 190.0, 0.0, 1.0) * smoothstep(0.0, 0.8, age)
	if ember_a > 0.01:
		var pos := Vector2(ember_x, ember_y)
		FxParticles.draw_glow(self, pos, 8.5, Color(EMBER.r, EMBER.g, EMBER.b, 0.35 * ember_a))
		FxParticles.draw_spark(self, pos, Vector2(0.0, -1.0), 5.0, 2.0, Color(EMBER.r, EMBER.g, EMBER.b, 0.90 * ember_a))


## Boss 名号下的相数刻度：二阶段多刻一格。战斗逻辑自己判相，这里只读数。
func _phase_marks(center_x: float, y: float) -> void:
	var total := maxi(phase_marks, 1)
	var gap := 14.0
	var x0 := center_x - float(total - 1) * gap * 0.5
	for i in range(total):
		var x := x0 + float(i) * gap
		var lit := i < total
		var col := EMBER if lit else Color(0.4, 0.32, 0.3, 0.5)
		draw_rect(Rect2(x - 3.0, y + 6.0, 6.0, 2.0), col)


## 能力获得：一块紧凑的「新动词」铁牌，不压暗世界、不挡战斗，也不和 Boss 名号
## 抢位置（Boss 卡在 y=78 起，它贴在上方）。标题是能力名，副标题只说明「这是新动作」，
## 余烬从牌底往上走，替代一行解释字幕。
func _ability_card() -> void:
	var shown := smoothstep(0.0, 0.3, age)
	if shown <= 0.0:
		return
	var x := 176.0
	var y := 62.0
	var w := 288.0
	var h := 52.0
	draw_rect(Rect2(x, y, w, h), Color(0.04, 0.025, 0.05, 0.86 * shown))
	var extent := 108.0 * shown
	draw_line(Vector2(320.0 - extent, y), Vector2(320.0 + extent, y),
			Color(RUST.r, RUST.g, RUST.b, shown))
	draw_line(Vector2(320.0 - extent, y + h), Vector2(320.0 + extent, y + h),
			Color(RUST.r, RUST.g, RUST.b, 0.7 * shown))
	_center_text(subheading, y + 14.0, 9, Color(0.78, 0.58, 0.45, shown))
	_center_text(heading, y + 38.0, 20, Color(PALE.r, PALE.g, PALE.b, shown))
	for side in [-1, 1]:
		var p := Vector2(320.0 + side * (extent + 8.0), y + 26.0)
		draw_polygon(PackedVector2Array([p + Vector2(0, -3), p + Vector2(3, 0),
				p + Vector2(0, 3), p + Vector2(-3, 0)]),
				PackedColorArray([Color(EMBER.r, EMBER.g, EMBER.b, shown)]))
	# 少量余烬从牌底往上走；纯装饰，不创建节点。
	for i in 9:
		var ex := x + 22.0 + fposmod(float(i * 47) + age * 9.0, w - 44.0)
		var lift := fposmod(float(i * 23) + age * (8.0 + float(i % 4) * 2.0), h - 8.0)
		var ey := y + h - 5.0 - lift
		var a := (1.0 - lift / (h - 8.0)) * 0.4 * shown
		FxParticles.draw_spark(self, Vector2(ex, ey), Vector2(0.15, -1.0), 3.0, 1.3,
				Color(EMBER.r, EMBER.g, EMBER.b, a))


func _text(value: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string(FONT, pos + Vector2(1, 1), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
	draw_string(FONT, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center_text(value: String, y: float, font_size: int, color: Color, center_x: float = 320.0) -> void:
	var width := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(value, Vector2(center_x - width * 0.5, y), font_size, color)
