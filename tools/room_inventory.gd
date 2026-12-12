extends Node

## Dump the real room inventory by loading each StageRoomBuilder script and
## asking it, rather than parsing GDScript with regexes.
##
## Must run with autoloads available, so it is launched as a scene rather than
## via --script (which skips autoload registration and fails to compile any
## script that touches Sfx / Fx / SaveData).
##
## Usage: godot --headless --path . res://scenes/tools/RoomInventory.tscn

func _ready() -> void:
	var ctx: GDScript = load("res://scripts/autoload/game_context.gd")
	var total := 0
	var rows: Array = []

	for id in ctx.LEVELS:
		var b = ctx.create_stage_layout(id)
		if b == null:
			print("LAYOUT FAIL ", id)
			continue
		var rooms: Array = b.room_ids()
		total += rooms.size()

		var widths := {}
		if "ROOM_WIDTHS" in b:
			widths = b.ROOM_WIDTHS

		print("%-16s theme=%-12s motes=%-8s rooms=%d" % [
			id, b.theme(), b.motes(), rooms.size()])
		for r in rooms:
			var w = widths.get(r, "?")
			rows.append({
				"node": id, "room": r, "width": w,
				"theme": b.theme(), "motes": b.motes(),
			})
			print("    %-16s w=%s" % [r, str(w)])
		# skin() is only overridden by some builders; report it when present.
		var extra := "default=%s boss=%s" % [b.default_room(), b.boss_room()]
		if b.has_method(&"skin"):
			extra += " skin=%s" % b.skin()
		if b.has_method(&"indoors"):
			extra += " indoors=%s" % b.indoors()
		print("    " + extra)
		b.free()

	print("")
	print("TOTAL ROOMS: ", total)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screenshots/ui"))
	var f := FileAccess.open("res://screenshots/ui/room_inventory.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rows, "\t"))
		f.close()
		print("wrote res://screenshots/ui/room_inventory.json")
	get_tree().quit(0)
