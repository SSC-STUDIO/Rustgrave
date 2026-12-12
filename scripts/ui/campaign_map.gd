extends VBoxContainer

signal back_requested
const Route := preload("res://scripts/data/campaign_route.gd")
const Challenge := preload("res://scripts/levels/stages/route_ember.gd")
const AMBER := Color("#ffbf68")
const IVORY := Color("#efe3cc")
const DIM := Color("#a39e97")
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
	b.custom_minimum_size = Vector2(width, 45)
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
		var row := _row(left)
		var zone := _text(row, Route.section(region.from), IVORY)
		zone.size_flags_horizontal = Control.SIZE_FILL
		zone.custom_minimum_size.x = 116
		for n in range(region.from, region.to + 1):
			var b := _button(row, "A%d" % n, 74)
			b.name = "A%d" % n
			b.pressed.connect(select.bind(n))
			b.focus_entered.connect(select.bind(n))
			_rooms.append(b)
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
	_detail = _text(right, "", IVORY, 20)
	_detail.custom_minimum_size.y = 118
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
		_slots.append(slot)
	_pair = _text(right, "", DIM, 17)
	_pair.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pair.custom_minimum_size.y = 60


func show_route(stage: StageLevel, hero: Player, snapshot: Dictionary) -> void:
	_stage = stage
	_hero = hero
	_pouch_index = 0
	var visited := SaveData.campaign_rooms("visited_rooms")
	var rewards := SaveData.campaign_rooms("route_rewards")
	var count := Route.nests(SaveData.lit_nests).count(true)
	_summary.text = Route.progress_line(SaveData.flags, count, rewards.size())
	for i in _rooms.size():
		var b := _rooms[i]
		var id := "A%d" % (i + 1)
		var here := id == stage.current_room_id
		var boss := Route.BOSSES.has(i + 1)
		var marked := SaveData.has_flag("a%d_boss_dead" % (i + 1)) or rewards.has(id)
		var suffix := " +" if Challenge.ROUTES.has(id) else (" !" if boss else "")
		b.text = ("> " + id) if here else id + (" *" if marked else suffix)
		b.add_theme_color_override("font_color", AMBER if here or marked else (IVORY if visited.has(id) else DIM))
	_location.text = "%s   ·   %s" % [stage.current_room_id, Route.section(Route.number(stage.current_room_id))]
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
	select(Route.number(stage.current_room_id))
	_rooms[_selected - 1].grab_focus()


func select(n: int) -> void:
	if not is_instance_valid(_stage):
		return
	_selected = clampi(n, 1, 25)
	var en := LocaleCatalog.is_english()
	var id := "A%d" % _selected
	var lines := PackedStringArray(["%s  ·  %s" % [id, Route.section(_selected)]])
	if id == _stage.current_room_id:
		lines.append("Current room" if en else "当前位置")
	elif not SaveData.campaign_rooms("visited_rooms").has(id):
		lines.append("Unvisited" if en else "尚未到达")
	if _selected in Route.BOSS_ROOMS:
		lines.append(Route.boss(_selected))
	elif _selected in Route.ARENA_ROOMS:
		lines.append("Wave arena" if en else "波次战区")
	if _selected in Route.NEST_ROOMS:
		var lit := Route.nests(SaveData.lit_nests)[Route.NEST_ROOMS.find(_selected)]
		lines.append(("Nest lit" if en else "余烬巢已点燃") if lit else ("Nest" if en else "余烬巢"))
	if Challenge.ROUTES.has(id):
		lines.append(Challenge.description(id))
		lines.append(("Claimed" if en else "奖励已领取") if SaveData.campaign_rooms("route_rewards").has(id) else "+30 XP")
	if lines.size() == 1:
		lines.append("Passage" if en else "通道")
	_detail.text = "\n".join(lines)


func _cycle() -> void:
	if not _hero.inventory.pouch.is_empty():
		_pouch_index = (_pouch_index + 1) % _hero.inventory.pouch.size()
		_refresh_cores()


func _insert(index: int) -> void:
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
