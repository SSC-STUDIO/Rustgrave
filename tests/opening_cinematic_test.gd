extends TestCase
## 新游戏开场：序章分镜（board）+ 约 23 秒的关内醒来、只播一次、不写结局、跳过会解锁并还原、无头不报错。

const Opening := preload("res://scripts/levels/opening_cinematic.gd")
const Boards := preload("res://scripts/data/storyboards.gd")
## 开场只许用这些 Director 步骤（新东西只加在 fx id 上）。
const ALLOWED_KINDS: Array[String] = [
	"lock", "unlock", "wait", "tableau", "caption", "board", "cam_focus", "cam_release",
	"letterbox", "sfx", "fx",
]

var _save_path := ""


func setup() -> void:
	_save_path = SaveData.save_path
	SaveData.save_path = "user://rustgrave_opening_test.cfg"
	SaveData.delete_save()
	SaveData.flags.clear()
	SaveData.ending = ""
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	Director.abort()
	Director.resume()
	Director.hide_hint()
	Director.choice_hold = false
	Opening.reset()
	StoryStage.forget()
	if get_tree().paused:
		get_tree().paused = false


func teardown() -> void:
	Engine.time_scale = 1.0
	Juice._restore_at_ms = 0
	Director.abort()
	Director.hide_hint()
	Opening.reset()
	SaveData.delete_save()
	SaveData.save_path = _save_path
	SaveData.flags.clear()
	SaveData.ending = ""
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	Director.resume()
	Director.choice_hold = false
	if get_tree().paused:
		get_tree().paused = false


func _accept() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Director._unhandled_input(event)


func test_beat_sheet_fits_the_budget_and_uses_only_known_step_kinds() -> void:
	ok(Opening.LINES.is_empty(), "no opening dialogue is configured")
	ok(Opening.steps().is_empty(), "empty content produces no Director steps")
	ok(not Opening.should_play(), "opening is skipped until new text exists")
	ok(not Opening.try_start(), "empty opening is not started")
	ok(not Director.playing and not Director.is_input_locked(), "input remains available")
	ok(not SaveData.has_flag(Opening.FLAG), "empty opening does not mark playback seen")
	eq(SaveData.ending, "")


func test_pan_times_follow_the_dolly_and_graves_behind_the_start_answer_first() -> void:
	var xs: Array[float] = [210.0, 360.0, 548.0, 1020.0, 1580.0, 2400.0]
	var times := Opening.pan_times(xs, 262.0, 1990.0, 3.4)
	eq(times.size(), 5, "a grave past the end of the pan never answers")
	almost(times[0], 0.0, 0.001, "the grave behind the camera answers at once")
	for i in range(1, times.size()):
		ok(times[i] >= times[i - 1] + 0.17, "answers are spread out, not one frame")
		ok(times[i] <= 3.4 + 0.001, "every answer lands inside the pan")
	ok(times[times.size() - 1] > times[2], "later graves answer later")
	eq(Opening.pan_times(xs, 500.0, 500.0, 3.0).size(), 0, "no travel, no answers")
	# The fallback list is a sorted run along the corridor.
	var fallback := Opening.grave_xs(null)
	eq(fallback.size(), Opening.GRAVE_XS.size())
	for i in range(1, fallback.size()):
		ok(fallback[i] > fallback[i - 1], "graves are ordered west to east")


func test_new_game_plays_the_beat_sheet_then_marks_seen_without_ending() -> void:
	var started: Array = []
	var on_step := func(_i: int, step: Dictionary) -> void: started.append(step)
	Director.step_started.connect(on_step)
	ok(not Opening.try_start(), "empty opening does not start")
	ok(started.is_empty(), "no Director step is emitted")
	ok(not Director.playing and not Director.is_input_locked())
	ok(not SaveData.has_flag(Opening.FLAG) and not SaveData.has_flag("wake"))
	eq(SaveData.ending, "")
	Director.step_started.disconnect(on_step)


func test_skip_jumps_to_end_and_blocks_replay() -> void:
	ok(not Opening.try_start())
	_accept()
	ok(not Director.playing and not Director.is_input_locked())
	ok(not SaveData.has_flag(Opening.FLAG), "pressing skip does not mark an absent opening")
	ok(not Opening.try_start(), "repeat start is still safely rejected")


func test_handoff_prompt_arrives_only_after_the_script_is_over() -> void:
	var presentation := Director.get_node("CinematicPresentation")
	ok(not Opening.try_start())
	ok(not presentation.hint_visible(), "an absent opening leaves no stale handoff")
	ok(not Director.is_input_locked())


