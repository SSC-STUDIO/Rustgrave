extends Node
## Playable 3D arena: a mid-lane slice driven by the deterministic MobaSim.
##
## MobaSim (scripts/moba/sim/moba_sim.gd) runs at a fixed 30 Hz; this scene
## accumulates frame time, steps it, and pulls every position/anim state from
## `entities()`/`structures()` each frame. Nothing here decides damage: hits,
## deaths, waves and the winner are settled by the simulation, the view only
## plays slash / impact / hit-flash / death-fade and shows the HUD.
##
## F3 opts into render statistics and the original look controls; R restarts
## the match, Esc / the native button returns to the title.
##
## User arguments after `--` start it in a given state for unattended captures:
## --autopan --demo --stress --fit --palette --unsnapped --no-shadows --outline=N
## --dither=N --height=ROWS --zoom=METRES --at=LANE_X,LANE_Y --window=WxH
## --debug --shot-after=SECONDS --quit-after-shot
## --auto --speed=N --seed=N --auto-shots=open:1.5,mid:30,end --shot-dir=PATH

const PIXEL_STAGE := preload("res://scripts/moba/view/pixel_stage.gd")
const PIXEL_CAMERA := preload("res://scripts/moba/view/pixel_camera.gd")
const TOON_PART := preload("res://scripts/moba/view/toon_part.gd")
const KIT := preload("res://scripts/moba/view/toon_kit.gd")
const SPIKE_MAP := preload("res://scripts/moba/spike/spike_map.gd")
const MINION := preload("res://scripts/moba/present/moba_minion_view.gd")
const RUN := preload("res://scripts/moba/moba_run.gd")
const VIEW_MAP := preload("res://scripts/moba/present/moba_view_map.gd")
const HUD := preload("res://scripts/moba/present/moba_hud.gd")
const UNIT_POOL := preload("res://scripts/moba/present/moba_unit_pool.gd")
const HERO_POOL := preload("res://scripts/moba/present/moba_hero_pool.gd")
const IMPACT_POOL := preload("res://scripts/moba/present/moba_impact_pool.gd")
const STRUCTURE_VIEW := preload("res://scripts/moba/present/moba_structure_view.gd")
const FX := preload("res://scripts/moba/present/moba_unit_fx.gd")
## Loaded on first use so a renderer without depth-texture reads fails only
## when the depth outline is switched on.
const DEPTH_EDGE_SHADER := "res://assets/shaders/moba/depth_edge.gdshader"
const SIM_PATH := "res://scripts/moba/sim/moba_sim.gd"
const PAUSE_MENU_SCRIPT := preload("res://scripts/ui/pause_menu.gd")
const AUDIO_PATH := "res://scripts/moba/present/moba_audio.gd"
## Q = Ember Burst, R = Hollow Guard (during play; R still restarts after the result).
const SKILL_EMBER_BURST := 0
const SKILL_HOLLOW_GUARD := 1
const TOUCH_BTN := 56.0
const TOUCH_BTN_LG := 68.0
const TOUCH_EDGE := 18.0
const ARENA_GROUP := &"moba_arena"

const HERO_SPEED := 4.5
const SHOT_DIR := "user://moba_spike"
const STRESS_BATCH := 40
const OUTLINE_TEXELS := 1.15
const DITHER_STEPS: Array[float] = [0.0, 0.35, 0.7]
const OUTLINE_MODES: Array[String] = ["外壳", "深度", "外壳+深度", "关"]
const TEXT_COLOR := Color("#f2e8da")
const MODE_NAME := "余烬竞技场 · 炉城演武"
const HELP_TEXT := "1 内部分辨率   2 铺满/16:9   3 纹素吸附   4 亚像素平移\n5 描边   6 抖动   7 调色板锁定   8 12帧动画   9 太阳阴影\n0 自动平移   M 压力测试   P 截图   H 隐藏调试帮助   F3 关闭调试"
## MobaSim runs at a fixed 30 Hz; the view accumulates real frame time into
## whole ticks and never feeds variable dt into the simulation.
const STEP_SECONDS := 1.0 / 30.0
const MAX_STEPS_PER_FRAME := 48
const MATCH_SEED := 20261101
const HERO_ATTACK_RANGE := 2.2

var stage: PIXEL_STAGE
var camera: PIXEL_CAMERA
var map: SPIKE_MAP
## The player hero view (created by MobaHeroPool, kept for camera/input).
var hero
## MobaSim instance (RefCounted); null until scripts/moba/sim lands, which the
## HUD reports instead of silently running a fake match.
var sim: RefCounted = null

var _sun: DirectionalLight3D
## Player hero plus the optional debug stress batch; untyped because their
## script properties are read per unit.
var _units: Array = []
var _stress: Array[Dictionary] = []
var _unit_pool: Node3D
var _hero_pool
var _impact_pool: Node3D
## "team:kind" -> MobaStructureView
var _structures: Dictionary = {}
var _hud: Node
var _pan_target: Node3D
var _depth_quad: MeshInstance3D
var _overlay: CanvasLayer
var _mode_label: Label
var _player_hint: Label
var _return_button: Button
var _info: Label
var _help: Label
var _rng := RandomNumberGenerator.new()

var _snap := true
var _outline_mode := 0
var _dither_index := 0
var _palette := false
var _stepped := true
var _shadows := true
var _autopan := false
var _demo := false
var _clock := 0.0
var _demo_timer := 0.0
var _info_timer := 0.0
var _frame_time_sum := 0.0
var _frame_count := 0
var _toast := ""
var _toast_timer := 0.0
var _touch_index := -1
var _touch_goal := Vector3.ZERO
var _shot_timer := -1.0
var _quit_after_shot := false
var _debug := false
var _leaving := false
var _pad_actions := {&"move_left": {}, &"move_right": {}, &"ui_up": {}, &"ui_down": {}}

## Simulation step accumulator and time scale for unattended captures.
var _step_accum := 0.0
var _speed_scale := 1.0
var _match_seed := MATCH_SEED
var _restart_count := 0
var _args: Dictionary = {}

## Presentation state pulled from the simulation.
var _hero_entity: Dictionary = {}
var _hero_dead := false
var _hero_controllable := true
var _hero_respawn_ms := 0
var _prev_hp: Dictionary = {}
var _outcome: StringName = &""
## HUD row for the enemy hero (the red AI knight; display data only, the view
## itself lives in MobaHeroPool keyed by entity id like the player hero).
var _enemy_display: Dictionary = {}

## Autopilot + tagged captures for the acceptance screenshots.
var _auto := false
var _auto_last_target := -1
var _auto_log_tick := 0
var _quit_after_sim := -1.0
var _auto_shots: Array[Dictionary] = []
var _pending_shot: Dictionary = {}
var _pending_shot_delay := 0
var _shot_peek_dir := ""
## Pause board (reused campaign PauseMenu, arena mode) and its visibility state.
var _pause_menu: PauseMenu
var _pause_was_open := false
## MobaAudio bridge: loaded lazily, every call is optional and has_method guarded.
var _audio_script: GDScript
var _audio_object: Object
## Touch pad: dedicated attack / skill / pause buttons (no double-tap guesswork).
var _touch_root: Control
var _touch_attack: Control
var _touch_skill_1: Control
var _touch_skill_2: Control
var _touch_pause: Control
var _last_skill_cast := 0
var _player_was_alive := true
var _enemy_was_alive := false
var _damage_audio_step := 0


