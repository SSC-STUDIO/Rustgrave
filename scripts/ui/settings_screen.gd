class_name SettingsScreen
extends CanvasLayer
## 设置界面：声音 / 画面 / 键位 / 辅助四根布书签，所有条目写在右页。
##
## 一切走 Settings 自动加载：音量、震屏与闪光强度、键位改动立刻生效并落盘，
## 不在这里重复实现总线或键位逻辑。滑条拖动期间只改内存，松手 / 停手 SAVE_DELAY 秒后
## 才写一次文件（Settings.set_* 的 persist 参数），关闭界面时一定冲刷。
##
## 操作：
##   · 键鼠 / 手柄 / 触屏全部走 Godot 原生焦点：↑↓ 换行，←→ 调滑条（在标签行上换页），
##     Enter / 点击确认，Esc 返回；悬停即选中。所有可点元素 ≥ UiKit.TOUCH_MIN (52) 高。
##   · 改键：选中一行 → "按下新按键…"，下一个键盘键或手柄按键就是新键；Esc 取消；
##     与别的动作冲突会互换并提示；Esc / 回车保留。PageUp / PageDown（手柄肩键）换页。
##   · 从暂停菜单打开时不会取消暂停：本层只管自己的显示，树的暂停状态不碰。

signal closed

const Modal := preload("res://scripts/ui/ui_modal.gd")
const Plate := preload("res://scripts/ui/menu_plate.gd")
const ObjectKit := preload("res://scripts/ui/ui_object.gd")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")

const TAB_AUDIO := 0
const TAB_DISPLAY := 1
const TAB_KEYS := 2
const TAB_ASSIST := 3
const TAB_TITLES: Array[String] = ["声 音", "画 面", "键 位", "辅 助"]
## 每页一句说明，写在外壳的底部提示带上（不再是页内脚注，页内只留仪表行）。
const TAB_HINTS: Array[String] = [
	"拖动滑杆或按 ← → 调节音量，松手后自动保存。",
	"震屏和闪光强度同时影响战斗与过场。",
	"按回车，再按键盘或手柄上的新键。冲突时自动互换。",
	"调低受伤倍率与毒素速率，或延长弹反窗口，可降低难度。",
]
const TAB_HINTS_EN: Array[String] = [
	"Volume changes apply immediately and save automatically.",
	"Shake and flash settings apply to combat and cinematics.",
	"Press Enter, then a key or pad button. Conflicts swap.",
	"Lower incoming damage or toxin, or raise the parry window.",
]

const STEP := 5.0
const SAVE_DELAY := 0.5
const NOTICE_HOLD := 4.0
const ROW_WIDTH := 384.0
## 右页一列，超出页高时只滚动该页，保留左侧说明与顶部书签。
const KEY_COLUMN_WIDTH := ROW_WIDTH
const BOOK_ROW_HEIGHT := 64.0
const TICK_INTERVAL := 0.045
const CONTROL_ROOM_DOCK_POS := Vector2(486.0, 50.0)
const CONTROL_ROOM_DOCK_SIZE := Vector2(784.0, 650.0)

static var _cr_boxes: Dictionary = {}

static func _cr_tex(tex_name: String) -> Texture2D:
	var path := "res://assets/ui/" + tex_name
	var tex := GlassKit._tex(path)
	if tex == null:
		tex = DensityTextures.load_texture(path)
	return tex

static func _cr_box(tex_name: String, margin: float, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var key := "%s:%.1f:%s" % [tex_name, margin, modulate.to_html()]
	if _cr_boxes.has(key):
		return _cr_boxes[key] as StyleBoxTexture
	var sb := StyleBoxTexture.new()
	sb.texture = _cr_tex(tex_name)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.modulate_color = modulate
	_cr_boxes[key] = sb
	return sb

static func _draw_cr_plate(canvas: CanvasItem, tex_name: String, rect: Rect2, margin: float, modulate: Color = Color.WHITE) -> void:
	if rect.size.x <= 1.0 or rect.size.y <= 1.0:
		return
	var sb := _cr_box(tex_name, margin, modulate)
	if sb.texture != null:
		canvas.draw_style_box(sb, rect)
	else:
		canvas.draw_rect(rect, Color("#1A1416"))

static func _draw_glow_orb(canvas: CanvasItem, center: Vector2, glow_radius: float, bead_radius: float, col: Color, intensity: float = 0.45) -> void:
	var glow := FxParticles.soft_glow()
	if glow != null and intensity > 0.01:
		canvas.draw_texture_rect(
			glow,
			Rect2(center - Vector2(glow_radius, glow_radius), Vector2(glow_radius * 2.0, glow_radius * 2.0)),
			false,
			Color(col.r, col.g, col.b, intensity)
		)
	canvas.draw_circle(center, bead_radius + 1.5, Color("#0E0A0B"))
	canvas.draw_circle(center, bead_radius, col)
	canvas.draw_circle(center + Vector2(-bead_radius * 0.32, -bead_radius * 0.32), maxf(1.2, bead_radius * 0.34), Color(1.0, 0.96, 0.88, 0.72))

const BUS_NAMES := {
	&"Master": "主音量",
	&"Music": "音乐",
	&"Sfx": "音效",
	&"Ambience": "氛围",
}

## 数值读数框：4x HD 烟熏玻璃与古董铜框辉光管读数窗；
## 布尔开关则绘成双位立体胶木机械拨块。
class ReadoutCell:
	extends Control

	## 开状态的舱描一道余烬边（布尔开关用；数值舱保持锈色）。
	var lit := false:
		set(value):
			lit = value
			queue_redraw()
	var stamped := false

	func _init() -> void:
		custom_minimum_size = Vector2(88.0, 32.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if stamped:
			# 4x HD 机械拨块槽（左：开 / 右：关）
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(0.0, 1.0, w, h - 2.0), 6.0)
			var font := get_theme_font("font", "Label")
			var half_w := (w - 8.0) * 0.5
			for i in 2:
				var active := lit if i == 0 else not lit
				var bx := 3.0 + float(i) * (half_w + 2.0)
				var box := Rect2(bx, 3.0, half_w, h - 6.0)
				if active:
					var cap_tex := "cr_keycap_lit.png" if i == 0 else "cr_keycap.png"
					var cap_tint := Color.WHITE if i == 0 else Color(0.86, 0.85, 0.88)
					SettingsScreen._draw_cr_plate(self, cap_tex, box, 6.0, cap_tint)
					var pip_col := Color("#74EE74") if i == 0 else Color("#C25A3C")
					SettingsScreen._draw_glow_orb(self, Vector2(box.position.x + 8.5, h * 0.5), 9.0, 2.2, pip_col, 0.42 if i == 0 else 0.22)
				else:
					draw_rect(box.grow(-1.0), Color(0.06, 0.05, 0.05, 0.35))
				var txt_col := (Color("#FFE296") if i == 0 else Color("#DDD0BE")) if active else Color(0.55, 0.48, 0.42, 0.52)
				if font != null:
					draw_string(font, Vector2(box.position.x + 12.0, h * 0.5 + 5.0),
							"开" if i == 0 else "关", HORIZONTAL_ALIGNMENT_CENTER, maxf(14.0, box.size.x - 14.0), 14, txt_col)
			return
		# 4x HD 烟熏玻璃辉光管读数窗
		SettingsScreen._draw_cr_plate(self, "cr_nixie_well.png", Rect2(0.0, 1.0, w, h - 2.0), 6.0)
		for gx in range(8, int(w) - 7, 8):
			draw_line(Vector2(float(gx), 4.0), Vector2(float(gx), h - 4.0), Color(0.62, 0.36, 0.16, 0.10), 1.0)
		draw_line(Vector2(5.0, 4.0), Vector2(w - 5.0, 4.0), Color(1.0, 0.86, 0.62, 0.16), 1.0)
		if lit:
			var glow := FxParticles.soft_glow()
			if glow != null:
				draw_texture_rect(glow, Rect2(4.0, 2.0, w - 8.0, h - 4.0), false, Color(1.0, 0.56, 0.18, 0.26))
			draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color(0.95, 0.54, 0.18, 0.35), false, 1.0)


## 顶部四枚 4x HD 胶木与黄铜闸刀断路器盖板（挂在 TabButton 内，不改动原有 StyleBoxTexture 契约）。
class BreakerSwitchCap:
	extends Control

	var tab_index := 0
	var title_text := ""
	var active := false

	func _init(idx: int, title: String) -> void:
		tab_index = idx
		title_text = title
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var shell_rect := Rect2(2.0, 3.0, w - 4.0, h - 5.0)
		SettingsScreen._draw_cr_plate(self, "cr_breaker_active.png" if active else "cr_breaker_idle.png", shell_rect, 10.0)
		# 顶部机械压柄与细密防滑刻槽
		var handle_y := 11.0 if active else 9.0
		var handle_r := Rect2(16.0, handle_y, w - 32.0, 14.0)
		SettingsScreen._draw_cr_plate(self, "cr_keycap_lit.png" if active else "cr_keycap.png", handle_r, 5.0)
		for gx in range(22, int(w) - 22, 6):
			draw_line(Vector2(float(gx), handle_y + 3.0), Vector2(float(gx), handle_y + 11.0), Color(0.06, 0.05, 0.05, 0.72), 1.2)
		# 左右圆形电源指示 jewel
		var l_col := Color("#74F076") if active else Color("#4C201A")
		SettingsScreen._draw_glow_orb(self, Vector2(10.5, handle_y + 7.0), 8.0, 2.2, l_col, 0.55 if active else 0.0)
		if active:
			SettingsScreen._draw_glow_orb(self, Vector2(w - 10.5, handle_y + 7.0), 8.0, 2.2, Color("#FFB43E"), 0.55)
		# 烟熏蚀刻铭牌窗
		var plate := Rect2(9.0, 29.0, w - 18.0, 38.0)
		SettingsScreen._draw_cr_plate(self, "cr_nixie_well.png", plate, 6.0,
				Color(1.0, 0.96, 0.90) if active else Color(0.84, 0.80, 0.80))
		var font := get_theme_font("font", "Label")
		if font != null:
			var code := "CH-0%d" % (tab_index + 1)
			draw_string(font, Vector2(0.0, 41.0), code, HORIZONTAL_ALIGNMENT_CENTER, w, 10,
					Color("#EAA852") if active else Color("#8C7458"))
			draw_string(font, Vector2(0.0, 61.0), title_text, HORIZONTAL_ALIGNMENT_CENTER, w, 19,
					Color("#FFEBC2") if active else Color("#BCA88E"))


## 古董 CRT 显像管内的分段荧光电平条。
class CRTMeterBar:
	extends Control

	var ratio := 1.0:
		set(value):
			ratio = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(72.0, 12.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#050B07"))
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#2B623B", 0.55), false, 1.0)
		var glow := FxParticles.soft_glow()
		var segs := 10
		var gap := 2.0
		var inner_w := w - 6.0
		var seg_w := maxf(2.0, (inner_w - gap * float(segs - 1)) / float(segs))
		var lit_count := int(round(ratio * float(segs)))
		for i in segs:
			var sx := 3.0 + float(i) * (seg_w + gap)
			var sr := Rect2(sx, 2.0, seg_w, h - 4.0)
			if i < lit_count:
				var col := Color("#5CE66A") if i < 7 else (Color("#F2B23C") if i < 9 else Color("#FF682C"))
				if glow != null:
					draw_texture_rect(glow, sr.grow(2.5), false, Color(col.r, col.g, col.b, 0.28))
				draw_rect(sr, col)
			else:
				draw_rect(sr, Color(0.12, 0.28, 0.16, 0.34))


## 左舱下层：4x HD 实体立体胶木机械键帽（旁侧操作说明 8 键与底部空格压杆）。
class TactileKeySwitch:
	extends Control

	var is_spacebar := false

	func _init(spacebar: bool = false) -> void:
		is_spacebar = spacebar
		show_behind_parent = true
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var btn := get_parent() as Button
		var hot := btn != null and (btn.is_hovered() or btn.button_pressed or btn.has_focus())
		if is_spacebar:
			# 底部宽体机械空格压杆 + 左右钢制平衡卡扣
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(0.0, 0.0, 12.0, h), 4.0)
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(w - 12.0, 0.0, 12.0, h), 4.0)
			var bar := Rect2(10.0, 0.0, w - 20.0, h)
			SettingsScreen._draw_cr_plate(self, "cr_keycap_lit.png" if hot else "cr_keycap.png", bar, 6.0)
			draw_line(Vector2(bar.position.x + 12.0, 4.0), Vector2(bar.end.x - 12.0, 4.0),
					Color("#F2B85E", 0.55 if hot else 0.30), 1.5)
			for rx in [17.5, w - 17.5]:
				draw_circle(Vector2(rx, h * 0.5), 2.0, Color("#C49448"))
			return
		# 4x HD 凹面机械键帽 + 左侧圆形状态珠
		SettingsScreen._draw_cr_plate(self, "cr_keycap_lit.png" if hot else "cr_keycap.png", Rect2(0.0, 0.0, w, h), 6.0)
		var bead_col := Color("#FFB644") if hot else Color("#8A5428")
		SettingsScreen._draw_glow_orb(self, Vector2(7.0, h * 0.5), 7.0, 1.8, bead_col, 0.45 if hot else 0.08)


