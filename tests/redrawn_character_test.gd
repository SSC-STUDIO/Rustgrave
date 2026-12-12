extends TestCase



func _check_canonical(names: Array[String]) -> void:
	for character in names:
		var source_dir := DirAccess.open("res://assets/hd/characters/" + character)
		ok(source_dir != null, "character folder exists: " + character)
		if source_dir == null:
			continue
		for action in source_dir.get_directories():
			var disk := DirAccess.get_files_at(source_dir.get_current_dir().path_join(action))
			var expected := Array(disk).filter(func(file: String) -> bool: return file.ends_with(".png")).size()
			var frames := CharFrames.anim(character, action)
			eq(frames.size(), expected, "no gap in %s/%s" % [character, action])
			ok(frames.size() >= 1, "frames exist for %s/%s" % [character, action])
			for frame in frames:
				ok(frame.get_meta("hd_active", false), "HD source required")
				var sp := DensityTextures.source_path(frame)
				ok(sp.begins_with("res://assets/characters/"),
						"frame uses canonical local art: %s/%s" % [character, action])


## The player keeps its logical character ID when the frames come from HD storage.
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
	_check_canonical(["original_nightmare", "flying_demon_px"])


## The hand-authored set must remain aligned and keep its action contract at
## all output densities. This guards future redraws against cropped feet and
## stale 4K companions, rather than prescribing the drawing implementation.
func test_local_knight_frames_are_grounded_and_companions_match() -> void:
	var expected := {"idle": 20, "run": 20, "jump": 6, "fall": 6,
			"dash": 4, "hurt": 4, "death": 20, "turn": 6,
			"attack1": 8, "attack2": 12, "attack_combo": 20}
	var grounded_actions := {}
	for action in expected:
		var frames := SkinCatalog.frames_for(SkinCatalog.DEFAULT_SKIN, StringName(action))
		eq(frames.size(), expected[action], "complete hand-drawn action: " + action)
		eq(Vector2i(frames[0].get_size()), Vector2i(120, 80), "canonical logical canvas")
		for i in frames.size():
			var hd_source := "res://assets/hd/characters/player_ember_knight/%s/%s_%d.png" % [action, action, i]
			var detailed := Image.load_from_file(ProjectSettings.globalize_path(hd_source))
			ok(detailed != null, "HD frame exists: %s/%d" % [action, i])
			if detailed == null:
				continue
			eq(detailed.get_size(), Vector2i(120, 80) * 12, "HD 12x canvas")
			eq(frames[i].get_image().get_size(), detailed.get_size(), "HD frame is the active texel source (physical size)")
			if action in ["idle", "run", "hurt", "turn"]:
				# Contact is action-level: at least one frame plants a foot near the canvas floor
				# (gait frames legitimately lift both feet for a few rows).
				var planted := false
				for y in range(maxi(0, detailed.get_height() - 12), detailed.get_height()):
					for x in detailed.get_width():
						if detailed.get_pixel(x, y).a > 0.0:
							planted = true
							break
					if planted:
						break
				if planted:
					grounded_actions[action] = true

	for action in ["idle", "run", "hurt", "turn"]:
		ok(grounded_actions.get(action, false), "%s has at least one planted frame" % action)