func _ready() -> void:
	_parse_args()
	RUN.attach(self)
	Input.joy_connection_changed.connect(_on_pad_connection_changed)
	# Units move at priority 0; the hero and unit snapping follow here, and the
	# camera (priority 100) reads the final positions. Snapping earlier would
	# use last frame's positions and jitter.
	process_priority = 50
	_rng.seed = 20261025
	DisplayFit.apply()
	stage = PIXEL_STAGE.new()
	stage.name = "PixelStage"
	add_child(stage)
	_build_environment()
	camera = PIXEL_CAMERA.new()
	camera.name = "Camera"
	camera.stage = stage
	stage.world.add_child(camera)
	TOON_PART.outline_width = camera.texel_world() * OUTLINE_TEXELS
	map = SPIKE_MAP.new()
	map.name = "Map"
	stage.world.add_child(map)
	_build_sim()
	_build_actors()
	_build_structures()
	_pan_target = Node3D.new()
	_pan_target.name = "PanTarget"
	stage.world.add_child(_pan_target)
	camera.target = hero
	camera.focus = Vector3(hero.global_position.x, 0.0, hero.global_position.z)
	stage.layout_changed.connect(_refresh_outline_width)
	add_to_group(ARENA_GROUP)
	_build_overlay()
	_build_touch_pad()
	_build_pause_menu()
	_boot_audio()
	var stress_on_start := _apply_args()
	_apply_all()
	_set_debug(_debug)
	if stress_on_start:
		_toggle_stress()
	_sync_world(0.0)
	_snap_units()


