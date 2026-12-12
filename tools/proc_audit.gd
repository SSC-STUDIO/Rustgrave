extends Node
## 诊断用探针：列出场景里所有参与 _process / _physics_process 的节点，按脚本归组统计。
## 用于定位"每帧到底有多少节点在跑、分别是哪些脚本"。
##   godot --headless --path . res://scenes/tools/ProcAudit.tscn -- --level=gauntlet
##   godot --headless --path . res://scenes/tools/ProcAudit.tscn -- --level=title --variant=keep

const OUT := "user://proc_audit"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var options := _parse_options(OS.get_cmdline_user_args())
	if options.is_empty():
		_fail("invalid arguments; use --level, --variant or --room")
		return
	SaveData.save_path = OUT + ".cfg"
	Settings.save_path = OUT + "-settings.cfg"
	SaveData.delete_save()
	SaveData.flags = PackedStringArray(["opening_seen", "wake", "boss_intro"])
	Director.abort()
	if options["level"] == "title":
		TitleWorld.forced_state = TitleWorld.build_state({
			"has_save": true, "scene": GameContext.WORLD_PATH,
			"ending": options["variant"], "origin": "ember_vanguard", "rank": 4,
		})
		var title := preload("res://scenes/ui/TitleScreen.tscn").instantiate()
		add_child(title)
		title.skip_intro()
	else:
		GameContext.pending_world_path = GameContext.scene_for(options["level"])
		var shell := preload("res://scenes/ui/GamePresentation.tscn").instantiate()
		add_child(shell)
		if options["room"] != "":
			var stage := GameContext.world_root() as StageLevel
			if stage != null and options["room"] in stage.layout.room_ids():
				stage.load_room_immediate(options["room"])
	for _i in 30:
		await get_tree().process_frame
	Director.abort()
	var groups: Dictionary = {}
	var counts := {"processing": 0, "physics": 0}
	_audit(get_tree().root, groups, counts)
	var render_stats := {}
	_render_stats(get_tree().root, render_stats, "")
	_report(options["level"], groups, counts, render_stats)
	get_tree().quit(0)


func _parse_options(arguments: PackedStringArray) -> Dictionary:
	var options := {"level": "gauntlet", "variant": "cold", "room": ""}
	for argument in arguments:
		var parts := argument.split("=", true, 1)
		if parts.size() != 2:
			return {}
		match parts[0]:
			"--level", "--variant", "--room":
				options[parts[0].trim_prefix("--")] = parts[1]
			_:
				return {}
	if options["level"] != "title" and GameContext.scene_for(options["level"]) == "":
		return {}
	return options


func _audit(node: Node, groups: Dictionary, counts: Dictionary) -> void:
	var is_proc := node.is_processing()
	var is_phys := node.is_physics_processing()
	if is_proc or is_phys:
		var key := _script_label(node)
		if not groups.has(key):
			groups[key] = {"script": key, "count": 0, "process": 0, "physics": 0,
				"classes": {}, "examples": []}
		var entry: Dictionary = groups[key]
		entry["count"] += 1
		entry["process"] += int(is_proc)
		entry["physics"] += int(is_phys)
		var cls: String = node.get_class()
		entry["classes"][cls] = int(entry["classes"].get(cls, 0)) + 1
		if entry["examples"].size() < 24:
			entry["examples"].append(_path_of(node))
		counts["processing"] = int(counts["processing"]) + int(is_proc)
		counts["physics"] = int(counts["physics"]) + int(is_phys)
	for child in node.get_children():
		_audit(child, groups, counts)


