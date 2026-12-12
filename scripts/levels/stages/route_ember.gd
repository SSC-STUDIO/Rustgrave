extends Node2D
## Optional room-local skill checks. The marker has no collision and cannot
## intercept a normal jump, gate or interact prompt.
const XP := 30
const ROUTES := {
	"A4": ["越过毒渠 · 使用钩锁", "Hook across the drain"],
	"A9": ["闸室侧门 · 热锻熔门", "Melt the sluice door"],
	"A14": ["高窗 · 趁踏板坍塌前起跳", "Race the crumbling ledge"],
	"A18": ["废料高台 · 余烬步二段跳", "Double jump to the loft"],
	"A22": ["炉顶 · 脱钩后再跳", "Jump after releasing the hook"],
}
var room_id: String
var _hero: Player
var _hooked := false
var _jumped := false
var _window := 0.0
var _timed_step: CollapsingPlatform
var _phase := 0.0
var _claimed := false


static func description(id: String) -> String:
	if not ROUTES.has(id):
		return ""
	return ROUTES[id][1 if Settings.locale().begins_with("en") else 0]


func _ready() -> void:
	z_index = 4
	GameEvents.jumped.connect(_on_jump)
	if room_id == "A14":
		_timed_step = GameContext.world_root(self).get_node("Platforms/WindowRunUp")


func _on_jump(extra: bool) -> void:
	if extra and (room_id == "A18" or (room_id == "A22" and _hooked)):
		_jumped = true
		_window = 1.1


func _physics_process(delta: float) -> void:
	if _claimed or WorldClock.is_frozen():
		return
	if not is_instance_valid(_hero):
		_hero = GameContext.world_root(self).get_node_or_null("Player") as Player
		if _hero == null:
			return
	_phase += delta
	_window = maxf(0.0, _window - delta)
	if _window <= 0.0:
		_hooked = false
		_jumped = false
	if _hero.hookshot.is_active():
		_hooked = true
		_window = 1.3
	if _timed_step != null and _timed_step.state() == CollapsingPlatform.State.SHAKING:
		_window = 1.45
	queue_redraw()
	var offset := _hero.global_position - Vector2(0, 14) - global_position
	if absf(offset.x) < 20 and absf(offset.y) < 20 and eligible(_hero):
		_claim()


func eligible(hero: Player) -> bool:
	match room_id:
		"A4": return _hooked
		"A9":
			var door := GameContext.world_root(self).get_node_or_null("Props/SluiceSideDoor") as RustyGate
			return door == null or door.is_queued_for_deletion()
		"A14": return _window > 0.0
		"A18": return _jumped and hero.inventory.has_ability(AbilityIds.EMBER_STEP)
		"A22": return _hooked and _jumped and hero.inventory.has_pair(AbilityIds.EMBER_STEP, AbilityIds.HOOKSHOT_TETHER)
	return false


func _claim() -> void:
	if _claimed or not SaveData.record_campaign_room("route_rewards", room_id):
		return
	_claimed = true
	# award_xp flushes extras and XP in the same profile write.
	EmberProgress.award_xp(XP, &"route")
	Sfx.play(&"pickup")
	Fx.hit_sparks(global_position)
	var label := "Challenge" if Settings.locale().begins_with("en") else "支路完成"
	GameEvents.announcement.emit("%s  %s  ·  +%d XP" % [room_id, label, XP])
	queue_free()


func _draw() -> void:
	var c := Vector2(0, sin(_phase * 2.6) * 2.0)
	var gold := Color(1.0, 0.70, 0.25)
	draw_circle(c, 14, Color(1.0, 0.46, 0.12, 0.12))
	draw_circle(c, 9, Color(0.12, 0.06, 0.03, 0.8))
	for i in 4:
		var angle := _phase * 0.7 + PI * 0.5 * i
		draw_arc(c, 10.0, angle, angle + 1.12, 10, gold, 1.1, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0,-7), c + Vector2(4,1),
			c + Vector2(0,7), c + Vector2(-4,1)]), gold)
	draw_circle(c, 2, Color(1, 0.96, 0.8))