## 右舱机架行模块：4x HD 拉丝暗钢 19 英寸机架面板 + 左侧做旧黄铜冲压铭牌（衬托深墨字）。
class RackRowPlate:
	extends Control

	var name_width := 104.0
	var has_slider := false
	var focused := false:
		set(value):
			focused = value
			queue_redraw()

	func _init(n_width: float, is_slider: bool = false) -> void:
		name_width = n_width
		has_slider = is_slider
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rack := Rect2(1.0, 2.0, w - 2.0, h - 4.0)
		SettingsScreen._draw_cr_plate(self, "cr_rack_unit_lit.png" if focused else "cr_rack_unit.png", rack, 10.0)
		if focused:
			# A continuous brass lip remains legible with either set of rack textures.
			draw_rect(rack.grow(-2.0), Color("#F4AD52", 0.78), false, 1.0)
			SettingsScreen._draw_glow_orb(self, Vector2(8.0, h * 0.5), 16.0, 2.5, Color("#FFC45E"))
		# 左侧冲压黄铜铭牌（与 _row_accent 左灯口留足间距，Name 文本向内缩进 10px 防碰铆钉与边框）
		var plate := Rect2(14.0, 9.0, name_width + 18.0, h - 18.0)
		SettingsScreen._draw_cr_plate(self, "cr_brass_plaque.png", plate, 7.0,
				Color(1.06, 1.03, 0.98) if focused else Color.WHITE)
		# 推子金属导轨槽 / 或开关行黄铜导通走线
		if has_slider:
			var slot_x := plate.end.x + 8.0
			var slot_w := maxf(48.0, w - slot_x - 104.0)
			var slot := Rect2(slot_x, h * 0.5 - 8.0, slot_w, 16.0)
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", slot, 4.0)
			draw_line(Vector2(slot.position.x + 6.0, h * 0.5), Vector2(slot.end.x - 6.0, h * 0.5), Color("#070506"), 3.5)
		else:
			var trace_x0 := plate.end.x + 12.0
			var trace_x1 := w - 108.0
			if trace_x1 - trace_x0 > 24.0:
				var cy := h * 0.5
				draw_line(Vector2(trace_x0, cy), Vector2(trace_x1, cy),
						Color(0.58, 0.42, 0.24, 0.45 if focused else 0.22), 1.5)
				for tx in [trace_x0 + 2.0, trace_x1 - 2.0]:
					draw_circle(Vector2(tx, cy), 2.5, Color("#8E6438"))