func _exit_tree() -> void:
	RUN.detach(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_return_to_title()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touch_index = -1
		_clear_pad_input()


func _return_to_title() -> void:
	if _leaving or Director.is_fading():
		return
	_audio_event(&"on_exit")
	_leaving = true
	_touch_index = -1
	_touch_goal = Vector3.ZERO
	_clear_pad_input()
	if hero != null:
		hero.speed = 0.0
	if sim != null and sim.has_method("set_move"):
		sim.set_move(Vector2.ZERO)
	if _return_button != null:
		_return_button.disabled = true
	if not RUN.exit_to_title():
		_leaving = false
		if _return_button != null:
			_return_button.disabled = false


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	# Settings rebuilds pad bindings with device 0. Keep the same buttons/axes
	# for every controller without mutating the shared InputMap on scene entry.
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_track_pad_input(event)


func _track_pad_input(event: InputEvent) -> void:
	for action in _pad_actions:
		var held: Dictionary = _pad_actions[action]
		for binding in InputMap.action_get_events(action):
			var token := ""
			var strength := 0.0
			if event is InputEventJoypadButton and binding is InputEventJoypadButton \
					and event.button_index == binding.button_index:
				token = "%d:button:%d" % [event.device, event.button_index]
				strength = 1.0 if event.pressed else 0.0
			elif event is InputEventJoypadMotion and binding is InputEventJoypadMotion \
					and event.axis == binding.axis:
				token = "%d:axis:%d" % [event.device, event.axis]
				var zone := InputMap.action_get_deadzone(action)
				strength = clampf((event.axis_value * signf(binding.axis_value) - zone)
						/ maxf(1.0 - zone, 0.001), 0.0, 1.0)
			if not token.is_empty():
				if strength > 0.0:
					held[token] = strength
				else:
					held.erase(token)


func _pad_strength(action: StringName) -> float:
	var strength := 0.0
	for value in (_pad_actions[action] as Dictionary).values():
		strength = maxf(strength, float(value))
	return strength


func _clear_pad_input() -> void:
	for held: Dictionary in _pad_actions.values():
		held.clear()


func _on_pad_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return
	for held: Dictionary in _pad_actions.values():
		for token: String in held.keys():
			if token.begins_with("%d:" % device):
				held.erase(token)


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or Director.is_fading():
		return
	var bound_event := event
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		bound_event = event.duplicate() as InputEvent
		bound_event.device = 0
	if bound_event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_open_pause()
		return
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_touch_goal = _ground_point(drag.position)
		return
	# Touches also arrive as emulated mouse clicks; those must not swing.
	if event.device != InputEvent.DEVICE_ID_EMULATION \
			and (bound_event.is_action_pressed("attack") or bound_event.is_action_pressed("jump")):
		_attack_command()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(-1.0)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if _handle_key(code):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _leaving or Director.is_fading():
		return
	_sync_pause_visibility()
	_sync_touch_visibility()
	_clock += delta
	if _demo and sim == null:
		_demo_timer -= delta
		if _demo_timer <= 0.0:
			_demo_timer = 1.6
			if hero != null:
				hero.attack()
	if _auto:
		_auto_input(delta)
	_move_hero(delta)
	if _autopan:
		var center := SPIKE_MAP.lane_to_world(-6.0, 0.0)
		_pan_target.global_position = center + Vector3(sin(_clock * TAU / 20.0) * 6.0, 0.0, sin(_clock * TAU / 13.0) * 4.0)
	_advance_sim(delta)
	_sync_world(delta)
	_advance_stress_walkers(delta)
	_snap_units()
	_refresh_player_hint()
	_update_info(delta)
	if _shot_timer >= 0.0:
		_shot_timer -= delta
		if _shot_timer < 0.0:
			_capture()
			_quit_if_done()
	_handle_auto_shots()


func _handle_key(code: Key) -> bool:
	if _leaving or Director.is_fading():
		return false
	match code:
		KEY_Q:
			_cast_skill(SKILL_EMBER_BURST)
			return true
		KEY_R:
			# R restarts after the result; during play it is the second hero skill.
			if _outcome != &"":
				restart_match()
			else:
				_cast_skill(SKILL_HOLLOW_GUARD)
			return true
		KEY_ESCAPE:
			_open_pause()
			return true
		KEY_F3:
			_set_debug(not _debug)
			return true
		KEY_EQUAL, KEY_KP_ADD:
			_zoom(-1.0)
			return true
		KEY_MINUS, KEY_KP_SUBTRACT:
			_zoom(1.0)
			return true
	if not _debug:
		return false
	match code:
		KEY_1:
			stage.cycle_base_height()
			_toast_message("内部分辨率: %d 行" % stage.base_height)
		KEY_2:
			stage.set_fill_screen(not stage.fill_screen)
			_toast_message("画面: %s" % ("铺满" if stage.fill_screen else "16:9 黑边"))
		KEY_3:
			_snap = not _snap
			camera.snap_enabled = _snap
			_toast_message("纹素吸附: %s" % _on(_snap))
		KEY_4:
			stage.set_subpixel(not stage.subpixel_enabled)
			_toast_message("亚像素平移: %s" % _on(stage.subpixel_enabled))
		KEY_5:
			_outline_mode = (_outline_mode + 1) % OUTLINE_MODES.size()
			_apply_outline_mode()
			_toast_message("描边: %s" % OUTLINE_MODES[_outline_mode])
		KEY_6:
			_dither_index = (_dither_index + 1) % DITHER_STEPS.size()
			stage.set_dither(DITHER_STEPS[_dither_index])
			_toast_message("抖动: %.2f" % DITHER_STEPS[_dither_index])
		KEY_7:
			_palette = not _palette
			stage.set_palette(_palette)
			_toast_message("调色板锁定: %s" % _on(_palette))
		KEY_8:
			_stepped = not _stepped
			_apply_stepped()
			_toast_message("12 帧动画: %s" % _on(_stepped))
		KEY_9:
			_shadows = not _shadows
			_sun.shadow_enabled = _shadows
			_toast_message("太阳阴影: %s" % _on(_shadows))
		KEY_0:
			_set_autopan(not _autopan)
			_toast_message("自动平移: %s" % _on(_autopan))
		KEY_M:
			_toggle_stress()
		KEY_P:
			_capture()
		KEY_H:
			_help.visible = not _help.visible
		_:
			return false
	return true


func _toggle_stress() -> void:
	if not _stress.is_empty():
		for walker in _stress:
			var unit: Node3D = walker["view"]
			_units.erase(unit)
			if is_instance_valid(unit):
				unit.queue_free()
		_stress.clear()
		_toast_message("压力测试: 关")
		return
	for i in STRESS_BATCH:
		_spawn_stress_walker(i % 2, _rng.randf() < 0.4,
				_rng.randf_range(0.0, 54.0), _rng.randf_range(-2.0, 2.0))
	_advance_stress_walkers(0.0)
	_toast_message("压力测试: +%d 小兵" % STRESS_BATCH)


## Use the gameplay view with synthetic movement for the render stress test.
func _spawn_stress_walker(team: int, caster: bool, progress: float, lateral: float) -> void:
	var minion := MINION.new()
	var blue_end := SPIKE_MAP.lane_to_world(-27.0, 0.0)
	var red_end := SPIKE_MAP.lane_to_world(27.0, 0.0)
	minion.team = team
	minion.caster = caster
	minion.stepped = _stepped
	stage.world.add_child(minion)
	_units.append(minion)
	var start := blue_end if team == 0 else red_end
	var span := red_end - blue_end if team == 0 else blue_end - red_end
	var direction := span.normalized()
	var side := Vector3(-direction.z, 0.0, direction.x)
	_stress.append({"view": minion, "start": start + side * lateral, "direction": direction,
		"length": span.length(), "progress": progress, "yaw": atan2(-direction.x, -direction.z)})


func _advance_stress_walkers(delta: float) -> void:
	for walker in _stress:
		var view = walker["view"]
		walker["progress"] = fposmod(walker["progress"] + 2.2 * delta, walker["length"])
		view.apply(walker["start"] + walker["direction"] * walker["progress"], walker["yaw"], &"run", true)
		view.advance(delta)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	KIT.set_ambient(Palette.TEAL, 1.4)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.world.add_child(world_env)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	_sun.light_color = Color("#ffe9cc")
	_sun.light_energy = 1.2
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 70.0
	stage.world.add_child(_sun)


# ------------------------------------------------------------ simulation --

func _build_sim() -> void:
	if not ResourceLoader.exists(SIM_PATH):
		sim = null
		print("ArenaSpike: MobaSim missing at ", SIM_PATH, " - view-only preview")
		return
	var script := load(SIM_PATH) as GDScript
	if script == null:
		sim = null
		print("ArenaSpike: MobaSim failed to load")
		return
	sim = script.new(_match_seed)
	print("ArenaSpike: MobaSim seed=", _match_seed)


func _advance_sim(delta: float) -> void:
	if sim == null:
		return
	_step_accum += delta * _speed_scale
	var steps := 0
	while _step_accum >= STEP_SECONDS and steps < MAX_STEPS_PER_FRAME:
		sim.step()
		_step_accum -= STEP_SECONDS
		steps += 1
	if steps >= MAX_STEPS_PER_FRAME:
		# Do not let a huge frame drop queue minutes of catch-up ticks.
		_step_accum = 0.0
	if _auto and steps > 0 and _sim_tick_count() - _auto_log_tick >= 300:
		_auto_log_tick = _sim_tick_count()
		_auto_log()


## Progress line for unattended runs (stdout only; the player never sees it).
func _auto_log() -> void:
	var hero_lane := UNIT_POOL.lane_of(_hero_entity) if not _hero_entity.is_empty() else Vector2.ZERO
	var blue_hp := float(VIEW_MAP.CRYSTAL_HP)
	var red_hp := float(VIEW_MAP.CRYSTAL_HP)
	var blue_tower := float(VIEW_MAP.TOWER_HP)
	var red_tower := float(VIEW_MAP.TOWER_HP)
	for team in [VIEW_MAP.TEAM_BLUE, VIEW_MAP.TEAM_RED]:
		for raw in _sim_structures(team):
			if not (raw is Dictionary):
				continue
			var row: Dictionary = raw
			var kind := StringName(row.get("kind", &""))
			if kind == &"crystal":
				if team == VIEW_MAP.TEAM_BLUE:
					blue_hp = float(row.get("hp", blue_hp))
				else:
					red_hp = float(row.get("hp", red_hp))
			elif kind == &"tower":
				if team == VIEW_MAP.TEAM_BLUE:
					blue_tower = float(row.get("hp", blue_tower))
				else:
					red_tower = float(row.get("hp", red_tower))
	print("ArenaSpike auto: t=%.1fs wave=%d hero=(%.1f,%.1f) hp=%d dead=%s target=%d blue_tower=%.0f red_tower=%.0f blue_crystal=%.0f red_crystal=%.0f enemy_hero=%s minions=%d outcome=%s" % [
		float(_sim_time_ms()) / 1000.0, _sim_wave_index(), hero_lane.x, hero_lane.y,
		int(_hero_entity.get("hp", 0)), _hero_dead, _auto_last_target, blue_tower, red_tower,
		blue_hp, red_hp, str(_enemy_display.get("hp", "-")), _unit_pool.active_count(), String(_outcome),
	])


## Test/autopilot seam: run whole fixed ticks through the same sync path the
## frame loop uses, so a match can be exercised without waiting real time.
func step_sim(ticks: int) -> void:
	if sim == null:
		return
	for i in maxi(ticks, 0):
		sim.step()
		_sync_world(STEP_SECONDS)
	_snap_units()


## Pull the simulation state into every view right now.
func sync_now(delta: float = STEP_SECONDS) -> void:
	_sync_world(delta)
	_snap_units()


func _sync_world(delta: float) -> void:
	if sim == null:
		_sync_hud()
		return
	var entities: Array = _sim_entities()
	var hero_id := _sim_hero_id()
	var hero_entities: Array = []
	var minions: Array = []
	for raw in entities:
		if raw is not Dictionary:
			continue
		var entity: Dictionary = raw
		var kind := StringName(entity.get("kind", &"minion"))
		_note_entity_damage(entity)
		if kind == &"hero":
			hero_entities.append(entity)
		elif kind == &"minion":
			minions.append(entity)
	_unit_pool.sync(minions, delta)
	# Every hero entity is rendered by the same id-keyed pool; the player's
	# hero view is the one the camera and input already hold on to.
	_hero_pool.sync_heroes(hero_entities, hero_id, _sim_hero_state(), delta)
	_sync_hero_state(hero_entities, hero_id)
	_sync_structures(delta)
	_impact_pool.advance(delta)
	# Note the outcome before the HUD snapshot so the result banner appears on
	# the frame the crystal falls, not one frame later.
	_sync_skill_fx()
	_note_outcome(_sim_outcome())
	_sync_hud()


## HUD/respawn bookkeeping for the player and the "enemy pushing" hint. The
## knight views themselves are fed by MobaHeroPool above.
func _sync_hero_state(hero_entities: Array, hero_id: int) -> void:
	_hero_entity = {}
	_enemy_display = {}
	var state: Dictionary = _sim_hero_state()
	_hero_controllable = bool(state.get("can_act", true))
	_hero_respawn_ms = _respawn_ms(state)
	var player_view: Variant = _hero_pool.player_view(hero_id)
	_hero_dead = player_view != null and player_view.is_down()
	for raw in hero_entities:
		if raw is not Dictionary:
			continue
		var entity: Dictionary = raw
		var id := int(entity.get("id", 0))
		if id == hero_id:
			_hero_entity = entity
			continue
		if _enemy_display.is_empty():
			var lane := UNIT_POOL.lane_of(entity)
			var alive := bool(entity.get("alive", true))
			var facing := int(entity.get("facing", -1))
			_enemy_display = {
				"visible": true,
				"hp": float(entity.get("hp", 0.0)),
				"max_hp": float(entity.get("max_hp", VIEW_MAP.HERO_HP)),
				"alive": alive,
				# The red AI pushes toward -x once it leaves its base.
				"pushing": alive and facing < 0 and lane.x < VIEW_MAP.BASE_LANE_X - 2.0,
				"lane_x": lane.x,
			}



func _sync_structures(delta: float) -> void:
	if _structures.is_empty():
		return
	for team in [VIEW_MAP.TEAM_BLUE, VIEW_MAP.TEAM_RED]:
		var rows: Array = _sim_structures(team)
		var by_kind: Dictionary = {}
		for raw in rows:
			if raw is Dictionary:
				var row: Dictionary = raw
				by_kind[StringName(row.get("kind", &"tower"))] = row
		for kind: StringName in [&"tower", &"crystal"]:
			var view: Variant = _structures.get(_structure_key(team, kind))
			if view == null:
				continue
			var row: Dictionary = by_kind.get(kind, {})
			var full := VIEW_MAP.structure_hp(kind)
			var hp := float(row.get("hp", full))
			var max_hp := float(row.get("max_hp", full))
			var alive := bool(row.get("alive", hp > 0.0))
			var before: float = view.hp
			view.apply(hp, max_hp, alive)
			if hp < before - 0.01:
				_impact_pool.spawn(view.global_position + Vector3(0.0, 1.2, 0.0), 0.9)
			if view.destroyed and before > 0.0:
				_impact_pool.spawn(view.global_position + Vector3(0.0, 1.6, 0.0), 1.3)
				camera.add_shake(0.25)
				_audio_event(&"on_tower_fall")
			# Drives the hit-flash decay, the crystal bob and the topple / shatter
			# animation; without this call a damage flash would never end.
			view.advance(delta)


func _note_entity_damage(entity: Dictionary) -> void:
	var id := int(entity.get("id", 0))
	var hp := float(entity.get("hp", 0.0))
	var prev: Variant = _prev_hp.get(id)
	_prev_hp[id] = hp
	if prev == null:
		return
	if hp >= float(prev) - 0.01:
		return
	# Structures have a pushed-out 3D plinth; MobaStructureView reports their
	# damage at the visual position, so only lane units spark here.
	var kind := StringName(entity.get("kind", &"minion"))
	if kind == &"tower" or kind == &"crystal":
		return
	var pos := VIEW_MAP.lane_to_world(UNIT_POOL.lane_of(entity), 0.7)
	_impact_pool.spawn(pos, 0.55)
	_damage_audio_step = (_damage_audio_step + 1) % 3
	if _damage_audio_step == 0:
		_audio_event(&"on_hit", [&"structure" if kind == &"tower" or kind == &"crystal"
				else (&"metal" if kind == &"hero" else &"flesh")])
	if kind == &"hero":
		_hero_pool.flash(id)
		if id == _sim_hero_id():
			camera.add_shake(0.1)
	else:
		_unit_pool.flash(id)


func _note_outcome(outcome: StringName) -> void:
	if outcome == &"" or _outcome != &"":
		return
	_outcome = outcome
	var won := String(outcome) == "blue"
	_audio_event(&"on_match_end", [won])
	RUN.record_match(outcome, _sim_time_ms())
	_toast_message("对局结束: %s" % HUD.result_text(outcome))
	print("ArenaSpike: match over outcome=", outcome, " ticks=", _sim_tick_count(), " seed=", _match_seed)
	if _args.has("--quit-on-outcome") and _auto_shots.is_empty():
		_quit_after_shot = true
		get_tree().quit()


# ------------------------------------------------------------------ views --

func _build_actors() -> void:
	_hero_pool = HERO_POOL.new()
	_hero_pool.name = "Heroes"
	stage.world.add_child(_hero_pool)
	var player_id := _sim_hero_id()
	if player_id < 0:
		# No sim yet: keep a single static player knight so the scene renders.
		player_id = -1
	hero = _hero_pool.ensure_player(player_id)
	hero.connect("impact", _on_impact)
	hero.global_position = VIEW_MAP.lane_to_world(Vector2(-VIEW_MAP.BASE_LANE_X, 0.0))
	_units.append(hero)
	_unit_pool = UNIT_POOL.new()
	_unit_pool.name = "Minions"
	stage.world.add_child(_unit_pool)
	_impact_pool = IMPACT_POOL.new()
	_impact_pool.name = "Impacts"
	stage.world.add_child(_impact_pool)


func _build_structures() -> void:
	for team in [VIEW_MAP.TEAM_BLUE, VIEW_MAP.TEAM_RED]:
		for kind: StringName in [&"tower", &"crystal"]:
			var view: Node3D = STRUCTURE_VIEW.new()
			view.name = "%s_%d" % [kind, team]
			view.setup(kind, team)
			stage.world.add_child(view)
			view.global_position = VIEW_MAP.structure_world(kind, team)
			_structures[_structure_key(team, kind)] = view


static func _structure_key(team: int, kind: StringName) -> String:
	return "%d:%s" % [team, kind]


## Moves every unit's visual onto the camera's texel grid so a walking unit
## rasterises exactly like its previous frame, only shifted by whole texels.
func _snap_units() -> void:
	for i in range(_units.size() - 1, -1, -1):
		var unit = _units[i]
		if not is_instance_valid(unit):
			_units.remove_at(i)
			continue
		var visual: Node3D = unit.visual
		var unit_pos: Vector3 = unit.global_position
		visual.position = camera.snap_offset(unit_pos) if _snap else Vector3.ZERO
	for view in _unit_pool.active_views():
		if not is_instance_valid(view):
			continue
		var visual: Node3D = view.visual
		visual.position = camera.snap_offset(view.global_position) if _snap else Vector3.ZERO
	for view in _hero_pool.active_views():
		if not is_instance_valid(view):
			continue
		view.visual.position = camera.snap_offset(view.global_position) if _snap else Vector3.ZERO


func _on_impact(at: Vector3) -> void:
	if _leaving or Director.is_fading():
		return
	camera.add_shake(0.12)
	_impact_pool.spawn(at, 1.0)


## Player attack input: the sim settles the hit, the knight plays the swing.
func _attack_command() -> void:
	if _leaving or Director.is_fading() or _hero_dead or not _hero_controllable:
		return
	if sim != null and sim.has_method("command_attack"):
		sim.command_attack()
	if hero != null and not hero.is_attacking():
		hero.attack()
	_audio_event(&"on_attack")


# ------------------------------------------------------------------- input --

func _read_move_input() -> Vector2:
	# Actions include rebound keys, D-pad and sticks from every connected pad.
	# W/S remain convenient vertical shortcuts alongside the standard UI axis.
	var input := Vector2(
		maxf(Input.get_action_strength("move_right"), _pad_strength(&"move_right"))
			- maxf(Input.get_action_strength("move_left"), _pad_strength(&"move_left")),
		maxf(Input.get_action_strength("ui_down"), _pad_strength(&"ui_down"))
			- maxf(Input.get_action_strength("ui_up"), _pad_strength(&"ui_up")))
	input.y = clampf(input.y + float(Input.is_physical_key_pressed(KEY_S))
			- float(Input.is_physical_key_pressed(KEY_W)), -1.0, 1.0)
	return input.limit_length(1.0)


func _move_hero(delta: float) -> void:
	if _leaving or Director.is_fading():
		hero.speed = 0.0
		return
	if _auto:
		# The autopilot issues its own sim commands from _auto_input(); issuing
		# an empty move here would cancel them every frame.
		return
	if _outcome != &"" or _hero_dead:
		if sim != null and sim.has_method("set_move"):
			sim.set_move(Vector2.ZERO)
		hero.speed = 0.0
		return
	var input := Vector2.ZERO
	input = _read_move_input()
	if input == Vector2.ZERO and _touch_index >= 0:
		# Touch keeps its "walk to the touched ground point" behaviour; the
		# goal is converted back into the lane frame the sim moves on.
		var lane := VIEW_MAP.world_to_lane(hero.global_position)
		var goal := VIEW_MAP.world_to_lane(_touch_goal)
		var delta_lane := goal - lane
		if delta_lane.length() > 0.25:
			input = delta_lane.normalized()
	if input == Vector2.ZERO and _demo:
		input = Vector2(cos(_clock * 0.6), sin(_clock * 0.6)) * 0.5
	if not _hero_controllable:
		input = Vector2.ZERO
	var lane_dir := input.limit_length(1.0)
	if sim != null and sim.has_method("set_move"):
		sim.set_move(lane_dir)
	if lane_dir == Vector2.ZERO:
		hero.speed = 0.0
		return
	var world_dir := VIEW_MAP.lane_dir_to_world(lane_dir)
	world_dir.y = 0.0
	if world_dir.length_squared() < 0.000001:
		hero.speed = 0.0
		return
	world_dir = world_dir.normalized()
	# Local prediction: the sim is authoritative and _sync_hero pulls the view
	# back onto its position every frame, but moving on the input frame keeps
	# the knight responsive between 30 Hz ticks.
	hero.global_position += world_dir * HERO_SPEED * delta
	hero.speed = HERO_SPEED
	if not hero.is_attacking():
		hero.face_towards(world_dir, delta)


func _on_touch(touch: InputEventScreenTouch) -> void:
	if _leaving or Director.is_fading():
		return
	if touch.pressed:
		if touch.double_tap:
			_attack_command()
		if _touch_index < 0:
			_touch_index = touch.index
			_touch_goal = _ground_point(touch.position)
	elif touch.index == _touch_index:
		_touch_index = -1
	get_viewport().set_input_as_handled()


## Root-canvas position -> point on the ground plane under it.
func _ground_point(canvas_pos: Vector2) -> Vector3:
	var texel := stage.image.to_local(canvas_pos)
	var origin := camera.project_ray_origin(texel)
	var normal := camera.project_ray_normal(texel)
	if absf(normal.y) < 0.0001:
		return hero.global_position
	return origin + normal * (-origin.y / normal.y)


func _zoom(step: float) -> void:
	camera.zoom_by(step)
	_refresh_outline_width()
	_toast_message("视野高度: %.0f m" % camera.view_height)


func _set_autopan(on: bool) -> void:
	_autopan = on
	camera.target = _pan_target if on else hero


func _apply_stepped() -> void:
	for unit in _units:
		if is_instance_valid(unit):
			unit.stepped = _stepped


func _apply_all() -> void:
	camera.snap_enabled = _snap
	stage.set_dither(DITHER_STEPS[_dither_index])
	stage.set_palette(_palette)
	_sun.shadow_enabled = _shadows
	_apply_stepped()
	_apply_outline_mode()
	_set_autopan(_autopan)
	_refresh_outline_width()


func _apply_outline_mode() -> void:
	var hulls := _outline_mode == 0 or _outline_mode == 2
	var depth := _outline_mode == 1 or _outline_mode == 2
	TOON_PART.show_hulls(get_tree(), hulls)
	if depth and _depth_quad == null:
		_depth_quad = _make_depth_quad()
	if _depth_quad != null:
		_depth_quad.visible = depth


func _make_depth_quad() -> MeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = load(DEPTH_EDGE_SHADER) as Shader
	material.set_shader_parameter("depth_range", camera.far - camera.near)
	material.set_shader_parameter("reverse_z", RenderingServer.get_current_rendering_method() != "gl_compatibility")
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var node := MeshInstance3D.new()
	node.name = "DepthEdge"
	node.mesh = quad
	node.material_override = material
	node.extra_cull_margin = 16384.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(0.0, 0.0, -1.0)
	camera.add_child(node)
	return node


## Keeps the inverted hulls one render texel wide after zoom or resolution changes.
func _refresh_outline_width() -> void:
	if camera == null:
		return
	var width := camera.texel_world() * OUTLINE_TEXELS
	if absf(width - TOON_PART.outline_width) > 0.0001:
		TOON_PART.refresh_all(get_tree(), width)


# ---------------------------------------------------------------- restart --

## Restarts the match with the next recorded seed and rebuilds every view from
## the fresh simulation state (nothing from the previous match may linger).
func restart_match() -> void:
	if _leaving and not is_inside_tree():
		return
	_restart_count += 1
	_match_seed += 1
	_outcome = &""
	_hero_entity = {}
	_prev_hp.clear()
	_step_accum = 0.0
	_hero_dead = false
	_auto_log_tick = 0
	_auto_last_target = -1
	_unit_pool.clear()
	_impact_pool.clear()
	# Rebuild every hero view from scratch (the old player view dies with the
	# pool), then re-acquire the player's view for camera/input.
	_hero_pool.clear()
	var player_id := _sim_hero_id()
	if player_id < 0:
		player_id = -1
	hero = _hero_pool.ensure_player(player_id)
	hero.connect("impact", _on_impact)
	_units.clear()
	_units.append(hero)
	_enemy_display = {}
	for view in _structures.values():
		if is_instance_valid(view):
			view.reset_state()
	if sim != null and sim.has_method("reset"):
		sim.reset(_match_seed)
	_sync_world(1.0)
	_center_camera()
	_audio_event(&"on_ui_click")
	_audio_event(&"on_match_start")
	_toast_message("重开 · 种子 %d（第 %d 局）" % [_match_seed, _restart_count + 1])
	print("ArenaSpike: rematch seed=", _match_seed)


# -------------------------------------------------------------------- hud --

func _sync_hud() -> void:
	if _hud == null:
		return
	_hud.apply(_hud_snapshot())


func _hud_snapshot() -> Dictionary:
	var snapshot := {
		"outcome": _outcome,
		"wave_index": _sim_wave_index(),
		"next_wave_ms": _sim_next_wave_remaining_ms(),
		"wave_active": false,
		"blue": _hud_side(VIEW_MAP.TEAM_BLUE),
		"red": _hud_side(VIEW_MAP.TEAM_RED),
		"hero": _hud_hero(),
		"enemy_hero": _enemy_display,
		"seed": _match_seed,
		"ticks": _sim_tick_count(),
		"skills": _sim_skill_state(),
	}
	return snapshot


func _hud_side(team: int) -> Dictionary:
	var crystal_hp := VIEW_MAP.CRYSTAL_HP
	var crystal_max := VIEW_MAP.CRYSTAL_HP
	var tower_hp := VIEW_MAP.TOWER_HP
	var tower_max := VIEW_MAP.TOWER_HP
	var tower_alive := true
	for raw in _sim_structures(team):
		if raw is not Dictionary:
			continue
		var row: Dictionary = raw
		var kind := StringName(row.get("kind", &""))
		if kind == &"crystal":
			crystal_hp = float(row.get("hp", crystal_hp))
			crystal_max = float(row.get("max_hp", crystal_max))
		elif kind == &"tower":
			tower_hp = float(row.get("hp", tower_hp))
			tower_max = float(row.get("max_hp", tower_max))
			tower_alive = bool(row.get("alive", tower_hp > 0.0))
	return {
		"crystal_hp": crystal_hp,
		"crystal_max": crystal_max,
		"crystal_alive": crystal_hp > 0.0,
		"tower_hp": tower_hp,
		"tower_max": tower_max,
		"tower_alive": tower_alive,
	}


func _hud_hero() -> Dictionary:
	var state: Dictionary = _sim_hero_state()
	var hp := float(state.get("hp", VIEW_MAP.HERO_HP))
	var max_hp := float(state.get("max_hp", VIEW_MAP.HERO_HP))
	if not _hero_entity.is_empty():
		hp = float(_hero_entity.get("hp", hp))
		max_hp = float(_hero_entity.get("max_hp", max_hp))
	return {
		"hp": hp,
		"max_hp": max_hp,
		"alive": not _hero_dead,
		"respawn_ms": _hero_respawn_ms,
	}


# ----------------------------------------------------------------- skills --

## Requests an active skill from the view. The sim settles the effect on its
## next fixed tick; the view only rings the audio and lets _sync_skill_fx play FX.
func _cast_skill(slot: int) -> void:
	if _leaving or _outcome != &"" or _hero_dead or not _hero_controllable:
		return
	if sim == null or not sim.has_method("command_skill"):
		_toast_message("技能核心未就绪")
		return
	sim.command_skill(slot)
	_audio_event(&"on_attack", [true])


func _sim_skill_state() -> Array:
	var value: Variant = _sim_call(&"skill_state")
	return value if value is Array else []


## Plays the cast FX once when a new skill actually lands (skill_cast counter).
func _sync_skill_fx() -> void:
	if _hero_entity.is_empty() or hero == null:
		return
	var cast := int(_hero_entity.get("skill_cast", 0))
	if cast == _last_skill_cast:
		return
	_last_skill_cast = cast
	var at: Vector3 = hero.global_position + Vector3(0.0, 1.0, 0.0)
	_impact_pool.spawn(at, 1.4)
	camera.add_shake(0.18)
	if _hero_entity.get("skill_t", 0.0) != null:
		_toast_message("余烬冲击" if cast == 1 else "铁壁格挡")


# ------------------------------------------------------------------ pause --

## Reuse the campaign PauseMenu as the arena pause board (Continue / Rematch /
## Settings / Leave). RenderSpike opens it on Esc; the menu owns Esc-to-resume.
func _build_pause_menu() -> void:
	_pause_menu = PAUSE_MENU_SCRIPT.new()
	_pause_menu.name = "ArenaPauseMenu"
	add_child(_pause_menu)
	_pause_menu.layer = 30


func _open_pause() -> void:
	if _pause_menu == null or _leaving:
		return
	if _pause_menu.is_open():
		return
	_audio_event(&"on_pause", [true])
	_touch_index = -1
	_touch_goal = Vector3.ZERO
	_clear_pad_input()
	_pause_menu.open()
	if _pause_menu.is_open():
		_overlay.visible = false
		_pause_was_open = true


## Detect the pause board closing while the tree was paused, then restore the
## arena overlay. Also mirrors pause audio state.
func _sync_pause_visibility() -> void:
	if _pause_menu == null or not is_instance_valid(_pause_menu):
		return
	var open := _pause_menu.is_open()
	if open == _pause_was_open:
		return
	_pause_was_open = open
	_overlay.visible = not open
	if _hud != null:
		_hud.root.visible = not open
	_audio_event(&"on_pause", [open])


# ------------------------------------------------------------------- audio --

func _boot_audio() -> void:
	if _audio_script == null and ResourceLoader.exists(AUDIO_PATH):
		_audio_script = load(AUDIO_PATH) as GDScript
		if _audio_script != null:
			_audio_object = _audio_script.new()
	_audio_event(&"play_theme")
	_audio_event(&"on_match_start")


## Calls one optional MobaAudio hook. Returns false when the bridge is missing
## (M4 owns that file; M5 must stay runnable without it).
func _audio_event(method: StringName, args: Array = []) -> bool:
	if _audio_object == null:
		return false
	if not _audio_object.has_method(method):
		return false
	_audio_object.callv(method, args)
	return true


func audio_available() -> bool:
	return _audio_object != null


# ------------------------------------------------------------------- touch --

## Dedicated arena touch pad: drag still moves, but attack / skills / pause are
## their own 56-68 px buttons instead of a double-tap guess.
func _build_touch_pad() -> void:
	_touch_root = Control.new()
	_touch_root.name = "ArenaTouch"
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_touch_root)
	_touch_attack = _make_touch_button("斩", TOUCH_BTN_LG, _on_touch_attack)
	_touch_attack.name = "TouchAttack"
	_touch_root.add_child(_touch_attack)
	_touch_skill_1 = _make_touch_button("技1", TOUCH_BTN, _on_touch_skill_1)
	_touch_skill_1.name = "TouchSkill1"
	_touch_root.add_child(_touch_skill_1)
	_touch_skill_2 = _make_touch_button("技2", TOUCH_BTN, _on_touch_skill_2)
	_touch_skill_2.name = "TouchSkill2"
	_touch_root.add_child(_touch_skill_2)
	_touch_pause = _make_touch_button("Ⅱ", TOUCH_BTN, _open_pause)
	_touch_pause.name = "TouchPause"
	_touch_root.add_child(_touch_pause)
	_touch_root.visible = TouchInput.wants_overlay()


