extends TestCase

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


func test_undead_and_beast_animation_geometry() -> void:
	_check_canonical(["skeleton", "ghost"])


func test_boss_and_flying_animation_geometry() -> void:
	_check_canonical(["boss_nightmare"])


## Guard the alignment and motion of the canonical set.
func test_local_knight_frames_keep_ground_contact() -> void:
	var expected := {"idle": 20, "run": 20, "jump": 6, "fall": 6,
			"dash": 4, "hurt": 2, "death": 20, "turn": 6,
			"attack1": 8, "attack2": 12, "attack_combo": 20}
	for action in expected:
		var frames := SkinCatalog.frames_for(SkinCatalog.DEFAULT_SKIN, StringName(action))
		eq(frames.size(), expected[action], "complete hand-drawn action: " + action)
		for i in frames.size():
			var image := DensityTextures.logical_image(frames[i])
			eq(image.get_size(), Vector2i(120, 80), "canonical canvas")
			if action in ["idle", "run", "hurt", "turn"]:
				var grounded := false
				for x in 120:
					if image.get_pixel(x, 79).a > 0.0:
						grounded = true
						break
				ok(grounded, "%s/%d has a planted ground contact" % [action, i])
