extends RefCounted
## Disposable title state shared by the screenshot tools.

const ACT_CLEARS := {"act1": 2, "act2": 4, "act3": 8, "act4": 13}
const ENDINGS := ["give", "keep", "snuff", "true_break"]


static func prepare(variant: String, skin: String = "") -> bool:
	var key := "act2" if variant == "mid" else variant
	var ending := key if key in ENDINGS else ""
	if key != "cold" and not ACT_CLEARS.has(key) and ending == "":
		return false

	SaveData.delete_save()
	TitleWorld.forced_state = {}
	if key == "cold":
		return true

	var skin_id := String(SkinCatalog.DEFAULT_SKIN) if skin == "" else skin
	var flags: Array[String] = []
	if ending != "":
		for id in GameContext.LEVEL_ORDER:
			flags.append(StoryFlow.done_flag(id))
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SaveData.SAVE_VERSION)
	cfg.set_value("meta", "scene", GameContext.WORLD_PATH)
	cfg.set_value("meta", "ending", ending)
	cfg.set_value("player", "origin", "ember_vanguard")
	cfg.set_value("profile", "ember_rank", 4)
	cfg.set_value("profile", "skin_id", skin_id)
	cfg.set_value("story", "flags", flags)
	if ACT_CLEARS.has(key):
		var paths: Array[String] = []
		var rooms := TitleWorld.Route.NEST_ROOMS
		var lit: int = ACT_CLEARS[key]
		for i in lit:
			paths.append("gauntlet_A%d:Props/Nest" % rooms[i])
		cfg.set_value("lit_nests", "paths", paths)
		cfg.set_value("profile", "extras", {"saved_room": "A%d" % rooms[lit - 1]})
	if cfg.save(SaveData.save_path) != OK:
		return false

	if ACT_CLEARS.has(key):
		var state := TitleWorld.build_state(TitleWorld.peek_save())
		apply_journey_progress(state, ACT_CLEARS[key])
		TitleWorld.forced_state = state
	return true


## Preview retained title scenery across its full range of lanterns and acts.
static func apply_journey_progress(state: Dictionary, cleared: int) -> void:
	var lit := TitleWorld.lit_lantern_count(cleared)
	var done: Array[bool] = []
	for index in TitleWorld.LANTERN_COUNT:
		done.append(index < lit)
	state.merge({
		"act": TitleWorld.act_of_index(lit), "chapter_index": lit,
		"done": done, "cleared": lit, "lit": lit,
	}, true)