func _render_stats(node: Node, stats: Dictionary, scope: String) -> void:
	## 统计 canvas item 构成、灯光与阴影、粒子发射器；scope 区分世界视口与其余部分。
	var next_scope := scope
	if node is SubViewport:
		next_scope = "world"
	elif scope == "" and node is CanvasLayer:
		next_scope = "ui"
	if node is CanvasItem:
		var cls: String = node.get_class()
		if not stats.has("items"):
			stats["items"] = {}
		if not stats["items"].has(next_scope):
			stats["items"][next_scope] = {}
		var bucket: Dictionary = stats["items"][next_scope]
		if not bucket.has(cls):
			bucket[cls] = {"total": 0, "visible": 0}
		bucket[cls]["total"] = int(bucket[cls]["total"]) + 1
		if node.is_visible_in_tree():
			bucket[cls]["visible"] = int(bucket[cls]["visible"]) + 1
	if node is Light2D:
		if not stats.has("lights"):
			stats["lights"] = []
		var light := node as Light2D
		stats["lights"].append({
			"scope": next_scope, "class": node.get_class(),
			"shadow": bool(light.shadow_enabled), "visible": node.is_visible_in_tree(),
			"path": _path_of(node),
		})
	if node is CPUParticles2D or node is GPUParticles2D:
		if not stats.has("particles"):
			stats["particles"] = {}
		var pcls: String = node.get_class()
		if not stats["particles"].has(pcls):
			stats["particles"][pcls] = {"total": 0, "emitting": 0}
		stats["particles"][pcls]["total"] = int(stats["particles"][pcls]["total"]) + 1
		if bool(node.get("emitting")):
			stats["particles"][pcls]["emitting"] = int(stats["particles"][pcls]["emitting"]) + 1
	for child in node.get_children():
		_render_stats(child, stats, next_scope)


func _script_label(node: Node) -> String:
	var script: Script = node.get_script()
	if script == null:
		return "<native:%s>" % node.get_class()
	var path := String(script.resource_path)
	if path == "":
		return "<inline-script:%s#%d>" % [script.get_class(), script.get_instance_id()]
	return path


func _path_of(node: Node) -> String:
	var parts: PackedStringArray = []
	var cursor: Node = node
	while cursor != null and cursor != get_tree().root:
		parts.insert(0, str(cursor.name))
		cursor = cursor.get_parent()
	return "/".join(parts)


func _report(level: String, groups: Dictionary, counts: Dictionary, render_stats: Dictionary) -> void:
	var rows: Array = groups.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["count"]) > int(b["count"])
	)
	var report := {"level": level, "processing_total": counts["processing"],
		"physics_total": counts["physics"], "groups": rows,
		"render": render_stats}
	var file := FileAccess.open(OUT + ".json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t") + "\n")
		file.close()
	print("PROCAUDIT %s processing=%d physics=%d groups=%d" % [
		level, counts["processing"], counts["physics"], rows.size()])
	for row in rows:
		var classes: Array = []
		for cls in row["classes"]:
			classes.append("%s×%d" % [cls, row["classes"][cls]])
		print("  %-62s n=%-3d p=%-3d ph=%-2d %s" % [
			row["script"], row["count"], row["process"], row["physics"],
			", ".join(classes)])
		if str(row["script"]).begins_with("<"):
			for example in row["examples"]:
				print("      %s" % example)
	_print_render(render_stats)


func _print_render(stats: Dictionary) -> void:
	if not stats.has("items"):
		return
	print("  -- canvas items --")
	var scopes: Array = stats["items"].keys()
	scopes.sort()
	for scope in scopes:
		var bucket: Dictionary = stats["items"][scope]
		var parts: Array = []
		var classes: Array = bucket.keys()
		classes.sort_custom(func(a: String, b: String) -> bool:
			return int(bucket[a]["total"]) > int(bucket[b]["total"])
		)
		for cls in classes:
			parts.append("%s %d(vis %d)" % [cls, bucket[cls]["total"], bucket[cls]["visible"]])
		print("    [%s] %s" % [scope, ", ".join(parts)])
	if stats.has("lights"):
		var lights: Array = stats["lights"]
		var shadow_count := 0
		for light in lights:
			shadow_count += int(bool(light["shadow"]))
		print("  -- lights: %d total, %d shadow-enabled --" % [lights.size(), shadow_count])
		for light in lights:
			print("    %s %s shadow=%s vis=%s %s" % [
				light["scope"], light["class"], light["shadow"], light["visible"], light["path"]])
	if stats.has("particles"):
		for pcls in stats["particles"]:
			var entry: Dictionary = stats["particles"][pcls]
			print("  -- particles: %s total=%d emitting=%d" % [pcls, entry["total"], entry["emitting"]])


func _fail(message: String) -> void:
	printerr("ProcAudit: ", message)
	get_tree().quit(1)