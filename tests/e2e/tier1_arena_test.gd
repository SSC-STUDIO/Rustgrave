extends "res://tests/e2e/e2e_case.gd"
## Tier 1 · F8 3D 余烬竞技场：确定性 30Hz 模拟、完整对局胜负、RenderSpike 绑定、
## MobaRun 路由与结算/重赛闭环。

const Spike := preload("res://scripts/moba/spike/render_spike.gd")
const MobaRunScript := preload("res://scripts/moba/moba_run.gd")
const ArenaHud := preload("res://scripts/moba/present/moba_hud.gd")


func _crystal_x(sim: MobaSim, team: int) -> float:
	for structure in sim.structures(team):
		if StringName(structure.get("kind", &"")) == &"crystal":
			return float((structure["pos"] as Vector2).x)
	return 0.0


## Play the match with a simple, legal player policy: advance the lane until in
## attack range, then attack the nearest enemy each tick. Returns ticks used.
func _play_blue_to_win(sim: MobaSim, max_ticks: int = 6000) -> int:
	var ticks := 0
	while sim.outcome() == &"" and ticks < max_ticks:
		var hero := sim.hero_state()
		if bool(hero["alive"]):
			var dx := _crystal_x(sim, MobaSim.TEAM_RED) - float((hero["pos"] as Vector2).x)
			if absf(dx) > 2.2:
				sim.set_move(Vector2(signf(dx), 0.0))
			else:
				sim.command_attack()
		sim.step()
		ticks += 1
	return ticks


# --------------------------------------------------------------------------
# T1-F8-1 确定性模拟：同种子同输入 → 同轨迹同胜负
# --------------------------------------------------------------------------
func test_moba_sim_is_deterministic_and_seeded() -> void:
	var a := MobaSim.new(12345)
	var b := MobaSim.new(12345)
	eq(a.outcome(), &"", "a fresh match has no outcome yet")
	eq(a.tick_count(), 0, "a fresh match starts at tick zero")
	for i in 300:
		a.step()
		b.step()
		if i % 50 == 49:
			eq(a.state_hash(), b.state_hash(), "tick %d matches for the same seed/input" % (i + 1))
	eq(a.outcome(), b.outcome(), "both simulations agree on the outcome")
	var other := MobaSim.new(999)
	for i in 300:
		other.step()
	ok(other.state_hash() != a.state_hash(), "a different seed produces a different trajectory")
	ok(a.structures(MobaSim.TEAM_BLUE).size() == 2, "blue owns a tower and a crystal")
	ok(a.structures(MobaSim.TEAM_RED).size() == 2, "red owns a tower and a crystal")


# --------------------------------------------------------------------------
# T1-F8-2 完整对局：玩家操作可在计时内获胜
# --------------------------------------------------------------------------
func test_a_played_match_can_win_inside_the_expected_time() -> void:
	var sim := MobaSim.new(7)
	var ticks := _play_blue_to_win(sim)
	eq(sim.outcome(), &"blue", "the player-driven match ends in a blue victory")
	ok(ticks < 6000, "the match finishes within the simulation budget (%d ticks)" % ticks)
	ok(sim.tick_count() >= 900, "a real match lasts longer than 30 seconds of sim time")
	var blue_crystal := sim.structures(MobaSim.TEAM_BLUE)
	var red_crystal := sim.structures(MobaSim.TEAM_RED)
	var red_crystal_hp := 0
	for structure in red_crystal:
		if StringName(structure.get("kind", &"")) == &"crystal":
			red_crystal_hp = int(structure.get("hp", 0))
	eq(red_crystal_hp, 0, "victory means the red crystal was destroyed")
	var blue_alive := false
	for structure in blue_crystal:
		if StringName(structure.get("kind", &"")) == &"crystal" and bool(structure.get("alive", false)):
			blue_alive = true
	ok(blue_alive, "the blue crystal still stands after the win")


# --------------------------------------------------------------------------
# T1-F8-3 AFK 必败：红方 AI 会推掉无人防守的水晶
# --------------------------------------------------------------------------
func test_an_unattended_match_loses_to_the_red_ai() -> void:
	var sim := MobaSim.new(7)
	var ticks := 0
	while sim.outcome() == &"" and ticks < 9000:
		sim.step()
		ticks += 1
	eq(sim.outcome(), &"red", "an idle hero loses the match")
	ok(ticks > 900, "the loss takes more than 30 simulated seconds (%d ticks)" % ticks)
	ok(ticks < 9000, "the loss arrives inside the simulation budget")


