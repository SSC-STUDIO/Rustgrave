extends VBoxContainer

signal back_requested
const Story := preload("res://scripts/data/campaign_story.gd")
const Route := preload("res://scripts/data/campaign_route.gd")
const Challenge := preload("res://scripts/levels/stages/route_ember.gd")
const AMBER := Color("#ffbf68")
const IVORY := Color("#efe3cc")
const DIM := Color("#a39e97")
const Side := Route.Side
var _passages: Array[Button] = []
var _zone := -1
var _entry: Label
var _stage: StageLevel
var _hero: Player
var _rooms: Array[Button] = []
var _slots: Array[Button] = []
var _summary: Label
var _location: Label
var _detail: Label
var _next: Button
var _pair: Label
var _pouch_index := 0
var _selected := 0
var _view: Control
var _preview_slot := -1
var _progress: Dictionary
var _zones: Array[Label] = []


func _text(parent: Control, text: String, color: Color, font_size: int = 18) -> Label:
	var label := UiKit.label(text, &"TinyStrongLabel")
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


func _button(parent: Control, title: String, width: int) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(width, 48)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 18)
	for state in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#201f20") if state == &"normal" else Color("#3a2b20")
		style.draw_center = state != &"focus"
		style.set_border_width_all(2 if state == &"focus" else 1)
		style.border_color = AMBER if state in [&"focus", &"hover", &"pressed"] else Color("#69513b")
		style.set_content_margin_all(4)
		b.add_theme_stylebox_override(state, style)

	b.add_theme_color_override("font_color", IVORY)
	b.add_theme_color_override("font_disabled_color", Color("#c2b5a4"))
	b.add_theme_color_override("font_focus_color", AMBER)
	b.add_theme_color_override("font_hover_color", AMBER)
	parent.add_child(b)
	return b


func _row(parent: Control, space := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", space)
	parent.add_child(row)
	return row


func build(view: Control) -> void:
	name = "CampaignMap"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override("separation", 10)
	var en := LocaleCatalog.is_english()
	var top := _row(self)
	_summary = _text(top, "", AMBER, 21)
	_button(top, "Back" if en else "返回", 100).pressed.connect(back_requested.emit)
	var middle := _row(self, 24)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	middle.add_child(left)
	for region in Route.SECTIONS:
		var row := _row(left, 12)
		var reverse := Route.section_index(region.from) % 2 == 1
		var zone := _text(row, Route.section(region.from), IVORY)
		zone.size_flags_horizontal = Control.SIZE_FILL
		zone.custom_minimum_size.x = 112
		_zones.append(zone)
		if reverse:
			var gap := Control.new()
			gap.custom_minimum_size.x = (6 - (region.to - region.from + 1)) * 86 - 12
			row.add_child(gap)
		for n in range(region.from, region.to + 1):
			var b := _button(row, "A%d" % n, 74)
			b.name = "A%d" % n
			b.item_rect_changed.connect(queue_redraw)
			b.pressed.connect(select.bind(n))
			b.focus_entered.connect(select.bind(n))
			_rooms.append(b)
			if reverse:
				row.move_child(b, 2)
	var branch := _row(left, 12)
	branch.visible = not TrialRun.active()
	_entry = _text(branch, "", AMBER, 16)
	_entry.custom_minimum_size.x = 112
	_entry.size_flags_horizontal = Control.SIZE_FILL
	for j in Side.LENGTH:
		var button := _button(branch, "", 74)
		button.pressed.connect(_inspect.bind(j))
		button.focus_entered.connect(_inspect.bind(j))
		_passages.append(button)
	resized.connect(queue_redraw)
	_location = _text(left, "", AMBER)
	_view = view
	_view.custom_minimum_size = Vector2(400, 112)
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_view)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 328
	right.add_theme_constant_override("separation", 10)
	middle.add_child(right)
	_detail = _text(right, "", IVORY, 17)
	_detail.custom_minimum_size.y = 130
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text(right, "SOCKETS" if en else "锈 核 配 置", AMBER)
	_next = _button(right, "", 304)
	_next.name = "CyclePouch"
	_next.pressed.connect(_cycle)
	for i in 2:
		var slot := _button(right, "", 304)
		slot.name = "Socket%d" % (i + 1)
		slot.pressed.connect(_insert.bind(i))
		slot.focus_entered.connect(_preview.bind(i))
		slot.mouse_entered.connect(_preview.bind(i))
		_slots.append(slot)
	_pair = _text(right, "", DIM, 17)
	_pair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pair.custom_minimum_size.y = 60