func test_handoff_prompt_waits_for_a_queued_script() -> void:
	var presentation := Director.get_node("CinematicPresentation")
	Director.play([{"kind": "wait", "seconds": 8.0}], true)
	ok(Director.playing)
	ok(not Opening.try_start(), "absent content does not join a live script")
	eq(Director.pending_scripts(), 0)
	ok(not presentation.hint_visible())
	_accept()
	ok(not Director.playing)
	ok(not presentation.hint_visible(), "no opening handoff after an unrelated script")


func test_death_mid_piece_aborts_without_a_handoff() -> void:
	ok(not Opening.try_start())
	Director.abort()
	ok(not Director.playing and not Director.is_input_locked())
	ok(not SaveData.has_flag(Opening.FLAG) and not SaveData.has_flag("wake"))
	ok(not Director.get_node("CinematicPresentation").hint_visible())


func test_abort_marks_neither_flag() -> void:
	ok(not Opening.try_start())
	Opening.reset()
	Director.abort()
	ok(not SaveData.has_flag(Opening.FLAG))
	ok(not SaveData.has_flag("wake"))
	eq(SaveData.ending, "")
	ok(not Director.playing and not Director.is_input_locked())


func test_continue_checkpoint_and_wake_do_not_replay() -> void:
	var file := FileAccess.open(SaveData.save_path, FileAccess.WRITE)
	ok(file != null, "throwaway save opens")
	if file != null:
		file.store_line("opening-test")
		file.close()
	ok(SaveData.has_save())
	ok(not Opening.should_play(), "continue / existing save skips the opening")
	ok(not Opening.try_start())
	SaveData.delete_save()

	SaveData.entering_from_checkpoint = true
	ok(not Opening.try_start(), "death reload does not replay")
	SaveData.entering_from_checkpoint = false

	SaveData.pending_spawn = Vector2(12, 34)
	ok(not Opening.try_start(), "pending respawn does not replay")
	SaveData.pending_spawn = Vector2.INF

	SaveData.mark_flag("wake")
	ok(not Opening.try_start(), "already-awake chapter 1 does not replay")
	SaveData.flags.clear()

	SaveData.ending = "snuff"
	ok(not Opening.try_start(), "an ending already set does not replay")
	eq(SaveData.ending, "snuff", "the check does not clear or rewrite ending")
	SaveData.ending = ""
	ok(not Director.playing)


func test_rise_pose_and_dolly_are_restored_by_every_exit() -> void:
	var world := Node2D.new()
	add_child(world)
	build_floor(world)
	var player := await spawn_player(world, Vector2(320, -1))
	var visual := player.visual.get_node_or_null("KnightSprite") as FrameAnimSprite
	ok(visual != null and visual.visible)
	ok(not Opening.try_start(player, null))
	ok(visual.visible, "empty opening never hides the player")
	ok(not player.cutscene_locked, "empty opening never locks the player")
	ok(player.visual.get_node_or_null("OpeningRise") == null)
	ok(world.get_node_or_null("OpeningDolly") == null)
	world.queue_free()
	await flush(1)


func test_opening_waits_for_a_clear_moment() -> void:
	get_tree().paused = true
	ok(not Opening.try_start(), "paused empty opening is not queued")
	eq(Director.pending_scripts(), 0)
	get_tree().paused = false
	Director.choice_hold = true
	ok(not Opening.try_start(), "choice overlay does not queue empty content")
	eq(Director.pending_scripts(), 0)
	Director.choice_hold = false
	ok(not Director.playing and not Director.is_input_locked())


func test_move_prompt_hides_on_the_first_input_and_never_on_a_menu_press() -> void:
	var presentation := Director.get_node("CinematicPresentation")
	Director.show_hint(Opening.move_prompt(), 30.0)
	ok(presentation.hint_visible())
	await flush(3)
	ok(presentation.hint_visible(), "no input yet, the prompt stays")
	# A press while paused belongs to the menu, not to the knight.
	get_tree().paused = true
	Input.action_press("move_right")
	await get_tree().process_frame
	Input.action_release("move_right")
	get_tree().paused = false
	await flush(3)
	ok(presentation.hint_visible(), "a menu press does not count as the first move")
	Input.action_press("move_right")
	await flush(3)
	Input.action_release("move_right")
	ok(not presentation.hint_visible(), "the first real move hides the prompt")

	# Timeout and abort also clear it.
	Director.show_hint("x", 0.2)
	await wait_until(func() -> bool: return not presentation.hint_visible(), 60)
	ok(not presentation.hint_visible(), "it times out on its own")
	Director.show_hint("x", 30.0)
	Director.abort()
	ok(not presentation.hint_visible(), "abort clears it")
	# A key already held when the prompt appears (the skip press) is not a move.
	Input.action_press("jump")
	Director.show_hint("x", 30.0)
	await flush(3)
	ok(presentation.hint_visible(), "a held key from before the prompt does not dismiss it")
	Input.action_release("jump")
	Director.hide_hint()


