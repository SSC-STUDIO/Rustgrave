class_name SpitterEnemy
extends EnemyBase
## Stationary rust-spitter. Teaches parry: its slag bolts can be sent home.

const PROJECTILE_SCENE := preload("res://scenes/combat/Projectile.tscn")
const PICKUP_SCENE := preload("res://scenes/interactables/CorePickup.tscn")

@export var shoot_interval: float = 1.85
@export var projectile_speed: float = 150.0
@export var aggro_range: float = 380.0
## 一口吐几发 / 扇形夹角（度）。默认单发；散射变体用 3 发。
@export var burst: int = 1
@export var spread_deg: float = 0.0
## 近距离战术：骑士贴到炮口前时，定点炮台不再慢悠悠蓄力挨打 ——
## 缩短蓄力、改吐一扇面（panic），吐完立刻向后跳开一段重新拉开距离。
@export var close_range: float = 72.0
@export var panic_charge_scale: float = 0.45
@export var panic_burst: int = 2
@export var panic_spread_deg: float = 18.0
@export var retreat_distance: float = 64.0
@export var retreat_time: float = 0.22

## Telegraph: the nozzle glows toxic-orange and the body puffs up before the
## bolt actually flies, then snaps back on release. Pure presentation — the
## firing cadence (shoot_interval) and hit logic are untouched.
const CHARGE_TIME := 0.45
const CHARGE_TINT_WEIGHT := 0.65
const CHARGE_SCALE := Vector2(1.1, 1.1)

@onready var muzzle: Marker2D = $Muzzle

var _body: CanvasItem
var _base_modulate := Color.WHITE
var _charging := false
var _charge_timer: Timer
var _visual_tween: Tween
## 近距离战术运行态：蓄力期是否是 panic 扇喷 / 是否正在后跳 / 触发次数。
var _panic := false
var _retreating := false
var _close_range_count: int = 0
var _retreat_tween: Tween


const FLY_TEX_PATH := "res://assets/kenney_clean/enemies/flyFly1.png"
## Hell Beast 像素帧动画（ansimuz，原图面朝左）：idle 5帧 / attack(吐息) 4帧 /
## death(烈焰焚毁) 6帧。画布 66x67 / 64x64 / 74x160，脚底均贴画布底边。
const BEAST_CHAR := "spitter_hell_beast"
const BEAST_IDLE_POS := Vector2(-4.0, -33.0)   # 身体中心在画布 x≈37 → 补偿 -4
const BEAST_ATTACK_POS := Vector2(0.0, -32.0)
const BEAST_DEATH_BASELINE := -80.0            # 死亡帧画布 160 高（火柱向上）


func _enemy_ready() -> void:
	_mobile = false  # 定点炮台：不施重力、不 move_and_slide
	health.max_hp = 2
	health.heal_full()
	var timer := Timer.new()
	timer.wait_time = shoot_interval
	timer.autostart = true
	timer.timeout.connect(_on_shoot_tick)
	add_child(timer)
	_charge_timer = Timer.new()
	_charge_timer.wait_time = CHARGE_TIME
	_charge_timer.one_shot = true
	_charge_timer.timeout.connect(_on_charged)
	add_child(_charge_timer)
	_build_visual()


## 三级回退：Hell Beast 帧动画 → Kenney 单帧 → ColorRect 占位（headless/缺素材）。
func _build_visual() -> void:
	var existing := get_node_or_null("Body") as CanvasItem
	if existing != null:
		_body = existing
		_base_modulate = existing.modulate
		return
	_anim = _build_frame_anim(BEAST_CHAR, [
		["idle", "", 16.0, true, BEAST_IDLE_POS],
		["walk", "", 16.0, true, BEAST_IDLE_POS],
		["attack", "", 16.0, false, BEAST_ATTACK_POS],
		["hurt", "", 12.0, false, BEAST_IDLE_POS],
	])
	if _anim != null:
		_anim.play("idle")
		_anim.finished.connect(_on_anim_finished)
		add_child(_anim)
		_body = _anim
		_base_modulate = _anim.modulate
		return
	if DensityTextures.image_exists(FLY_TEX_PATH):
		var spr := Sprite2D.new()
		spr.name = "Body"
		spr.texture = DensityTextures.load_texture(FLY_TEX_PATH)
		spr.position = Vector2(0, -10)
		spr.modulate = Palette.RUST_MID.lerp(Color.WHITE, 0.25)
		add_child(spr)
		_body = spr
		_base_modulate = spr.modulate
		_add_nozzle()
		return
	var body := ColorRect.new()
	body.name = "Body"
	body.size = Vector2(16, 20)
	body.position = Vector2(-8, -20)
	body.color = Palette.RUST_MID
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	_body = body
	_base_modulate = Color.WHITE
	_add_nozzle()


