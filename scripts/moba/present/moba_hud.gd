extends Node
## Match HUD for the sim-driven 3D arena.
##
## 结算页有两颗真按钮（重赛 / 返回标题），鼠标、触屏与手柄焦点都能用；
## 技能栏显示 Q/R 两个主动技能的冷却读数。
##
## The HUD never reads MobaSim directly. RenderSpike hands it one plain
## snapshot dictionary every frame, which keeps the display unit-testable with
## crafted values and keeps all formatting in one place:
##   {outcome, wave_index, next_wave_ms, blue{...}, red{...}, hero{...}}
## Node creation happens once in build(); apply() only moves rectangles and
## changes text, so no HUD node is ever created per frame.

const VIEW_MAP := preload("res://scripts/moba/present/moba_view_map.gd")

const TEXT_COLOR := Color("#f2e8da")
const MUTED_COLOR := Color("#c8c2b8")
const DEAD_COLOR := Color("#e8735a")
const BAR_BACK := Color(0.05, 0.03, 0.04, 0.92)
const BAR_BORDER := Color(0.02, 0.01, 0.015, 0.98)
const PLATE_COLOR := Color(0.06, 0.04, 0.05, 0.86)

## 结算页按钮：重赛 / 返回标题（RenderSpike 接这两个信号）。
signal rematch_requested
signal title_requested

const HERO_COLOR := Color("#ffc14a")
const BAR_HEIGHT := 16.0
const MIN_BAR_WIDTH := 200.0

## Bars are dictionaries: {holder, label, border, fill, ratio, text, height}.
var root: Control
var blue_crystal_bar: Dictionary = {}
var red_crystal_bar: Dictionary = {}
var blue_tower_bar: Dictionary = {}
var red_tower_bar: Dictionary = {}
var hero_bar: Dictionary = {}
var enemy_bar: Dictionary = {}
var enemy_push_label: Label
var wave_label: Label
var respawn_label: Label
var result_panel: Control
var result_label: Label
var result_hint: Label
var result_actions: Control
var rematch_button: Button
var title_button: Button
var skill_label: Label

var _last_wave := ""
var _last_respawn := ""
var _result_text := ""


func build(overlay: CanvasLayer) -> void:
	root = Control.new()
	root.name = "MobHud"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)
	blue_crystal_bar = _make_bar("BlueCrystal", _team_label(VIEW_MAP.TEAM_BLUE),
			_hud_color(VIEW_MAP.TEAM_BLUE), HORIZONTAL_ALIGNMENT_LEFT, VIEW_MAP.TEAM_BLUE)
	red_crystal_bar = _make_bar("RedCrystal", _team_label(VIEW_MAP.TEAM_RED),
			_hud_color(VIEW_MAP.TEAM_RED), HORIZONTAL_ALIGNMENT_RIGHT, VIEW_MAP.TEAM_RED)
	# The tower gates the crystal, so its health sits right under the same bar.
	blue_tower_bar = _make_bar("BlueTower",
			LocaleCatalog.translate("%s塔") % _team_label(VIEW_MAP.TEAM_BLUE),
			_hud_color(VIEW_MAP.TEAM_BLUE).darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT,
			VIEW_MAP.TEAM_BLUE, 9.0, 11)
	red_tower_bar = _make_bar("RedTower",
			LocaleCatalog.translate("%s塔") % _team_label(VIEW_MAP.TEAM_RED),
			_hud_color(VIEW_MAP.TEAM_RED).darkened(0.25), HORIZONTAL_ALIGNMENT_RIGHT,
			VIEW_MAP.TEAM_RED, 9.0, 11)
	hero_bar = _make_bar("HeroBar", LocaleCatalog.translate("余烬骑士"),
			HERO_COLOR, HORIZONTAL_ALIGNMENT_LEFT, -1)
	enemy_bar = _make_bar("EnemyHeroBar", LocaleCatalog.translate("锈誓骑士"),
			_hud_color(VIEW_MAP.TEAM_RED),
			HORIZONTAL_ALIGNMENT_RIGHT, VIEW_MAP.TEAM_RED)
	(enemy_bar["label"] as Label).add_theme_color_override("font_color",
			_hud_color(VIEW_MAP.TEAM_RED).lightened(0.4))
	enemy_bar["holder"].visible = false
	# Warning strip under the enemy hero bar: the red AI knight is pushing.
	enemy_push_label = _make_label(13)
	enemy_push_label.name = "EnemyPush"
	enemy_push_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_push_label.add_theme_color_override("font_color", _hud_color(VIEW_MAP.TEAM_RED).lightened(0.35))
	enemy_push_label.text = LocaleCatalog.translate("锈誓推进中")
	enemy_push_label.visible = false
	root.add_child(enemy_push_label)
	wave_label = _make_label(14)
	wave_label.name = "WaveClock"
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(wave_label)
	respawn_label = _make_label(15)
	respawn_label.name = "Respawn"
	respawn_label.add_theme_color_override("font_color", DEAD_COLOR)
	respawn_label.visible = false
	root.add_child(respawn_label)
	skill_label = _make_label(14)
	skill_label.name = "SkillCooldowns"
	skill_label.add_theme_color_override("font_color", HERO_COLOR)
	root.add_child(skill_label)
	_build_result()
	reset()