func _make_touch_button(caption: String, size: float, on_tap: Callable) -> Control:
	var wrap := Panel.new()
	wrap.custom_minimum_size = Vector2(size, size)
	wrap.size = Vector2(size, size)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.theme = TouchControls.key_theme()
	wrap.theme_type_variation = &"TouchKey"
	wrap.focus_mode = Control.FOCUS_NONE
	var label := Label.new()
	label.text = caption
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(label)
	wrap.gui_input.connect(func(event: InputEvent) -> void:
		var pressed := false
		if event is InputEventScreenTouch:
			pressed = (event as InputEventScreenTouch).pressed
		elif event is InputEventMouseButton:
			if TouchInput.has_touchscreen():
				return
			var mouse := event as InputEventMouseButton
			pressed = mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
		else:
			return
		if pressed:
			wrap.accept_event()
			on_tap.call())
	return wrap


func _sync_touch_visibility() -> void:
	if _touch_root == null:
		return
	var want := TouchInput.wants_overlay() and not _leaving
	if _touch_root.visible != want:
		_touch_root.visible = want


func _on_touch_attack() -> void:
	_attack_command()


func _on_touch_skill_1() -> void:
	_cast_skill(SKILL_EMBER_BURST)


func _on_touch_skill_2() -> void:
	_cast_skill(SKILL_HOLLOW_GUARD)


