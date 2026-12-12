class_name GhostEnemy
extends EnemyBase
## 地窟幽魂：不受墙与重力约束，从苔墙里凝出，慢慢飘向骑士，贴近时抬手一击。
## 追得太久会散成雾，隔一口气再从骑士背后凝出来——逼玩家转身，而不是一直后退。
## 只在实体阶段可被打（2 刀）；凝出/散去期间无判定。

const GHOST_CHAR := "ghost"
## 64×80 帧：身体占 y 19–61，中心恰在画布中心，基线零偏移即可。
const GHOST_POS := Vector2(0.0, 0.0)

enum State { DORMANT, APPEAR, HAUNT, ATTACK, VANISH, GONE }

@export var wake_range: float = 210.0
@export var drift_speed: float = 34.0
@export var lunge_speed: float = 96.0
@export var attack_range: float = 30.0
## 一次实体追猎的时长；到点就散雾重定位。
@export var haunt_time: float = 6.5
@export var gone_time: float = 1.2
## Optional encounter bounds; defaults preserve unrestricted haunt routes.
@export var arena_left: float = -INF
@export var arena_right: float = INF
## 重新凝出时落在骑士背后这么远。
const REPHASE_OFFSET := 88.0
const REPHASE_HEIGHT := 26.0
const APPEAR_FPS := 10.0
const IDLE_FPS := 8.0
const ATTACK_FPS := 15.0
const VANISH_FPS := 12.0
## 死亡 burst 用独立 fps：M4 把 death 帧从 4 张升到 6 张，18fps 保持 0.33s 原时长；
## vanish 帧数不变（7 张），仍用 12fps 以保持原 0.58s 的散雾时长。
const DEATH_FPS := 18.0
const ATTACK_WINDUP := 0.28
const ATTACK_ACTIVE := 0.22
const ATTACK_COOLDOWN := 1.1
## 出手落空 / 命中后原地僵一拍（不再追踪也不再扑）：这是破绽，头顶金箭头标出来。
const ATTACK_RECOVERY := 0.35
## 哀嚎圆环：从身外收缩到身内，收满的那一刻判定出现。
const WAIL_RING_FROM := 24.0
const WAIL_RING_TO := 6.0
const FACE_DEADZONE := 10.0
const BOB_AMP := 5.0
const BOB_RATE := 2.2
const GLOW_COLOR := Color(0.45, 0.95, 1.0)
## 地形碰撞感知：幽魂仍保留「穿墙飘行」的设定（现有回归测试锁定了这个行为），
## 但不再对地形一无所知 —— 实体阶段用射线探到墙体就记录接触点并给一手灵雾反馈，
## 凝出/重定位时用点查询保证不生成在实体内部（否则玩家会看到它嵌进墙里）。
const TERRAIN_PROBE := 22.0
const TERRAIN_FX_COOLDOWN := 0.28
const REPHASE_FREE_OFFSETS: Array[Vector2] = [
	Vector2(0.0, -28.0), Vector2(0.0, -56.0), Vector2(0.0, -84.0),
	Vector2(24.0, 0.0), Vector2(-24.0, 0.0), Vector2(0.0, -112.0),
]

var _state: State = State.DORMANT
var _timer: float = 0.0
## 扑击会占用 _timer；回来后把剩余追猎时间还回去，避免出手完立刻散雾。
var _haunt_left: float = 0.0
var _bob_t: float = 0.0
var _attack_cd: float = 0.0
var _recover_left: float = 0.0
var _facing: float = -1.0
var _rephases: int = 0
## 地形感知状态：探到的地形接触次数 / 最近法线 / 重定位纠偏次数。
var _terrain_contacts: int = 0
var _rephase_adjusted: int = 0
var _last_terrain_normal := Vector2.ZERO
var _terrain_fx_cd: float = 0.0

@onready var visual: Node2D = $Visual
@onready var hitbox: Hitbox = $Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
var _glow: WorldLight


func _enemy_ready() -> void:
	hit_material = &"ghost"
	_mobile = false
	collision_mask = 0
	health.max_hp = 2
	health.heal_full()
	if hitbox != null:
		hitbox.team = &"enemy"
		hitbox.damage = 1
		hitbox.disarm()
	_build_visual()
	_setup_glow()
	_set_tangible(false)
	visual.visible = false


func _build_visual() -> void:
	_anim = _build_frame_anim(GHOST_CHAR, [
		["appear", "appear", APPEAR_FPS, false, GHOST_POS],
		["idle", "idle", IDLE_FPS, true, GHOST_POS],
		["attack", "attack", ATTACK_FPS, false, GHOST_POS],
		["hurt", "hurt", 18.0, false, GHOST_POS],
		["vanish", "vanish", VANISH_FPS, false, GHOST_POS],
	])
	if _anim != null:
		visual.add_child(_anim)
		_flash_target = _anim
		_hide_placeholder_rects(visual)
	elif visual.has_node("Placeholder"):
		_flash_target = visual.get_node("Placeholder") as CanvasItem


