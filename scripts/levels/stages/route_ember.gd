extends Node2D
## Optional room-local skill checks. The marker has no collision and cannot
## intercept a normal jump, gate or interact prompt.
const XP := 30
const Narration := preload("res://scripts/levels/campaign_narration.gd")
const ICON := preload("res://assets/env/kit/interact/route_ember.png")
const PARTICLES := preload("res://scripts/fx/fx_particles.gd")
const ICON_SIZE := Vector2(22, 32)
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
var _glow := 0.0


static func description(id: String) -> String:
	if not ROUTES.has(id):
		return ""
	return ROUTES[id][1 if Settings.locale().begins_with("en") else 0]


func _ready() -> void:
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	var unlocked := eligible(_hero)
	_glow = move_toward(_glow, 1.0 if unlocked else 0.0, delta * 6.0)
	queue_redraw()
	var offset := _hero.global_position - Vector2(0, 14) - global_position
	if absf(offset.x) < 20 and absf(offset.y) < 20 and unlocked:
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
	var label := Narration.Text.relic(room_id)
	if room_id != "A22":
		Narration.read_relic(room_id)
	GameEvents.announcement.emit("%s  %s  ·  +%d XP" % [room_id, label, XP])
	queue_free()


func _draw() -> void:
	var pulse := sin(_phase * 2.6)
	var c := Vector2(0, pulse * 1.5 - 2.0)
	var size := ICON_SIZE * (1.0 + 0.09 * _glow)
	PARTICLES.draw_glow(self, c, 62.0 + 18.0 * _glow,
			Color(1.0, 0.43, 0.08, 0.34 + pulse * 0.06 + _glow * 0.28))
	draw_texture_rect(ICON, Rect2(c - size * 0.5, size), false,
			Color.WHITE.lerp(Color(1.65, 1.5, 1.25), _glow))
	for i in 3:
		var t := fposmod(_phase * 0.65 + float(i) / 3.0, 1.0)
		var p := Vector2((12.0 + t * 3.0) * (-1 if i % 2 else 1), 9 - 29 * t)
		PARTICLES.draw_glow(self, c + p, 5.0, Color(1, 0.84, 0.44, sin(t * PI) * _glow))


## Leave a small burnished inlay on the ledge or hook, without a pickup halo.
static func place_seal(parent: Node, target: Vector2) -> void:
	var seal := Sprite2D.new()
	seal.name = "RouteSeal"
	seal.texture = ICON
	seal.scale = Vector2.ONE * 0.065
	seal.position = target + Vector2(0, 12)
	seal.modulate = Color(0.86, 0.72, 0.58)
	seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	seal.z_index = -1
	parent.add_child(seal)