func _build_result() -> void:
	result_panel = Control.new()
	result_panel.name = "Result"
	result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_panel.visible = false
	root.add_child(result_panel)
	var border := ColorRect.new()
	border.name = "Border"
	border.color = BAR_BORDER
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_panel.add_child(border)
	var plate := ColorRect.new()
	plate.name = "Plate"
	plate.color = PLATE_COLOR
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_panel.add_child(plate)
	result_label = _make_label(30)
	result_label.name = "ResultText"
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_panel.add_child(result_label)
	result_hint = _make_label(14)
	result_hint.name = "ResultHint"
	result_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_hint.text = LocaleCatalog.translate("R 重开 · Esc 暂停")
	result_panel.add_child(result_hint)
	# 结算按钮：鼠标点、手指触、手柄焦点都能重赛/回标题（不再只有一行提示字）。
	result_actions = HBoxContainer.new()
	result_actions.name = "Actions"
	result_actions.add_theme_constant_override("separation", 16)
	result_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	result_panel.add_child(result_actions)
	rematch_button = _make_result_button("REMATCH", 1)
	rematch_button.name = "RematchButton"
	rematch_button.pressed.connect(func() -> void:
		UiKit.sfx(&"ui_select")
		rematch_requested.emit())
	result_actions.add_child(rematch_button)
	title_button = _make_result_button("TITLE", 2)
	title_button.name = "TitleButton"
	title_button.pressed.connect(func() -> void:
		UiKit.sfx(&"ui_back")
		title_requested.emit())
	result_actions.add_child(title_button)


## Places everything in the overlay's uniform units (the window is always
## `window.y` tall, so `width` is the current aspect-ratio dependent width).
func layout(width: float) -> void:
	if root == null:
		return
	root.size = Vector2(width, 720.0)
	var centre := width * 0.5
	var bar_width := clampf(width * 0.26, MIN_BAR_WIDTH, 400.0)
	var gap := 84.0
	_place_bar(blue_crystal_bar, Vector2(centre - gap - bar_width, 54.0), bar_width)
	_place_bar(red_crystal_bar, Vector2(centre + gap, 54.0), bar_width)
	_place_bar(blue_tower_bar, Vector2(centre - gap - bar_width, 88.0), bar_width)
	_place_bar(red_tower_bar, Vector2(centre + gap, 88.0), bar_width)
	wave_label.position = Vector2(centre - gap, 56.0)
	wave_label.size = Vector2(gap * 2.0, 44.0)
	var hero_width := clampf(width * 0.24, MIN_BAR_WIDTH, 320.0)
	_place_bar(hero_bar, Vector2(18.0, 566.0), hero_width)
	# Enemy hero bar tucks under the red tower bar, right-aligned with it.
	var enemy_width := clampf(bar_width * 0.7, 170.0, 280.0)
	_place_bar(enemy_bar, Vector2(centre + gap + bar_width - enemy_width, 124.0), enemy_width)
	enemy_push_label.position = Vector2(centre + gap + bar_width - enemy_width, 152.0)
	enemy_push_label.size = Vector2(enemy_width, 20.0)
	respawn_label.position = Vector2(18.0, 538.0)
	respawn_label.size = Vector2(hero_width + 160.0, 22.0)
	skill_label.position = Vector2(18.0, 602.0)
	skill_label.size = Vector2(maxf(width * 0.5, 320.0), 20.0)
	var result_width := minf(width - 96.0, 760.0)
	result_panel.position = Vector2(centre - result_width * 0.5, 262.0)
	result_panel.size = Vector2(result_width, 196.0)
	var plate: Control = result_panel.get_node("Plate")
	plate.position = Vector2(4.0, 4.0)
	plate.size = Vector2(result_width - 8.0, 188.0)
	var border: Control = result_panel.get_node("Border")
	border.position = Vector2.ZERO
	border.size = Vector2(result_width, 196.0)
	result_label.position = Vector2(0.0, 14.0)
	result_label.size = Vector2(result_width, 52.0)
	result_hint.position = Vector2(0.0, 62.0)
	result_hint.size = Vector2(result_width, 24.0)
	result_actions.position = Vector2(centre - result_width * 0.5 + result_width * 0.5 - 200.0, 96.0)
	result_actions.size = Vector2(400.0, 52.0)