func _add_nozzle() -> void:
	var nozzle := ColorRect.new()
	nozzle.size = Vector2(10, 4)
	nozzle.position = Vector2(-14, -14)
	nozzle.color = Palette.TOXIC
	nozzle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nozzle)


func _on_shoot_tick() -> void:
	if Director.is_input_locked() or is_hurt_locked():
		return
	if health.current <= 0 or _charging or _retreating:
		return
	var player := knight()
	if player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > aggro_range * alert_scale():
		return
	# Do not fire through a full platform-height gap. The player must first
	# reach the ledge so the telegraph is readable and the fight is answerable.
	if absf(global_position.y - player.global_position.y) > 96.0:
		return
	var panic := dist <= close_range
	if panic:
		_close_range_count += 1
	_begin_charge(panic)


## 吐完一口的喘息：炮口冒烟的这一小会儿是破绽（头顶金箭头），之后才重新蓄力。
const EXHALE_TIME := 0.35


func _begin_charge(panic: bool = false) -> void:
	_charging = true
	_panic = panic
	_face_player()
	var charge_time := CHARGE_TIME * (panic_charge_scale if panic else 1.0)
	begin_telegraph(&"spitter", charge_time)
	Sfx.play_at(CombatRules.sfx_key(&"spit_charge"), global_position, 0.06 if panic else 0.1, -8.0)
	# 吐息动画横跨整个蓄力窗：全帧在 charge_time 内播完，释放帧正好落在发射瞬间。
	if _anim != null:
		var atk_n := maxi(1, CharFrames.anim(BEAST_CHAR, "attack").size())
		_anim.set_fps("attack", float(atk_n) / maxf(charge_time, 0.1))
		_anim.play("attack", true)
	_kill_visual_tween()
	_visual_tween = create_tween()
	_visual_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_visual_tween.tween_property(_body, "modulate", _charge_modulate(), charge_time)
	_visual_tween.parallel().tween_property(
		_body, "scale", Vector2(signf(_body.scale.x) * CHARGE_SCALE.x, CHARGE_SCALE.y), charge_time
	)
	_charge_timer.wait_time = charge_time
	_charge_timer.start()


func _on_charged() -> void:
	_charging = false
	var panic := _panic
	_panic = false
	_kill_visual_tween()
	_visual_tween = create_tween()
	_visual_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(_body, "modulate", _base_modulate, 0.08)
	_visual_tween.parallel().tween_property(
		_body, "scale", Vector2(signf(_body.scale.x), 1.0), 0.08
	)
	if health.current <= 0 or _dead:
		return
	var player := knight()
	if player == null:
		return
	if panic:
		# 近身：一口扇面逼退，然后向后跳开重新拉开炮击距离。
		_fire_fan(player, maxi(2, panic_burst), panic_spread_deg)
		_begin_retreat(player)
	else:
		_fire(player)
	show_opening(EXHALE_TIME)


## 吐息动画播完（非循环停在末帧）后回到待机循环。
func _on_anim_finished(anim: StringName) -> void:
	if anim == &"attack" and not _charging:
		_anim.play("idle")


func _fire(player: Player) -> void:
	_fire_fan(player, burst, spread_deg)


## 吐一发 / 一扇面：count 发沿 dir 按总夹角 (count-1)*spread 展开，每发都能单独弹反。
func _fire_fan(player: Player, count_raw: int, spread: float) -> void:
	var effects := GameContext.world_effects(self)
	if effects == null:
		effects = get_parent()
	# 喷口跟随身体朝向镜像（原图面朝左，scale.x=-1 时面朝右）。
	var mpos := muzzle.position
	if _body != null and _body.scale.x < 0.0:
		mpos.x = -mpos.x
	var origin := global_position + mpos
	var dir := player.global_position + Vector2(0, -12) - origin
	# 散射变体（EnemyVariants scatter_spitter）一口吐 burst 发，按 spread_deg 扇形展开；
	# 每一发都能单独弹反。默认 burst=1，与原行为一致。
	var count := maxi(1, int(count_raw))
	for i in count:
		var proj := PROJECTILE_SCENE.instantiate() as Projectile
		effects.add_child(proj)
		var angle := 0.0
		if count > 1:
			angle = (float(i) - float(count - 1) * 0.5) * deg_to_rad(spread)
		proj.setup(origin, dir.rotated(angle), projectile_speed, &"enemy", self)


