extends TestCase

const Preview := preload("res://tools/title_preview.gd")

var _original_save_path: String


func setup() -> void:
	_original_save_path = SaveData.save_path
	SaveData.save_path = "user://test_title_preview.cfg"
	SaveData.delete_save()


func teardown() -> void:
	TitleWorld.forced_state = {}
	SaveData.delete_save()
	SaveData.save_path = _original_save_path


func test_title_variants_use_a_valid_campaign_file() -> void:
	for key in ["act1", "act2", "act3", "act4", "mid"]:
		ok(Preview.prepare(key, "skin_ash_runner"))
		var peek := TitleWorld.peek_save()
		eq(peek["scene"], GameContext.WORLD_PATH)
		eq(peek["ending"], "")
		var state := TitleWorld.state_from_save()
		var act := 2 if key == "mid" else int(key.trim_prefix("act"))
		eq(state["act"], act, "preview selects the requested act")
		eq(state["skin"], &"skin_ash_runner")
		ok(int(state["lit"]) > 0)
		eq(TitleWorld.lantern_mask(state).count(true), state.lit, "preview lights its advertised nests")
		eq(state.route.room, TitleWorld.Route.NEST_ROOMS[state.lit - 1])

	ok(Preview.prepare("keep"))
	var ending := TitleWorld.state_from_save()
	eq(ending["variant"], TitleWorld.VARIANT_KEEP)
	ok(TitleWorld.forced_state.is_empty())
	var before := FileAccess.get_file_as_bytes(SaveData.save_path)
	ok(not Preview.prepare("unknown"))
	eq(FileAccess.get_file_as_bytes(SaveData.save_path), before)

	ok(Preview.prepare("cold"))
	ok(not SaveData.has_save())
	eq(TitleWorld.state_from_save()["variant"], TitleWorld.VARIANT_COLD)