## One snapshot of the match; see the class comment for the keys.
func apply(snapshot: Dictionary) -> void:
	if root == null:
		return
	_apply_side(blue_crystal_bar, blue_tower_bar, snapshot.get("blue", {}))
	_apply_side(red_crystal_bar, red_tower_bar, snapshot.get("red", {}))
	var wave := wave_text(
			int(snapshot.get("wave_index", 0)),
			int(snapshot.get("next_wave_ms", 0)),
			bool(snapshot.get("wave_active", false)))
	if wave != _last_wave:
		_last_wave = wave
		wave_label.text = wave
	var hero: Dictionary = snapshot.get("hero", {})
	_apply_hero(hero)
	_apply_enemy(snapshot.get("enemy_hero", {}))
	var outcome := StringName(snapshot.get("outcome", &""))
	var banner := result_text(outcome)
	if banner != _result_text:
		_result_text = banner
		result_label.text = banner
		if not banner.is_empty() and rematch_button != null:
			rematch_button.text = LocaleCatalog.translate("再 战")
			title_button.text = LocaleCatalog.translate("返回标题")
		result_panel.visible = not banner.is_empty()
	# Q/R 主动技能冷却读数。
	var skills: Array = snapshot.get("skills", [])
	var skill_bits := PackedStringArray()
	for raw in skills:
		if raw is Dictionary:
			var row: Dictionary = raw
			var key := "Q" if int(row.get("slot", 0)) == 0 else "R"
			var cd_ms := int(row.get("cooldown_ms", 0))
			skill_bits.append(key + (" " + LocaleCatalog.translate("就绪") if cd_ms <= 0
					else " " + clock_text(cd_ms)))
	if skill_label != null:
		var skill_text := " · ".join(skill_bits)
		if skill_label.text != skill_text:
			skill_label.text = skill_text


func reset() -> void:
	_last_wave = ""
	_last_respawn = ""
	_result_text = ""
	wave_label.text = LocaleCatalog.translate("等待模拟核心")
	respawn_label.visible = false
	respawn_label.text = ""
	result_panel.visible = false
	result_label.text = ""
	if skill_label != null:
		skill_label.text = ""
	var full := {
		"crystal_hp": VIEW_MAP.CRYSTAL_HP, "crystal_max": VIEW_MAP.CRYSTAL_HP,
		"tower_hp": VIEW_MAP.TOWER_HP, "tower_max": VIEW_MAP.TOWER_HP, "tower_alive": true,
	}
	_apply_side(blue_crystal_bar, blue_tower_bar, full)
	_apply_side(red_crystal_bar, red_tower_bar, full)
	_apply_hero({"hp": VIEW_MAP.HERO_HP, "max_hp": VIEW_MAP.HERO_HP, "alive": true, "respawn_ms": 0})
	_apply_enemy({})
	enemy_push_label.visible = false


func hero_ratio() -> float:
	return _bar_ratio(hero_bar)


# ------------------------------------------------------------ pure helpers --

static func hp_ratio(current: float, maximum: float) -> float:
	return clampf(current / maxf(maximum, 1.0), 0.0, 1.0)


## 阵营显示名（蓝方 / 锈誓）走本地化词表；英文为 Ash-Guard / Rust-Oath。
static func _team_label(team: int) -> String:
	return LocaleCatalog.translate(VIEW_MAP.team_name(team))


## Crystal health fractions, exposed for the tests and the render layer.
static func crystal_ratio(snapshot: Dictionary, team: int) -> float:
	var side: Dictionary = snapshot.get("blue", {}) if team == VIEW_MAP.TEAM_BLUE else snapshot.get("red", {})
	return hp_ratio(float(side.get("crystal_hp", 0.0)), float(side.get("crystal_max", VIEW_MAP.CRYSTAL_HP)))


