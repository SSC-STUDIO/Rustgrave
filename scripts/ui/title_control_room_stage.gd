class_name TitleControlRoomStage
extends Node2D
## 桥头控制室实景舞台（TitleWorld 左侧 x=0..250 世界像素，即设计屏左半 0..500px 整块真实场景）。
##
## 不是弹窗里的缩略贴图：用与标题活景完全同一套 640x360 像素尺度、铸铁砖墙、转动齿轮、
## 古董 CRT 电脑工作台、墙面四纸操作说明挂图架，以及真正在地面网格上奔跑/驻足操作的
## 余烬骑士共同组成；所有铜管线缆穿过右壁直接接入右侧控制台壁板。

const GLOW := "res://assets/title/glow.png"
const BG_TEX_PATH := "res://assets/hd/title/control_room_bg.png"
const FxParticles := preload("res://scripts/fx/fx_particles.gd")

const ROOM_W := 248.0
const FLOOR_Y := 258.0
const CEIL_Y := 22.0

const DESK_RECT := Rect2(56.0, 169.0, 90.0, 91.0)
const BOARD_RECT := Rect2(154.0, 118.0, 74.0, 140.0)
const EXIT_ARCH_RECT := Rect2(0.0, 120.0, 55.0, 140.0)

const DESK_KNIGHT_X := 102.0
const BOARD_KNIGHT_X := 180.0

var _active := false
var _mode: StringName = &"settings"
var _dir := -1
var _t := 0.0
var _gear_angle := 0.0
var _focus_target: StringName = &"settings"
var _spark_t := 0.0
var _sparks: Array[Dictionary] = []

var _knight_root: Node2D
var _knight_anim: FrameAnimSprite
var _knight_walk: Tween
var _fade_tween: Tween
var _lamp_glow: Sprite2D
var _crt_glow: Sprite2D
var _board_glow: Sprite2D
var _bg_tex: Texture2D


func _init() -> void:
	name = "ControlRoomStage"
	visible = false
	z_index = 80
	modulate.a = 0.0
	texture_filter = DensityTextures.preferred_canvas_filter()


func _ready() -> void:
	# 处于主 CanvasModulate 之外（加设自身柔和暗底+局部加色光源），保证房间结构与骑士始终清晰可控，
	# 同时零新增 PointLight2D（严格遵守 MAX_LIGHTS 预算）。
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_bg_tex = DensityTextures.load_texture(BG_TEX_PATH)
	_build_lights()
	_build_knight()


func _build_lights() -> void:
	var base_glow := DensityTextures.load_texture(GLOW)
	var glow_tex := FxParticles.soft_glow()
	if glow_tex == null:
		glow_tex = base_glow
	if glow_tex == null:
		return
	# soft_glow() is 512px vs legacy glow.png 128px; scale down so Sprite2D world footprint matches.
	var glow_ratio := float(base_glow.get_width()) / float(glow_tex.get_width()) if base_glow != null else 0.25
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_lamp_glow = Sprite2D.new()
	_lamp_glow.texture = glow_tex
	_lamp_glow.material = add_mat
	_lamp_glow.position = Vector2(123.0, 56.0) if _bg_tex != null else Vector2(130.0, 148.0)
	_lamp_glow.scale = Vector2(1.10, 0.90) * glow_ratio
	_lamp_glow.modulate = Color(0.55, 0.85, 0.96, 0.20) if _bg_tex != null else Color(1.0, 0.64, 0.28, 0.22)
	add_child(_lamp_glow)

	_crt_glow = Sprite2D.new()
	_crt_glow.texture = glow_tex
	_crt_glow.material = add_mat
	_crt_glow.position = Vector2(78.0, 184.0) if _bg_tex != null else Vector2(104.0, 212.0)
	_crt_glow.scale = Vector2(0.45, 0.36) * glow_ratio
	_crt_glow.modulate = Color(0.32, 0.92, 0.44, 0.22)
	add_child(_crt_glow)

	_board_glow = Sprite2D.new()
	_board_glow.texture = glow_tex
	_board_glow.material = add_mat
	_board_glow.position = Vector2(168.0, 158.0) if _bg_tex != null else Vector2(190.0, 142.0)
	_board_glow.scale = Vector2(0.65, 0.48) * glow_ratio
	_board_glow.modulate = Color(1.0, 0.72, 0.36, 0.16)
	add_child(_board_glow)