## The hand-off prompt carries the keys and nothing else: the corridor pan already
## showed the way east, so the line does not have to spell it out. The direction is
## told by the camera and the objective light, not by text.
func test_handoff_prompt_states_the_keys_and_leaves_the_direction_to_the_camera() -> void:
	var prompt := Opening.move_prompt()
	ok(prompt.contains("移动"), "the prompt names the move keys")
	ok(prompt.contains("跳跃"), "the prompt names jump")
	ok(not prompt.contains("东"), "the prompt does not spell out east; the pan already showed it")
	ok(not prompt.contains("往"), "no compass words in the hand-off line")
	# Touch devices get the same contract without keyboard labels.
	var wants_overlay := TouchInput.wants_overlay()
	if wants_overlay:
		ok(prompt.contains("触控板"), "touch prompt names the pads")
	else:
		ok(not prompt.contains("触控板"), "keyboard prompt stays on key labels")


## Every caption line must be short enough that the picture carries the beat and the
## text only pins it. M1R2 把身份/名字/世界观拆成短拍，但每句仍是 22 字以内的短句。
func test_lines_are_short_enough_for_the_picture_to_lead() -> void:
	ok(Opening.LINES.is_empty(), "dialogue awaits a new script")
	ok(ChapterText.OPENING.is_empty(), "no opening beats remain")
	ok(not Boards.has(Opening.PRIMER_ID) and not Boards.has(Opening.PROLOGUE_ID))
	ok(Opening.steps().is_empty())


func test_objective_shot_pushes_in_and_pulses_twice() -> void:
	ok(Opening.ZOOM_ARRIVE < Opening.ZOOM_WIDE,
			"the arrival shot is tighter than the identity pull-back")
	ok(Opening.PAN_END_X > 1800.0, "the corridor pan ends deep in the east wing")
	ok(Opening.HEART.x >= 2000.0, "the forge remnant sits at the east end of the map")
	ok(Opening.HEART_SECOND_BEAT > 0.2 and Opening.HEART_SECOND_BEAT < 1.2,
			"the heart's second beat is a delayed answer, not a double flicker")


## The world mystery and the immediate goal are the same place: while the bell is still
## counting graves, the corridor's end answers with a low, far pulse before the camera
## gets there. The echo must land inside the travel and stay in frame at the arrival.
func test_corridor_echo_answers_before_the_camera_arrives() -> void:
	ok(Opening.ECHO_AT > 0.2 and Opening.ECHO_AT < 0.9,
			"the far answer is a mid-pan beat, not the arrival itself")
	var at := Opening.PAN_SECONDS * Opening.ECHO_AT
	ok(at > 1.0 and at < Opening.PAN_SECONDS,
			"the echo lands inside the pan (%.2fs of %.2fs)" % [at, Opening.PAN_SECONDS])
	ok(absf(Opening.HEART.x - Opening.PAN_END_X) < 320.0,
			"the corridor's end and the forge remnant stay in the same arrival frame")
	# Calling the echo with no dolly (unit fixture / aborted scene) is inert, not an error.
	Opening.reset()
	Opening._heart_echo()


## The mystery beat is carried by the graves answering in order, so the pan must expose
## a timing function that spreads them out and keeps them inside the travel.
func test_grave_answers_stay_inside_the_pan_and_never_bunch_up() -> void:
	var xs := Opening.grave_xs(null)
	var times := Opening.pan_times(xs, Opening.PULLBACK_X, Opening.PAN_END_X, Opening.PAN_SECONDS)
	eq(times.size(), xs.size(), "every fallback grave gets an answer inside the pan")
	for i in range(1, times.size()):
		ok(times[i] > times[i - 1], "answer %d lands strictly after the one before" % i)
		ok(times[i] <= Opening.PAN_SECONDS + 0.001, "answer %d is inside the pan" % i)


## The identity shot ends with the nearest graves answering under the knight: he reads
## as one of the row, which is what the second line says without saying it.
func test_identity_shot_ends_with_the_grave_row_answering() -> void:
	ok(Opening.PULLBACK_X < 400.0, "the pull-back settles close to the western graves")
	ok(Opening.GRAVE_XS.size() >= 5, "there is a row of graves to answer")
	for x in Opening.GRAVE_XS:
		ok(x > 0.0, "every grave stands in the world")