## Tower health fraction (the tower gates the crystal, so it gets its own row).
static func tower_ratio(snapshot: Dictionary, team: int) -> float:
	var side: Dictionary = snapshot.get("blue", {}) if team == VIEW_MAP.TEAM_BLUE else snapshot.get("red", {})
	return hp_ratio(float(side.get("tower_hp", 0.0)), float(side.get("tower_max", VIEW_MAP.TOWER_HP)))


static func crystal_text(side: Dictionary, team: int) -> String:
	return LocaleCatalog.translate("%s水晶 %d / %d") % [
		_team_label(team),
		int(round(float(side.get("crystal_hp", 0.0)))),
		int(round(float(side.get("crystal_max", VIEW_MAP.CRYSTAL_HP)))),
	]


static func tower_text(side: Dictionary, team: int) -> String:
	if not bool(side.get("tower_alive", true)):
		return LocaleCatalog.translate("%s塔 已毁") % _team_label(team)
	return LocaleCatalog.translate("%s塔 %d / %d") % [
		_team_label(team),
		int(round(float(side.get("tower_hp", 0.0)))),
		int(round(float(side.get("tower_max", VIEW_MAP.TOWER_HP)))),
	]


static func hero_text(hero: Dictionary) -> String:
	return LocaleCatalog.translate("余烬骑士 %d / %d") % [
		int(round(float(hero.get("hp", 0.0)))),
		int(round(float(hero.get("max_hp", VIEW_MAP.HERO_HP)))),
	]


static func enemy_text(hero: Dictionary) -> String:
	return LocaleCatalog.translate("锈誓骑士 %d / %d") % [
		int(round(float(hero.get("hp", 0.0)))),
		int(round(float(hero.get("max_hp", VIEW_MAP.HERO_HP)))),
	]


static func respawn_text(hero: Dictionary) -> String:
	var seconds := float(hero.get("respawn_ms", 0.0)) / 1000.0
	if seconds <= 0.01:
		return LocaleCatalog.translate("余烬骑士阵亡 · 等待复活")
	return LocaleCatalog.translate("余烬骑士阵亡 · %s 后复活") % clock_text(seconds * 1000.0)


static func wave_text(wave_index: int, next_wave_ms: int, wave_active: bool = false) -> String:
	if wave_active:
		return LocaleCatalog.translate("第 %d 波 · 兵线交战中") % maxi(wave_index, 1)
	if wave_index <= 0:
		return LocaleCatalog.translate("首波 %s") % clock_text(next_wave_ms)
	return LocaleCatalog.translate("第 %d 波 · 下一波 %s") % [wave_index, clock_text(next_wave_ms)]


static func clock_text(ms: int) -> String:
	return "%.1fs" % maxf(float(ms) / 1000.0, 0.0)


## Original Rustgrave wording: 蓝方 is the blue side, 锈誓 the red side.
static func result_text(outcome: StringName) -> String:
	match String(outcome):
		"blue":
			return LocaleCatalog.translate("%s攻破%s水晶") % [
					_team_label(VIEW_MAP.TEAM_BLUE), _team_label(VIEW_MAP.TEAM_RED)]
		"red":
			return LocaleCatalog.translate("%s攻破%s水晶") % [
					_team_label(VIEW_MAP.TEAM_RED), _team_label(VIEW_MAP.TEAM_BLUE)]
	return ""


# ------------------------------------------------------------------ private --

func _apply_side(crystal: Dictionary, tower: Dictionary, side: Dictionary) -> void:
	if crystal.is_empty():
		return
	var crystal_hp := float(side.get("crystal_hp", VIEW_MAP.CRYSTAL_HP))
	var crystal_max := float(side.get("crystal_max", VIEW_MAP.CRYSTAL_HP))
	var team := int(crystal.get("team", 0))
	_set_bar(crystal, hp_ratio(crystal_hp, crystal_max))
	_set_label(crystal, crystal_text(side, team))
	if tower.is_empty():
		return
	var tower_hp := float(side.get("tower_hp", VIEW_MAP.TOWER_HP))
	var tower_max := float(side.get("tower_max", VIEW_MAP.TOWER_HP))
	_set_bar(tower, hp_ratio(tower_hp, tower_max))
	_set_label(tower, tower_text(side, team))


func _set_label(bar: Dictionary, label: String) -> void:
	if bar.get("text", "") == label:
		return
	bar["text"] = label
	(bar["label"] as Label).text = label