## 近距离后跳：向远离骑士的方向跳开 retreat_distance（背后有墙就缩短，不穿墙）。
func _begin_retreat(player: Player) -> void:
	if _retreating or _dead or health.current <= 0:
		return
	_retreating = true
	var away := signf(global_position.x - player.global_position.x)
	if away == 0.0:
		away = -1.0
	var distance := retreat_distance
	if is_inside_tree() and get_world_2d() != null:
		var space := get_world_2d().direct_space_state
		if space != null:
			var query := PhysicsRayQueryParameters2D.create(
					global_position, global_position + Vector2(away * distance, 0.0), 1, [get_rid()])
			query.collide_with_areas = false
			query.collide_with_bodies = true
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				var wall_at: Vector2 = hit.get("position", global_position)
				distance = maxf(0.0, wall_at.distance_to(global_position) - 14.0)
	if _retreat_tween != null and _retreat_tween.is_valid():
		_retreat_tween.kill()
	var target := global_position + Vector2(away * distance, 0.0)
	_retreat_tween = create_tween()
	_retreat_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_retreat_tween.tween_property(self, "global_position", target, retreat_time)
	_retreat_tween.tween_callback(func() -> void: _retreating = false)


# ---------------------------------------------------------------------------
# 近距离战术诊断 / 测试读
# ---------------------------------------------------------------------------
func close_range_count() -> int:
	return _close_range_count


func is_retreating() -> bool:
	return _retreating


func is_panicking() -> bool:
	return _panic


## 受击白闪覆写：蓄力/回弹与白闪共用 _visual_tween 互相顶替（保持原手感），
## 且蓄力中闪完要落回蓄力色而非纯白。
func _flash_white() -> void:
	_kill_visual_tween()
	var restore_to := _charge_modulate() if _charging else _base_modulate
	_visual_tween = create_tween()
	_visual_tween.tween_property(_body, "modulate", FLASH_MODULATE, 0.03)
	_visual_tween.tween_interval(0.05)
	_visual_tween.tween_property(_body, "modulate", restore_to, 0.12)


func _charge_modulate() -> Color:
	return _base_modulate.lerp(Palette.TOXIC, CHARGE_TINT_WEIGHT)


## AI 贴图面朝左：玩家在右侧时水平翻转，蓄力朝向更可读。
func _face_player() -> void:
	if _body == null:
		return
	var player := knight()
	if player == null:
		return
	_body.scale.x = 1.0 if player.global_position.x < global_position.x else -1.0


func _kill_visual_tween() -> void:
	if _visual_tween != null and _visual_tween.is_valid():
		_visual_tween.kill()


func _drop_tether() -> void:
	var pickup := PICKUP_SCENE.instantiate() as CorePickup
	pickup.name = "TetherDrop_%s" % name
	pickup.core = AbilityCatalog.tether_core()
	# Set the position before _ready captures the bobbing baseline.
	pickup.position = position + Vector2(0, -8)
	var saved_path := SaveData.persist_path(self).get_base_dir() + "/" + String(pickup.name)
	# The drop stays gone only while the save still owns a tether core (older saves
	# could record the pickup without the core; release it instead of soft-locking).
	if SaveData.is_consumed(saved_path) and not SaveData.release_unowned_core(saved_path, pickup.core.id):
		pickup.free()
	else:
		get_parent().add_child(pickup)


func _on_died() -> void:
	# The main route has a permanent, recoverable pickup on the A3 exit path.
	if GameContext.level_id_of(self) != "gauntlet":
		_drop_tether()
	# 尸体演出：烈焰焚毁 6 帧（火柱画布 160 高，脚底对齐原地），随朝向镜像。
	var facing_right: bool = _body != null and _body.scale.x < 0.0
	_death_burst(CharFrames.anim(BEAST_CHAR, "death"), 12.0,
			facing_right, BEAST_DEATH_BASELINE, "喷吐者崩解，掉落钩锁核")