func _build_knight() -> void:
	_knight_root = Node2D.new()
	_knight_root.name = "RoomKnight"
	_knight_root.position = Vector2(DESK_KNIGHT_X, FLOOR_Y)
	add_child(_knight_root)

	_knight_anim = FrameAnimSprite.new()
	_knight_anim.name = "Sprite"
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_knight_anim.material = unshaded
	var stand_at := Vector2(0.0, -40.0)
	var idle_frames := CharFrames.anim("ember_doll_knight", "idle")
	var walk_frames := CharFrames.anim("ember_doll_knight", "walk")
	if not idle_frames.is_empty():
		_knight_anim.register("idle", idle_frames, 4.0, true, stand_at)
	if not walk_frames.is_empty():
		_knight_anim.register("walk", walk_frames, 8.0, true, stand_at)
	elif not idle_frames.is_empty():
		_knight_anim.register("walk", idle_frames, 8.0, true, stand_at)
	if _knight_anim.has_anim("idle"):
		_knight_anim.play("idle")
	_knight_root.add_child(_knight_anim)


func set_actor(present: bool, tint: Color) -> void:
	_knight_root.visible = present
	_knight_root.modulate = tint


func enter(open_state: bool, mode: StringName = &"settings", dir: int = -1) -> void:
	if not open_state:
		leave()
		return
	var was_active := _active
	_active = true
	_mode = mode
	_dir = -1 if dir < 0 else 1
	_focus_target = &"controls" if mode == &"controls" else &"settings"
	if was_active:
		focus_station(_focus_target)
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var entry_x := 22.0 if _dir < 0 else 224.0
	var instant := DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0

	var initial_alpha := modulate.a if visible else 0.0
	visible = true
	var dest_x := BOARD_KNIGHT_X if _focus_target == &"controls" else DESK_KNIGHT_X
	if instant:
		modulate.a = 1.0
		if _knight_root != null:
			_knight_root.position = Vector2(dest_x, FLOOR_Y)
			_knight_root.scale.x = 1.0 if _focus_target == &"settings" else -1.0
		if _knight_anim != null and _knight_anim.has_anim("idle"):
			_knight_anim.play("idle")
		queue_redraw()
		return

	modulate.a = initial_alpha
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_run_knight_to(entry_x, dest_x, true)
	queue_redraw()


func leave(on_exit := Callable()) -> void:
	_active = false
	_mode = &""
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var entry_x := 22.0 if _dir < 0 else 224.0
	var instant := DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0
	if _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
	if instant:
		hide()
		modulate.a = 0.0
		if on_exit.is_valid():
			on_exit.call()
		return
	var walk_time := _run_knight_to(_knight_root.position.x, entry_x, true)
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.18).set_delay(maxf(0.0, walk_time - 0.18))
	_fade_tween.tween_callback(hide)
	if on_exit.is_valid():
		_fade_tween.tween_callback(on_exit)


func focus_station(target: StringName) -> void:
	_focus_target = &"controls" if (target == &"controls" or target == &"keys") else &"settings"
	if not _active or _knight_root == null:
		return
	var dest_x := BOARD_KNIGHT_X if _focus_target == &"controls" else DESK_KNIGHT_X
	_emit_station_sparks(Vector2(dest_x, FLOOR_Y - 38.0))
	if DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0:
		_knight_root.position.x = dest_x
		if _knight_anim != null and _knight_anim.has_anim("idle"):
			_knight_anim.play("idle")
		queue_redraw()
		return
	_run_knight_to(_knight_root.position.x, dest_x, false)


func hit_test(world_pos: Vector2) -> StringName:
	if not _active:
		return &""
	if EXIT_ARCH_RECT.has_point(world_pos):
		return &"exit"
	if BOARD_RECT.has_point(world_pos):
		return &"controls"
	if DESK_RECT.has_point(world_pos):
		return &"settings"
	return &""