## 古董电脑终端与实体按键控制室主机箱（Node2D 挂在 Card 下、Content 之前，不改变容器最小尺寸）。
class ControlRoomChassis:
	extends Node2D

	var host_card: Control
	var active_tab := 0
	var active_scroll: ScrollContainer
	var docked := false
	var _t := 0.0

	func _init() -> void:
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _card_local_rect(node_name: String) -> Rect2:
		if host_card == null or not is_instance_valid(host_card):
			return Rect2()
		var n := host_card.find_child(node_name, true, false) as Control
		if n == null or not n.visible:
			return Rect2()
		var pos := host_card.get_global_transform().affine_inverse() * n.global_position
		return Rect2(pos, n.size)

	func _draw() -> void:
		var s := host_card.size if host_card != null else Vector2(960.0, 560.0)
		var w := s.x
		var h := s.y
		var mid_x := w * 0.445 if docked else w * 0.5
		# 1. 4x HD 重型铸铁与做旧铜边主机壳
		SettingsScreen._draw_cr_plate(self, "cr_chassis.png", Rect2(0.0, 0.0, w, h), 14.0)
		# 底部铸铁斜百叶通风裙座（替代旧平铺黄黑方块）
		var skirt_y := h - 13.0
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(14.0, skirt_y, w - 28.0, 8.0), 4.0)
		for sx in range(22, int(w) - 34, 18):
			var slat := PackedVector2Array([
				Vector2(float(sx), skirt_y + 1.5),
				Vector2(float(sx) + 8.0, skirt_y + 1.5),
				Vector2(float(sx) + 5.0, skirt_y + 6.5),
				Vector2(float(sx) - 3.0, skirt_y + 6.5),
			])
			draw_colored_polygon(slat, Color(0.56, 0.40, 0.22, 0.52))

		# 2. 左舱：古董 CRT 显像管终端 + 机械按键操典盘
		var left_bay := Rect2(16.0, 16.0, mid_x - 30.0, h - 32.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", left_bay, 10.0)
		var bay_inner_x := left_bay.position.x + 6.0
		var bay_inner_w := left_bay.size.x - 12.0

		# 2a. 左上：4x HD 做旧冲压黄铜终端铭牌舱（根据 Content/Header 实际包络，消除 "设置" 压底）
		var hdr_r := _card_local_rect("Header")
		var plaque_top := 22.0
		var plaque_bot := 96.0
		if hdr_r.size.y > 10.0:
			plaque_top = minf(22.0, hdr_r.position.y - 4.0)
			plaque_bot = maxf(94.0, hdr_r.end.y + 4.0)
		var head_frame := Rect2(bay_inner_x, plaque_top - 3.0, bay_inner_w, plaque_bot - plaque_top + 6.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", head_frame, 6.0)
		var brass_plaque := Rect2(bay_inner_x + 3.0, plaque_top, bay_inner_w - 6.0, plaque_bot - plaque_top)
		SettingsScreen._draw_cr_plate(self, "cr_brass_plaque.png", brass_plaque, 10.0)
		# 右上角红宝石真空电源灯（带柔和放射晕光）
		var pilot_center := Vector2(brass_plaque.end.x - 24.0, brass_plaque.position.y + 21.0)
		var lamp_hot := int(floor(_t * 2.0)) % 2 == 0
		var pilot_col := Color("#FF6C24") if lamp_hot else Color("#D8481E")
		draw_circle(pilot_center, 10.5, Color("#281A12"))
		draw_circle(pilot_center, 9.0, Color("#7A5630"), false, 1.0)
		SettingsScreen._draw_glow_orb(self, pilot_center, 18.0, 6.0, pilot_col, 0.52 if lamp_hot else 0.34)
		var font := host_card.get_theme_font(&"font", &"Label") if host_card != null else ThemeDB.fallback_font
		if font == null:
			font = ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(brass_plaque.end.x - 102.0, brass_plaque.position.y + 52.0),
					"RG-1884-CRT", HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, Color("#3E2610"))

		# 2b. 古董胡桃木显像管监视器 (CRT Monitor)
		var crt_top := head_frame.end.y + 6.0
		var fhdr_r := _card_local_rect("FolioHeader")
		var mtr_r := _card_local_rect("ControlRoomMeters")
		var glass_top := crt_top + 6.0
		var glass_bot := maxf(glass_top + 96.0, mtr_r.end.y + 6.0 if mtr_r.size.y > 4.0 else glass_top + 96.0)
		var crt_housing := Rect2(bay_inner_x, crt_top, bay_inner_w, (glass_bot - glass_top) + 34.0)
		SettingsScreen._draw_cr_plate(self, "cr_crt_frame.png", crt_housing, 14.0)
		var crt_glass := Rect2(crt_housing.position.x + 7.0, glass_top, crt_housing.size.x - 14.0, glass_bot - glass_top)
		# CRT 荧光幽光底层
		var crt_glow := FxParticles.soft_glow()
		if crt_glow != null:
			draw_texture_rect(crt_glow, crt_glass.grow(-2.0), false, Color(0.16, 0.56, 0.28, 0.16))
		# 坐标刻度网格
		for gx in range(int(crt_glass.position.x) + 28, int(crt_glass.end.x) - 10, 32):
			draw_line(Vector2(float(gx), crt_glass.position.y + 4.0), Vector2(float(gx), crt_glass.end.y - 4.0), Color(0.24, 0.72, 0.38, 0.09), 1.0)
		for gy in range(int(crt_glass.position.y) + 14, int(crt_glass.end.y) - 6, 18):
			draw_line(Vector2(crt_glass.position.x + 4.0, float(gy)), Vector2(crt_glass.end.x - 4.0, float(gy)), Color(0.24, 0.72, 0.38, 0.09), 1.0)
		# 右上角实时示波器窗（精准避让 FolioHeader 左侧双行标题）
		var osc_w := minf(90.0, maxf(68.0, crt_glass.size.x * 0.29))
		var osc := Rect2(crt_glass.end.x - osc_w - 6.0, crt_glass.position.y + 5.0, osc_w, 28.0)
		if fhdr_r.size.y > 4.0:
			osc.position.y = fhdr_r.position.y + 2.0
		draw_rect(osc, Color("#040C07", 0.92))
		draw_rect(osc, Color("#3CA858", 0.50), false, 1.0)
		var wave_pts := PackedVector2Array()
		for ix in range(0, int(osc.size.x) - 4, 2):
			var u := float(ix) / maxf(1.0, osc.size.x - 6.0)
			var wave := sin(_t * 5.8 + u * TAU * 2.4) * 6.5 + cos(_t * 10.5 - u * TAU * 3.8) * 2.8
			wave_pts.append(Vector2(osc.position.x + 3.0 + float(ix), osc.position.y + osc.size.y * 0.5 + wave))
		if wave_pts.size() >= 2:
			draw_polyline(wave_pts, Color(0.28, 0.90, 0.42, 0.28), 3.6, true)
			draw_polyline(wave_pts, Color("#76F282", 0.94), 1.4, true)
		# 扫描刷新带与柔和斜向玻璃反光
		var sweep_y := crt_glass.position.y + fmod(_t * 32.0, maxf(8.0, crt_glass.size.y))
		draw_rect(Rect2(crt_glass.position.x + 3.0, sweep_y, crt_glass.size.x - 6.0, 3.0), Color(0.45, 0.95, 0.58, 0.07))
		for sy in range(int(crt_glass.position.y) + 2, int(crt_glass.end.y) - 2, 2):
			draw_line(Vector2(crt_glass.position.x + 2.0, float(sy)), Vector2(crt_glass.end.x - 2.0, float(sy)), Color(0.0, 0.0, 0.0, 0.16), 1.0)
		var gleam := PackedVector2Array([
			crt_glass.position + Vector2(6.0, 4.0),
			crt_glass.position + Vector2(56.0, 4.0),
			crt_glass.position + Vector2(18.0, 26.0),
			crt_glass.position + Vector2(6.0, 26.0),
		])
		draw_colored_polygon(gleam, Color(0.75, 1.0, 0.85, 0.06))
		draw_rect(crt_glass, Color("#3B6C4A", 0.72), false, 1.0)

		# CRT 下沿物理调节旋钮与 5.25" 软盘驱动器（保证落在 crt_glass 下方，绝不顶出屏幕边框）
		var ctrl_y := crt_glass.end.y + 4.0
		SettingsScreen._draw_glow_orb(self, Vector2(crt_glass.position.x + 8.0, ctrl_y + 9.0), 8.0, 2.5, Color("#6DF070"), 0.45)
		for ki in 3:
			var center := Vector2(crt_glass.position.x + 34.0 + float(ki) * 24.0, ctrl_y + 9.0)
			draw_circle(center + Vector2(0.0, 1.5), 6.5, Color("#0A0808"))
			draw_circle(center, 6.2, Color("#6C5030"))
			draw_circle(center, 4.4, Color("#A47C4A"))
			var ang := -0.8 + float(ki) * 0.7 + sin(_t * 0.9 + float(ki)) * 0.08
			draw_line(center, center + Vector2(cos(ang), sin(ang)) * 4.2, Color("#FFE6B4"), 1.3)
		var drive_x := crt_glass.position.x + 104.0
		var drive_w := clampf(crt_glass.end.x - drive_x - 20.0, 72.0, 146.0)
		var drive := Rect2(drive_x, ctrl_y + 1.5, drive_w, 15.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", drive, 4.0)
		draw_rect(Rect2(drive.position.x + 8.0, drive.position.y + 6.0, maxf(24.0, drive.size.x - 36.0), 3.0), Color("#050404"))
		SettingsScreen._draw_cr_plate(self, "cr_brass_plaque.png", Rect2(drive.position.x + maxf(16.0, drive.size.x * 0.40), drive.position.y + 4.0, 14.0, 7.0), 3.0)
		SettingsScreen._draw_glow_orb(self, Vector2(drive.end.x - 10.0, ctrl_y + 9.0), 7.0, 2.0,
				Color("#FF922C") if int(floor(_t * 1.4)) % 3 == 0 else Color("#5C2D18"), 0.42)

		# 定位底部 Content/Footer 真实区域（兼容 560..650 任意卡高）
		var foot_top := h - 72.0
		var foot_h := 40.0
		var foot_node := host_card.get_node_or_null("Content/Footer") as Control if host_card != null else null
		if foot_node != null and foot_node.visible:
			var frel := host_card.get_global_transform().affine_inverse() * foot_node.global_position
			foot_top = frel.y
			foot_h = maxf(34.0, foot_node.size.y)
		var tray_top := clampf(foot_top - 6.0, 320.0, h - 62.0)
		var tray_h := clampf(foot_h + 12.0, 46.0, h - 20.0 - tray_top)

		# 2c. 左中：4x HD 拉丝钢板机械按键盘（严格包裹 SideManualHeader 与 SideControlsManual，防止 "点按改键" 溢出）
		var man_head_r := _card_local_rect("SideManualHeader")
		var man_grid_r := _card_local_rect("SideControlsManual")
		var deck_top := man_head_r.position.y - 5.0 if man_head_r.size.y > 4.0 else crt_housing.end.y + 6.0
		var deck_bot := man_grid_r.end.y + 5.0 if man_grid_r.size.y > 8.0 else minf(tray_top - 96.0, deck_top + 138.0)
		var key_deck := Rect2(bay_inner_x, deck_top, bay_inner_w, maxf(110.0, deck_bot - deck_top))
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", key_deck, 8.0)
		var strip_y := man_head_r.position.y - 1.0 if man_head_r.size.y > 4.0 else key_deck.position.y + 4.0
		var strip_h := maxf(20.0, man_head_r.size.y + 2.0) if man_head_r.size.y > 4.0 else 21.0
		var manual_strip := Rect2(key_deck.position.x + 4.0, strip_y, key_deck.size.x - 8.0, strip_h)
		# 深铁拉丝条底板使顶部淡琥珀文字对比清晰，且左右裕度充足不撞边
		SettingsScreen._draw_cr_plate(self, "cr_rack_unit.png", manual_strip, 6.0)

		# 2c-2. 控制室活景观察窗外框（精确包裹 ControlRoomDiorama）
		var dio_r := _card_local_rect("ControlRoomDiorama")
		var diorama_top := dio_r.position.y - 3.0 if dio_r.size.y > 8.0 else key_deck.end.y + 34.0
		var diorama_h := dio_r.size.y + 6.0 if dio_r.size.y > 8.0 else maxf(48.0, tray_top - 6.0 - diorama_top)
		SettingsScreen._draw_cr_plate(self, "cr_diorama_frame.png", Rect2(bay_inner_x, diorama_top, bay_inner_w, diorama_h), 10.0)

		# 2d. 左下：4x HD 做旧穿孔纸带槽（圆形平滑走纸孔，无锯齿黑块）
		var tape_slot := Rect2(bay_inner_x, tray_top, bay_inner_w, tray_h)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", tape_slot, 6.0)
		var paper_tape := Rect2(tape_slot.position.x + 4.0, tray_top + 2.0, tape_slot.size.x - 8.0, tray_h - 4.0)
		SettingsScreen._draw_cr_plate(self, "cr_paper_tape.png", paper_tape, 8.0)
		for px in range(int(paper_tape.position.x) + 12, int(paper_tape.end.x) - 10, 14):
			for py in [paper_tape.position.y + 2.5, paper_tape.end.y - 2.5]:
				draw_circle(Vector2(float(px), py), 1.15, Color("#3A2512"))

		# 3. 中央机务隔舱：指针表 + 双球面玻璃电子管 + 红胶木紧急断路开关
		var spine_rect := Rect2(mid_x - 14.0, 16.0, 28.0, h - 32.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", spine_rect, 8.0)
		var dial_c := Vector2(mid_x, 58.0)
		draw_circle(dial_c, 18.0, Color("#241914"))
		draw_circle(dial_c, 17.0, Color("#8F693E"), false, 2.0)
		draw_circle(dial_c, 14.0, Color("#110D0C"))
		for ti in 5:
			var ta := -PI * 0.8 + float(ti) * (PI * 0.65 / 4.0)
			draw_line(dial_c + Vector2(cos(ta), sin(ta)) * 9.5, dial_c + Vector2(cos(ta), sin(ta)) * 13.0, Color("#D8A85A", 0.65), 1.0)
		var needle_ang := -PI * 0.65 + sin(_t * 3.2) * 0.28 + float(active_tab) * 0.22
		draw_line(dial_c, dial_c + Vector2(cos(needle_ang), sin(needle_ang)) * 11.5, Color("#FF642C"), 1.6)
		draw_circle(dial_c, 2.4, Color("#E4B05C"))
		draw_arc(dial_c - Vector2(3.0, 3.0), 10.0, -PI * 0.85, -PI * 0.25, 8, Color(1.0, 0.94, 0.82, 0.16), 1.4)

		var tube_bay := Rect2(mid_x - 11.0, 102.0, 22.0, 168.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", tube_bay, 5.0)
		for ti in 2:
			var ty := 112.0 + float(ti) * 76.0
			var pulse := 0.78 + 0.22 * sin(_t * 4.5 + float(ti) * 1.7)
			var glass_rect := Rect2(mid_x - 6.5, ty + 6.0, 13.0, 42.0)
			draw_circle(Vector2(mid_x, ty + 6.5), 6.5, Color("#1E1614"))
			draw_rect(glass_rect, Color("#1E1614"))
			if crt_glow != null:
				draw_texture_rect(crt_glow, Rect2(mid_x - 14.0, ty + 2.0, 28.0, 48.0), false, Color(1.0, 0.50, 0.14, 0.36 * pulse))
			draw_line(Vector2(mid_x, ty + 14.0), Vector2(mid_x, ty + 38.0), Color(1.0, 0.84, 0.42, 0.95 * pulse), 2.4)
			SettingsScreen._draw_cr_plate(self, "cr_brass_plaque.png", Rect2(mid_x - 7.5, ty + 46.0, 15.0, 10.0), 3.0)
		var pipe_h := minf(196.0, maxf(60.0, h - 384.0))
		for ci in [-5.5, 2.5]:
			draw_rect(Rect2(mid_x + ci, 278.0, 3.5, pipe_h), Color("#745232"))
			draw_line(Vector2(mid_x + ci + 1.0, 278.0), Vector2(mid_x + ci + 1.0, 278.0 + pipe_h), Color("#CA9650", 0.75), 1.0)
		var handle_box := Rect2(mid_x - 11.0, h - 88.0, 22.0, 56.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", handle_box, 4.0)
		SettingsScreen._draw_cr_plate(self, "cr_keycap_lit.png", Rect2(mid_x - 8.5, h - 76.0, 17.0, 20.0), 5.0, Color(1.35, 0.62, 0.50))

		# 4. 右舱：4x HD 19 英寸工业机架配电盘
		var right_bay := Rect2(mid_x + 14.0, 16.0, w - mid_x - 30.0, h - 32.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", right_bay, 10.0)
		var r_inner_x := right_bay.position.x + 8.0
		var r_inner_w := right_bay.size.x - 16.0
		var bus_bar := Rect2(r_inner_x, 48.0, r_inner_w, 30.0)
		SettingsScreen._draw_cr_plate(self, "cr_rack_unit.png", bus_bar, 6.0)
		for li in 4:
			var lx := bus_bar.position.x + 18.0 + float(li) * 20.0
			var ly := bus_bar.position.y + 15.0
			var is_on := li == active_tab
			SettingsScreen._draw_glow_orb(self, Vector2(lx, ly), 9.0, 3.2, Color("#FFB43E") if is_on else Color("#3E251A"), 0.55 if is_on else 0.0)
		if font != null:
			var bus_label := "Switchboard" if LocaleCatalog.is_english() else "主控配电盘"
			draw_string(font, Vector2(bus_bar.position.x + 100.0, bus_bar.position.y + 19.0),
					bus_label, HORIZONTAL_ALIGNMENT_LEFT, bus_bar.size.x - 110.0, 12, Color("#E4B664"))
			if active_scroll != null:
				var bar := active_scroll.get_v_scroll_bar()
				var cue := SettingsScreen.scroll_cue(bar.value, bar.max_value - bar.page)
				draw_string(font, Vector2(bus_bar.end.x - 166.0, bus_bar.position.y + 19.0),
						cue, HORIZONTAL_ALIGNMENT_RIGHT, 148.0, 12, Color("#FFD390"))

		# 右页槽位与空闲机架百叶板（精准包围 Pages，底框截止于 Pages 下缘，消除跨栏阴影）
		var pages_r := _card_local_rect("Pages")
		var well_rect := Rect2(r_inner_x, 84.0, r_inner_w, maxf(180.0, pages_r.end.y + 4.0 - 84.0 if pages_r.size.y > 20.0 else tray_top - 90.0))
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", well_rect, 8.0)
		if active_tab == TAB_AUDIO:
			# 声音页仅 4 条推子，底部空闲槽位用拉丝百叶板衬托
			var louver_start := well_rect.position.y + 4.0 * 70.0 + 8.0
			while louver_start + 54.0 <= well_rect.end.y - 4.0:
				var slot_r := Rect2(well_rect.position.x + 6.0, louver_start, well_rect.size.x - 12.0, 54.0)
				SettingsScreen._draw_cr_plate(self, "cr_bay.png", slot_r, 6.0, Color(0.86, 0.84, 0.86, 0.72))
				for ry in [slot_r.position.y + 21.0, slot_r.position.y + 31.0]:
					draw_line(Vector2(slot_r.position.x + 28.0, ry), Vector2(slot_r.end.x - 28.0, ry), Color(0.04, 0.03, 0.04, 0.75), 3.0)
					draw_line(Vector2(slot_r.position.x + 28.0, ry + 1.5), Vector2(slot_r.end.x - 28.0, ry + 1.5), Color(0.45, 0.36, 0.28, 0.25), 1.0)
				louver_start += 64.0

		# 右下操作区底座（包含退出/重置键）
		var foot_r := _card_local_rect("Footer")
		var rf_top := tray_top if docked else maxf(tray_top, foot_r.position.y - 4.0 if foot_r.size.y > 4.0 else tray_top)
		var right_foot := Rect2(r_inner_x, rf_top, r_inner_w, tray_h)
		SettingsScreen._draw_cr_plate(self, "cr_rack_unit.png", right_foot, 6.0)


## 控制室活景观察窗：把设置界面做成一座真正的控制室小场景——
## 左侧为可奔跑通行的铁锈通道，右侧摆着古董 CRT 电脑桌与墙面操作说明挂板，骑士跑进屋内后驻足操控。
class ControlRoomDiorama:
	extends Control

	var _t := 0.0
	var _walk_frames: Array[Texture2D] = []
	var _idle_frames: Array[Texture2D] = []
	var _entry_dir := -1  # -1 = 从右侧通道向左跑入；+1 = 从左侧通道向右跑入
	var _running := false
	var _run_progress := 1.0
	var _knight_x := 238.0
	var _facing := 1
	var _looking_at_manual := false
	var _spark_timer := 0.0
	var _sparks: Array[Dictionary] = []
	var docked := false

	func set_docked(is_docked: bool) -> void:
		docked = is_docked
		custom_minimum_size.y = 104.0 if docked else 58.0
		queue_redraw()

	func _init() -> void:
		name = "ControlRoomDiorama"
		custom_minimum_size = Vector2(0.0, 58.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()
		_walk_frames = CharFrames.anim("ember_doll_knight", "walk")
		_idle_frames = CharFrames.anim("ember_doll_knight", "idle")
		if _walk_frames.is_empty():
			_walk_frames = _idle_frames

	func enter_corridor(dir: int = 0) -> void:
		_entry_dir = dir if dir != 0 else (-1 if randi() % 2 == 0 else 1)
		_facing = _entry_dir
		_running = true
		_run_progress = 0.0
		_knight_x = 18.0 if _entry_dir > 0 else maxf(360.0, size.x - 18.0)
		_looking_at_manual = false
		_sparks.clear()
		queue_redraw()

	func pulse_terminal(at_manual: bool = false) -> void:
		_looking_at_manual = at_manual
		_spark_timer = 0.45
		var w := maxf(380.0, size.x)
		var term_x := w * 0.72 if not at_manual else w * 0.86
		for i in 5:
			_sparks.append({
				"pos": Vector2(term_x + randf_range(-8.0, 8.0), maxf(24.0, size.y - 36.0)),
				"vel": Vector2(randf_range(-28.0, 28.0), -randf_range(18.0, 48.0)),
				"life": 0.45,
			})

	func corridor_dir() -> int:
		return _entry_dir

	func is_running() -> bool:
		return _running

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_spark_timer = maxf(0.0, _spark_timer - delta)
		var w := maxf(390.0, size.x)
		var station_x := w * 0.62
		if _running:
			var speed := 210.0
			_knight_x = move_toward(_knight_x, station_x, speed * delta)
			_facing = 1 if station_x >= _knight_x else -1
			if randf() < delta * 14.0:
				_sparks.append({
					"pos": Vector2(_knight_x - float(_facing) * 6.0, maxf(18.0, size.y - 16.0)),
					"vel": Vector2(-float(_facing) * randf_range(18.0, 44.0), -randf_range(10.0, 28.0)),
					"life": 0.35,
				})
			if absf(_knight_x - station_x) < 2.0:
				_knight_x = station_x
				_running = false
				_facing = 1
		else:
			_knight_x = station_x
			_facing = 1
		var alive: Array[Dictionary] = []
		for sp in _sparks:
			sp["life"] = float(sp["life"]) - delta
			if float(sp["life"]) > 0.0:
				sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
				alive.append(sp)
		_sparks = alive
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		var glow := FxParticles.soft_glow()
		if docked:
			# 贴壁控制室场景态：4x HD 导管遥测观察窗
			SettingsScreen._draw_cr_plate(self, "cr_crt_frame.png", Rect2(0.0, 0.0, w, h), 10.0)
			if glow != null:
				draw_texture_rect(glow, Rect2(8.0, 6.0, w - 16.0, h - 12.0), false, Color(0.18, 0.56, 0.30, 0.14))
			var bar_y := h - 22.0
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(10.0, bar_y, w - 20.0, 11.0), 4.0)
			var pips := int((w - 28.0) / 11.0)
			var active_pip := int(fmod(_t * 10.0, maxf(1.0, float(pips))))
			for i in pips:
				var px := 16.0 + float(i) * 11.0
				var lit := (i == active_pip) or ((i + 2) % pips == active_pip)
				var col := Color("#70F07A") if lit else Color("#1B3C24")
				if lit and glow != null:
					draw_texture_rect(glow, Rect2(px - 6.0, bar_y - 1.0, 12.0, 12.0), false, Color(0.42, 0.96, 0.50, 0.36))
				draw_circle(Vector2(px, bar_y + 5.5), 2.4 if lit else 1.8, col)
			var dfont := get_theme_font("font", "Label")
			if dfont != null:
				var english := LocaleCatalog.is_english()
				var status := "操作说明挂图" if _looking_at_manual else "古董终端"
				if english:
					status = "Controls board" if _looking_at_manual else "Settings terminal"
				draw_string(dfont, Vector2(14.0, 22.0),
						status, HORIZONTAL_ALIGNMENT_LEFT, int(w - 28.0), 12, Color("#EAC272"))
				draw_string(dfont, Vector2(14.0, 42.0),
						"Select a station or the exit on the left." if english else "点击左侧的机台、挂图或出口",
						HORIZONTAL_ALIGNMENT_LEFT, int(w - 28.0), 11, Color("#8CEB94"))
			return
		# 独立弹窗小景：左侧通道拱廊 + 右侧古董控制室 + 柔和灯光
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#0C090B"))
		var split_x := w * 0.34
		draw_rect(Rect2(2.0, 2.0, split_x - 2.0, h - 4.0), Color("#120E10"))
		for px in [24.0, 74.0, split_x - 10.0]:
			draw_rect(Rect2(px - 3.0, 6.0, 6.0, h - 20.0), Color("#1D171A"))
			SettingsScreen._draw_glow_orb(self, Vector2(px, 24.0), 14.0, 2.5, Color("#FF983A"), 0.55)
		SettingsScreen._draw_cr_plate(self, "cr_chassis.png", Rect2(split_x - 6.0, 2.0, 12.0, h - 16.0), 4.0)
		draw_rect(Rect2(split_x + 5.0, 2.0, w - split_x - 7.0, h - 4.0), Color("#161113"))
		var gear_c := Vector2(split_x + 48.0, minf(34.0, h * 0.50))
		draw_circle(gear_c, 13.0 if h < 74.0 else 16.0, Color("#241A16"))
		draw_circle(gear_c, 13.0 if h < 74.0 else 16.0, Color("#6C5032"), false, 1.8)
		for gi in 6:
			var ang := _t * 0.7 + float(gi) * PI / 3.0
			draw_line(gear_c, gear_c + Vector2(cos(ang), sin(ang)) * (11.5 if h < 74.0 else 14.5), Color("#563E26"), 2.0)

		var sway := sin(_t * 1.9) * 3.0
		var bulb := Vector2(w * 0.66 + sway, 12.0 if h < 74.0 else 14.0)
		draw_line(Vector2(w * 0.66, 0.0), bulb, Color("#7A6248"), 1.5)
		if glow != null:
			draw_texture_rect(glow, Rect2(bulb.x - 86.0, bulb.y - 12.0, 172.0, 110.0), false, Color(1.0, 0.72, 0.28, 0.24))
		SettingsScreen._draw_glow_orb(self, bulb, 18.0, 3.2, Color("#FFC45A"), 0.75)

		var compact := h < 74.0
		var floor_y := h - (9.0 if compact else 14.0)
		var desk := Rect2(w * 0.68, floor_y - (18.0 if compact else 24.0), 42.0, 18.0 if compact else 24.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", desk, 4.0)
		var monitor := Rect2(desk.position.x + 8.0, desk.position.y - 16.0, 22.0, 16.0)
		SettingsScreen._draw_cr_plate(self, "cr_crt_frame.png", monitor, 4.0)
		if glow != null:
			draw_texture_rect(glow, monitor.grow(8.0), false, Color(0.32, 0.92, 0.45, 0.20))
		var crt_line_y := monitor.position.y + 5.5 + fmod(_t * 12.0, 5.0)
		draw_line(Vector2(monitor.position.x + 5.0, crt_line_y), Vector2(monitor.position.x + 17.0, crt_line_y), Color("#6CE878"), 1.5)
		draw_rect(Rect2(desk.end.x - 9.0, desk.position.y - 12.0, 7.0, 12.0), Color("#1E181A"))
		SettingsScreen._draw_glow_orb(self, Vector2(desk.end.x - 5.5, desk.position.y - 7.5), 8.0, 1.8,
				Color("#FF7828") if _spark_timer > 0.0 or int(floor(_t * 2.5)) % 2 == 0 else Color("#8E4220"), 0.45)
		var wall_board := Rect2(w - 64.0, 12.0 if compact else 16.0, 48.0, 32.0 if compact else 38.0)
		SettingsScreen._draw_cr_plate(self, "cr_bay.png", wall_board, 4.0,
				Color("#FFE0A0") if _looking_at_manual else Color.WHITE)
		for bi in 4:
			var sx := wall_board.position.x + 6.0 + float(bi % 2) * 20.0
			var sy := wall_board.position.y + 4.0 + float(bi / 2) * (12.0 if compact else 15.0)
			draw_rect(Rect2(sx, sy, 15.0, 10.0 if compact else 12.0), Color("#C6A876"))
			draw_rect(Rect2(sx + 6.0, sy + 1.0, 2.0, 2.0), Color("#D88C38"))
			draw_line(Vector2(sx + 2.0, sy + 4.5), Vector2(sx + 12.0, sy + 4.5), Color("#463222"), 1.2)
			draw_line(Vector2(sx + 2.0, sy + 7.5), Vector2(sx + 10.0, sy + 7.5), Color("#463222"), 1.2)

		var right_door := Rect2(w - 14.0, 18.0 if compact else 24.0, 12.0, floor_y - (18.0 if compact else 24.0))
		draw_rect(right_door, Color("#0A0809"))
		draw_rect(right_door, Color("#56402A"), false, 1.0)
		draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color("#1E1719"))
		draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color("#8E683C"), 2.0)

		var frames := _walk_frames if _running else _idle_frames
		if not frames.is_empty():
			var fps := 12.0 if _running else 4.0
			var fi := int(floor(_t * fps)) % frames.size()
			var tex := frames[fi]
			if tex != null:
				var bob := 0.0 if _running else (-1.0 if sin(_t * 2.2) > 0.35 else 0.0)
				var ts := tex.get_size() * (0.58 if compact else 0.72)
				var dst := Rect2(_knight_x - ts.x * 0.5, floor_y - ts.y + 5.0 + bob, ts.x, ts.y)
				if _facing < 0:
					dst = Rect2(_knight_x + ts.x * 0.5, floor_y - ts.y + 5.0 + bob, -ts.x, ts.y)
				draw_texture_rect(tex, dst, false)

		for sp in _sparks:
			var a := clampf(float(sp["life"]) / 0.45, 0.0, 1.0)
			FxParticles.draw_spark(self, sp["pos"] as Vector2, sp["vel"] as Vector2, 7.0, 1.8, Color(1.0, 0.72, 0.28, a))

		var font := get_theme_font("font", "Label")
		if font != null:
			var msg := "CAM-01 // 骑士沿%s奔赴控制室…" % ("左通道" if _entry_dir > 0 else "右通道") if _running \
					else "CAM-01 // 控制室：古董终端 + 旁侧操作说明"
			draw_string(font, Vector2(10.0, 16.0), msg, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#E4B864"))


## 桥头控制室 4x HD 钢架外框：标题界面进入设置时，将终端架设在控制室铸铁梁与导管接线盒中。
class ControlRoomRig:
	extends Control

	var target_card: Control
	var docked := false

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = DensityTextures.preferred_canvas_filter()

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw_lamp(center_x: float, top_y: float, glow_depth: float) -> void:
		var hood := PackedVector2Array([
			Vector2(center_x - 20.0, top_y),
			Vector2(center_x + 20.0, top_y),
			Vector2(center_x + 26.0, top_y + 8.0),
			Vector2(center_x - 26.0, top_y + 8.0),
		])
		draw_colored_polygon(hood, Color("#241C1A"))
		draw_polyline(PackedVector2Array([hood[0], hood[1], hood[2], hood[3], hood[0]]), Color("#8E683E"), 1.2, true)
		var glow := FxParticles.soft_glow()
		if glow != null:
			draw_texture_rect(glow, Rect2(center_x - 110.0, top_y + 4.0, 220.0, glow_depth), false, Color(1.0, 0.70, 0.28, 0.14))
		SettingsScreen._draw_glow_orb(self, Vector2(center_x, top_y + 8.0), 22.0, 3.6, Color("#FFB844"), 0.72)

	func _draw() -> void:
		if target_card == null or not is_instance_valid(target_card):
			return
		var r := Rect2(target_card.position, target_card.size)
		var glow := FxParticles.soft_glow()
		var brass := Color("#9A703E")
		if docked:
			# 通天铸铁立柱与顶部钢梁、底部接地格栅（全走 4x HD 贴图与光滑金属渐变）
			var pilaster := Rect2(r.position.x - 16.0, 0.0, 16.0, size.y)
			SettingsScreen._draw_cr_plate(self, "cr_chassis.png", pilaster, 5.0)
			for ry in range(26, int(size.y) - 20, 34):
				draw_circle(Vector2(pilaster.position.x + 8.0, float(ry)), 2.2, brass)
			var roof_beam := Rect2(r.position.x - 18.0, 0.0, size.x - r.position.x + 18.0, 22.0)
			SettingsScreen._draw_cr_plate(self, "cr_chassis.png", roof_beam, 6.0)
			var skirt := Rect2(r.position.x - 16.0, r.end.y - 2.0, size.x - r.position.x + 16.0, maxf(0.0, size.y - r.end.y + 2.0))
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", skirt, 6.0)
			for lx in [r.position.x + 148.0, r.position.x + 516.0]:
				_draw_lamp(lx, 20.0, 190.0)
			# 与左侧 TitleControlRoomStage 精准对接的双铜管接线盒
			var jbox := Rect2(r.position.x - 34.0, 440.0, 28.0, 68.0)
			SettingsScreen._draw_cr_plate(self, "cr_diorama_frame.png", jbox, 7.0)
			var g_c := jbox.position + Vector2(14.0, 21.0)
			draw_circle(g_c, 7.5, Color("#120E0C"))
			draw_circle(g_c, 7.5, brass, false, 1.2)
			draw_line(g_c, g_c + Vector2(5.0, -4.5), Color("#FF9038"), 1.5)
			SettingsScreen._draw_glow_orb(self, jbox.position + Vector2(14.0, 46.0), 12.0, 3.2, Color("#6CE878"), 0.52)
			for py_col in [[448.0, brass], [496.0, Color("#6CE878")]]:
				var py: float = py_col[0]
				var pcol: Color = py_col[1]
				draw_rect(Rect2(r.position.x - 48.0, py, 16.0, 7.0), Color("#181314"))
				draw_line(Vector2(r.position.x - 48.0, py + 3.0), Vector2(r.position.x - 32.0, py + 3.0), pcol, 2.0)
			return

		# 独立居中弹窗钢架横梁与双防爆笼灯
		var top_beam := Rect2(r.position.x - 36.0, maxf(2.0, r.position.y - 52.0), r.size.x + 72.0, 18.0)
		SettingsScreen._draw_cr_plate(self, "cr_chassis.png", top_beam, 6.0)
		for lamp_x in [r.position.x + 132.0, r.position.x + 392.0]:
			_draw_lamp(lamp_x, top_beam.end.y - 2.0, 220.0)
		var pipe_y := r.position.y + r.size.y * 0.64
		var jbox := Rect2(maxf(4.0, r.position.x - 34.0), pipe_y - 14.0, 30.0, 56.0)
		SettingsScreen._draw_cr_plate(self, "cr_diorama_frame.png", jbox, 7.0)
		var g_c := jbox.position + Vector2(15.0, 18.0)
		draw_circle(g_c, 7.5, Color("#120E0C"))
		draw_circle(g_c, 7.5, brass, false, 1.2)
		draw_line(g_c, g_c + Vector2(5.0, -4.5), Color("#FF9038"), 1.5)
		SettingsScreen._draw_glow_orb(self, jbox.position + Vector2(15.0, 39.0), 11.0, 3.0, Color("#FFB044"), 0.50)
		for py_col in [[pipe_y, brass], [pipe_y + 18.0, Color("#FF9438")]]:
			var py: float = py_col[0]
			var pcol: Color = py_col[1]
			draw_rect(Rect2(0.0, py, jbox.position.x + 2.0, 7.0), Color("#181314"))
			draw_line(Vector2(0.0, py + 3.0), Vector2(jbox.position.x + 2.0, py + 3.0), pcol, 2.0)
		for side_x in [r.position.x - 14.0, r.end.x + 2.0]:
			SettingsScreen._draw_cr_plate(self, "cr_bay.png", Rect2(side_x, r.position.y + 28.0, 12.0, r.size.y - 56.0), 4.0)


const OPT_FULLSCREEN := &"fullscreen"
const OPT_SMOOTHING := &"pixel_smoothing"
const LOCALE_CODES: Array[String] = ["zh_CN", "en"]
const LOCALE_LABELS: Array[String] = ["简体中文", "English"]
const SIDE_MANUAL_SPECS: Array[Array] = [
	[&"move_left", "移动", "{move_left}/{move_right}"],
	[&"attack", "挥砍", "{attack}/左键"],
	[&"jump", "跳跃", "{jump}"],
	[&"skill_1", "技能", "{skill_1}/{skill_2}"],
	[&"dash", "冲刺", "{dash}"],
	[&"hookshot", "钩锁", "{hookshot}"],
	[&"interact", "交互", "{interact}"],
	[&"socket_1", "镶核", "{socket_1}/{socket_2}"],
]
var _display_choices: Dictionary = {}

var _root: Control
var _shell: Dictionary = {}
var _closing := false  ## 退场动画进行中：防连按 Esc 起两条 tween
var _dock_tween: Tween
var _control_room_mode := false
var _open_controls_cb := Callable()
var _on_tab_changed_cb := Callable()
var _on_scene_click_cb := Callable()
var _corridor_entry_dir := 0

var _chassis: ControlRoomChassis
var _rig: ControlRoomRig
var _diorama: ControlRoomDiorama
var _osc_spacer: Control
var _tab_buttons: Array[Button] = []
var _tab_caps: Array[BreakerSwitchCap] = []
var _pages: Array[Control] = []
var _tab := TAB_AUDIO
var _book_column: Control
var _book_tabs: HBoxContainer
var _page_host: Control
var _book_footer: HBoxContainer
var _page_caption: Label
## 瞬时消息（改键结果等）写进外壳的底部提示带，盖过该页的常驻说明几秒。
var _hint: Label
var _notice_text := ""
var _back: Button
var _reset_keys: Button
var _switch_controls_btn: Button

var _sliders: Dictionary = {}          # id(StringName) -> HSlider
var _value_labels: Dictionary = {}     # id -> Label
var _row_bgs: Dictionary = {}          # id -> Panel
var _row_plates: Dictionary = {}       # id -> RackRowPlate
var _row_accents: Dictionary = {}      # id -> ColorRect（左缘灯口）
var _value_cells: Dictionary = {}      # id -> ReadoutCell（读数舱）
var _value_flash: Dictionary = {}      # id -> 剩余闪光 1..0（滑条值刚变时读数亮一下）
var _meter_bars: Dictionary = {}       # id -> CRTMeterBar
var _meter_vals: Dictionary = {}       # id -> Label
var _toggles: Dictionary = {}          # id -> Button
var _key_buttons: Dictionary = {}      # action -> Button
var _key_caps: Dictionary = {}         # action -> Label
var _side_manual_rows: Dictionary = {} # action -> Button
var _side_manual_caps: Dictionary = {} # action -> Label

var _capturing: StringName = &""
var _dirty := false
var _save_left := 0.0
var _notice_left := 0.0
var _tick_cool := 0.0
var _building := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	PresentationMetrics.bind_layer(self)
	Settings.changed.connect(_on_setting_changed)


func _exit_tree() -> void:
	flush()
	if Settings.changed.is_connected(_on_setting_changed):
		Settings.changed.disconnect(_on_setting_changed)


# --- 构建 ---------------------------------------------------------------------

func _build() -> void:
	_building = true
	# 桥头控制室 · 古董显像管终端与实体机械按键配电台（保留底层 Modal/LEDGER 节点契约）。
	_shell = Modal.build(self, {
		"object": ObjectKit.Kind.LEDGER,
		"title": "设 置",
		"kicker": "桥 头 控 制 室 · 古 董 机 务 终 端",
		"size": Vector2(960.0, 560.0),
		"hint": TAB_HINTS[TAB_AUDIO],
		"back": "Esc 返回",
	})
	_root = _shell["root"] as Control
	_root.gui_input.connect(func(event: InputEvent) -> void:
		if not _closing and _control_room_mode and event is InputEventMouseButton and event.pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.position.x < CONTROL_ROOM_DOCK_POS.x and _on_scene_click_cb.is_valid():
				_on_scene_click_cb.call(mb.position)
				_root.accept_event())
	var card := _shell["card"] as Control
	var content_node := card.get_node_or_null("Content") as Control
	var rule_node := card.find_child("Rule", true, false) as CanvasItem
	if rule_node != null:
		rule_node.modulate.a = 0.0
	_chassis = ControlRoomChassis.new()
	_chassis.name = "ControlRoomChassis"
	_chassis.host_card = card
	card.add_child(_chassis)
	if content_node != null:
		card.move_child(_chassis, content_node.get_index())
	_hint = _shell["hint"] as Label
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.x = 394.0
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color("#1C1006"))
	var header_node := card.get_node_or_null("Content/Header") as Control
	if header_node != null:
		header_node.add_theme_constant_override("separation", 1)
	var kicker_lbl := _shell.get("kicker") as Label
	if kicker_lbl != null:
		kicker_lbl.add_theme_font_size_override("font_size", 11)
		kicker_lbl.add_theme_color_override("font_color", Color("#34200E"))
	var title_lbl := _shell.get("title") as Label
	if title_lbl != null:
		title_lbl.add_theme_font_size_override("font_size", 21)
		title_lbl.add_theme_color_override("font_color", Color("#180E06"))
	var back_lbl := _shell["back"] as Label
	back_lbl.visible = false
	# 设置页点空白处不关闭：误触会丢掉正在拖的滑条 / 改键，只走 Esc 与"返回"。
	var body := _shell["body"] as Control

	var column := Control.new()
	column.name = "Column"
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(column)
	_book_column = column

	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_END
	tabs.add_theme_constant_override("separation", 6)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	_book_tabs = tabs
	var group := ButtonGroup.new()
	for i in TAB_TITLES.size():
		var tab := Button.new()
		tab.name = "Tab%d" % i
		tab.text = TAB_TITLES[i]
		tab.theme_type_variation = &"TabButton"
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_ALL
		tab.custom_minimum_size = Vector2(112.0, 80.0)
		tab.add_theme_font_size_override("font_size", 24)
		tab.add_theme_color_override("font_color", Color(0, 0, 0, 0))
		tab.add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
		tab.add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
		tab.add_theme_color_override("font_focus_color", Color(0, 0, 0, 0))
		tab.add_theme_stylebox_override("normal", ObjectKit.ribbon_style_box(i, false))
		tab.add_theme_stylebox_override("pressed", ObjectKit.ribbon_style_box(i, true))
		tab.add_theme_stylebox_override("hover", ObjectKit.ribbon_style_box(i, true))
		tab.add_theme_stylebox_override("focus", ObjectKit.ribbon_style_box(i, true))
		tab.pressed.connect(_select_tab.bind(i))
		# 键盘 / 手柄在标签行上左右移动就是换页；鼠标悬停不换页，点击才换。
		tab.focus_entered.connect(_select_tab.bind(i))
		var breaker_cap := BreakerSwitchCap.new(i, TAB_TITLES[i])
		breaker_cap.name = "BreakerCap"
		tab.add_child(breaker_cap)
		_tab_caps.append(breaker_cap)
		# 当前页标签底下压着一根金线短棒：换页时亮过去
		var ember_bar := ColorRect.new()
		ember_bar.name = "EmberBar"
		ember_bar.color = Color("#D4AF37")
		ember_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		ember_bar.offset_left = 18.0
		ember_bar.offset_right = -18.0
		ember_bar.offset_top = -4.0
		ember_bar.offset_bottom = -1.0
		ember_bar.modulate.a = 0.0
		ember_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tab.add_child(ember_bar)
		tabs.add_child(tab)
		_tab_buttons.append(tab)

	var host := Control.new()
	host.name = "Pages"
	host.clip_contents = true
	host.custom_minimum_size = Vector2.ZERO
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(host)
	_page_host = host
	_pages.append(_build_audio_page(host))
	_pages.append(_build_display_page(host))
	_pages.append(_build_keys_page(host))
	_pages.append(_build_assist_page(host))

	# 瞬时消息直接写外壳的提示带（_say / _apply_hint），页内不再单开一行。
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 16)
	column.add_child(footer)
	_book_footer = footer
	_reset_keys = _footer_button("恢复默认键位", &"ResetKeys")
	_reset_keys.pressed.connect(_on_reset_keys)
	footer.add_child(_reset_keys)
	_back = _footer_button("◀ 返回 [Esc]", &"Back")
	_back.custom_minimum_size.x = 166.0
	_back.pressed.connect(close)
	footer.add_child(_back)
	_build_left_folio(column)
	_rig = ControlRoomRig.new()
	_rig.name = "ControlRoomRig"
	_rig.target_card = _shell["card"] as Control
	_rig.visible = _control_room_mode
	_root.add_child(_rig)
	_root.move_child(_rig, (_shell["card"] as Control).get_index())
	body.resized.connect(_layout_book)
	(_shell["card"] as Control).resized.connect(_layout_book)

	_building = false
	_wire_focus()
	_sync_all()
	_show_page(TAB_AUDIO)
	_layout_book.call_deferred()


## 绑定为标题屏的「桥头控制室」场景模式：去掉弹窗遮罩与居中浮框感，把操作台贴合到房间右侧壁板，
## 完整露出左侧桥头控制室真实像素场景与走动的余烬骑士，并支持站位与挂图双态切换。
func bind_control_room(open_controls_cb: Callable = Callable(), on_tab_changed: Callable = Callable(), on_scene_click_cb: Callable = Callable()) -> void:
	_control_room_mode = true
	_open_controls_cb = open_controls_cb
	_on_tab_changed_cb = on_tab_changed
	_on_scene_click_cb = on_scene_click_cb
	if _chassis != null:
		_chassis.docked = true
		_chassis.queue_redraw()
	if _diorama != null:
		_diorama.set_docked(true)
	if _osc_spacer != null:
		_osc_spacer.custom_minimum_size.x = 98.0
	for tab in _tab_buttons:
		if tab != null:
			tab.custom_minimum_size = Vector2(96.0, 80.0)
			tab.clip_text = true
	if _book_tabs != null:
		_book_tabs.add_theme_constant_override("separation", 4)
	for mid in _meter_bars:
		var bar := _meter_bars[mid] as Control
		if bar != null:
			bar.custom_minimum_size.x = 38.0
		var vlbl := _meter_vals.get(mid) as Control
		if vlbl != null:
			vlbl.custom_minimum_size.x = 30.0
	if _book_column != null:
		var mgrid := _book_column.find_child("MetersGrid", true, false) as GridContainer
		if mgrid != null:
			mgrid.add_theme_constant_override("h_separation", 4)
		var mhead := _book_column.find_child("SideManualHeader", true, false)
		if mhead != null and mhead.get_child_count() >= 2:
			(mhead.get_child(0) as Label).text = "旁侧操作说明 · 按键"
			(mhead.get_child(1) as Label).text = "点按改键"
	if _rig != null:
		(_rig as ControlRoomRig).docked = true
		_rig.visible = true
		_rig.queue_redraw()
	if _switch_controls_btn != null:
		_switch_controls_btn.text = "操作说明 [Tab]"
		_switch_controls_btn.visible = _open_controls_cb.is_valid()
	if _book_column != null:
		var ogap := _book_column.find_child("OpenControlsGap", true, false) as Control
		if ogap != null:
			ogap.visible = _open_controls_cb.is_valid()
	if _back != null:
		_back.text = "◀ 退出控制室 [Esc]"
		_back.custom_minimum_size.x = 186.0
	if _root != null:
		for ch in _root.get_children():
			var item := ch as CanvasItem
			if item == null:
				continue
			if ch.name == "Veil" and ch is ColorRect:
				(ch as ColorRect).color.a = 0.0
			elif ch.name != "Card" and ch.name != "ModalEmbers" and ch.name != "ControlRoomRig":
				item.visible = false
		var back_lbl := _shell.get("back") as Control
		if back_lbl != null:
			back_lbl.visible = false
		var kicker := _root.find_child("Kicker", true, false) as Label
		if kicker != null:
			kicker.text = "桥 头 控 制 室 · 古 董 机 务 终 端"
	_apply_control_room_dock(true)


func _apply_control_room_dock(set_pos: bool = true) -> void:
	if not _control_room_mode or _shell.is_empty():
		return
	var card := _shell.get("card") as Control
	if card == null:
		return
	card.anchor_left = 0.0
	card.anchor_top = 0.0
	card.anchor_right = 0.0
	card.anchor_bottom = 0.0
	card.custom_minimum_size = CONTROL_ROOM_DOCK_SIZE
	card.size = CONTROL_ROOM_DOCK_SIZE
	if set_pos:
		card.position = CONTROL_ROOM_DOCK_POS
	_layout_book()


func is_control_room_mode() -> bool:
	return _control_room_mode


func _build_left_folio(parent: Control) -> void:
	var folio := VBoxContainer.new()
	folio.name = "LeftFolio"
	folio.add_theme_constant_override("separation", 3)
	parent.add_child(folio)
	# --- 上半舱：古董球面 CRT 显像管监视器内部显示区 ---
	var head_row := HBoxContainer.new()
	head_row.name = "FolioHeader"
	head_row.add_theme_constant_override("separation", 8)
	folio.add_child(head_row)
	var title_stack := VBoxContainer.new()
	title_stack.name = "FolioTitleStack"
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_theme_constant_override("separation", 2)
	head_row.add_child(title_stack)
	_page_caption = UiKit.label("", &"HeadLabel")
	_page_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_caption.add_theme_font_size_override("font_size", 16)
	_page_caption.add_theme_color_override("font_color", Color("#76ED7C"))
	title_stack.add_child(_page_caption)
	# 右侧留白避开 CRT 右上角示波器波形窗
	var osc_spacer := Control.new()
	osc_spacer.name = "OscSpacer"
	osc_spacer.custom_minimum_size = Vector2(108.0, 42.0)
	osc_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(osc_spacer)
	_osc_spacer = osc_spacer

	# 1) CRT 屏幕四路实时荧光电平表（主音 / 乐音 / 音效 / 震颤）
	var meters_box := VBoxContainer.new()
	meters_box.name = "ControlRoomMeters"
	meters_box.custom_minimum_size = Vector2(0.0, 44.0)
	meters_box.add_theme_constant_override("separation", 2)
	folio.add_child(meters_box)
	var meters_title := UiKit.label("当前设置", &"TinyStrongLabel")
	meters_title.name = "MetersTitle"
	meters_title.add_theme_font_size_override("font_size", 10)
	meters_title.add_theme_color_override("font_color", Color("#64DF72"))
	meters_box.add_child(meters_title)
	var meters_grid := GridContainer.new()
	meters_grid.name = "MetersGrid"
	meters_grid.columns = 2
	meters_grid.add_theme_constant_override("h_separation", 8)
	meters_grid.add_theme_constant_override("v_separation", 2)
	meters_box.add_child(meters_grid)
	for spec in [[&"Master", "主音"], [&"Music", "乐音"], [&"Sfx", "音效"], [&"shake", "震颤"]]:
		var mid: StringName = spec[0]
		var mcell := HBoxContainer.new()
		mcell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mcell.add_theme_constant_override("separation", 4)
		var mlbl := UiKit.label(String(spec[1]), &"FootnoteLabel")
		mlbl.custom_minimum_size.x = 28.0
		mlbl.add_theme_font_size_override("font_size", 11)
		mlbl.add_theme_color_override("font_color", Color("#8EE888"))
		mcell.add_child(mlbl)
		var crt_bar := CRTMeterBar.new()
		crt_bar.name = "Fill"
		mcell.add_child(crt_bar)
		var vlbl := UiKit.label("100%", &"FootnoteLabel", HORIZONTAL_ALIGNMENT_RIGHT)
		vlbl.custom_minimum_size.x = 34.0
		vlbl.add_theme_font_size_override("font_size", 11)
		vlbl.add_theme_color_override("font_color", Color("#F4BC52"))
		mcell.add_child(vlbl)
		meters_grid.add_child(mcell)
		_meter_bars[mid] = crt_bar
		_meter_vals[mid] = vlbl

	# 跨过 CRT 下沿实体旋钮与 5.25" 驱动器控制条（确保绝不压到电平条）
	var bezel_gap := Control.new()
	bezel_gap.custom_minimum_size = Vector2(0.0, 38.0)
	bezel_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folio.add_child(bezel_gap)

	# --- 中舱：内凹拉丝钢板实体机械按键盘（旁侧操作说明，点按任意实体键直接改键） ---
	var manual_head := HBoxContainer.new()
	manual_head.name = "SideManualHeader"
	manual_head.custom_minimum_size = Vector2(0.0, 21.0)
	folio.add_child(manual_head)
	var manual_title := UiKit.label("旁侧操作说明 · 实体按键盘", &"TinyStrongLabel")
	manual_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manual_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	manual_title.add_theme_font_size_override("font_size", 11)
	manual_title.add_theme_color_override("font_color", Color("#F2D8A0"))
	manual_head.add_child(manual_title)
	var manual_sub := UiKit.label("点按改键 · Tab 挂图", &"FootnoteLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	manual_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	manual_sub.add_theme_font_size_override("font_size", 11)
	manual_sub.add_theme_color_override("font_color", Color("#D8B474"))
	manual_head.add_child(manual_sub)

	var manual_grid := GridContainer.new()
	manual_grid.name = "SideControlsManual"
	manual_grid.columns = 2
	manual_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manual_grid.add_theme_constant_override("h_separation", 8)
	manual_grid.add_theme_constant_override("v_separation", 3)
	folio.add_child(manual_grid)
	for spec in SIDE_MANUAL_SPECS:
		var act: StringName = spec[0]
		var desc_text: String = spec[1]
		var row_btn := Button.new()
		row_btn.name = "ManualRow_%s" % String(act)
		row_btn.focus_mode = Control.FOCUS_NONE
		row_btn.custom_minimum_size = Vector2(118.0, 22.0)
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		row_btn.add_theme_stylebox_override("normal", empty_sb)
		row_btn.add_theme_stylebox_override("hover", empty_sb)
		row_btn.add_theme_stylebox_override("pressed", empty_sb)
		var key_switch := TactileKeySwitch.new(false)
		row_btn.add_child(key_switch)
		row_btn.mouse_entered.connect(key_switch.queue_redraw)
		row_btn.mouse_exited.connect(key_switch.queue_redraw)
		row_btn.pressed.connect(func() -> void:
			show_tab(TAB_KEYS)
			begin_capture(act)
		)
		var rbox := HBoxContainer.new()
		rbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		rbox.offset_left = 13.0
		rbox.offset_right = -7.0
		rbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_btn.add_child(rbox)
		var dlbl := UiKit.label(desc_text, &"BodyLabel")
		dlbl.name = "Label_%s" % String(act)
		dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dlbl.add_theme_font_size_override("font_size", 12)
		dlbl.add_theme_color_override("font_color", Color("#F0DFC0"))
		rbox.add_child(dlbl)
		var cap_lbl := UiKit.label("", &"KeyCapLabel", HORIZONTAL_ALIGNMENT_RIGHT)
		cap_lbl.name = "Key_%s" % String(act)
		cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap_lbl.add_theme_font_size_override("font_size", 11)
		cap_lbl.add_theme_color_override("font_color", Color("#FFB848"))
		rbox.add_child(cap_lbl)
		manual_grid.add_child(row_btn)
		_side_manual_rows[act] = row_btn
		_side_manual_caps[act] = cap_lbl

	var btn_gap := Control.new()
	btn_gap.name = "OpenControlsGap"
	btn_gap.custom_minimum_size = Vector2(0.0, 5.0)
	btn_gap.visible = _open_controls_cb.is_valid()
	btn_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folio.add_child(btn_gap)

	_switch_controls_btn = Button.new()
	_switch_controls_btn.name = "OpenControlsButton"
	_switch_controls_btn.text = "操作说明 [Tab]"
	_switch_controls_btn.theme_type_variation = &"PlateButton"
	_switch_controls_btn.focus_mode = Control.FOCUS_NONE
	_switch_controls_btn.custom_minimum_size = Vector2(0.0, 27.0)
	_switch_controls_btn.add_theme_font_size_override("font_size", 12)
	_switch_controls_btn.add_theme_color_override("font_color", Color("#FFE4A8"))
	_switch_controls_btn.add_theme_color_override("font_hover_color", Color("#FFF4D2"))
	var bar_empty := StyleBoxEmpty.new()
	_switch_controls_btn.add_theme_stylebox_override("normal", bar_empty)
	_switch_controls_btn.add_theme_stylebox_override("hover", bar_empty)
	_switch_controls_btn.add_theme_stylebox_override("pressed", bar_empty)
	var space_switch := TactileKeySwitch.new(true)
	_switch_controls_btn.add_child(space_switch)
	_switch_controls_btn.move_child(space_switch, 0)
	_switch_controls_btn.mouse_entered.connect(space_switch.queue_redraw)
	_switch_controls_btn.mouse_exited.connect(space_switch.queue_redraw)
	_switch_controls_btn.visible = _open_controls_cb.is_valid()
	_switch_controls_btn.pressed.connect(_trigger_open_controls)
	folio.add_child(_switch_controls_btn)

	# --- 下半舱：控制室活景观察窗（确保与横杆间留足间距） ---
	var diorama_gap := Control.new()
	diorama_gap.custom_minimum_size = Vector2(0.0, 3.0)
	diorama_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folio.add_child(diorama_gap)
	_diorama = ControlRoomDiorama.new()
	folio.add_child(_diorama)


func _trigger_open_controls() -> void:
	if not _open_controls_cb.is_valid():
		return
	_open_controls_cb.call()


static func scroll_cue(offset: float, limit: float) -> String:
	if limit < 1.0:
		return ""
	var arrows := "↓" if offset < 1.0 else ("↑" if offset >= limit - 1.0 else "↑ ↓")
	return ("Scroll  " if LocaleCatalog.is_english() else "滚动  ") + arrows


## Keep the original node paths while placing the actual tabs on the top edge
## and every editable entry on the right-hand folio.
func _layout_book() -> void:
	if _book_column == null or _page_host == null:
		return
	var card := _shell["card"] as Control
	if _control_room_mode:
		if card.size != CONTROL_ROOM_DOCK_SIZE:
			card.custom_minimum_size = CONTROL_ROOM_DOCK_SIZE
			card.size = CONTROL_ROOM_DOCK_SIZE
		var origin := _book_column.get_global_transform().affine_inverse() * card.global_position
		var split_x := card.size.x * 0.445
		var right := split_x + 22.0
		var width := card.size.x - right - 14.0
		_hint.custom_minimum_size.x = split_x - 98.0
		_book_tabs.position = origin + Vector2(split_x + 12.0, -34.0)
		_book_tabs.size = Vector2(card.size.x - split_x - 16.0, 80.0)
		_page_host.position = origin + Vector2(right + 4.0, 90.0)
		_page_host.size = Vector2(width - 8.0, card.size.y - 168.0)
		_book_footer.position = origin + Vector2(right + 4.0, card.size.y - 70.0)
		_book_footer.size = Vector2(width - 8.0, 48.0)
		var folio := _book_column.get_node("LeftFolio") as Control
		folio.position = origin + Vector2(38.0, 133.0)
		folio.size = Vector2(split_x - 76.0, card.size.y - 210.0)
		if _chassis != null:
			_chassis.queue_redraw()
		if _rig != null:
			_rig.queue_redraw()
		return
	if card.size.y > 650.0:
		card.reset_size()
	var origin := _book_column.get_global_transform().affine_inverse() * card.global_position
	var right := card.size.x * 0.5 + 32.0
	var width := card.size.x * 0.5 - 70.0
	_hint.custom_minimum_size.x = card.size.x * 0.5 - 86.0
	_book_tabs.position = origin + Vector2(card.size.x * 0.5 - 12.0, -34.0)
	_book_tabs.size = Vector2(card.size.x * 0.5 - 4.0, 80.0)
	_page_host.position = origin + Vector2(right, 86.0)
	_page_host.size = Vector2(width, card.size.y - 166.0)
	_book_footer.position = origin + Vector2(right, card.size.y - 72.0)
	_book_footer.size = Vector2(width, 48.0)
	var folio := _book_column.get_node("LeftFolio") as Control
	folio.position = origin + Vector2(38.0, 131.0)
	folio.size = Vector2(card.size.x * 0.5 - 76.0, card.size.y - 212.0)
	if _chassis != null:
		_chassis.queue_redraw()


## 页面第一行 ↑ 回到"自己的"标签，标签 ↓ 进自己页的第一行——不靠几何距离猜，
## 否则居中的第一行向上会跳到中间那个标签，顺手把页换了。
func _wire_focus() -> void:
	for i in _pages.size():
		var first := _page_controls(_pages[i])
		if first.is_empty():
			continue
		var top_row: Array[Control] = [first[0]]
		for control in top_row:
			control.focus_neighbor_top = control.get_path_to(_tab_buttons[i])
		_tab_buttons[i].focus_neighbor_bottom = _tab_buttons[i].get_path_to(first[0])


## 每页最后一行 ↓ 落到页脚「返回」，页脚 ↑ 回到当前页最后一行；键位页的
## 「恢复默认键位」与「返回」用 ←→ 串起来。换页时重算，避免焦点走进隐藏页。
func _wire_page_tail() -> void:
	if _back == null or _pages.is_empty():
		return
	var controls := _page_controls(_pages[_tab])
	if controls.is_empty():
		return
	var last := controls[controls.size() - 1]
	last.focus_neighbor_bottom = last.get_path_to(_back)
	_back.focus_neighbor_top = _back.get_path_to(last)
	if _reset_keys.visible:
		_reset_keys.focus_neighbor_right = _reset_keys.get_path_to(_back)
		_back.focus_neighbor_left = _back.get_path_to(_reset_keys)
	else:
		_reset_keys.focus_neighbor_right = NodePath()
		_back.focus_neighbor_left = NodePath()


func _page_controls(page: Control) -> Array[Control]:
	var out: Array[Control] = []
	for node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL:
			out.append(control)
	return out


func _footer_button(text: String, node_name: StringName) -> Button:
	var button := Button.new()
	button.name = String(node_name)
	button.text = text
	button.theme_type_variation = &"PlateButton"
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(148.0, UiKit.TOUCH_MIN)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#FFE4A8"))
	button.add_theme_color_override("font_hover_color", Color("#FFF4D2"))
	button.add_theme_color_override("font_focus_color", Color("#FFF4D2"))
	button.add_theme_color_override("font_pressed_color", Color("#FFB848"))
	var empty_sb := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty_sb)
	button.add_theme_stylebox_override("hover", empty_sb)
	button.add_theme_stylebox_override("pressed", empty_sb)
	button.add_theme_stylebox_override("focus", empty_sb)
	var cap := TactileKeySwitch.new(false)
	button.add_child(cap)
	button.mouse_entered.connect(func() -> void:
		button.grab_focus()
		cap.queue_redraw())
	button.mouse_exited.connect(cap.queue_redraw)
	button.focus_entered.connect(cap.queue_redraw)
	button.focus_exited.connect(cap.queue_redraw)
	return button


func _page(host: Control, node_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = node_name + "Scroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	host.add_child(scroll)
	var page := VBoxContainer.new()
	page.name = node_name
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.alignment = BoxContainer.ALIGNMENT_BEGIN
	page.add_theme_constant_override("separation", 5)
	scroll.add_child(page)
	return page


func _build_audio_page(host: Control) -> Control:
	var page := _page(host, "AudioPage")
	for bus in Settings.VOLUME_BUSES:
		# 总线不在布局里（音频包还没加 Music 时）就不摆出一个没用的滑条。
		if AudioServer.get_bus_index(bus) < 0:
			continue
		page.add_child(_slider_row(bus, String(BUS_NAMES.get(bus, String(bus)))))
	return page


func _build_display_page(host: Control) -> Control:
	var page := _page(host, "DisplayPage")
	page.add_child(_display_choice(&"resolution", "窗 口 分 辨 率"))
	page.add_child(_display_choice(&"display_fit", "缩 放 策 略"))
	var quality_title := "画质 · 换房生效" if Settings.locale().begins_with("zh") else "Next room FX"
	page.add_child(_display_choice(&"stage_quality", quality_title))
	page.add_child(_display_choice(&"vsync", "垂 直 同 步"))
	page.add_child(_display_choice(&"locale", "语 言"))
	page.add_child(_toggle_row(OPT_FULLSCREEN, "全 屏"))
	page.add_child(_toggle_row(OPT_SMOOTHING, "像 素 平 滑"))
	page.add_child(_slider_row(&"shake", "震 屏 强 度"))
	page.add_child(_slider_row(&"flash", "闪 光 强 度"))
	return page


func _display_choice(id: StringName, title: String) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(ROW_WIDTH, BOOK_ROW_HEIGHT)
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var plate := RackRowPlate.new(132.0, false)
	wrap.add_child(plate)
	_row_plates[id] = plate
	_row_accent(wrap, id)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 24.0
	row.offset_right = -12.0
	row.add_theme_constant_override("separation", 10)
	row.add_child(_name_label(title, 132.0))
	var choice := OptionButton.new()
	choice.name = String(id)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	choice.custom_minimum_size.y = 40.0
	choice.add_theme_font_size_override("font_size", 16)
	choice.add_theme_color_override("font_color", Color("#FFE4A8"))
	choice.add_theme_color_override("font_hover_color", Color("#FFF4D2"))
	choice.add_theme_color_override("font_focus_color", Color("#FFF4D2"))
	var sb_norm := _cr_box("cr_nixie_well.png", 6.0).duplicate() as StyleBoxTexture
	sb_norm.content_margin_left = 12
	sb_norm.content_margin_right = 12
	sb_norm.content_margin_top = 4
	sb_norm.content_margin_bottom = 4
	var sb_hot := _cr_box("cr_rack_unit_lit.png", 6.0).duplicate() as StyleBoxTexture
	sb_hot.content_margin_left = 12
	sb_hot.content_margin_right = 12
	sb_hot.content_margin_top = 4
	sb_hot.content_margin_bottom = 4
	choice.add_theme_stylebox_override("normal", sb_norm)
	choice.add_theme_stylebox_override("hover", sb_hot)
	choice.add_theme_stylebox_override("focus", sb_hot)
	choice.add_theme_stylebox_override("pressed", sb_hot)
	if id == &"resolution":
		for res in DisplayFit.PRESET_RESOLUTIONS:
			choice.add_item("%d × %d" % [res.x, res.y])
		var saved: Variant = Settings.value(id, Vector2i(1280, 720))
		choice.select(maxi(0, DisplayFit.PRESET_RESOLUTIONS.find(saved)))
	elif id == &"display_fit":
		for text in ["等比自适应", "扩展视野", "整数像素"]:
			choice.add_item(text)
		choice.select(int(Settings.value(id, DisplayFit.FitMode.ADAPTIVE)))
	elif id == &"stage_quality":
		var labels := ["精细 · 1440p", "流畅 · 720p", "兼容 · 2D"] if Settings.locale().begins_with("zh") else ["Detail · 1440p", "Fast · 720p", "Legacy · 2D"]
		for text in labels:
			choice.add_item(text)
		choice.select(Stage3DBackdrop.quality())
	elif id == &"locale":
		for text in LOCALE_LABELS:
			choice.add_item(text)
		choice.select(maxi(0, LOCALE_CODES.find(Settings.locale())))
	else:
		choice.add_item("关")
		choice.add_item("开")
		choice.select(1 if bool(Settings.value(id, true)) else 0)
	choice.item_selected.connect(_on_display_selected.bind(id))
	choice.mouse_entered.connect(choice.grab_focus)
	choice.focus_entered.connect(_set_row_focus.bind(id, true))
	choice.focus_exited.connect(_set_row_focus.bind(id, false))
	row.add_child(choice)
	wrap.add_child(row)
	_display_choices[id] = choice
	return wrap


func _on_display_selected(index: int, id: StringName) -> void:
	match id:
		&"resolution":
			DisplayFit.apply_resolution(DisplayFit.PRESET_RESOLUTIONS[index])
			_sync_toggle(OPT_FULLSCREEN)
		&"display_fit":
			DisplayFit.apply_fit_mode(index as DisplayFit.FitMode, null, true)
		&"stage_quality":
			Settings.set_value(id, index)
		&"vsync":
			DisplayFit.apply_vsync(index == 1)
		&"locale":
			if index >= 0 and index < LOCALE_CODES.size():
				Settings.set_locale(LOCALE_CODES[index], true)


func _build_assist_page(host: Control) -> Control:
	var page := _page(host, "AssistPage")
	page.add_child(_toggle_row(HintService.SETTING_ENABLED, "教 学 提 示"))
	for spec in [[&"assist_incoming", "受 伤 倍 率"], [&"assist_parry", "弹 反 窗 口"],
			[&"assist_toxin", "毒 素 速 率"], [&"subtitle_speed", "字 幕 速 度"],
			[&"text_scale", "文 本 缩 放"]]:
		var row := _slider_row(spec[0], spec[1])
		var slider := _sliders[spec[0]] as HSlider
		var limits: Vector2 = Settings.ASSIST_LIMITS[spec[0]]
		slider.min_value = limits.x * 100.0
		slider.max_value = limits.y * 100.0
		page.add_child(row)
	return page


func _build_keys_page(host: Control) -> Control:
	var page := _page(host, "KeysPage")
	var grid := GridContainer.new()
	grid.name = "KeyGrid"
	grid.columns = 1
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	page.add_child(grid)
	# Keep the bindings on one right-hand page; focus follows the scroll viewport.
	var actions: Array[StringName] = Settings.REBINDABLE
	for action in actions:
		grid.add_child(_key_row(action))
	return page


## 行底（Panel）+ 内容。焦点 / 悬停时行底换成"选中"贴图，名字变琥珀色。


func _row_bg() -> Panel:
	var bg := Panel.new()
	bg.name = "Bg"
	bg.theme_type_variation = &"SettingsRowNormal"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bg


func _row_content(row: Control) -> HBoxContainer:
	var content := HBoxContainer.new()
	content.name = "Content"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 24.0
	content.offset_right = -12.0
	content.add_theme_constant_override("separation", 10)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(content)
	return content


func _name_label(text: String, width: float) -> Label:
	# 冲压在右舱做旧黄铜铭牌上的深墨钢印字（保持 luminance < 0.22 的契约）。
	var label := UiKit.label(text.replace(" ", ""), &"BodyLabel")
	label.name = "Name"
	label.custom_minimum_size = Vector2(width, 0.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#18100A"))
	return label


## 行左缘的灯口：常态是暗锈，焦点 / 悬停时烧成余烬色（标题屏铁条的同一语汇）。
func _row_accent(row: Control, id: StringName) -> void:
	var accent := ColorRect.new()
	accent.name = "Accent"
	accent.color = Color(0.42, 0.26, 0.16, 0.7)
	accent.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	accent.offset_left = 5.0
	accent.offset_right = 8.5
	accent.offset_top = 18.0
	accent.offset_bottom = -18.0
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent)
	_row_accents[id] = accent


## 行尾的读数舱：数值 / 状态 / 键帽都装进同一种暗舱，页面读起来是一套仪表。
## 长文本（分辨率、缩放模式）会把舱撑到文字的实际宽度，往左吃掉行内的弹性空当。
func _readout_cell(id: StringName, value: Label) -> Control:
	var cell := ReadoutCell.new()
	cell.name = "Cell"
	value.set_anchors_preset(Control.PRESET_FULL_RECT)
	value.offset_left = 6.0
	value.offset_right = -6.0
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_color_override("font_color", Color("#FFB848"))
	cell.add_child(value)
	_value_cells[id] = cell
	return cell


## 读数舱按文字实际宽度撑开（分辨率 / 缩放模式这类长值）。
func _fit_cell(id: StringName) -> void:
	var cell := _value_cells.get(id) as Control
	var label := _value_labels.get(id) as Label
	if cell == null or label == null:
		return
	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	if font == null:
		return
	var w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	cell.custom_minimum_size.x = maxf(72.0, ceilf(w) + 16.0)


## 滑条轨道下的刻度：每 10% 一道黄铜细刻，1/2 处一道琥珀主刻。
func _slider_ticks(row: Control) -> void:
	var ticks := Control.new()
	ticks.name = "Ticks"
	ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x0 := 24.0 + 104.0 + 10.0
	var x1 := ROW_WIDTH - 12.0 - 88.0 - 10.0
	ticks.position = Vector2(x0, 0.0)
	ticks.size = Vector2(x1 - x0, UiKit.TOUCH_MIN)
	row.add_child(ticks)
	ticks.draw.connect(func() -> void:
		for i in 11:
			var f := float(i) / 10.0
			var x: float = 4.0 + f * (ticks.size.x - 8.0)
			var major := i % 5 == 0
			var h := 5.0 if major else 3.0
			var col := Color("#D89848", 0.85) if major else Color("#7A5834", 0.65)
			ticks.draw_rect(Rect2(x, 16.0, 1.0, h), col)
			ticks.draw_rect(Rect2(x, 43.0, 1.0, h), col))
	ticks.queue_redraw()


func _slider_row(id: StringName, title: String) -> Control:
	var row := Control.new()
	row.name = "Row_%s" % String(id)
	row.custom_minimum_size = Vector2(ROW_WIDTH, BOOK_ROW_HEIGHT)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bg := _row_bg()
	bg.modulate.a = 0.0
	row.add_child(bg)
	_row_bgs[id] = bg
	var plate := RackRowPlate.new(104.0, true)
	row.add_child(plate)
	_row_plates[id] = plate
	_row_accent(row, id)
	var content := _row_content(row)
	content.add_child(_name_label(title, 104.0))
	var slider := HSlider.new()
	slider.name = "Slider"
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = STEP
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.focus_mode = Control.FOCUS_ALL
	slider.custom_minimum_size = Vector2(128.0, UiKit.TOUCH_MIN)
	# 实体推子轨道与黄铜滑块
	slider.add_theme_stylebox_override("slider", ObjectKit.ink_track_style_box())
	slider.add_theme_stylebox_override("grabber_area", ObjectKit.ink_fill_style_box(false))
	slider.add_theme_stylebox_override("grabber_area_highlight", ObjectKit.ink_fill_style_box(true))
	var bead := ObjectKit.create_brass_bead_icon(false)
	var bead_hi := ObjectKit.create_brass_bead_icon(true)
	slider.add_theme_icon_override("grabber", bead)
	slider.add_theme_icon_override("grabber_highlight", bead_hi)
	slider.add_theme_icon_override("grabber_disabled", bead)

	slider.value_changed.connect(_on_slider_changed.bind(id))
	slider.drag_ended.connect(_on_slider_drag_ended)
	slider.focus_entered.connect(_set_row_focus.bind(id, true))
	slider.focus_exited.connect(_set_row_focus.bind(id, false))
	slider.mouse_entered.connect(slider.grab_focus)
	content.add_child(slider)
	var value := UiKit.label("100%", &"KeyCapLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	value.name = "Value"
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(_readout_cell(id, value))
	_slider_ticks(row)
	_sliders[id] = slider
	_value_labels[id] = value
	return row


## 整行就是一个按钮：名字在左，当前值在右（值坐在读数舱里）。
func _button_row(id: StringName, title: String, width: float) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"SettingsButton"
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(width, BOOK_ROW_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var empty_sb := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty_sb)
	button.add_theme_stylebox_override("hover", empty_sb)
	button.add_theme_stylebox_override("pressed", empty_sb)
	button.add_theme_stylebox_override("focus", empty_sb)
	button.mouse_entered.connect(button.grab_focus)
	var plate := RackRowPlate.new(132.0, false)
	button.add_child(plate)
	_row_plates[id] = plate
	_row_accent(button, id)
	var content := _row_content(button)
	content.add_child(_name_label(title, 132.0))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(spacer)
	var value := UiKit.label("", &"KeyCapLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	value.name = "Value"
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(_readout_cell(id, value))
	return button


## 开关行的"开/关"染色：开是余烬金、关是灰。整页扫一眼就知道哪几项开着，
## 不用逐行读字 —— 键位行的键帽不染色（本色已经是琥珀），只有布尔值才需要
## 状态色，否则"关"字比键名还醒目，反而抢焦点。
func _paint_toggle(label: Label, on: bool) -> void:
	label.text = "开" if on else "关"
	label.modulate = Color("#C0392B") if on else Color(0.48, 0.42, 0.38, 0.75)
	# 开状态的读数舱描一道朱砂印边：整页扫一眼就知道哪几项开着。
	var cell := label.get_parent() as ReadoutCell
	if cell != null:
		cell.lit = on
		cell.stamped = true
		label.visible = false
		cell.queue_redraw()


func _toggle_row(id: StringName, title: String) -> Control:
	var button := _button_row(id, title, ROW_WIDTH)
	button.name = "Toggle_%s" % String(id)
	button.pressed.connect(_on_toggle_pressed.bind(id))
	# 开关行和滑条行一样：焦点 / 悬停点亮左缘灯口。
	button.focus_entered.connect(_set_row_focus.bind(id, true))
	button.focus_exited.connect(_set_row_focus.bind(id, false))
	_toggles[id] = button
	_value_labels[id] = button.get_node("Content/Cell/Value")
	return button


func _key_row(action: StringName) -> Control:
	var button := _button_row(action, KeyLabels.action_name(action), KEY_COLUMN_WIDTH)
	button.name = "KeyRow_%s" % String(action)
	button.pressed.connect(_on_key_pressed.bind(action))
	# 焦点所在的行也换选中贴图：键位页没有滑条那样的行底联动，
	# 全靠这层让"当前在改哪一行"在鼠标和键盘下同源。
	button.focus_entered.connect(_set_row_focus.bind(action, true))
	button.focus_exited.connect(_set_row_focus.bind(action, false))
	_key_buttons[action] = button
	_key_caps[action] = button.get_node("Content/Cell/Value")
	return button


# --- 同步显示 ------------------------------------------------------------------

func _sync_all() -> void:
	for id in _sliders:
		_sync_slider(id)
	for id in _toggles:
		_sync_toggle(id)
	_sync_locale_choice()
	_refresh_locale_texts()
	_sync_keys()


func _sync_locale_choice() -> void:
	var choice := _display_choices.get(&"locale") as OptionButton
	if choice == null:
		return
	var idx := maxi(0, LOCALE_CODES.find(Settings.locale()))
	if choice.selected != idx:
		choice.select(idx)


func _refresh_locale_texts() -> void:
	var english := LocaleCatalog.is_english()
	for i in _tab_buttons.size():
		if i < TAB_TITLES.size():
			var tr := LocaleCatalog.translate(TAB_TITLES[i])
			_tab_buttons[i].text = tr
			if i < _tab_caps.size() and _tab_caps[i] != null:
				_tab_caps[i].title_text = tr
				_tab_caps[i].queue_redraw()
	if _back != null:
		if _control_room_mode:
			_back.text = "◀ Exit control room [Esc]" if english else "◀ 退出控制室 [Esc]"
		else:
			_back.text = LocaleCatalog.translate("返 回")
	if _switch_controls_btn != null:
		_switch_controls_btn.text = "Controls [Tab]" if english else "操作说明 [Tab]"
	if _reset_keys != null:
		_reset_keys.text = LocaleCatalog.translate("恢复默认键位")
	if _page_caption != null and _tab >= 0 and _tab < TAB_TITLES.size():
		_page_caption.text = LocaleCatalog.translate(TAB_TITLES[_tab]).replace(" ", "")
	var meters_title := _book_column.find_child("MetersTitle", true, false) as Label
	if meters_title != null:
		meters_title.text = "Current settings" if english else "当前设置"
	_apply_hint()


func _slider_percent(id: StringName) -> float:
	match id:
		&"shake":
			return Settings.shake_scale * 100.0
		&"flash":
			return Settings.flash_scale * 100.0
		&"assist_incoming", &"assist_parry", &"assist_toxin", &"subtitle_speed", &"text_scale":
			return float(Settings.value(id, 1.0)) * 100.0
		_:
			return Settings.assist(id) * 100.0 if Settings.ASSIST_LIMITS.has(id) else Settings.volume_percent(id)


func _sync_slider(id: StringName) -> void:
	var slider := _sliders[id] as HSlider
	var pct := _slider_percent(id)
	slider.set_value_no_signal(pct)
	(_value_labels[id] as Label).text = "%d%%" % int(round(pct))
	_sync_meter(id, pct)


func _sync_meter(id: StringName, pct: float) -> void:
	var bar := _meter_bars.get(id) as CRTMeterBar
	if bar != null:
		bar.ratio = clampf(pct / 100.0, 0.0, 1.0)
	var vlbl := _meter_vals.get(id) as Label
	if vlbl != null:
		vlbl.text = "%d%%" % int(round(pct))


func _toggle_state(id: StringName) -> bool:
	match id:
		OPT_FULLSCREEN:
			return DisplayFit.is_fullscreen()
		OPT_SMOOTHING:
			return GamePresentation.pixel_smoothing
		_:
			return bool(Settings.value(id, true))


func _sync_toggle(id: StringName) -> void:
	var label := _value_labels.get(id) as Label
	if label == null:
		return
	_paint_toggle(label, _toggle_state(id))


func _sync_keys() -> void:
	for action in _key_caps:
		var btn := _key_buttons.get(action) as Button
		if btn != null:
			var name_lbl := btn.get_node_or_null("Content/Name") as Label
			if name_lbl != null:
				name_lbl.text = KeyLabels.action_name(action)
		var cap := _key_caps[action] as Label
		if action == _capturing:
			cap.text = "按下新按键…"
			cap.modulate = UiKit.EMBER
			var bg := _row_bgs.get(action) as Panel
			if bg != null:
				bg.theme_type_variation = &"SettingsRowFocused"
			var plate := _row_plates.get(action) as RackRowPlate
			if plate != null:
				plate.focused = true
		else:
			cap.text = KeyLabels.label(action)
			cap.modulate = Color.WHITE
			if _key_buttons.get(action) != null \
					and not (_key_buttons[action] as Button).has_focus():
				var normal := _row_bgs.get(action) as Panel
				if normal != null:
					normal.theme_type_variation = &"SettingsRowNormal"
				var plate := _row_plates.get(action) as RackRowPlate
				if plate != null:
					plate.focused = false
		# 键帽文字长度会变（"按下新按键…" 比 "J" 长得多）：读数舱跟着文字走。
		_fit_cell(action)
	_sync_side_manual()


func _sync_side_manual() -> void:
	for spec in SIDE_MANUAL_SPECS:
		var act: StringName = spec[0]
		var tpl: String = spec[2]
		var cap := _side_manual_caps.get(act) as Label
		if cap == null:
			continue
		if _capturing == act:
			cap.text = "[ 按下新键… ]"
			cap.modulate = UiKit.EMBER
		else:
			cap.text = "[ %s ]" % KeyLabels.format(tpl)
			cap.modulate = Color.WHITE


func _set_row_focus(id: StringName, focused: bool) -> void:
	var accent := _row_accents.get(id) as ColorRect
	if accent != null:
		accent.color = UiKit.EMBER if focused else Color(0.42, 0.26, 0.16, 0.7)
	var plate := _row_plates.get(id) as RackRowPlate
	if plate != null:
		plate.focused = focused
	var bg := _row_bgs.get(id) as Panel
	if bg != null:
		bg.theme_type_variation = &"SettingsRowFocused" if focused else &"SettingsRowNormal"
		return


func _on_setting_changed(key: StringName) -> void:
	if _building or _root == null:
		return
	if key == &"keys":
		_sync_keys()
	elif key == &"locale":
		_sync_locale_choice()
		_refresh_locale_texts()
		_sync_keys()
	elif _sliders.has(key):
		_sync_slider(key)


# --- 页面 ----------------------------------------------------------------------

func current_tab() -> int:
	return _tab


func _select_tab(index: int) -> void:
	if _building or index == _tab and _pages[index].visible:
		return
	_cancel_capture()
	_show_page(index)
	UiKit.sfx(&"ui_tick", &"ui_move")


func _show_page(index: int) -> void:
	_tab = clampi(index, 0, _pages.size() - 1)
	if _chassis != null:
		_chassis.active_tab = _tab
		_chassis.active_scroll = _pages[_tab].get_parent() as ScrollContainer
		_chassis.queue_redraw()
	for i in _pages.size():
		var is_active := (i == _tab)
		_pages[i].visible = is_active
		_pages[i].get_parent().visible = is_active
		_tab_buttons[i].set_pressed_no_signal(false)
		_tab_buttons[i].add_theme_stylebox_override("normal", ObjectKit.ribbon_style_box(i, is_active))
		_tab_buttons[i].custom_minimum_size.y = 84.0 if is_active else 72.0
		if i < _tab_caps.size() and _tab_caps[i] != null:
			_tab_caps[i].active = is_active
			_tab_caps[i].queue_redraw()
		_set_tab_ember(i, is_active)
	_tab_buttons[_tab].set_pressed_no_signal(true)
	if _page_caption != null:
		_page_caption.text = LocaleCatalog.translate(TAB_TITLES[_tab]).replace(" ", "")
	var dressing: Node = _shell.get("dressing")
	if dressing != null and dressing.has_method("set_active_tab"):
		dressing.call("set_active_tab", _tab)
	if _diorama != null:
		_diorama.pulse_terminal(_tab == TAB_KEYS)
	if _control_room_mode and _on_tab_changed_cb.is_valid():
		_on_tab_changed_cb.call(_tab)
	_reset_keys.visible = _tab == TAB_KEYS
	_wire_page_tail()
	_apply_hint()
	_layout_book.call_deferred()


## 底部提示带：有瞬时消息时盖着消息，平时写当前页的那句说明。
func _apply_hint() -> void:
	if _hint == null:
		return
	if _notice_text != "":
		_hint.text = _notice_text
	else:
		_hint.text = TAB_HINTS_EN[_tab] if LocaleCatalog.is_english() else TAB_HINTS[_tab]


## 标签下的余烬短棒：当前页亮起（快入慢出），其余熄掉。headless / 构建期直接落位。
func _set_tab_ember(i: int, on: bool) -> void:
	var bar := _tab_buttons[i].get_node_or_null("EmberBar") as CanvasItem
	if bar == null:
		return
	var target := 1.0 if on else 0.0
	if _building or DisplayServer.get_name() == "headless" or not is_inside_tree():
		bar.modulate.a = target
		return
	var tw := create_tween()
	tw.tween_property(bar, "modulate:a", target, 0.22 if on else 0.12) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 当前页第一个能拿焦点的控件。
func first_control() -> Control:
	for node in _pages[_tab].find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			return control
	return null


func _focus_first() -> void:
	var first := first_control()
	if first != null:
		first.grab_focus()


# --- 开合 ----------------------------------------------------------------------

func is_open() -> bool:
	return visible


func set_corridor_entry_dir(dir: int) -> void:
	_corridor_entry_dir = dir


func diorama() -> ControlRoomDiorama:
	return _diorama


func open() -> void:
	if visible:
		return
	_closing = false
	_cancel_capture()
	_notice_text = ""
	_sync_all()
	_show_page(TAB_AUDIO)
	visible = true
	if _diorama != null:
		_diorama.enter_corridor(_corridor_entry_dir)
		if DisplayServer.get_name() == "headless":
			_diorama._running = false
	if _control_room_mode:
		(_shell.get("finish_instantly") as Callable).call()
		_apply_control_room_dock(true)
		var card := _shell.get("card") as Control
		if card != null and DisplayServer.get_name() != "headless":
			card.position.x = CONTROL_ROOM_DOCK_POS.x + 36.0
			card.modulate.a = 0.0
			var tw := create_tween()
			_dock_tween = tw
			tw.set_parallel(true)
			tw.tween_property(card, "position:x", CONTROL_ROOM_DOCK_POS.x, 0.20) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", 1.0, 0.16)
	else:
		(_shell.get("play_intro") as Callable).call()
	GameContext.suppress_gameplay_input()
	UiKit.sfx(&"ui_select")
	# 可见之后才能拿焦点。
	_focus_first.call_deferred()


func is_closing() -> bool:
	return _closing


func close(immediate: bool = false) -> void:
	if not visible or _closing:
		return
	_closing = true
	_cancel_capture()
	flush()
	GameContext.suppress_gameplay_input()
	UiKit.sfx(&"ui_back")
	if _control_room_mode:
		var card := _shell.get("card") as Control
		if _dock_tween != null and _dock_tween.is_valid():
			_dock_tween.kill()
		if immediate or card == null or DisplayServer.get_name() == "headless":
			_finish_dock_close(card)
			return
		var tw := create_tween()
		_dock_tween = tw
		tw.set_parallel(true)
		tw.tween_property(card, "position:x", CONTROL_ROOM_DOCK_POS.x + 36.0, 0.16) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(card, "modulate:a", 0.0, 0.15)
		tw.chain().tween_callback(_finish_dock_close.bind(card))
		return
	# 退场动画播完才隐藏：卡片沉回去、纱幕收掉，然后才 emit closed。
	(_shell.get("play_outro") as Callable).call(func() -> void:
		if not is_instance_valid(self):
			return
		_closing = false
		visible = false
		closed.emit()
	)


func _finish_dock_close(card: Control) -> void:
	if card != null:
		card.position = CONTROL_ROOM_DOCK_POS
		card.modulate.a = 1.0
	_closing = false
	visible = false
	closed.emit()


## 把还没落盘的改动写出去（拖动期间只改内存）。
func flush() -> void:
	if _dirty:
		_dirty = false
		_save_left = 0.0
		Settings.save_settings()


func _mark_dirty() -> void:
	_dirty = true
	_save_left = SAVE_DELAY


func _process(delta: float) -> void:
	_tick_cool = maxf(0.0, _tick_cool - delta)
	if _dirty:
		_save_left -= delta
		if _save_left <= 0.0:
			flush()
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0 and _capturing == &"":
			_notice_text = ""
			if _hint != null:
				_hint.modulate = Color.WHITE
			_apply_hint()
	# 读数闪光衰减（只在滑条值刚变过时才逐帧跑）。
	if not _value_flash.is_empty():
		var done: Array = []
		for id in _value_flash:
			var left: float = maxf(0.0, float(_value_flash[id]) - delta * 2.6)
			_value_flash[id] = left
			var label := _value_labels.get(id) as Label
			if label != null:
				label.modulate = Color.WHITE.lerp(UiKit.EMBER, left)
			if left <= 0.0:
				done.append(id)
		for id in done:
			_value_flash.erase(id)


func _say(text: String) -> void:
	_notice_text = text
	_notice_left = NOTICE_HOLD
	_apply_hint()


# --- 滑条 / 开关 ---------------------------------------------------------------

func _on_slider_changed(value: float, id: StringName) -> void:
	if _building:
		return
	match id:
		&"shake":
			Settings.set_shake_scale(value / 100.0, false)
		&"flash":
			Settings.set_flash_scale(value / 100.0, false)
		&"assist_incoming", &"assist_parry", &"assist_toxin", &"subtitle_speed", &"text_scale":
			Settings.set_value(id, clampf(value / 100.0, 0.5, 1.5), false)
		_:
			if Settings.ASSIST_LIMITS.has(id):
				Settings.set_value(id, value / 100.0, false)
			else:
				Settings.set_volume_percent(id, value, false)
	(_value_labels[id] as Label).text = "%d%%" % int(round(value))
	_sync_meter(id, value)
	# 读数舱亮一下：值刚变的那一下读数烧成余烬色，随后慢慢退回去。
	_value_flash[id] = 1.0
	_mark_dirty()
	if _tick_cool <= 0.0:
		_tick_cool = TICK_INTERVAL
		UiKit.sfx(&"ui_tick", &"ui_move")


func _on_slider_drag_ended(_changed: bool) -> void:
	flush()


func _on_toggle_pressed(id: StringName) -> void:
	_cancel_capture()
	match id:
		OPT_FULLSCREEN:
			DisplayFit.toggle_fullscreen()
			Settings.set_value(OPT_FULLSCREEN, DisplayFit.is_fullscreen())
		OPT_SMOOTHING:
			GamePresentation.set_pixel_smoothing(not GamePresentation.pixel_smoothing)
			Settings.set_value(OPT_SMOOTHING, GamePresentation.pixel_smoothing)
		_:
			Settings.set_value(id, not bool(Settings.value(id, true)))
	_sync_toggle(id)
	UiKit.sfx(&"ui_select")


# --- 改键 ----------------------------------------------------------------------

func capturing() -> StringName:
	return _capturing


func _on_key_pressed(action: StringName) -> void:
	if _capturing == action:
		_cancel_capture()
		return
	begin_capture(action)


func begin_capture(action: StringName) -> void:
	if not Settings.REBINDABLE.has(action):
		return
	_capturing = action
	_sync_keys()
	_say("按下「%s」的新按键 · Esc 取消" % KeyLabels.action_name(action))
	# 抓键期间提示带烧成余烬色：整屏只有这一处在等输入，必须一眼能找到。
	if _hint != null:
		_hint.modulate = UiKit.EMBER
	_notice_left = 0.0  # 抓键期间提示常驻，直到完成或取消


func _cancel_capture() -> void:
	if _capturing == &"":
		return
	_capturing = &""
	_sync_keys()
	_notice_text = ""
	if _hint != null:
		_hint.modulate = Color.WHITE
	_apply_hint()


## 抓键入口：返回 true 表示这个事件被改键流程吃掉了。测试可以直接喂 InputEventKey / 手柄按键或轴。
func handle_capture_event(event: InputEvent) -> bool:
	if _capturing == &"":
		return false
	if event is InputEventKey and event.is_action_pressed(&"ui_cancel"):
		_cancel_capture()
		return true
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			# 抓键期间键盘的松开 / 连发也不能漏给界面（空格会触发按钮）。
			return true
		var physical := int(key.physical_keycode)
		if physical == 0:
			# 只带 keycode 的事件（合成输入）：QWERTY 下两者同值。
			physical = int(key.keycode)
		KeyLabels.set_device(KeyLabels.DEVICE_KEYBOARD)
		finish_capture(physical)
		return true
	if event is InputEventJoypadButton:
		var btn := event as InputEventJoypadButton
		if not btn.pressed:
			return true
		if btn.button_index == JOY_BUTTON_START:
			_cancel_capture()
			return true
		KeyLabels.set_device(KeyLabels.DEVICE_GAMEPAD)
		finish_pad_capture(Settings.encode_pad_event(btn))
		return true
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) < 0.6:
			return false
		KeyLabels.set_device(KeyLabels.DEVICE_GAMEPAD)
		finish_pad_capture(Settings.encode_pad_event(motion))
		return true
	return false


func finish_capture(physical: int) -> void:
	var action := _capturing
	if action == &"":
		return
	var result := Settings.rebind_action(action, physical)
	_capturing = &""
	_sync_keys()
	var key_name := KeyLabels.label(action)
	if result == &"reserved":
		_say("这个键不能用（Esc 与 回车 留给菜单）")
	elif result == &"":
		_say("「%s」已改为 %s" % [KeyLabels.action_name(action), key_name])
	else:
		_say("「%s」与「%s」的按键已互换" % [KeyLabels.action_name(action),
				KeyLabels.action_name(result)])


func finish_pad_capture(token: String) -> void:
	var action := _capturing
	if action == &"":
		return
	var result := Settings.rebind_pad_action(action, token)
	_capturing = &""
	_sync_keys()
	var key_name := KeyLabels.label(action)
	if result == &"reserved":
		_say("这个按键不能用（Start 留给菜单）")
	elif result == &"":
		_say("「%s」已改为 %s" % [KeyLabels.action_name(action), key_name])
	else:
		_say("「%s」与「%s」的按键已互换" % [KeyLabels.action_name(action),
				KeyLabels.action_name(result)])


func _on_reset_keys() -> void:
	_cancel_capture()
	Settings.reset_keys()
	_sync_keys()
	_say("键位已恢复默认")
	UiKit.sfx(&"ui_select")


func _input(event: InputEvent) -> void:
	if visible and handle_capture_event(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_TAB and _open_controls_cb.is_valid():
		_trigger_open_controls()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_page_down") or _is_shoulder(event, JOY_BUTTON_RIGHT_SHOULDER):
		_step_tab(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_page_up") or _is_shoulder(event, JOY_BUTTON_LEFT_SHOULDER):
		_step_tab(-1)
		get_viewport().set_input_as_handled()


func _is_shoulder(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.pressed \
			and (event as InputEventJoypadButton).button_index == button


func _step_tab(step: int) -> void:
	_select_tab(posmod(_tab + step, _pages.size()))
	_focus_first()


# --- 测试 / 工具用 -------------------------------------------------------------

func slider_for(id: StringName) -> HSlider:
	return _sliders.get(id) as HSlider


func choice_for(id: StringName) -> OptionButton:
	return _display_choices.get(id) as OptionButton


func toggle_for(id: StringName) -> Button:
	return _toggles.get(id) as Button


func key_button_for(action: StringName) -> Button:
	return _key_buttons.get(action) as Button


func key_cap_text(action: StringName) -> String:
	return (_key_caps[action] as Label).text if _key_caps.has(action) else ""


func notice_text() -> String:
	return _notice_text


func back_button() -> Button:
	return _back


func tab_button(index: int) -> Button:
	return _tab_buttons[index]


## 切页（工具 / 测试 / 手柄肩键共用）。可见时把焦点送进新页的第一行：
## 否则换页后焦点还留在上一页已隐藏的控件上，页面上一个高亮都没有。
func show_tab(index: int) -> void:
	_select_tab(index)
	if visible:
		_focus_first.call_deferred()