func _on_rematch_requested() -> void:
	if _leaving:
		return
	_audio_event(&"on_ui_click")
	restart_match()


func _on_title_requested() -> void:
	if _leaving:
		return
	_audio_event(&"on_ui_click")
	_return_to_title()


# ---------------------------------------------------------------- overlay --

func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "Overlay"
	_overlay.layer = 20
	add_child(_overlay)
	_mode_label = _make_label(Vector2(18.0, 16.0))
	_mode_label.name = "ModeName"
	_mode_label.text = MODE_NAME
	_mode_label.add_theme_font_size_override("font_size", 20)
	_overlay.add_child(_mode_label)
	_player_hint = _make_label(Vector2(18.0, 640.0))
	_player_hint.name = "PlayerHint"
	_player_hint.add_theme_font_size_override("font_size", 14)
	_player_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.add_child(_player_hint)
	_return_button = Button.new()
	_return_button.name = "ReturnToTitle"
	_return_button.text = "返回标题"
	_return_button.size = Vector2(140.0, 42.0)
	_return_button.add_theme_font_size_override("font_size", 16)
	_return_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_return_button.pressed.connect(_return_to_title)
	_return_button.resized.connect(_layout_overlay)
	_overlay.add_child(_return_button)
	_info = _make_label(Vector2(18.0, 214.0))
	_info.name = "RenderStats"
	_overlay.add_child(_info)
	_help = _make_label(Vector2(18.0, 470.0))
	_help.name = "DebugHelp"
	_help.text = HELP_TEXT
	_overlay.add_child(_help)
	_hud = HUD.new()
	_hud.name = "MobHud"
	add_child(_hud)
	_hud.build(_overlay)
	_hud.rematch_requested.connect(_on_rematch_requested)
	_hud.title_requested.connect(_on_title_requested)
	stage.layout_changed.connect(_layout_overlay)
	_layout_overlay()
	_refresh_player_hint()