func show_route(stage: StageLevel, hero: Player, snapshot: Dictionary) -> void:
	_stage = stage
	_hero = hero
	_pouch_index = 0
	_progress = SaveData.campaign_snapshot()
	_zone = -1
	var visited: PackedStringArray = _progress.visited
	var rewards: PackedStringArray = _progress.rewards
	_summary.text = Route.progress_line(SaveData.flags, _progress.lit, rewards.size(), _progress.excursions)
	for i in _zones.size():
		_zones[i].text = Route.section(Route.SECTIONS[i].from) if visited.has("A%d" % Route.SECTIONS[i].from) or Route.section_index(Route.anchor(stage.current_room_id)) == i else "—  0%d" % (i + 1)
	for i in _rooms.size():
		var b := _rooms[i]
		var id := "A%d" % (i + 1)
		var here := id == stage.current_room_id
		var known := here or visited.has(id)
		var marked := SaveData.has_flag("a%d_boss_dead" % (i + 1)) or rewards.has(id)
		var suffix := " +" if Challenge.ROUTES.has(id) else (" !" if Route.BOSSES.has(i + 1) else "")
		b.text = id + (" *" if marked else suffix) if known else "·"
		var lit := Route.NEST_ROOMS.find(i + 1)
		if known and lit >= 0:
			b.text += "●" if _progress.lamps[lit] else "○"
		b.add_theme_color_override("font_color", AMBER if here or marked else (IVORY if known else DIM))
		var style := b.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Color("#52361e") if here else (Color("#201f20") if known else Color("#15151855"))
		style.border_color = AMBER if here else (Color("#755d43") if known else Color("#484343"))
	queue_redraw()
	_location.text = "%s   ·   %s" % [stage.current_room_id, Route.section(Route.anchor(stage.current_room_id))]
	var local := snapshot.duplicate()
	var surfaces: Array[Rect2] = []
	for rect: Rect2 in snapshot.platforms:
		if rect.size.y <= 96 and rect.position.y > 0:
			surfaces.append(rect)
	if not surfaces.is_empty():
		local.platforms = surfaces
	var reward := stage.get_node_or_null("Props/RouteEmber") as Node2D
	if reward != null:
		local.challenge = reward.global_position
	_view.setup(local)
	_view.running = true
	_refresh_cores()
	select(Route.anchor(stage.current_room_id))
	var side := Side.number(stage.current_room_id)
	if side:
		var index := (side - 1) % Side.LENGTH
		_inspect(index)
		_passages[index].grab_focus()
	else:
		_rooms[_selected - 1].grab_focus()


func _side_row(zone: int) -> void:
	if _zone == zone:
		return
	_zone = zone
	var first := Side.first(zone)
	var home := Side.home(first)
	_entry.text = ("From " if LocaleCatalog.is_english() else "岔路 · ") + home
	for i in Side.LENGTH:
		var id := "B%d" % (first + i)
		var here := id == _stage.current_room_id
		var known: bool = here or _progress.visited.has(id)
		var b := _passages[i]
		b.name = id
		b.text = id if known or (i == 0 and _progress.visited.has(home)) else "·"
		if SaveData.campaign_rooms("excursions").has(id):
			b.text += " *"
		b.add_theme_color_override("font_color", AMBER if here else (IVORY if known else DIM))
		var style := b.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Color("#52361e") if here else Color("#152226")
		style.border_color = AMBER if here else Color("#456168")


func _inspect(index: int) -> void:
	if _zone < 0:
		return
	var n := Side.first(_zone) + index
	var id := "B%d" % n
	_selected = 25 + n
	var en := LocaleCatalog.is_english()
	var home := Side.home(n)
	var here := id == _stage.current_room_id
	var known: bool = here or _progress.visited.has(id)
	var title := Side.label(n) if known else ("Unexplored" if en else "尚未探索")
	var lines := PackedStringArray(["%s · %s" % [id, title]])
	if here:
		lines.append("Current room" if en else "当前位置")
	lines.append(("Entrance & return · " if en else "入口与回程 · ") + home)
	if known and n in Side.ARENAS:
		lines.append("Wave arena" if en else "波次战区")
	var end := "B%d" % (Side.first(_zone) + Side.LENGTH - 1)
	var claimed := SaveData.campaign_rooms("excursions").has(end)
	var status := ("Claimed" if en else "已领取") if claimed else "+%d XP" % Side.XP[_zone]
	lines.append(("Exit %s · " if en else "走出 %s · ") % end + status)
	_detail.text = "\n".join(lines)


