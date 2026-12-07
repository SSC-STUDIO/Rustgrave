extends TestCase
## Base class for Rustgrave opaque-box release E2E cases (res://tests/e2e/).
##
## Every case isolates the shared autoload state it can touch (save game, trial
## records, arena records, settings, room memory, director, pause tree, opening
## and story statics) and frees every node it spawned in teardown. Run these
## cases with tools/run_tests.py --include-e2e or select them with --cases.
##
## Helpers are player-visible behaviours: spawn the real scene, move the real
## player through Input actions, read the same state the game reads. No test may
## assert on a constant that the game itself never consults.

const PRESENTATION := preload("res://scenes/ui/GamePresentation.tscn")
const TrialRecordsScript := preload("res://scripts/data/trial_records.gd")
const SAVE_PATH := "user://e2e_case_save.cfg"
const SETTINGS_PATH := "user://e2e_settings.cfg"
const TRIALS_PATH := "user://e2e_trials.cfg"
const ARENA_PATH := "user://e2e_arena.cfg"

var _orig_save_path := ""
var _orig_settings_path := ""
var _orig_flags: PackedStringArray = PackedStringArray()
var _orig_ending := ""
var _orig_data: Dictionary = {}
var _orig_character_id := ""
var _orig_world_clock: Dictionary = {}
var _orig_arena_file := ""
var _orig_trials_file := ""
var _tracked: Array[Node] = []


# --------------------------------------------------------------------------
# Isolation
# --------------------------------------------------------------------------

func setup() -> void:
	_orig_save_path = SaveData.save_path
	_orig_settings_path = Settings.save_path
	_orig_flags = SaveData.flags.duplicate()
	_orig_ending = SaveData.ending
	_orig_data = SaveData.data.duplicate(true)
	_orig_character_id = SaveData.character_id
	_orig_world_clock = WorldClock.snapshot()
	SaveData.save_path = SAVE_PATH
	_delete_file(SAVE_PATH)
	Settings.save_path = SETTINGS_PATH
	_delete_file(SETTINGS_PATH)
	SaveData.flags = PackedStringArray()
	SaveData.ending = ""
	SaveData.character_id = ""
	SaveData.data = {}
	SaveData.consumed = PackedStringArray()
	SaveData.lit_nests = PackedStringArray()
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	SaveData.checkpoint_notice_pending = false
	SaveData.opening_pending = false
	StageRoomMemory.clear_all()
	TrialRecordsScript.use_file(TRIALS_PATH)
	_delete_file(TRIALS_PATH)
	_orig_arena_file = MobaRun.records_file()
	MobaRun.use_records_file(ARENA_PATH)
	_delete_file(ARENA_PATH)
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	Director.set_letterbox(false, true)
	Director.hide_hint()
	if get_tree().paused:
		get_tree().paused = false
	TrialRun.abandon()
	MobaRun.abandon()
	OpeningCinematic.reset()
	StoryStage.forget()
	WorldClock.reset()
	WorldClock.menu_hold = false
	WorldClock.time_scale = 1.0
	Engine.time_scale = 1.0


func teardown() -> void:
	leave_all_actions()
	for node in _tracked:
		if is_instance_valid(node):
			node.queue_free()
	_tracked.clear()
	await _frames(2)
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	Director.set_letterbox(false, true)
	if get_tree().paused:
		get_tree().paused = false
	TrialRun.abandon()
	MobaRun.abandon()
	OpeningCinematic.reset()
	StoryStage.forget()
	StageRoomMemory.clear_all()
	MobaRun.use_records_file(_orig_arena_file)
	TrialRecordsScript.use_default_file()
	_delete_file(TRIALS_PATH)
	_delete_file(ARENA_PATH)
	_delete_file(SETTINGS_PATH)
	SaveData.flags = _orig_flags
	SaveData.ending = _orig_ending
	SaveData.data = _orig_data
	SaveData.character_id = _orig_character_id
	SaveData.consumed = PackedStringArray()
	SaveData.lit_nests = PackedStringArray()
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	SaveData.save_path = _orig_save_path
	Settings.save_path = _orig_settings_path
	_delete_file(SAVE_PATH)
	WorldClock.apply_snapshot(_orig_world_clock)
	Engine.time_scale = 1.0


func _delete_file(path: String) -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var full := path + String(suffix)
		if FileAccess.file_exists(full):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(full))