func _setup_glow() -> void:
	_glow = WorldLight.new()
	_glow.name = "SpiritGlow"
	_glow.follow = &"ghost"
	_glow.lit = true
	_glow.color = GLOW_COLOR
	_glow.energy = 0.55
	_glow.texture_scale = 44.0 / 32.0
	_glow.shadow_enabled = false
	visual.add_child(_glow)


func state() -> State:
	return _state


func is_tangible() -> bool:
	return _state == State.HAUNT or _state == State.ATTACK


## 凝出实体时钩锁拽得动（散雾 / 凝出期间不行）。
func is_yankable() -> bool:
	return is_tangible()


func rephase_count() -> int:
	return _rephases


func _set_tangible(on: bool) -> void:
	if hurtbox != null:
		hurtbox.monitoring = on
		hurtbox.monitorable = on
	collision_layer = 4 if on else 0


func _tick_state(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_terrain_fx_cd = maxf(0.0, _terrain_fx_cd - delta)
	_bob_t += delta * BOB_RATE
	var player := _player()
	match _state:
		State.DORMANT:
			if player != null and global_position.distance_to(player.global_position) <= wake_range:
				_appear()
		State.APPEAR:
			_timer -= delta
			if _timer <= 0.0:
				if _point_inside_solid(global_position):
					_escape_from_solid()
				_state = State.HAUNT
				_timer = haunt_time
				_set_tangible(true)
				if _anim != null:
					_anim.play("idle")
		State.HAUNT:
			_timer -= delta
			if _recover_left > 0.0:
				# 出手后的僵直：停住，不追不扑，让骑士看见破绽。
				_recover_left = maxf(0.0, _recover_left - delta)
				velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)
			elif player == null:
				velocity = velocity.move_toward(Vector2.ZERO, 60.0 * delta)
			else:
				var target := player.global_position + Vector2(0.0, -12.0 + sin(_bob_t) * BOB_AMP)
				var to := target - global_position
				# 三分之一秒加到全速：够飘，又不至于追不上一个后退的人。
				var want := to.normalized() * drift_speed if to.length() > 2.0 else Vector2.ZERO
				velocity = velocity.move_toward(want, drift_speed * 3.0 * delta)
				_face_toward(player)
				if to.length() <= attack_range and _attack_cd <= 0.0:
					_begin_attack(to)
			_scan_terrain_ahead(TERRAIN_PROBE)
			global_position += velocity * delta
			if _timer <= 0.0:
				_vanish()
		State.ATTACK:
			_timer -= delta
			_scan_terrain_ahead(TERRAIN_PROBE * 0.8)
			global_position += velocity * delta
			velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)
			if _timer <= ATTACK_ACTIVE and not hitbox.monitoring and _timer > 0.0:
				hitbox.arm(Vector2(_facing * 60.0, -40.0))
			if _timer <= 0.0:
				hitbox.disarm()
				_attack_cd = ATTACK_COOLDOWN
				_recover_left = ATTACK_RECOVERY
				_state = State.HAUNT
				# 至少留出破绽时长，避免扑完 _timer 归零立刻散雾。
				_timer = maxf(_haunt_left, ATTACK_RECOVERY + 0.15)
				_haunt_left = 0.0
				show_opening(ATTACK_RECOVERY)
				if _anim != null:
					_anim.play("idle")
		State.VANISH:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.GONE
				_timer = gone_time
				visual.visible = false
		State.GONE:
			_timer -= delta
			if _timer <= 0.0:
				_rephase(player)
	global_position.x = clampf(global_position.x, arena_left + 12.0, arena_right - 12.0)


# ---------------------------------------------------------------------------
# 地形碰撞感知（只读感知 + 反馈；穿墙本身仍是幽魂的设定）
# ---------------------------------------------------------------------------
## 实体阶段朝移动方向探一次地形：撞到实体就记一次接触并撒灵雾。
## 不改速度 —— 幽魂穿过墙体是设计，但玩家现在能看见它「擦过」实体。
func _scan_terrain_ahead(distance: float) -> void:
	if velocity.length_squared() < 1.0:
		return
	var hit := _probe_terrain(velocity.normalized(), distance)
	if hit.is_empty():
		return
	_terrain_contacts += 1
	# 从实体内部打到背面的射线可能给出零法线（hit_from_inside），不要把已读到的
	# 墙面法线覆盖掉：最近一次有效法线比「零」更有诊断价值。
	var normal: Vector2 = hit.get("normal", Vector2.ZERO)
	if normal.length_squared() > 0.0001:
		_last_terrain_normal = normal
	if _terrain_fx_cd > 0.0 or not is_inside_tree():
		return
	_terrain_fx_cd = TERRAIN_FX_COOLDOWN
	var at: Vector2 = hit.get("position", global_position)
	Fx.burst(&"ghost", at)
	Fx.dust_puff(global_position)


## 前方射线（世界静态层 1）。命中返回 PhysicsRayQuery 结果字典，否则 {}。
func _probe_terrain(dir: Vector2, distance: float) -> Dictionary:
	if not is_inside_tree() or get_world_2d() == null:
		return {}
	var space := get_world_2d().direct_space_state
	if space == null:
		return {}
	var query := PhysicsRayQueryParameters2D.create(
			global_position, global_position + dir * distance, 1, [get_rid()])
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_from_inside = true
	return space.intersect_ray(query)