func _layout_overlay() -> void:
	_overlay.transform = stage.overlay_transform()
	var win := get_tree().root
	var width := float(maxi(win.size.x, 1)) * 720.0 / float(maxi(win.size.y, 1))
	_return_button.position = Vector2(maxf(18.0, width - _return_button.size.x - 18.0), 14.0)
	_player_hint.size = Vector2(maxf(width - 36.0, 1.0), 70.0)
	if _hud != null:
		_hud.layout(maxf(width, 320.0))
	_layout_touch_pad(width)


func _layout_touch_pad(width: float) -> void:
	if _touch_root == null:
		return
	var right := TOUCH_EDGE
	var bottom := 720.0 - TOUCH_EDGE
	_touch_attack.position = Vector2(width - right - TOUCH_BTN_LG, bottom - TOUCH_BTN_LG)
	_touch_attack.size = Vector2(TOUCH_BTN_LG, TOUCH_BTN_LG)
	_touch_skill_2.position = Vector2(width - right - TOUCH_BTN_LG - 10.0 - TOUCH_BTN,
			bottom - TOUCH_BTN)
	_touch_skill_2.size = Vector2(TOUCH_BTN, TOUCH_BTN)
	_touch_skill_1.position = Vector2(width - right - TOUCH_BTN_LG - 10.0 - TOUCH_BTN,
			bottom - TOUCH_BTN_LG)
	_touch_skill_1.size = Vector2(TOUCH_BTN, TOUCH_BTN)
	_touch_pause.position = Vector2(width - right - TOUCH_BTN, 68.0)
	_touch_pause.size = Vector2(TOUCH_BTN, TOUCH_BTN)


