class_name GameContext
extends RefCounted
## The authored level owns physics and save paths; presentation owns screen UI.

static var _drain_timer: SceneTreeTimer
static var audio_draining: bool:
	get: return _drain_timer != null

const PRESENTATION_PATH := "res://scenes/ui/GamePresentation.tscn"
## Starting world and fallback when a save names an unknown scene.
const WORLD_PATH := "res://scenes/levels/Gauntlet.tscn"

## The gauntlet is the active campaign; old scenes remain addressable for existing saves.
const LEVELS := {
	"gauntlet": WORLD_PATH,
	"stage01": "res://scenes/levels/Stage01_Graveyard.tscn",
	"branch01": "res://scenes/levels/Branch01_CorpsePit.tscn",
	"stage02": "res://scenes/levels/Stage02_Conduit.tscn",
	"branch02": "res://scenes/levels/Branch02_DiscardPit.tscn",
	"stage03": "res://scenes/levels/Stage03_Cathedral.tscn",
	"branch03": "res://scenes/levels/Branch03_Archive.tscn",
	"stage04": "res://scenes/levels/Stage04_Workshop.tscn",
	"stage04b": "res://scenes/levels/Stage04b_RainGraveyard.tscn",
	"stage05": "res://scenes/levels/Stage05_BellFoundry.tscn",
	"branch04": "res://scenes/levels/Branch04_BellSummit.tscn",
	"stage06": "res://scenes/levels/Stage06_Ramparts.tscn",
	"branch05": "res://scenes/levels/Branch05_CliffStable.tscn",
	"stage07": "res://scenes/levels/Stage07_ForgeGate.tscn",
	"stage08_true": "res://scenes/levels/Stage08_TrueCore.tscn",
}

const LEVEL_ORDER: Array[String] = ["gauntlet"]

static func scene_for(id: String) -> String:
	if LEVELS.has(id):
		return String(LEVELS[id])
	return ""


## Build an unparented layout for metadata queries. The caller owns its lifetime.
static func create_stage_layout(id: String) -> Node:
	var scene := load(LEVELS[id]) as PackedScene if LEVELS.has(id) else null
	if scene == null:
		return null
	var node := scene.instantiate()
	var layout: Node = node.call("create_layout") if node.has_method("create_layout") else null
	node.free()
	return layout

## The main-line stage after `id` in campaign progression, or "" for branch / final nodes.
static func next_level_id(id: String) -> String:
	var spec := NarrativeCatalog.node_spec(id)
	if not spec.is_empty() and String(spec.get("kind", "main")) == "main":
		for child_id in spec.get("children", []):
			var c_spec := NarrativeCatalog.node_spec(String(child_id))
			if String(c_spec.get("kind", "")) == "main":
				return String(child_id)
		return ""
	var i := LEVEL_ORDER.find(id)
	if i < 0 or i + 1 >= LEVEL_ORDER.size():
		return ""
	return LEVEL_ORDER[i + 1]


## Level the presentation shell instantiates next. route_scene() sets it.
static var pending_world_path: String = WORLD_PATH
static var _blocked_through_frame: int = -1


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func world_root(node: Node = null) -> Node:
	var cursor := node
	while cursor != null:
		if cursor.is_in_group("game_world"):
			return cursor
		cursor = cursor.get_parent()
	var scene_tree := tree()
	if scene_tree == null:
		return null
	var worlds := scene_tree.get_nodes_in_group("game_world")
	if worlds.size() == 1:
		return worlds[0]
	# Standalone unit fixtures have no presentation wrapper.
	return node.get_parent() if node != null else scene_tree.current_scene


static func world_scene_path(node: Node = null) -> String:
	var world := world_root(node)
	return world.scene_file_path if world != null and world.scene_file_path != "" else WORLD_PATH


static func is_world_scene(path: String) -> bool:
	return LEVELS.values().has(path)


static func level_id(path: String) -> String:
	for id in LEVELS:
		if LEVELS[id] == path:
			return id
	return ""


static func level_id_of(node: Node) -> String:
	var world := world_root(node)
	if world == null:
		return ""
	if world is StageLevel and (world as StageLevel).stage_id != "":
		return (world as StageLevel).stage_id
	if world.scene_file_path == "":
		return ""
	return level_id(world.scene_file_path)


static func world_effects(node: Node = null) -> Node:
	var world := world_root(node)
	if world == null:
		return null
	var effects := world.get_node_or_null("WorldEffects")
	if effects == null:
		effects = Node2D.new()
		effects.name = "WorldEffects"
		world.add_child(effects)
	return effects


static func ui_host(node: Node = null) -> Node:
	var scene_tree := tree()
	if scene_tree != null:
		var presentation := scene_tree.get_first_node_in_group("game_presentation")
		if presentation != null:
			return presentation.get_node("UiHost")
	return world_root(node)


static func suppress_gameplay_input() -> void:
	_blocked_through_frame = Engine.get_physics_frames() + 1


static func gameplay_input_enabled() -> bool:
	var scene_tree := tree()
	return scene_tree != null and not scene_tree.paused \
			and not Director.is_input_locked() and not Director.choice_hold \
			and Engine.get_physics_frames() > _blocked_through_frame


## Authored levels always load inside the presentation shell (640×360 world
## viewport). Remember which level so GamePresentation can instantiate it.
static func route_scene(path: String) -> String:
	if is_world_scene(path):
		pending_world_path = path
		return PRESENTATION_PATH
	return path


## Call only at final application shutdown. The audio thread still owns the
## last mixed playback after stop(), even after the player leaves the tree.
static func drain_audio(tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if audio_draining:
		# A close request can overlap the last frame of the title exit.
		if _drain_timer.time_left > 0:
			await _drain_timer.timeout
		return
	Music.set_process(false)
	Sfx.set_process(false)
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for player in tree.root.find_children("*", kind, true, false):
			player.stop()
			player.stream = null
	# Give the mixer several buffers, even with VSync off or slow motion active.
	var seconds := clampf(4.0 * AudioServer.get_time_to_next_mix(), 0.10, 0.25)
	_drain_timer = tree.create_timer(seconds, true, false, true)
	await _drain_timer.timeout