func _run_knight_to(from_x: float, dest_x: float, sprint: bool) -> float:
	if _knight_root == null or not _knight_root.visible or _knight_anim == null:
		return 0.0
	if _knight_walk != null and _knight_walk.is_valid():
		_knight_walk.kill()
	_knight_root.position = Vector2(from_x, FLOOR_Y)
	if absf(dest_x - from_x) < 2.0:
		if _knight_anim.has_anim("idle"):
			_knight_anim.play("idle")
		return 0.0
	_knight_root.scale.x = 1.0 if dest_x >= from_x else -1.0
	if _knight_anim.has_anim("walk"):
		_knight_anim.set_fps("walk", 13.5 if sprint else 9.0)
		_knight_anim.play("walk")
	var dur := clampf(absf(dest_x - from_x) / (190.0 if sprint else 120.0), 0.18, 0.65)
	_knight_walk = create_tween()
	_knight_walk.tween_property(_knight_root, "position:x", dest_x, dur) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_knight_walk.tween_callback(func() -> void:
		if _knight_anim != null and _knight_anim.has_anim("idle"):
			_knight_anim.set_fps("walk", 8.0)
			_knight_anim.play("idle")
		if _active:
			# 停在计算机前朝右看屏幕；停在挂图架前朝墙微仰
			_knight_root.scale.x = 1.0 if _focus_target == &"settings" else -1.0
			_emit_station_sparks(Vector2(dest_x + 4.0, FLOOR_Y - 38.0))
	)
	return dur


