extends Control
## A pair of peak meters on the monitor bus. These are read-only and never
## insert effects or change the mix. Dial markings and needles share one scale.

const FLOOR_DB := -48.0
const RELEASE_DB_PER_SECOND := 32.0
const SWEEP := 0.91
const MARKS := [-48, -36, -24, -12, -6, 0]
const BRASS := Color("#D7AD70")
const HOT := Color("#F08049")

var levels := Vector2(FLOOR_DB, FLOOR_DB)
var bezel: StyleBox
var _elapsed := 0.0


func _init() -> void:
	name = "StereoPeakMeter"
	custom_minimum_size = Vector2(0.0, 100.0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_sync_visibility)


func _ready() -> void:
	_sync_visibility()


func _sync_visibility() -> void:
	levels = Vector2(FLOOR_DB, FLOOR_DB)
	_elapsed = 0.0
	set_process(is_visible_in_tree())
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 1.0 / 30.0:
		return
	var bus := AudioServer.get_bus_index(&"Master")
	var peak := Vector2(FLOOR_DB, FLOOR_DB)
	if bus >= 0 and not AudioServer.is_bus_mute(bus):
		peak.x = AudioServer.get_bus_peak_volume_left_db(bus, 0)
		peak.y = AudioServer.get_bus_peak_volume_right_db(bus, 0)
	_follow_peaks(peak, _elapsed)
	_elapsed = 0.0


func _follow_peaks(peak: Vector2, delta: float) -> void:
	var next := levels - Vector2.ONE * RELEASE_DB_PER_SECOND * delta
	for side in 2:
		var sample := peak[side] if is_finite(peak[side]) else FLOOR_DB
		next[side] = clampf(maxf(next[side], sample), FLOOR_DB, 0.0)
	if levels != next:
		levels = next
		queue_redraw()


func _angle(db: float) -> float:
	return lerpf(-SWEEP, SWEEP, inverse_lerp(FLOOR_DB, 0.0, db))


func _draw() -> void:
	var font := get_theme_font(&"font", &"Label")
	var face := Rect2(Vector2(4.0, 3.0), size - Vector2(8.0, 7.0))
	draw_rect(face, Color("#100E11"))
	if bezel != null:
		draw_style_box(bezel, face)
	var center := face.get_center()
	var header := "MASTER  ·  dBFS" if LocaleCatalog.is_english() else "主 输 出  ·  dBFS"
	draw_rect(Rect2(center.x - 58.0, face.position.y + 4.0, 116.0, 18.0), Color("#161313", 0.97))
	draw_string(font, Vector2(0.0, face.position.y + 17.0), header, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color("#F1C282"))
	for sign_x in [-1.0, 1.0]:
		var side := Vector2(sign_x, 0.0)
		var start := Vector2(center.x, face.position.y + 13.0)
		draw_line(start + side * 60.0, start + side * (center.x - 22.0), Color("#6B4B30"))
		draw_circle(start + side * (center.x - 19.0), 1.4, BRASS)
	var glass_y := face.position.y + 24.0
	var glass_h := face.end.y - glass_y - 8.0
	for channel in 2:
		var w := face.size.x * 0.5 - 12.0
		var glass := Rect2(face.position.x + 8.0 + channel * (w + 8.0), glass_y, w, glass_h)
		_draw_dial(glass, channel, font)


func _draw_dial(glass: Rect2, channel: int, font: Font) -> void:
	if bezel != null:
		draw_style_box(bezel, glass)
	draw_rect(glass.grow(-5.0), Color("#0C0B0E", 0.67))
	draw_rect(glass.grow(-5.0), Color("#946E43", 0.64), false, 1.0)
	draw_line(glass.position + Vector2(7, 7), Vector2(glass.end.x - 7, glass.position.y + 7), Color("#E5CC9D", 0.30))
	var glow := preload("res://scripts/fx/fx_particles.gd").soft_glow()
	if glow != null:
		draw_texture_rect(glow, glass.grow(-6.0), false, Color("#E6AE62", 0.22))
	var radius := minf(glass.size.x * 0.54, glass.size.y - 22.0)
	var pivot := glass.get_center() + Vector2.DOWN * (radius * 0.5)
	var caption := "L" if channel == 0 else "R"
	if glass.size.y > 144:
		var db := levels[channel]
		var value := "—" if db <= FLOOR_DB else "%d" % roundi(db)
		caption += "   " + value + " dB"
		draw_string(font, Vector2(glass.position.x, glass.position.y + 23.0), caption,
				HORIZONTAL_ALIGNMENT_CENTER, glass.size.x, 13, Color("#F4D39B"))
	else:
		draw_string(font, pivot + Vector2(-15.0, -radius * 0.27), caption,
				HORIZONTAL_ALIGNMENT_CENTER, 30.0, 12, Color("#CEC3AC"))
	var hot_start := _angle(-6.0) - PI * 0.5
	draw_arc(pivot, radius * 0.78, -PI * 0.5 - SWEEP, hot_start, 48, BRASS, 1.1, true)
	draw_arc(pivot, radius * 0.78, hot_start, SWEEP - PI * 0.5, 14, HOT, 2.5, true)
	for db in range(int(FLOOR_DB), 1, 3):
		var ray := Vector2.UP.rotated(_angle(db))
		var major := db in MARKS
		var ink := HOT if db >= -6 else BRASS
		draw_line(pivot + ray * (radius * 0.78 - (6.0 if major else 3.0)), pivot + ray * radius * 0.78, ink, 1.0, true)
		if major and (radius >= 74.0 or (radius >= 46.0 and db % 24 == 0)):
			var pos := pivot + ray * (radius * 0.78 + 10.0)
			draw_string(font, pos + Vector2(-13.0, 3.0), str(db), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 10, ink)
	var tip := pivot + Vector2.UP.rotated(_angle(levels[channel])) * radius * 0.83
	draw_line(pivot, tip, Color("#F18136", 0.25), 4.0, true)
	draw_line(pivot, tip, Color("#FFB353"), 1.5, true)
	draw_circle(pivot, 5.0, Color("#08090C"), true, -1.0, true)
	draw_circle(pivot, 3.3, Color("#9A673C"), true, -1.0, true)
	draw_circle(pivot + Vector2(-0.7, -0.8), 1.5, Color("#FFE3A1"), true, -1.0, true)