func _refresh_player_hint() -> void:
	var text := "移动：%s / %s（W/S 微调）   攻击：%s   Q 技能1   R 技能2   Esc 暂停\n触屏：拖拽移动 + 右下按键   滚轮 / ± 缩放" % [
		KeyLabels.label(&"move_left"), KeyLabels.label(&"move_right"), KeyLabels.label(&"attack")]
	if _player_hint.text != text:
		_player_hint.text = text


func _set_debug(on: bool) -> void:
	_debug = on
	_info.visible = on
	_help.visible = on
	_info_timer = 0.0


func _make_label(at: Vector2) -> Label:
	var label := Label.new()
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	return label


func _update_info(delta: float) -> void:
	if not _debug:
		return
	_frame_time_sum += delta
	_frame_count += 1
	_toast_timer = maxf(0.0, _toast_timer - delta)
	_info_timer -= delta
	if _info_timer > 0.0:
		return
	_info_timer = 0.25
	var frame_ms := 1000.0 * _frame_time_sum / float(maxi(_frame_count, 1))
	_frame_time_sum = 0.0
	_frame_count = 0
	var info := stage.render_info()
	var lines := PackedStringArray()
	var draws := "绘制 %d" % info["draws"]
	# GL Compatibility does not count shadow-pass draws; omit the field there.
	if int(info["shadow_draws"]) > 0:
		draws += " (+阴影 %d)" % info["shadow_draws"]
	lines.append("FPS %d   帧 %.1f ms   %s   物体 %d   三角形 %.1fk" % [
		Engine.get_frames_per_second(), frame_ms, draws, info["objects"], float(info["primitives"]) / 1000.0,
	])
	lines.append("内部 %d×%d ×%d   %s   视野 %.0f m   每纹素 %.3f m   单位 %d" % [
		stage.internal_size.x, stage.internal_size.y, stage.pixel_scale,
		"铺满" if stage.fill_screen else "16:9", camera.view_height, camera.texel_world(),
		1 + _unit_pool.active_count(),
	])
	lines.append("吸附 %s   亚像素 %s   描边 %s   抖动 %.2f   调色板 %s   12帧 %s   阴影 %s   自动平移 %s" % [
		_on(_snap), _on(stage.subpixel_enabled), OUTLINE_MODES[_outline_mode], DITHER_STEPS[_dither_index],
		_on(_palette), _on(_stepped), _on(_shadows), _on(_autopan),
	])
	lines.append("模拟 tick %d  时间 %.1fs  实体 %d  波次 %d  种子 %d  结果 %s" % [
		_sim_tick_count(), float(_sim_time_ms()) / 1000.0, _sim_entities().size(),
		_sim_wave_index(), _match_seed, String(_outcome) if not String(_outcome).is_empty() else "-",
	])
	if _toast_timer > 0.0:
		lines.append(_toast)
	_info.text = "\n".join(lines)


func _toast_message(text: String) -> void:
	_toast = text
	_toast_timer = 3.0
	_info_timer = 0.0


# ---------------------------------------------------------------- capture --

func _capture() -> void:
	# The P key keeps the default user:// folder; automated acceptance runs pass
	# --shot-dir so the timestamped frame lands in the requested folder.
	var dir := SHOT_DIR
	if not _shot_peek_dir.is_empty():
		dir = _shot_peek_dir
		if dir.begins_with("res://") or dir.begins_with("user://"):
			dir = ProjectSettings.globalize_path(dir)
	var paths := stage.capture(dir)
	_toast_message("截图: %s" % ", ".join(paths))
	print("MOBA3D_CAPTURE ", ", ".join(paths))


func _quit_if_done() -> void:
	if _quit_after_shot and _auto_shots.is_empty():
		get_tree().quit()


## Tagged capture used by --auto-shots: the low-res 3D frame and the final
## window frame (HUD included) land in the peek folder with stable names.
func _capture_tagged(tag: String) -> void:
	var target_dir := _shot_peek_dir
	if target_dir.is_empty():
		target_dir = ProjectSettings.globalize_path("res://screenshots/peek/moba3d")
	DirAccess.make_dir_recursive_absolute(target_dir)
	var paths := stage.capture(SHOT_DIR.path_join("tagged"))
	for path in paths:
		var file := path.get_file()
		var suffix := "lowres" if file.contains("_lowres") else "window"
		var destination := target_dir.path_join("moba3d_%s_%s.png" % [tag, suffix])
		var error := DirAccess.copy_absolute(path, destination)
		if error == OK:
			print("MOBA3D_SHOT ", destination)
			DirAccess.remove_absolute(path)
		else:
			printerr("MOBA3D_SHOT_FAILED ", destination, " err=", error)
	_toast_message("截图 %s" % tag)


func _sim_seconds() -> float:
	if sim != null and _sim_time_ms() >= 0:
		return float(_sim_time_ms()) / 1000.0
	return _clock


