class_name TitleControlRoomStage
extends Node2D
## The wall chart leaves the room at bridge scale. For settings the same stage
## becomes a tracking shot, ending on the glass before the native UI takes over.

const GLOW := "res://assets/title/glow.png"
const BG_TEX_PATH := "res://assets/hd/title/control_room_bg.png"
const FxParticles := preload("res://scripts/fx/fx_particles.gd")

const ROOM_W := 248.0
const FLOOR_Y := 258.0
const DOOR := Vector2(22, 244)
const TERMINAL := preload("res://scripts/ui/title_terminal.gd")
# The room plate is painted at 6 texels per world unit. A 20-unit tube
# diagonal is about a quarter of the standing knight's height.
const RACK := preload("res://assets/hd/title/terminal_rack.webp")
const RACK_RECT := Rect2(Vector2(-12, -8) + Vector2(428, 1030) / 6.0, Vector2(320, 262) / 6.0)
const DESK_SCALE := 134.0 / 6.0 / TERMINAL.CASE_SIZE.x
const CASE := Rect2(Vector2(-12, -8) + Vector2(593, 1145) / 6.0, TERMINAL.CASE_SIZE * DESK_SCALE)
const GLASS := CASE.position + (TERMINAL.FACE.position + TERMINAL.FACE.size * 0.5) * DESK_SCALE
const SWITCH := CASE.position + Vector2(TERMINAL.CASE_SIZE.x - 65, 541) * DESK_SCALE
const GAUNTLET := preload("res://assets/hd/title/terminal_gauntlet.webp")
const ACTOR_SCALE := 1.52
const DOOR_SHOT := Vector3(122, 190, 2.42)
const DESK_SHOT := Vector3(101, 214, 3.38)
const GLASS_SHOT := Vector3(CASE.position.x + CASE.size.x * 0.5, CASE.position.y + CASE.size.y * 0.5, TERMINAL.MATCH_SCALE / (2 * DESK_SCALE))

const DESK_RECT := Rect2(56.0, 169.0, 90.0, 91.0)
const BOARD_RECT := Rect2(154.0, 118.0, 74.0, 140.0)
const EXIT_ARCH_RECT := Rect2(0.0, 120.0, 55.0, 140.0)

const DESK_KNIGHT_X := 121.0
const BOARD_KNIGHT_X := 180.0

var _active := false
var _mode: StringName = &"settings"
var _t := 0.0
var _power := 0.0
var _shot := DESK_SHOT
var _sequence: Tween
var _arm: Sprite2D
var _reflected_light: Sprite2D

var _knight_root: Node2D
var _knight_anim: FrameAnimSprite
var _lamp_glow: Sprite2D
var _crt_glow: Sprite2D
var _board_glow: Sprite2D
var _bg_tex: Texture2D
var _tube: TERMINAL.TubeGlass
var _reflection: TERMINAL.TubeGlass
var _boot_message: Node2D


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
	_build_terminal()
	_build_lights()
	_build_knight()


func _build_terminal() -> void:
	var screen := Node2D.new()
	screen.position = CASE.position
	screen.scale = Vector2.ONE * DESK_SCALE
	add_child(screen)
	_tube = TERMINAL.TubeGlass.new()
	screen.add_child(_tube)
	_boot_message = Node2D.new()
	_boot_message.material = material
	_boot_message.draw.connect(_draw_boot_message)
	screen.add_child(_boot_message)
	_reflection = TERMINAL.TubeGlass.new(true)
	screen.add_child(_reflection)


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
	_crt_glow.position = GLASS
	_crt_glow.scale = Vector2(0.17, 0.14) * glow_ratio
	_crt_glow.modulate = Color(0.32, 0.92, 0.60, 0.0)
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
	# The knight reaches with the free arm, behind the breastplate.
	_arm = Sprite2D.new()
	_arm.texture = GAUNTLET
	_arm.centered = false
	_arm.offset = Vector2(-45, -149)
	_arm.scale = Vector2.ONE * 0.087
	_arm.position = Vector2(0, -31.9)
	_arm.material = unshaded
	_arm.hide()
	_knight_root.add_child(_arm)
	_knight_root.add_child(_knight_anim)
	if _crt_glow != null:
		_reflected_light = _crt_glow.duplicate()
		_reflected_light.position = Vector2(DESK_KNIGHT_X, 194)
		_reflected_light.scale *= Vector2(1.0, 1.45)
		add_child(_reflected_light)


func set_actor(present: bool, tint: Color) -> void:
	_knight_root.visible = present
	_knight_root.modulate = tint


func _stop_sequence() -> void:
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()
	_arm.hide()
	_knight_anim.modulate = Color.WHITE
	_knight_root.rotation = 0.0