## 世界点是否落在实体地形里（凝出 / 重定位前的安全校验）。
func _point_inside_solid(point: Vector2) -> bool:
	if not is_inside_tree() or get_world_2d() == null:
		return false
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return not space.intersect_point(query, 1).is_empty()


## 当前是否嵌在实体地形里（诊断 / 测试用；穿墙的瞬间也会为 true）。
func is_inside_geometry() -> bool:
	return _point_inside_solid(global_position)


## 被卡进实体里时朝最近的安全方向挪出来（优先向上，其次左右）。
func _escape_from_solid() -> bool:
	var best := Vector2.ZERO
	var found := false
	for offset in REPHASE_FREE_OFFSETS:
		if not _point_inside_solid(global_position + offset):
			best = offset
			found = true
			break
	if not found:
		return false
	global_position += best
	_terrain_contacts += 1
	Fx.dust_puff(global_position)
	return true


## 重定位落点纠偏：目标点嵌在墙里就沿预设偏移找最近的空位。
func _safe_rephase_point(target: Vector2) -> Vector2:
	if not _point_inside_solid(target):
		return target
	for offset in REPHASE_FREE_OFFSETS:
		var candidate := target + offset
		if not _point_inside_solid(candidate):
			_rephase_adjusted += 1
			_terrain_contacts += 1
			return candidate
	_rephase_adjusted += 1
	return target


func terrain_contacts() -> int:
	return _terrain_contacts


func rephase_adjusted() -> int:
	return _rephase_adjusted


func last_terrain_normal() -> Vector2:
	return _last_terrain_normal


func _player() -> Player:
	var p := knight()
	if p == null or p.health.current <= 0 or p.global_position.x < arena_left or p.global_position.x > arena_right:
		return null
	return p


func _appear() -> void:
	_state = State.APPEAR
	visual.visible = true
	velocity = Vector2.ZERO
	var frames := CharFrames.anim(GHOST_CHAR, "appear").size()
	_timer = float(maxi(frames, 1)) / APPEAR_FPS if frames > 0 else 0.4
	if _anim != null:
		_anim.play("appear", true)
	Sfx.play(&"gate", 0.1, -8.0)


func _begin_attack(to: Vector2) -> void:
	_state = State.ATTACK
	_haunt_left = maxf(_timer, 0.0)
	_timer = ATTACK_WINDUP + ATTACK_ACTIVE
	velocity = to.normalized() * lunge_speed
	if _anim != null:
		_anim.play("attack", true)
	# 读招：青色圆环收向身体 + 灵火涨亮，圆环收满的那一刻判定才出现。
	begin_telegraph(&"ghost", ATTACK_WINDUP)
	CombatMarker.spawn(self, CombatMarker.Kind.RING, Vector2(0.0, -4.0), ATTACK_WINDUP,
			CombatRules.TELEGRAPH[&"ghost"]["color"],
			{"radius_from": WAIL_RING_FROM, "radius_to": WAIL_RING_TO})
	if _glow != null:
		var flare := create_tween()
		flare.tween_property(_glow, "energy", 1.1, ATTACK_WINDUP)
		flare.tween_property(_glow, "energy", 0.55, 0.2)
	Sfx.play_at(CombatRules.sfx_key(&"ghost_wail"), global_position, 0.1, -6.0)
	Sfx.play(&"swing", 0.1, -6.0)


func _vanish() -> void:
	_state = State.VANISH
	_set_tangible(false)
	hitbox.disarm()
	velocity = Vector2.ZERO
	var frames := CharFrames.anim(GHOST_CHAR, "vanish").size()
	_timer = float(maxi(frames, 1)) / VANISH_FPS if frames > 0 else 0.4
	if _anim != null:
		_anim.play("vanish", true)


## 从骑士背后凝出：骑士面朝哪边，就落在相反的一侧。
## 地形感知：默认落点若在实体内部（例如背后正好是一根立柱/墙体），先在附近
## 找一个空位再凝出 —— 幽魂可以穿墙，但不能「生成在墙里」让玩家看见半截身子。
func _rephase(player: Player) -> void:
	_rephases += 1
	if player != null:
		var behind := -signf(player.visual.scale.x)
		if behind == 0.0:
			behind = -1.0
		var target := player.global_position + Vector2(behind * REPHASE_OFFSET, -REPHASE_HEIGHT)
		global_position = _safe_rephase_point(target)
		_facing = -behind
	_appear()


func _face_toward(player: Player) -> void:
	var dx := player.global_position.x - global_position.x
	if absf(dx) > FACE_DEADZONE:
		_facing = signf(dx)


func _after_move() -> void:
	pass


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if visual != null:
		visual.scale.x = -_facing if _facing != 0.0 else 1.0


func _on_died() -> void:
	var frames := CharFrames.anim(GHOST_CHAR, "death")
	if frames.is_empty():
		frames = CharFrames.anim(GHOST_CHAR, "vanish")
	_death_burst(frames, DEATH_FPS, _facing > 0.0, 0.0, "幽魂散进苔雾里")