func _handle_auto_shots() -> void:
	# First tagged capture: let the window upload its shaders before reading the
	# frame back, otherwise the opening screenshot can be an empty frame.
	if _clock < 0.9:
		return
	if _quit_after_sim >= 0.0 and sim != null and _sim_seconds() >= _quit_after_sim:
		_auto_log()
		print("ArenaSpike: quit after ", _quit_after_sim, "s of simulation")
		get_tree().quit()
		return
	if not _pending_shot.is_empty():
		# Let two more frames render after the state change (HUD banner, toppled
		# tower) before reading the frame back, or the shot captures the state
		# from before the change.
		_pending_shot_delay -= 1
		if _pending_shot_delay > 0:
			return
		var pending_tag := String(_pending_shot.get("tag", "shot"))
		_pending_shot = {}
		_capture_tagged(pending_tag)
		if _auto_shots.is_empty():
			_quit_if_done()
		return
	if _auto_shots.is_empty():
		return
	var shot: Dictionary = _auto_shots[0]
	var at := float(shot.get("t", -1.0))
	var reached := (_outcome != &"" and at < 0.0) or (at >= 0.0 and _sim_seconds() >= at)
	if not reached:
		return
	_auto_shots.pop_front()
	_pending_shot = shot
	var shot_at := float(shot.get("t", -1.0))
	if shot_at < 0.0:
		# Final shot: let the crystal shatter animation and its destroy flash
		# finish (~1.2 s of simulation) before reading the frame back.
		_pending_shot_delay = maxi(6, int(ceil(72.0 / maxf(_speed_scale, 1.0))))
	else:
		_pending_shot_delay = 6


# ---------------------------------------------------------------- autopilot -

## Very small autopilot for unattended acceptance runs. It follows the exact
## line the sim's own rules test uses to win: push straight at the enemy crystal
## and only send command_attack(id) once inside the 2.2 m attack range (locking
## a target earlier would stop the knight out of reach), otherwise move.
func _auto_input(_delta: float) -> void:
	if sim == null or _outcome != &"" or _hero_dead or not _hero_controllable:
		return
	if _hero_entity.is_empty():
		return
	var team := int(_hero_entity.get("team", VIEW_MAP.TEAM_BLUE))
	var hero_lane := UNIT_POOL.lane_of(_hero_entity)
	var objective := _auto_objective(team)
	if objective.is_empty():
		return
	var objective_id := int(objective.get("id", -1))
	var objective_lane := UNIT_POOL.lane_of(objective)
	_auto_last_target = objective_id
	var gap := objective_lane.x - hero_lane.x
	if absf(gap) <= HERO_ATTACK_RANGE - 0.1:
		sim.command_attack(objective_id)
	else:
		sim.set_move(Vector2(signf(gap), clampf(-hero_lane.y, -1.0, 1.0)))


## Enemy crystal first: standing at its 2.2 m range keeps the hero outside the
## enemy tower's 6 m range (tower lane x is 16, crystal lane x is 26).
func _auto_objective(team: int) -> Dictionary:
	var enemy := VIEW_MAP.enemy_team(team)
	var tower: Dictionary = {}
	for raw in _sim_entities():
		if raw is not Dictionary:
			continue
		var entity: Dictionary = raw
		if int(entity.get("team", -1)) != enemy or not bool(entity.get("alive", false)):
			continue
		var kind := StringName(entity.get("kind", &""))
		if kind == &"crystal":
			return entity
		if kind == &"tower" and tower.is_empty():
			tower = entity
	return tower


# -------------------------------------------------------------------- args --

func _parse_args() -> void:
	_args.clear()
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_match_seed = int(_args.get("--seed", MATCH_SEED))
	_speed_scale = clampf(float(_args.get("--speed", "1")), 0.25, 64.0)
	_auto = _args.has("--auto")
	_quit_after_sim = float(_args.get("--quit-after-sim", "-1"))
	_shot_peek_dir = String(_args.get("--shot-dir", ""))
	_auto_shots.clear()
	if _args.has("--auto-shots"):
		for token in String(_args["--auto-shots"]).split(",", false):
			var parts := token.strip_edges().split(":", true, 1)
			var tag := parts[0].strip_edges()
			if tag.is_empty():
				continue
			var at := -1.0
			if parts.size() > 1:
				at = parts[1].to_float()
			_auto_shots.append({"tag": tag, "t": at})


## Applies the render/look arguments after the scene is built; returns whether
## the debug stress batch should spawn.
func _apply_args() -> bool:
	var stress := false
	for key: String in _args.keys():
		var value := String(_args[key])
		match key:
			"--debug":
				_debug = true
			"--autopan":
				_autopan = true
			"--demo":
				_demo = true
			"--stress":
				stress = true
			"--fit":
				stage.set_fill_screen(false)
			"--palette":
				_palette = true
			"--unsnapped":
				_snap = false
			"--no-shadows":
				_shadows = false
			"--outline":
				_outline_mode = clampi(value.to_int(), 0, OUTLINE_MODES.size() - 1)
			"--dither":
				_dither_index = clampi(value.to_int(), 0, DITHER_STEPS.size() - 1)
			"--height":
				stage.base_height = clampi(value.to_int(), 180, 1080)
				stage.relayout()
			"--zoom":
				camera.view_height = clampf(value.to_float(), 8.0, 24.0)
			"--window":
				var wh := value.split_floats("x")
				if wh.size() == 2:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
					DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
			"--at":
				var lane := value.split_floats(",")
				if lane.size() == 2:
					hero.global_position = SPIKE_MAP.lane_to_world(lane[0], lane[1])
					camera.focus = Vector3(hero.global_position.x, 0.0, hero.global_position.z)
			"--shot-after":
				_shot_timer = maxf(0.0, value.to_float())
			"--quit-after-shot":
				_quit_after_shot = true
	return stress


func _center_camera() -> void:
	if hero == null:
		return
	camera.focus = Vector3(hero.global_position.x, 0.0, hero.global_position.z)
	camera.apply_view()


# ------------------------------------------------------- sim access guards --

func _sim_call(method: StringName) -> Variant:
	if sim == null or not sim.has_method(method):
		return null
	return sim.call(method)


func _sim_entities() -> Array:
	var value: Variant = _sim_call(&"entities")
	return value if value is Array else []


func _sim_structures(team: int) -> Array:
	if sim == null or not sim.has_method("structures"):
		return []
	var value: Variant = sim.call("structures", team)
	return value if value is Array else []


func _sim_hero_id() -> int:
	var value: Variant = _sim_call(&"hero_id")
	return int(value) if value != null else -1


func _sim_hero_state() -> Dictionary:
	var value: Variant = _sim_call(&"hero_state")
	return value if value is Dictionary else {}


func _sim_outcome() -> StringName:
	var value: Variant = _sim_call(&"outcome")
	if value == null:
		return &""
	if value is StringName:
		return value
	return StringName(String(value))


func _sim_wave_index() -> int:
	var value: Variant = _sim_call(&"wave_index")
	return int(value) if value != null else 0


func _sim_next_wave_ms() -> int:
	var value: Variant = _sim_call(&"next_wave_ms")
	return int(value) if value != null else 0


## MobaSim publishes the absolute match time of the next wave; the HUD shows a
## countdown, so convert to time remaining here (one place only).
func _sim_next_wave_remaining_ms() -> int:
	if sim == null or not sim.has_method("next_wave_ms"):
		return 0
	return maxi(0, _sim_next_wave_ms() - _sim_time_ms())


func _sim_tick_count() -> int:
	var value: Variant = _sim_call(&"tick_count")
	return int(value) if value != null else 0


func _sim_time_ms() -> int:
	var value: Variant = _sim_call(&"time_ms")
	return int(value) if value != null else 0


func _respawn_ms(state: Dictionary) -> int:
	if state.has("respawn_remaining_ms"):
		return int(state["respawn_remaining_ms"])
	if state.has("respawn_ms"):
		return int(state["respawn_ms"])
	if state.has("respawn"):
		var value := float(state["respawn"])
		# Tolerate a seconds-based fallback: a respawn counter above 10 is ms.
		return int(round(value * 1000.0)) if value <= 10.0 else int(value)
	return 0


static func _on(value: bool) -> String:
	return "开" if value else "关"