# --------------------------------------------------------------------------
# T1-F8-4 RenderSpike 场景把模拟接进 3D 视图与 HUD
# --------------------------------------------------------------------------
func test_render_spike_binds_simulation_hud_and_result_banner() -> void:
	var spike = Spike.new()
	add_child(spike)
	track(spike)
	await _phys(2)
	spike.set_process(false)
	ok(spike.sim != null, "the arena scene builds a MobaSim")
	eq(int(spike._structures.size()), 4, "two towers and two crystals exist in the view")
	ok(spike._hud != null, "the arena builds its MobaHud")
	almost(float(spike._hud.blue_crystal_bar["ratio"]), 1.0, 0.01,
			"the blue crystal bar starts full")
	almost(float(spike._hud.hero_bar["ratio"]), 1.0, 0.01, "the hero bar starts full")
	var hero: Dictionary = spike.sim.hero_state()
	ok(bool(hero["alive"]), "the sim hero starts alive")
	spike.step_sim(6)
	spike.sync_now(1.0)
	ok(spike.hero != null, "the knight view exists")
	ok(spike.hero.global_position.is_finite(), "the knight view has a finite world position")
	ok(not FileAccess.file_exists(MobaRunScript.records_file()), "live play does not write a match")
	# The result banner reacts to the real outcome API, not a hardcoded label.
	spike._note_outcome(&"blue")
	spike.sync_now(0.0)
	ok(spike._hud.result_panel.visible, "the result panel appears with an outcome")
	eq(spike._hud.result_label.text, ArenaHud.result_text(&"blue"), "the verdict names the winning side")
	for _frame in 3:
		spike._note_outcome(&"blue")
		spike.sync_now(0.0)
	var records := MobaRunScript.read_records()
	eq(records["matches"], 1, "one match is recorded across repeated syncs")
	eq(records["wins"], 1, "the blue victory records a win")
	spike.restart_match()
	eq(spike._hud.result_panel.visible, false, "a rematch clears the result panel")
	eq(spike.sim.tick_count(), 0, "the rematch resets the simulation clock")
	eq(MobaRunScript.read_records(), records, "starting a rematch keeps the last finished result")


# --------------------------------------------------------------------------
# T1-F8-5 MobaRun 路由：3D 场景 + 回标题 + 会话状态
# --------------------------------------------------------------------------
func test_moba_run_routes_to_the_3d_scene_and_back_to_title() -> void:
	var requests: Array[String] = []
	var recorder := func(path: String, _duration: float) -> bool:
		requests.append(path)
		return true
	ok(MobaRunScript.start(recorder), "the arena session starts")
	ok(MobaRunScript.active(), "the arena session is active")
	eq(requests.size(), 1, "starting the arena requests exactly one scene")
	if not requests.is_empty():
		eq(requests[0], MobaRunScript.SCENE, "the arena requests the 3D RenderSpike scene")
		ok(requests[0].ends_with("RenderSpike.tscn"), "the target is the 3D arena scene")
	ok(WorldClock.menu_hold, "the arena holds the world clock while playing")
	ok(MobaRunScript.exit_to_title(recorder), "the arena can return to the title")
	eq(requests.size(), 2, "returning requests the title scene")
	if requests.size() >= 2:
		eq(requests[1], MobaRunScript.TITLE_SCENE, "the arena routes back to the title screen")
	MobaRunScript.abandon()
	ok(not MobaRunScript.active(), "abandoning clears the arena session")


# --------------------------------------------------------------------------
# T1-F8-6 完整对局驱动到结算：结果面板与重赛计数（预期红：M5 收口点）
# --------------------------------------------------------------------------
func test_arena_full_match_reaches_the_result_banner() -> void:
	var spike = Spike.new()
	add_child(spike)
	track(spike)
	await _phys(2)
	spike.set_process(false)
	ok(spike.sim != null, "the arena view is live")
	# Target the crystal, not the first (tower) structure, after the tower falls.
	var ticks := _play_blue_to_win(spike.sim)
	ok(ticks < 6000, "the driven match completes within the tick budget")
	ok(spike.sim.outcome() != &"", "the driven match reaches an outcome")
	spike._note_outcome(spike.sim.outcome())
	spike.sync_now(0.0)
	ok(spike._hud.result_panel.visible, "the real match end opens the result banner")
	var restarts_before := int(spike._restart_count)
	spike.restart_match()
	eq(int(spike._restart_count), restarts_before + 1, "the rematch counter advances")
	eq(spike.sim.outcome(), &"", "the rematch starts a fresh match")
