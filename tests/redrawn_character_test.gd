extends TestCase

const CATALOG := preload("res://scripts/visuals/redrawn_texture_catalog.gd")


func _check_canonical(names: Array[String]) -> void:
	for character in names:
		var source_dir := DirAccess.open("res://assets/characters/" + character)
		ok(source_dir != null, "character folder exists: " + character)
		if source_dir == null:
			continue
		for action in source_dir.get_directories():
			var frames := CharFrames.anim(character, action)
			ok(frames.size() >= 1, "frames exist for %s/%s" % [character, action])
			for frame in frames:
				var sp := DensityTextures.source_path(frame)
				ok(sp.begins_with("res://assets/characters/"),
						"frame uses canonical local art: %s/%s" % [character, action])


## 唯一可玩角色：只用 assets/characters/player_ember_knight 的 canonical 动画，
## 不再要求每帧都有 4× redrawn 版本（旧的三套人物图已移除）。
func test_single_character_uses_canonical_art() -> void:
	var skin := SkinCatalog.DEFAULT_SKIN
	ok(SkinCatalog.has(skin), "the single playable skin exists")
	for action in [&"idle", &"run", &"attack1"]:
		var frames := SkinCatalog.frames_for(skin, action)
		ok(not frames.is_empty(), "%s has frames" % String(action))
		for frame in frames:
			ok(DensityTextures.source_path(frame).contains("player_ember_knight"),
					"frame comes from the canonical knight set")


func test_legacy_player_sets_are_not_mapped() -> void:
	for folder in ["player_fantasy_knight", "player_cemetery_hero", "player_gothic_hero"]:
		var path := "res://assets/characters/%s/idle/idle_0.png" % folder
		ok(not CATALOG.REPLACEMENTS.has(path), "legacy skin art is no longer overridden: " + path)


func test_undead_and_beast_animation_geometry() -> void:
	_check_canonical(["skeleton", "ghost"])


func test_boss_and_flying_animation_geometry() -> void:
	_check_canonical(["boss_nightmare"])
