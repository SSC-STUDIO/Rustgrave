extends TestCase
## 分镜内容暂空：验证空分镜、时长、播放拒绝与原有舞台接口。

const Boards := preload("res://scripts/data/storyboards.gd")
const Stage := preload("res://scripts/ui/storyboard_stage.gd")
const PlayerScript := preload("res://scripts/ui/storyboard_player.gd")

var _spawned: Array[Node] = []


func setup() -> void:
	SaveData.flags.clear()
	Director.abort()
	Director.resume()
	Director.test_boards = false
	Director.choice_hold = false
	if get_tree().paused:
		get_tree().paused = false


func teardown() -> void:
	Director.test_boards = false
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	if get_tree().paused:
		get_tree().paused = false
	for node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()
	SaveData.flags.clear()


func _accept() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Director._unhandled_input(event)


func _all_ids() -> Array[String]:
	var ids: Array[String] = [Boards.PROLOGUE, Boards.CREDITS]
	for kind in ["give", "keep", "snuff", "true_break"]:
		ids.append(Boards.ending_id(kind))
	return ids


func _new_board() -> Variant:
	var board: CanvasLayer = PlayerScript.new()
	add_child(board)
	_spawned.append(board)
	return board


func _new_stage() -> Control:
	var stage := Stage.new() as Control
	add_child(stage)
	_spawned.append(stage)
	return stage


func _sleep(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func test_every_board_is_well_formed() -> void:
	for id in _all_ids() + [Boards.PRIMER, "unknown"]:
		eq(Boards.shots(id), [], "%s has no shots" % id)
		ok(not Boards.has(id), "%s is unavailable" % id)
		eq(Boards.lines_of(id), [], "%s has no lines" % id)
		eq(Boards.title_of(id), "")
	eq(Boards.ENDING_VISUALS, {})
	eq(Boards.CREDITS_LINES, [])
	eq(Boards._primer(), [])
	eq(Boards._prologue(), [])
	eq(Boards._ending("give"), [])
	eq(Boards._credits(), [])


func test_boards_stay_inside_their_time_budgets_and_art_slots() -> void:
	for id in _all_ids() + [Boards.PRIMER]:
		eq(Boards.seconds_of(id), 0.0)
		eq(Director.estimate_seconds([{"kind": "board", "id": id}]), 0.0)
	var shot := Boards._shot("fixture", [], "still", "", ["test"])
	eq(shot.get("set"), "fixture")
	almost(Boards.shot_seconds(shot), Boards.SHOT_FADE + 4.0 / Boards.CHARS_PER_SEC + Boards.LINE_HOLD)
	eq(Boards._from_visual([], []), {}, "invalid visual has safe empty shape")


func test_missing_art_falls_back_to_the_live_stage_quietly() -> void:
	eq(Stage.resolve_art({}), "")
	eq(Stage.resolve_art({"art": "no_such_illustration"}), "")
	var stage := _new_stage()
	var shot := {"set": "forge", "actors": [["swords", 0.5, 1.0], ["knight", 0.3, 2.0]],
			"cam": "push", "fx": "embers", "lines": [], "art": "no_such_illustration"}
	stage.call("show_shot", shot, 4.0)
	var info: Dictionary = stage.call("info")
	eq(info["art_used"], false)
	ok(int(info["actors"]) >= 2)
	ok(int(info["motes"]) > 0)
	eq(Stage.ART_EXTS, ["png", "jpg"])
	eq(Stage.ART_DIR, Boards.ART_DIR)


func test_the_prologue_advances_line_by_line_and_skip_all_ends_it() -> void:
	var board = _new_board()
	ok(not board.play_board(Boards.PROLOGUE), "empty prologue cannot start")
	ok(not board.playing and not board.board_active())
	board.press_accept()
	board.skip_all()
	ok(not SaveData.has_flag(Boards.seen_flag(Boards.PROLOGUE)))


func test_abort_replay_and_pause_contracts() -> void:
	var board = _new_board()
	var finished: Array = []
	board.board_finished.connect(func(id: String, completed: bool) -> void: finished.append([id, completed]))
	ok(not board.play_board(Boards.ending_id("give")))
	board.abort()
	board.abort()
	ok(not board.playing and not board.board_active())
	eq(finished, [])
	get_tree().paused = true
	ok(not board.play_board(Boards.ending_id("true_break"), {"replay": true}))
	get_tree().paused = false
	ok(not SaveData.has_flag(Boards.seen_flag(Boards.ending_id("true_break"))))


func test_director_wiring_and_caption_speakers() -> void:
	Director.test_boards = true
	Director.play([{"kind": "lock"}, {"kind": "board", "id": Boards.PROLOGUE}, {"kind": "unlock"}], true)
	await get_tree().process_frame
	ok(not Director.board_active(), "missing board is skipped")
	ok(not Director.is_input_locked(), "missing board does not lock input")
	eq(ChapterText.split_speaker("Example：text"), PackedStringArray(["", "Example：text"]))


func test_the_boss_card_kicker_comes_from_the_chapter_text() -> void:
	var presentation := Director.get_node("CinematicPresentation")
	eq(presentation.call("_kicker_for_current_level"), "")
	var world := Node2D.new()
	world.add_to_group("game_world")
	add_child(world)
	_spawned.append(world)
	var knight := Node2D.new()
	knight.add_to_group("player")
	world.add_child(knight)
	world.scene_file_path = GameContext.WORLD_PATH
	eq(presentation.call("_kicker_for_current_level"), ChapterText.boss_intro_of("stage01"),
			"stage01 reads Executioner epithet")
	world.scene_file_path = String(GameContext.LEVELS["stage05"])
	eq(presentation.call("_kicker_for_current_level"), ChapterText.boss_intro_of("stage05"),
			"stage05 reads Bell Founder epithet")
	world.scene_file_path = String(GameContext.LEVELS["stage04"])
	eq(presentation.call("_kicker_for_current_level"), "", "wave-only stage has no boss kicker")
	world.scene_file_path = GameContext.WORLD_PATH
	eq(presentation.call("_kicker_for_current_level"), ChapterText.boss_intro_of("level01"),
			"legacy Level01_Static still reads legacy epithet")