# --------------------------------------------------------------------------
# Node / frame helpers
# --------------------------------------------------------------------------

func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _phys(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _wait_until(predicate: Callable, max_frames: int = 240) -> bool:
	for _i in max_frames:
		if predicate.call():
			return true
		await get_tree().physics_frame
	return bool(predicate.call())


func track(node: Node) -> Node:
	_tracked.append(node)
	return node


func track_scene(path: String) -> Node:
	var packed := load(path) as PackedScene
	ok(packed != null, "scene loads: %s" % path)
	if packed == null:
		return null
	var node := packed.instantiate()
	add_child(node)
	track(node)
	await _frames(3)
	Director.abort()
	Director.set_letterbox(false, true)
	return node


# --------------------------------------------------------------------------
# Save / new game helpers
# --------------------------------------------------------------------------

## Fresh campaign save with the opening and arrival beats already seen, so a
## headless fixture never locks input behind a cinematic.
func new_game(origin_id: StringName = &"ember_vanguard", extra_flags: Array = []) -> bool:
	var started := SaveData.init_new_game(origin_id, {})
	if not started:
		ok(false, "new game could not be initialised")
		return false
	for flag in ["opening_seen", "wake"]:
		SaveData.mark_flag(flag)
	for flag in extra_flags:
		SaveData.mark_flag(String(flag))
	SaveData.opening_pending = false
	OpeningCinematic.reset()
	return true


func mark_stage_seen(stage_id: String) -> void:
	SaveData.mark_flag("%s_wake" % stage_id)
	SaveData.unlock_node(stage_id)


func has_save() -> bool:
	return SaveData.has_save()


# --------------------------------------------------------------------------
# World / stage helpers
# --------------------------------------------------------------------------

## Instantiate a real StageLevel standalone (no presentation shell). The HUD and
## camera are the real ones the stage builds in-tree; physics runs headless.
func load_stage(stage_id: String) -> StageLevel:
	var path := String(GameContext.LEVELS.get(stage_id, ""))
	ok(path != "", "campaign stage exists: %s" % stage_id)
	if path == "":
		return null
	var packed := load(path) as PackedScene
	ok(packed != null, "stage scene loads: %s" % stage_id)
	if packed == null:
		return null
	var stage := packed.instantiate() as StageLevel
	add_child(stage)
	track(stage)
	await _frames(4)
	Director.abort()
	Director.set_letterbox(false, true)
	ok(stage.layout != null, "%s built its room layout" % stage_id)
	return stage


## Instantiate the real GamePresentation shell around a campaign stage or mode.
func open_presentation(world_path: String = "") -> GamePresentation:
	if world_path != "":
		GameContext.pending_world_path = world_path
	var presentation := PRESENTATION.instantiate() as GamePresentation
	add_child(presentation)
	track(presentation)
	await _frames(4)
	Director.abort()
	Director.set_letterbox(false, true)
	return presentation


func world() -> Node:
	return get_tree().get_first_node_in_group("game_world")


func ui_host() -> Node:
	var presentation := get_tree().get_first_node_in_group("game_presentation")
	return presentation.get_node_or_null("UiHost") if presentation != null else null


func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func hud() -> CanvasLayer:
	return get_tree().root.find_child("HUD", true, false) as CanvasLayer


func find_gate(stage: StageLevel, gate_name: String) -> RoomGate:
	var found := stage.find_child(gate_name, true, false) as RoomGate
	return found


func all_gates(stage: StageLevel) -> Array[RoomGate]:
	var gates: Array[RoomGate] = []
	for child in stage.find_children("*", "RoomGate", true, false):
		gates.append(child as RoomGate)
	return gates


func room_ids(stage: StageLevel) -> Array[String]:
	return stage.layout.room_ids()


## Reload a stage's room through the real room-swap path (no wipe animation).
func goto_room(stage: StageLevel, room_id: String, spawn_tag: String = "west") -> Player:
	stage.instant_room_transitions = true
	stage.load_room_immediate(room_id, spawn_tag)
	await _phys(2)
	Director.abort()
	return player()


## Grounded arena fixture: infinite floor + the real Player scene over it.
func arena_with_player(pos: Vector2 = Vector2(320, -24)) -> Array:
	var arena := Node2D.new()
	add_child(arena)
	track(arena)
	build_floor(arena)
	var knight := await spawn_player(arena, pos)
	await _phys(4)
	return [arena, knight]


func settle_player(target: Player, pos: Vector2) -> void:
	target.global_position = pos
	target.velocity = Vector2.ZERO
	await _phys(4)


# --------------------------------------------------------------------------
# Input helpers (real InputMap actions, no direct velocity writes)
# --------------------------------------------------------------------------

func press_action(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _seconds(seconds)
	Input.action_release(action)
	await _phys(1)


func hold_action_frames(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _phys(frames)
	Input.action_release(action)
	await _phys(1)


func tap_action(action: StringName, hold_s: float = 0.08) -> void:
	Input.action_press(action)
	await _seconds(hold_s)
	Input.action_release(action)
	await _phys(1)


func press_until(action: StringName, predicate: Callable, max_seconds: float = 3.0) -> bool:
	var end := Time.get_ticks_msec() + int(max_seconds * 1000.0)
	Input.action_press(action)
	var reached := false
	while Time.get_ticks_msec() < end:
		if predicate.call():
			reached = true
			break
		await get_tree().physics_frame
	Input.action_release(action)
	await _phys(1)
	return reached


func leave_all_actions() -> void:
	for action in ["move_left", "move_right", "jump", "dash", "attack", "interact",
			"hookshot", "socket_1", "socket_2", "skill_1", "skill_2", "map"]:
		if Input.is_action_pressed(StringName(action)):
			Input.action_release(StringName(action))


# --------------------------------------------------------------------------
# Player / combat helpers
# --------------------------------------------------------------------------

func kill_player(target: Player) -> void:
	if target == null:
		return
	target.health.take_damage(target.health.max_hp * 4, null, true)


func wait_for_respawn(target: Player, timeout_s: float = 6.0) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(timeout_s * 1000.0):
		if target != null and is_instance_valid(target) and target.health.current > 0:
			return true
		await get_tree().process_frame
	return false


func wait_signal(sig: Signal, timeout_s: float = 4.0) -> bool:
	var fired := [false]
	var callback := func(_a = null, _b = null, _c = null) -> void:
		fired[0] = true
	sig.connect(callback)
	var start := Time.get_ticks_msec()
	var ok_wait := false
	while Time.get_ticks_msec() - start < int(timeout_s * 1000.0):
		if bool(fired[0]):
			ok_wait = true
			break
		await get_tree().process_frame
	if sig.is_connected(callback):
		sig.disconnect(callback)
	return ok_wait


# --------------------------------------------------------------------------
# Layout / resource assertion helpers (Tier 4 visual evidence in headless form)
# --------------------------------------------------------------------------

func control_rect(control: Control) -> Rect2:
	var xf := control.get_global_transform_with_canvas()
	return Rect2(xf.origin, xf * control.size - xf.origin)


func ui_scale() -> float:
	var metrics := PresentationMetrics.for_window(get_tree().root)
	return float(metrics["scale"]) * 0.5


## Assert that a control paints inside the 1280x720 design frame at the current
## window resolution (used for HUD / menu acceptance even without a renderer).
func assert_in_design_frame(control: Control, what: String, frame: Vector2 = Vector2(1280, 720)) -> void:
	var rect := control_rect(control)
	var scale := ui_scale()
	var physical := Rect2(rect.position * scale, rect.size * scale)
	ok(physical.size.x > 1.0 and physical.size.y > 1.0, "%s has a real size" % what)
	ok(physical.position.x >= -1.0 and physical.position.y >= -1.0, "%s not clipped at top/left" % what)
	ok(physical.position.x + physical.size.x <= frame.x + 1.0,
			"%s not clipped at right (%.1f + %.1f <= %d)" % [what, physical.position.x, physical.size.x, int(frame.x)])
	ok(physical.position.y + physical.size.y <= frame.y + 1.0,
			"%s not clipped at bottom (%.1f + %.1f <= %d)" % [what, physical.position.y, physical.size.y, int(frame.y)])


func assert_resources_exist(paths: Array, what: String) -> int:
	var missing: Array[String] = []
	for raw in paths:
		var path := String(raw)
		if path == "" or not ResourceLoader.exists(path):
			missing.append(path)
	ok(missing.is_empty(), "%s: %d/%d resources exist (missing: %s)" % [
			what, paths.size() - missing.size(), paths.size(), ", ".join(missing)])
	return missing.size()


func node_count(root: Node) -> int:
	var total := 1
	for child in root.get_children():
		total += node_count(child)
	return total