func _draw() -> void:
	if not is_instance_valid(_stage):
		return
	for i in range(1, _rooms.size()):
		var prev := _rooms[i - 1]
		var next := _rooms[i]
		var a := prev.global_position - global_position + prev.size * 0.5
		var b := next.global_position - global_position + next.size * 0.5
		var horizontal := is_equal_approx(a.y, b.y)
		var inset := Vector2(signf(b.x - a.x) * prev.size.x / 2, 0) if horizontal else Vector2(0, prev.size.y / 2)
		var color := Color("#a87c47") if _progress.visited.has(next.name) else Color("#806649")
		if horizontal or is_equal_approx(a.x, b.x):
			draw_line(a + inset, b - inset, color, 2.0)
		else:
			var mid := (a.y + b.y) / 2
			draw_polyline(PackedVector2Array([a + inset, Vector2(a.x, mid), Vector2(b.x, mid), b - inset]), color, 2.0)


func select(n: int) -> void:
	if not is_instance_valid(_stage):
		return
	_selected = clampi(n, 1, 25)
	_side_row(Route.section_index(_selected))
	var en := LocaleCatalog.is_english()
	var id := "A%d" % _selected
	if id != _stage.current_room_id and not _progress.visited.has(id):
		_detail.text = "Unexplored" if en else "尚未探索"
		return
	var lines := PackedStringArray(["%s  ·  %s" % [id, Route.section(_selected)]])
	if id == _stage.current_room_id:
		lines.append("Current room" if en else "当前位置")
	if _selected in Route.BOSS_ROOMS:
		var cleared := SaveData.has_flag("a%d_boss_dead" % _selected)
		var status := " · Defeated" if en else " · 已击败"
		lines.append(Route.boss(_selected) + (status if cleared else ""))
	elif _selected in Route.ARENA_ROOMS:
		lines.append("Wave arena" if en else "波次战区")
	if _selected in Route.NEST_ROOMS:
		var lit := Route.nests(SaveData.lit_nests)[Route.NEST_ROOMS.find(_selected)]
		lines.append(("Nest lit" if en else "余烬巢已点燃") if lit else ("Nest" if en else "余烬巢"))
	if Challenge.ROUTES.has(id):
		if _progress.rewards.has(id):
			lines.append(Story.relic(id))
			lines.append(Story.relic(id, true))
		else:
			lines.append(Challenge.description(id))
			lines.append("+30 XP")
	elif Story.MOTTO.has(_selected) and not en:
		lines.append(Story.MOTTO[_selected])
	if _selected in Side.HOSTS and not TrialRun.active():
		lines.append(("Side door · " if en else "岔路入口 · ") + "B%d" % Side.first(_zone))
	if lines.size() == 1:
		lines.append("Passage" if en else "通道")
	_detail.text = "\n".join(lines)


func _cycle() -> void:
	if not _hero.inventory.pouch.is_empty():
		_pouch_index = (_pouch_index + 1) % _hero.inventory.pouch.size()
		_refresh_cores()


func _preview(index: int) -> void:
	if not is_instance_valid(_hero) or _slots[index].disabled:
		return
	var inv := _hero.inventory
	if inv.pouch.is_empty():
		return
	var candidate: RustCore = inv.pouch[_pouch_index]
	var effect := inv.synergy(index, candidate)
	var en := LocaleCatalog.is_english()
	if effect.is_empty():
		effect = "No resonance" if en else "无共鸣"
	_pair.text = "%s → %s\n%s" % [_name_of(inv.socket_core(index)), _name_of(candidate), effect]
	if _preview_slot == index:
		_pair.text += "\nPress again to swap" if en else "\n再次按下确认替换"


func _insert(index: int) -> void:
	if _hero.inventory.socket_core(index) != null and _preview_slot != index:
		_preview_slot = index
		_preview(index)
		return
	if not SaveData.campaign_read_only() and _hero.inventory.insert_into_socket(index, _pouch_index):
		_pouch_index = 0
		_refresh_cores()


func _name_of(core: RustCore) -> String:
	if core == null:
		return "Empty" if LocaleCatalog.is_english() else "空槽"
	if LocaleCatalog.is_english():
		return {&"kiln_core": "Heat Forge", &"tether_core": "Tether", &"ember_core": "Double jump"}.get(core.id, core.display_name)
	return "%s · %s" % [core.display_name, AbilityIds.display_name(core.ability_id)]


func _refresh_cores() -> void:
	_preview_slot = -1
	var inv := _hero.inventory
	var en := LocaleCatalog.is_english()
	var empty := inv.pouch.is_empty()
	var source := _name_of(null if empty else inv.pouch[_pouch_index])
	_next.text = ("Pouch · " if en else "袋中 · ") + source + ("   >" if inv.pouch.size() > 1 else "")
	_next.disabled = inv.pouch.size() < 2
	for i in 2:
		_slots[i].text = "%d   %s" % [i + 1, _name_of(inv.socket_core(i))]
		_slots[i].disabled = empty or SaveData.campaign_read_only()
	_pair.text = inv.synergy()
	if _pair.text.is_empty():
		_pair.text = "Select a core, then a slot" if en else "点按袋中锈核切换，再选择要替换的槽位"