func _camera(shot: Vector3) -> void:
	_shot = shot
	scale = Vector2.ONE * shot.z
	position = Vector2(320, 180) - Vector2(shot.x, shot.y) * shot.z


func _stand(x: float, facing: float) -> void:
	_knight_root.position = Vector2(x, FLOOR_Y)
	_knight_root.scale = Vector2(facing, 1.0) * ACTOR_SCALE
	_knight_anim.play("idle", true)


func _begin_walk(facing: float) -> void:
	_knight_root.scale = Vector2(facing, 1.0) * ACTOR_SCALE
	_knight_anim.set_fps("walk", 13.0)
	_knight_anim.play("walk", true)


func _walk(from: float, to: float, duration: float) -> void:
	_sequence.tween_callback(_begin_walk.bind(1.0 if to >= from else -1.0))
	_sequence.tween_property(_knight_root, "position:x", to, duration).from(from)
	for i in range(ceili(duration / 0.23)):
		_sequence.parallel().tween_callback(_footstep).set_delay(i * 0.23)


func _footstep() -> void:
	if _knight_root.visible:
		Sfx.play(&"step", 0.07, -15.0)


func _threshold(progress: float) -> void:
	_knight_root.position = DOOR.lerp(Vector2(28, FLOOR_Y), progress)
	_knight_root.scale = Vector2(1 if _active else -1, 1) * lerpf(0.86, ACTOR_SCALE, progress)
	_knight_anim.modulate = Color(0.17, 0.14, 0.12, 0.25).lerp(Color.WHITE, progress)


func enter(open_state: bool, mode: StringName = &"settings", _dir: int = -1,
		on_ready := Callable(), skip := false) -> void:
	if not open_state:
		leave()
		return
	var inside := _active
	var start_x := _knight_root.position.x if inside else DOOR.x
	_stop_sequence()
	_active = true
	_mode = mode
	show()
	modulate.a = 1.0
	_set_power(0.0)
	if mode == &"controls":
		position = Vector2.ZERO
		scale = Vector2.ONE
	else:
		_camera(DESK_SHOT if inside else DOOR_SHOT)
	if skip or DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0 or not _knight_root.visible:
		finish_entry()
		if on_ready.is_valid():
			on_ready.call()
		return
	_sequence = create_tween()
	if mode == &"controls":
		_stand(start_x, 1)
		if not inside:
			_sequence.tween_property(self, "modulate:a", 1.0, 0.16).from(0.0)
		_walk(start_x, BOARD_KNIGHT_X, 0.58)
		_sequence.tween_callback(_stand.bind(BOARD_KNIGHT_X, 1))
		if on_ready.is_valid():
			on_ready.call()
		return
	if not inside:
		# Keep the doorway legible for a few frames before walking into the light.
		Sfx.play(&"gate", 0.04, -16.0)
		modulate.a = 0.0
		_knight_anim.play("walk", true)
		_threshold(0.0)
		_sequence.tween_property(self, "modulate:a", 1.0, 0.13).from(0.0)
		_sequence.tween_method(_threshold, 0.0, 1.0, 0.35)
		start_x = 28.0
	else:
		_stand(start_x, -1)
	_walk(start_x, DESK_KNIGHT_X, 0.63)
	_sequence.parallel().tween_method(_camera, _shot, DESK_SHOT, 0.63).set_trans(Tween.TRANS_SINE)
	_sequence.tween_callback(_face_computer)
	_sequence.tween_method(_reach, 0.0, 1.0, 0.21).set_trans(Tween.TRANS_SINE)
	_sequence.tween_callback(_click)
	_sequence.tween_method(_set_power, 0.0, 1.0, 0.35)
	_sequence.parallel().tween_method(_reach, 1.0, 0.0, 0.19).set_delay(0.16)
	_sequence.tween_method(_camera, DESK_SHOT, GLASS_SHOT, 0.51).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if on_ready.is_valid():
		_sequence.tween_callback(on_ready)


func _face_computer() -> void:
	_stand(DESK_KNIGHT_X, -1)
	_knight_anim.pin_frame("idle", 0)


func _reach(t: float) -> void:
	_arm.visible = t > 0.01
	_arm.rotation = lerpf(2.35, 0.43, t)
	_knight_root.rotation = -0.064 * t
	_knight_root.position.x = DESK_KNIGHT_X - 1.1 * t


func _click() -> void:
	Sfx.play(&"plate_click", 0.03, -7.0)


func _set_power(power: float) -> void:
	_power = power
	_tube.set_power(power)
	_reflection.set_power(power)
	_boot_message.queue_redraw()
	if _crt_glow != null:
		_crt_glow.modulate.a = power * 0.045
		_reflected_light.modulate.a = power * 0.075 if _knight_root.visible else 0.0
	queue_redraw()


