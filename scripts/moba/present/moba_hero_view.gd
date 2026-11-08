extends Node3D
## One hero of the sim-driven arena: a LowPolyKnight plus the per-unit hit
## flash, death fade and revive cycle. Player and enemy heroes use the same
## view; the enemy one gets a permanent additive team tint and a small team
## light pool so the two knights read apart at a glance.
##
## RenderSpike keeps the player view for camera / prediction / HUD, so this
## class forwards the small knight API that path already used
## (attack / is_attacking / speed / face_towards) and re-emits the knight's
## impact signal.

signal impact(at: Vector3)

const KNIGHT := preload("res://scripts/moba/view/low_poly_knight.gd")
const KIT := preload("res://scripts/moba/view/toon_kit.gd")
const FX := preload("res://scripts/moba/present/moba_unit_fx.gd")
const VIEW_MAP := preload("res://scripts/moba/present/moba_view_map.gd")

const HERO_SPEED := 4.5
const FADE_TIME := 0.7
const SMOOTHING := 24.0
const FLASH_TIME := 0.1

var team := VIEW_MAP.TEAM_BLUE
## Child that receives the texel-snap offset (the knight's visual pivot).
var visual: Node3D
var knight: KNIGHT

var _parts: Array[MeshInstance3D] = []
var _tint: Material
var _fade := 1.0
var _dead := false
var _anim: StringName = &""
var _flash_timer := 0.0
var _hp := 0.0
var _max_hp := 0.0
var _controllable := true
var _respawn_ms := 0


## Configured before add_child() so the knight builds with its team colours.
func setup(hero_team: int) -> void:
	team = hero_team


func _ready() -> void:
	knight = KNIGHT.new()
	knight.name = "Knight"
	knight.team = team
	add_child(knight)
	knight.impact.connect(_on_knight_impact)
	visual = knight.visual
	_parts = FX.collect_parts(self)
	if team != VIEW_MAP.TEAM_BLUE:
		_tint = FX.tint_material(KIT.team_color(team), 0.28)
		FX.set_overlay(_parts, _tint)
		add_child(KIT.light_pool(0.9, KIT.team_color(team), 0.3))


func _on_knight_impact(at: Vector3) -> void:
	impact.emit(at)


# ------------------------------------------------- legacy knight forwarding --

## Walk-cycle speed; RenderSpike's prediction and input set this every frame.
var speed: float:
	get:
		return knight.speed if knight != null else 0.0
	set(value):
		if knight != null:
			knight.speed = value


## Whether the knight rig is currently swinging (input tests read this).
var stepped: bool:
	get:
		return knight.stepped if knight != null else true
	set(value):
		if knight != null:
			knight.stepped = value


func attack() -> void:
	if knight != null and not _dead:
		knight.attack()


func is_attacking() -> bool:
	return knight != null and knight.is_attacking()


func face_towards(dir: Vector3, delta: float) -> void:
	if knight != null and not _dead:
		knight.face_towards(dir, delta)


# --------------------------------------------------------------- sim state --

## Fed one MobaSim entity dictionary every frame (same keys as minions).
func apply_hero(entity: Dictionary, delta: float) -> void:
	if entity.is_empty() or knight == null:
		return
	_hp = float(entity.get("hp", 0.0))
	_max_hp = float(entity.get("max_hp", 0.0))
	var anim := _anim_of(entity)
	var alive := bool(entity.get("alive", anim != &"dead"))
	var lane := _lane_of(entity)
	var target := VIEW_MAP.lane_to_world(lane)
	var smoothing := 1.0 if delta <= 0.0 else 1.0 - exp(-SMOOTHING * delta)
	global_position = global_position.lerp(target, clampf(smoothing, 0.0, 1.0))
	if _dead and alive and anim != &"dead":
		_revive(target)
	if not alive or anim == &"dead":
		_play_death(delta)
		return
	knight.speed = HERO_SPEED if anim == &"run" else 0.0
	var facing := int(entity.get("facing", 1))
	if facing != 0:
		knight.face_towards(VIEW_MAP.lane_dir_to_world(Vector2(float(facing), 0.0)), delta)
	if anim == &"attack" and _anim != &"attack":
		knight.attack()
	_anim = anim
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_restore_overlay()


## Player-only extras from MobaSim.hero_state().
func apply_player_state(state: Dictionary) -> void:
	_controllable = bool(state.get("can_act", true))
	_respawn_ms = maxi(0, int(state.get("respawn_remaining_ms", 0)))


func flash() -> void:
	if _dead:
		return
	_flash_timer = FLASH_TIME
	FX.set_flash(_parts, true)


func reset_state() -> void:
	_dead = false
	_fade = 1.0
	_anim = &""
	_flash_timer = 0.0
	visible = true
	rotation = Vector3.ZERO
	FX.set_fade(_parts, 1.0)
	_restore_overlay()


func is_down() -> bool:
	return _dead


func hp() -> float:
	return _hp


func max_hp() -> float:
	return _max_hp


func respawn_ms() -> int:
	return _respawn_ms


func controllable() -> bool:
	return _controllable


# ------------------------------------------------------------------ private --

func _play_death(delta: float) -> void:
	if not _dead:
		_dead = true
		_fade = 1.0
		knight.speed = 0.0
	_fade = maxf(0.0, _fade - delta / FADE_TIME)
	FX.set_fade(_parts, _fade)
	rotation.z = deg_to_rad(74.0) * (1.0 - _fade)
	if _fade <= 0.0:
		visible = false


func _revive(target: Vector3) -> void:
	_dead = false
	_fade = 1.0
	_anim = &""
	_flash_timer = 0.0
	visible = true
	rotation = Vector3.ZERO
	global_position = target
	FX.set_fade(_parts, 1.0)
	_restore_overlay()


func _restore_overlay() -> void:
	FX.set_overlay(_parts, _tint)


static func _anim_of(entity: Dictionary) -> StringName:
	var anim: Variant = entity.get("anim", &"idle")
	if anim is StringName:
		return anim
	return StringName(String(anim))


static func _lane_of(entity: Dictionary) -> Vector2:
	var pos: Variant = entity.get("pos", Vector2.ZERO)
	if pos is Vector2:
		return pos
	return Vector2(float(pos.x), float(pos.y))