func _apply_hero(hero: Dictionary) -> void:
	if hero_bar.is_empty():
		return
	var alive := bool(hero.get("alive", true))
	_set_bar(hero_bar, hp_ratio(float(hero.get("hp", 0.0)), float(hero.get("max_hp", VIEW_MAP.HERO_HP))))
	var label := hero_text(hero)
	if hero_bar.get("text", "") != label:
		hero_bar["text"] = label
		(hero_bar["label"] as Label).text = label
	var respawn := "" if alive else respawn_text(hero)
	if respawn != _last_respawn:
		_last_respawn = respawn
		respawn_label.visible = not respawn.is_empty()
		respawn_label.text = respawn


## The red AI knight (multi-instance heroes): optional extra bar plus the
## "enemy is pushing" strip, only shown while an enemy hero is alive.
func _apply_enemy(enemy: Dictionary) -> void:
	if enemy_bar.is_empty():
		return
	var visible := bool(enemy.get("visible", false)) and not enemy.is_empty()
	(enemy_bar["holder"] as Control).visible = visible
	var pushing := visible and bool(enemy.get("pushing", false))
	enemy_push_label.visible = pushing
	if not visible:
		return
	var hp := float(enemy.get("hp", 0.0))
	var max_hp := float(enemy.get("max_hp", VIEW_MAP.HERO_HP))
	_set_bar(enemy_bar, hp_ratio(hp, max_hp))
	_set_label(enemy_bar, enemy_text({"hp": hp, "max_hp": max_hp}))


func _set_bar(bar: Dictionary, ratio: float) -> void:
	bar["ratio"] = ratio
	var fill: ColorRect = bar["fill"]
	var width := float(bar.get("width", MIN_BAR_WIDTH)) - 4.0
	var height := float(bar.get("height", BAR_HEIGHT))
	fill.size = Vector2(maxf(width * ratio, 0.0), height - 4.0)


func _bar_ratio(bar: Dictionary) -> float:
	return float(bar.get("ratio", 0.0))


func _make_bar(bar_name: String, title: String, color: Color, align: int, team: int,
		height: float = BAR_HEIGHT, font_size: int = 12) -> Dictionary:
	var holder := Control.new()
	holder.name = bar_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	var label := _make_label(font_size)
	label.name = "Title"
	label.horizontal_alignment = align
	label.text = title
	holder.add_child(label)
	var border := ColorRect.new()
	border.name = "Border"
	border.color = BAR_BORDER
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(border)
	var back := ColorRect.new()
	back.name = "Back"
	back.color = BAR_BACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	return {
		"holder": holder, "label": label, "border": border, "back": back, "fill": fill,
		"ratio": 1.0, "text": "", "width": 0.0, "team": team, "height": height,
	}


func _place_bar(bar: Dictionary, origin: Vector2, width: float) -> void:
	if bar.is_empty():
		return
	bar["width"] = width
	var height := float(bar.get("height", BAR_HEIGHT))
	var holder: Control = bar["holder"]
	holder.position = origin
	holder.size = Vector2(width, height + 18.0)
	(bar["label"] as Label).position = Vector2.ZERO
	(bar["label"] as Label).size = Vector2(width, 16.0)
	(bar["border"] as Control).position = Vector2(0.0, 17.0)
	(bar["border"] as Control).size = Vector2(width, height)
	(bar["back"] as Control).position = Vector2(2.0, 19.0)
	(bar["back"] as Control).size = Vector2(width - 4.0, height - 4.0)
	(bar["fill"] as Control).position = Vector2(2.0, 19.0)
	_set_bar(bar, float(bar.get("ratio", 1.0)))


func _make_result_button(text: String, _order: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(184.0, 48.0)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", HERO_COLOR)
	button.add_theme_color_override("font_hover_color", Color("#fff1cc"))
	button.add_theme_color_override("font_pressed_color", Color("#ffd88a"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.07, 0.05, 0.96)
	normal.border_color = Color("#6b4423")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(3)
	var hot := normal.duplicate() as StyleBoxFlat
	hot.bg_color = Color(0.18, 0.12, 0.07, 0.98)
	hot.border_color = HERO_COLOR
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hot)
	button.add_theme_stylebox_override("pressed", hot)
	button.add_theme_stylebox_override("focus", hot)
	return button


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.03, 0.92))
	label.add_theme_constant_override("outline_size", 5)
	return label


static func _hud_color(team: int) -> Color:
	return Color("#4f7db8") if team == VIEW_MAP.TEAM_BLUE else Color("#b23a2e")