func finish_entry() -> void:
	_stop_sequence()
	modulate.a = 1.0
	if _mode == &"settings":
		_camera(GLASS_SHOT)
		_face_computer()
		_set_power(1.0)
	else:
		_stand(BOARD_KNIGHT_X, 1)
	queue_redraw()


func leave(on_exit := Callable(), skip := false) -> void:
	_stop_sequence()
	_active = false
	if skip or DisplayServer.get_name() == "headless" or Settings.shake_scale <= 0.0 or not _knight_root.visible:
		_finish_leave()
		if on_exit.is_valid():
			on_exit.call()
		return
	_sequence = create_tween()
	if _mode == &"settings":
		_sequence.tween_method(_camera, _shot, DESK_SHOT, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_set_power(0.0)
	_walk(_knight_root.position.x, 28.0, 0.46)
	if _mode == &"settings":
		_sequence.parallel().tween_method(_camera, DESK_SHOT, DOOR_SHOT, 0.46).set_trans(Tween.TRANS_SINE)
	_sequence.tween_method(_threshold, 1.0, 0.0, 0.20)
	_sequence.parallel().tween_property(self, "modulate:a", 0.0, 0.13).set_delay(0.07)
	_sequence.tween_callback(_finish_leave)
	if on_exit.is_valid():
		_sequence.tween_callback(on_exit)


func _finish_leave() -> void:
	hide()
	_mode = &""
	_set_power(0.0)
	position = Vector2.ZERO
	scale = Vector2.ONE


func focus_station(target: StringName) -> void:
	if _active and _mode == &"controls" and target == &"controls":
		_t = 0
		queue_redraw()


func hit_test(world_pos: Vector2) -> StringName:
	if not _active or _mode != &"controls":
		return &""
	if EXIT_ARCH_RECT.has_point(world_pos):
		return &"exit"
	if BOARD_RECT.has_point(world_pos):
		return &"controls"
	if DESK_RECT.has_point(world_pos):
		return &"settings"
	return &""


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _lamp_glow != null:
		_lamp_glow.modulate.a = 0.21 + 0.03 * sin(_t * 6.3)
		_board_glow.modulate.a = (0.24 if _mode == &"controls" else 0.07) + 0.02 * sin(_t * 5.0)
	if _mode == &"controls" or (_sequence != null and _sequence.is_running()):
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(-12, -8, 268, 392), Color("#100F12"))
	if _bg_tex != null:
		draw_texture_rect(_bg_tex, Rect2(-12, -8, 268, 392), false)
	else:
		draw_rect(Rect2(0, FLOOR_Y, ROOM_W, 8), Color("#2D2528"))
	if _mode == &"controls":
		draw_rect(Rect2(ROOM_W - 7, 0, 13, 360), Color("#0C090A"))
		draw_rect(Rect2(ROOM_W - 6, 0, 3, 360), Color("#2D2528"))
		for y in range(18, 348, 20):
			draw_rect(Rect2(ROOM_W - 5, y, 2, 2), Color("#8B6436"))
		draw_rect(Rect2(134, 129, 79, 65), Color("#FFB463", 0.26 + 0.10 * cos(_t * 3)), false, 0.55)
	if _knight_root.visible:
		var shadow := Rect2(_knight_root.position - Vector2(24, 4), Vector2(48, 8))
		draw_texture_rect(FxParticles.soft_glow(), shadow, false, Color(0.0, 0.0, 0.0, 0.88))
	# Use the same casting at both scales so no second frame pops in on the cut.
	draw_texture_rect(RACK, RACK_RECT, false)
	draw_texture_rect(FxParticles.soft_glow(), Rect2(CASE.position.x - 4, CASE.end.y - 3, CASE.size.x + 8, 6), false, Color(0, 0, 0, 0.86))
	draw_texture_rect(TERMINAL.SHELL, CASE, false, Color("#D9E1E3").lerp(Color.WHITE, smoothstep(4.2, 9.8, scale.x)))
	for lamp in [CASE.position + Vector2(65, 541) * DESK_SCALE, SWITCH]:
		draw_circle(lamp, 31 * DESK_SCALE, Color("#181612", 0.82 * (1.0 - _power)), true, -1, true)
	if _power > 0.0:
		FxParticles.draw_glow(self, SWITCH, 1.1, Color("#FFAC55", _power * 0.4))


func _draw_boot_message() -> void:
	if _power > 0.80:
		var ink := Color(TERMINAL.INK, smoothstep(0.80, 1.0, _power))
		var origin := TERMINAL.FACE.get_center() + Vector2(-284, -92)
		_boot_message.draw_string(TERMINAL.FONT, origin, "RG-04", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, ink)
		_boot_message.draw_rect(Rect2(origin + Vector2(0, 52), Vector2(18, 3)), ink)