func _emit_station_sparks(origin: Vector2) -> void:
	_spark_t = 0.45
	for _i in 6:
		_sparks.append({
			"pos": origin + Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0)),
			"vel": Vector2(randf_range(-24.0, 24.0), -randf_range(12.0, 34.0)),
			"life": 0.40,
		})


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_gear_angle = fmod(_gear_angle + delta * 0.55, TAU)
	if _lamp_glow != null:
		_lamp_glow.modulate.a = 0.21 + 0.03 * sin(_t * 6.3)
	if _crt_glow != null:
		_crt_glow.modulate.a = (0.28 if _focus_target == &"settings" else 0.16) + 0.03 * sin(_t * 9.0)
	if _board_glow != null:
		_board_glow.modulate.a = (0.26 if _focus_target == &"controls" else 0.12) + 0.02 * sin(_t * 5.0)
	if _spark_t > 0.0:
		_spark_t = maxf(0.0, _spark_t - delta)
	if not _sparks.is_empty():
		var next: Array[Dictionary] = []
		for s in _sparks:
			s["life"] = float(s["life"]) - delta
			if float(s["life"]) > 0.0:
				s["vel"] = (s["vel"] as Vector2) + Vector2(0.0, 75.0 * delta)
				s["pos"] = (s["pos"] as Vector2) + (s["vel"] as Vector2) * delta
				next.append(s)
		_sparks = next
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var iron_dark := Color("#100C0E")
	var steel := Color("#2D2528")
	var steel_hi := Color("#4A3C38")
	var brass := Color("#8B6436")
	var amber := Color("#FF9A36")
	var phosphor := Color("#5CE874")

	if _bg_tex != null:
		# HD painted dark-fantasy industrial cutaway backdrop aligned to FLOOR_Y = 258.0
		draw_texture_rect(_bg_tex, Rect2(-12.0, -8.0, ROOM_W + 20.0, 392.0), false)
		# Heavy riveted seam frame separating control room from right console panel
		draw_rect(Rect2(ROOM_W - 7.0, 0.0, 13.0, 360.0), Color("#0C090A"))
		draw_rect(Rect2(ROOM_W - 6.0, 0.0, 3.0, 360.0), steel)
		for ry in range(18, 348, 20):
			draw_rect(Rect2(ROOM_W - 5.0, float(ry), 2.0, 2.0), brass)

		# Exit doorway directional cue when knight came from left archway
		if _dir < 0:
			var door_glow := Color(0.95, 0.54, 0.18, 0.12 + 0.03 * sin(_t * 3.0))
			FxParticles.draw_glow(self, Vector2(28.0, FLOOR_Y - 38.0), 42.0, door_glow)
			FxParticles.draw_glow(self, Vector2(28.0, FLOOR_Y - 82.0), 10.0, Color(amber.r, amber.g, amber.b, 0.65))

		# Overhead cage worklamp light cone & breathing filament pulse
		var sway := sin(_t * 1.45) * 2.2
		var lamp_c := Vector2(123.0 + sway, 46.0)
		FxParticles.draw_glow(self, lamp_c, 22.0, Color(0.62, 0.88, 1.0, 0.24 + 0.05 * sin(_t * 6.3)))
		var cone := PackedVector2Array([
			lamp_c + Vector2(-7.0, 6.0),
			lamp_c + Vector2(7.0, 6.0),
			Vector2(182.0, FLOOR_Y),
			Vector2(64.0, FLOOR_Y),
		])
		draw_colored_polygon(cone, Color(0.65, 0.84, 0.94, 0.038))

		# Live animated green phosphor CRT trace inside the dark console bezel
		var crt_glass := Rect2(69.0, 177.0, 18.0, 14.0)
		draw_rect(crt_glass, Color(0.03, 0.11, 0.06, 0.72))
		var crt_rim := Color(amber.r, amber.g, amber.b, 0.55 if _focus_target == &"settings" else 0.18)
		draw_rect(crt_glass.grow(1.0), crt_rim, false, 1.0)
		var prev_pt := Vector2(crt_glass.position.x + 2.0, crt_glass.position.y + 7.0)
		for wx in range(2, 17, 2):
			var wy := crt_glass.position.y + 7.0 + sin(_t * 6.0 + float(wx) * 0.55) * 3.2
			var next_pt := Vector2(crt_glass.position.x + float(wx), wy)
			draw_line(prev_pt, next_pt, phosphor, 1.1, true)
			prev_pt = next_pt
		if int(floor(_t * 2.5)) % 2 == 0:
			draw_rect(Rect2(crt_glass.position.x + 2.0, crt_glass.end.y - 3.0, 4.0, 1.5), phosphor)
		# Vacuum tube heaters & tape telemetry pips next to terminal
		for idx in 3:
			var tx := 105.0 + float(idx) * 3.8
			var pulse := 0.45 + 0.40 * sin(_t * 6.5 + tx)
			FxParticles.draw_glow(self, Vector2(tx, 189.0), 6.0, Color(1.0, 0.56, 0.18, pulse))

		# Subtle parchment board focus edge cue in Controls mode
		var board_r := Rect2(130.0, 126.0, 74.0, 62.0)
		if _focus_target == &"controls":
			draw_rect(board_r, Color(amber.r, amber.g, amber.b, 0.42), false, 1.0)

		# Live signal telemetry tracing rightward conduit pipes toward Settings panel
		for py in [218.0, 232.0]:
			var pulse_x := 152.0 + fmod(_t * 72.0 + (py - 218.0) * 1.4, maxf(10.0, ROOM_W - 150.0))
			FxParticles.draw_glow(self, Vector2(pulse_x, py), 10.0, Color(phosphor.r, phosphor.g, phosphor.b, 0.42))
	else:
		# Headless / missing-asset fallback preserves geometry structure
		draw_rect(Rect2(-12.0, -16.0, ROOM_W + 20.0, 392.0), Color("#151014"))
		draw_rect(Rect2(0.0, FLOOR_Y, ROOM_W + 6.0, 8.0), steel)

	# 骑士脚底柔和接触暗影
	if _knight_root != null and _knight_root.visible:
		FxParticles.draw_glow(self, Vector2(_knight_root.position.x, FLOOR_Y - 1.0), 22.0,
				Color(0.01, 0.008, 0.01, 0.65))

	# 端子接通火花粒子（使用平滑方向火丝，零方块）
	for sp in _sparks:
		var pos := sp["pos"] as Vector2
		var vel := sp["vel"] as Vector2
		var life := clampf(float(sp["life"]) / 0.40, 0.0, 1.0)
		FxParticles.draw_glow(self, pos, 5.5, Color(1.0, 0.52, 0.14, life * 0.35))
		FxParticles.draw_spark(self, pos, vel, 6.5, 2.2, Color(1.0, 0.78, 0.32, life))
