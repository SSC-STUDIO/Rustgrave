class_name DestructibleProp
extends StaticBody2D
## 可砍碎的环境道具（碎铁堆 / 锈罐 / 腐藤结）。
##
## 结构：StaticBody2D（挡路 + 能被火球射线看见）+ Sprite2D + CollisionShape2D
##       + Hurtbox（layer 32，任何非 &"prop" 队伍都能打）+ Health。
## 破坏时：材质打击表现（Fx.impact）+ 碎屑 + 小回血 + 旁白；`persist=true` 时
## 把 destroyed 记进世界状态（SaveData.persist_progress）。从不参与必需路线判定：
## 关卡只把它们放在支路/角落。
##
## M3 升级：
##   · catalog 带 `blast` 的道具破碎时经 Destruction.spawn_blast 引爆（可连锁）；
##   · `drops.ember` 经 EmberProgress.award_xp 掉落余烬经验；
##   · 破坏碎屑沿"远离最后攻击者"方向喷溅；
##   · HP 降至一半以下时挂程序化裂纹覆盖层（无新美术资源）。

const Catalog := preload("res://scripts/data/destructible_catalog.gd")

@export var prop_id: StringName = &"scrap_heap"
## true = 打碎后写进存档；false = 重载恢复（默认用于临时场景/测试）。
@export var persist: bool = true

## ImpactCatalog 读取：火球/剑砍在道具上按这个材质出表现。
var hit_material: StringName = &"metal"

var _def: Dictionary = {}
var _max_hp: int = 2
var _destroyed := false
var _health: Health
var _hurtbox: Hurtbox
var _sprite: Sprite2D
var _flash_tween: Tween
var _last_attacker: Node = null
var _cracks: _PropCrackOverlay = null
var _base_scale := Vector2.ONE
var _size := Vector2(20, 18)
var _wobble_x := 0.0
var _wobble_rot := 0.0
var _wobble_vel := 0.0
var _rot_vel := 0.0
var _squash := 0.0
var _volatile_timer := 0.0
var _volatile := false


func _ready() -> void:
	hit_material = _resolve_material()
	add_to_group(&"destructible_body")
	if persist:
		add_to_group(&"persistent")
	collision_layer = 1
	collision_mask = 0
	set_process(false)
	_build()


func configure(id: StringName) -> void:
	prop_id = id
	if is_inside_tree():
		# 允许在 add_child 之后再指定：重建一次外观与耐久。
		_def = Catalog.def(prop_id)
		hit_material = _resolve_material()
		_max_hp = int(_def.get("max_hp", 2))
		_rebuild_visuals()
		if _health != null and is_instance_valid(_health):
			_health.max_hp = _max_hp
			_health.current = _max_hp


func _resolve_material() -> StringName:
	_def = Catalog.def(prop_id)
	var material: StringName = StringName(_def.get("material", &"metal"))
	return material


func _build() -> void:
	_def = Catalog.def(prop_id)
	hit_material = _resolve_material()
	_max_hp = int(_def.get("max_hp", 2))
	_rebuild_visuals()
	# 耐久：Hurtbox 负责扣血，Health.died 触发破碎。
	_health = Health.new()
	_health.name = "Health"
	_health.max_hp = _max_hp
	add_child(_health)
	_health.died.connect(_on_died)
	_hurtbox = Hurtbox.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.team = &"prop"
	_hurtbox.damage_owner_path = NodePath("..")
	var hurt_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _def.get("size", Vector2(20, 18))
	hurt_shape.shape = rect
	hurt_shape.position = Vector2(0.0, -rect.size.y * 0.5)
	_hurtbox.add_child(hurt_shape)
	add_child(_hurtbox)
	_hurtbox.hurt.connect(_on_hurt)


func _rebuild_visuals() -> void:
	var size: Vector2 = _def.get("size", Vector2(20, 18))
	_size = size
	for old in get_children():
		if old is Sprite2D or old is CollisionShape2D or old == _cracks:
			old.queue_free()
	_cracks = null
	_wobble_x = 0.0
	_wobble_rot = 0.0
	_wobble_vel = 0.0
	_rot_vel = 0.0
	_squash = 0.0
	_volatile = false
	_base_scale = Vector2.ONE
	_sprite = Sprite2D.new()
	_sprite.name = "Body"
	_sprite.texture_filter = DensityTextures.preferred_canvas_filter()
	var tex_path: String = _def.get("texture", "")
	if DensityTextures.image_exists(tex_path):
		var tex := DensityTextures.load_texture(tex_path)
		if tex != null:
			_sprite.texture = tex
			var region: Rect2 = _def.get("region", Rect2())
			if region.has_area():
				_sprite.region_enabled = true
				_sprite.region_rect = region
				_base_scale = Vector2(size.x / region.size.x, size.y / region.size.y)
			else:
				_base_scale = Vector2(size.x / tex.get_width(), size.y / tex.get_height())
	_sprite.scale = _base_scale
	_sprite.centered = false
	_sprite.position = Vector2(-size.x * 0.5, -size.y)
	add_child(_sprite)
	var body_shape := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = size
	body_shape.shape = body_rect
	body_shape.position = Vector2(0.0, -size.y * 0.5)
	add_child(body_shape)
	_sprite.z_index = 1


func _process(delta: float) -> void:
	if _destroyed or _sprite == null or not is_instance_valid(_sprite):
		set_process(false)
		return
	var k_pos := 240.0
	var d_pos := 16.0
	_wobble_vel += (-k_pos * _wobble_x - d_pos * _wobble_vel) * delta
	_wobble_x += _wobble_vel * delta
	_rot_vel += (-280.0 * _wobble_rot - 14.0 * _rot_vel) * delta
	_wobble_rot += _rot_vel * delta
	_squash = lerpf(_squash, 0.0, minf(1.0, delta * 18.0))
	if _volatile:
		_volatile_timer += delta
		var pulse := 0.5 + 0.5 * sin(_volatile_timer * 13.5)
		_sprite.self_modulate = Color(1.0 + pulse * 0.25, 0.78 + pulse * 0.1, 0.65)
		if _cracks != null and is_instance_valid(_cracks):
			_cracks.ember_alpha = 0.35 + pulse * 0.55
			_cracks.queue_redraw()
		if int(_volatile_timer / 0.24) != int((_volatile_timer - delta) / 0.24):
			Fx.burst(&"ember", global_position + Vector2(randf_range(-_size.x * 0.3, _size.x * 0.3), -_size.y * 0.55), -PI * 0.5)
	_apply_sprite_pose()
	var moving := absf(_wobble_x) > 0.04 or absf(_wobble_vel) > 0.2 \
			or absf(_wobble_rot) > 0.002 or absf(_rot_vel) > 0.01 or absf(_squash) > 0.002
	if not moving and not _volatile:
		_wobble_x = 0.0
		_wobble_rot = 0.0
		_squash = 0.0
		_apply_sprite_pose()
		set_process(false)


func _apply_sprite_pose() -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	var sx := 1.0 + _squash
	var sy := 1.0 - _squash * 0.85
	var s := Vector2(sx, sy)
	_sprite.scale = Vector2(_base_scale.x * s.x, _base_scale.y * s.y)
	_sprite.rotation = _wobble_rot
	# 绕底足中心 (0, 0) 旋转与挤压，保证道具稳稳站在地面上不悬空。
	var foot_rel := Vector2(-_size.x * 0.5 * s.x, -_size.y * s.y)
	_sprite.position = foot_rel.rotated(_wobble_rot) + Vector2(_wobble_x, 0.0)
	if _cracks != null and is_instance_valid(_cracks):
		_cracks.scale = s
		_cracks.rotation = _wobble_rot
		_cracks.position = Vector2(_wobble_x, 0.0)


func _on_hurt(_amount: int, attacker: Node) -> void:
	_last_attacker = attacker
	var dir_x := 1.0
	if attacker is Node2D and is_instance_valid(attacker):
		var dx := global_position.x - (attacker as Node2D).global_position.x
		if absf(dx) > 1.0:
			dir_x = signf(dx)
	_wobble_vel += dir_x * 46.0
	_rot_vel += dir_x * 3.2
	_squash = 0.09
	set_process(true)
	# 命中瞬间只做白闪与受击晃动；hurt 信号先于扣血发出，受损反馈推迟到本帧结算后再评。
	_flash()
	_after_hit.call_deferred()


## 扣血结算后评估：未致命才补材质反馈；HP 过半损失挂裂纹；致命由 _break 统一表现。
func _after_hit() -> void:
	if _destroyed or _health == null or not is_instance_valid(_health):
		return
	if _health.current <= 0:
		return
	var center := global_position + Vector2(0.0, -_size.y * 0.5)
	var hit_normal := Vector2.UP
	var point := center
	if _last_attacker is Node2D and is_instance_valid(_last_attacker):
		var delta := center - (_last_attacker as Node2D).global_position
		if delta.length_squared() > 1.0:
			hit_normal = delta.normalized()
		point = center - hit_normal * minf(_size.x, _size.y) * 0.35
	Fx.impact(hit_material, point, hit_normal, &"light", false)
	Fx.burst(&"dust", point, hit_normal.angle())
	var damage_ratio := 1.0 - clampf(float(_health.current) / float(maxi(1, _max_hp)), 0.0, 1.0)
	if _sprite != null and is_instance_valid(_sprite):
		_sprite.self_modulate = Color.WHITE.lerp(Color(0.76, 0.72, 0.70), damage_ratio * 0.42)
	var blast: Variant = _def.get("blast", {})
	if blast is Dictionary and not (blast as Dictionary).is_empty() and _health.current < _max_hp:
		_volatile = true
		set_process(true)
	if _health.current <= ceili(_max_hp * 0.5):
		_show_cracks(damage_ratio)


## 受损过半：按材质绘制程序化分支裂纹 + 高光剥落 + 爆炸物预警脉冲，不新增贴图。
func _show_cracks(damage_ratio: float = 0.65) -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		return
	if _cracks == null or not is_instance_valid(_cracks):
		_cracks = _PropCrackOverlay.new()
		_cracks.name = "Cracks"
		_cracks.z_index = 2
		_cracks.prop_rect = Rect2(Vector2(-_size.x * 0.5, -_size.y), _size)
		_cracks.material_kind = hit_material
		_cracks.seed_id = hash(String(prop_id)) ^ hash(Vector2i(roundi(global_position.x), roundi(global_position.y)))
		add_child(_cracks)
		_apply_sprite_pose()
	_cracks.severity = maxf(_cracks.severity, damage_ratio)
	_cracks.queue_redraw()


## 测试/诊断：裂纹覆盖层是否已挂上。
func has_cracks() -> bool:
	return _cracks != null and is_instance_valid(_cracks)


func _flash() -> void:
	if _sprite == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_sprite.modulate = Color(1.55, 1.38, 1.24)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_sprite, "modulate", Color.WHITE, 0.11)


func _on_died() -> void:
	_break()


func _break() -> void:
	if _destroyed:
		return
	_destroyed = true
	set_process(false)
	if _hurtbox != null:
		_hurtbox.set_deferred("monitoring", false)
	var center := global_position + Vector2(0.0, -_size.y * 0.5)
	var impulse_origin := center + Vector2(0.0, 12.0)
	var away := Vector2.UP
	if _last_attacker is Node2D and is_instance_valid(_last_attacker):
		impulse_origin = (_last_attacker as Node2D).global_position
		var delta: Vector2 = center - impulse_origin
		if delta.length_squared() > 1.0:
			away = delta.normalized()
	if _sprite != null and is_instance_valid(_sprite):
		var src_rect := _sprite.region_rect if _sprite.region_enabled else Rect2()
		var cols := 2 if _size.x < _size.y * 0.65 else 3
		var rows := 3 if _size.y > _size.x * 1.1 else 2
		Fx.shatter_texture(_sprite.texture, src_rect, center, impulse_origin, hit_material,
				_base_scale, _sprite.modulate * _sprite.self_modulate, cols, rows, 0.0, 1.0)
		_sprite.visible = false
	if _cracks != null and is_instance_valid(_cracks):
		_cracks.queue_free()
	if is_instance_valid(_health):
		_health.queue_free()
	Fx.impact(hit_material, center, away, &"heavy", false)
	Fx.burst(&"dust_heavy", center, away.angle())
	Fx.burst(Fx.debris_burst_kind(hit_material), center, away.angle())
	# 破碎是这一下挥砍的收尾，必须有重量：顿帧 + 震屏 + 短闪色。
	# 之前这里只有粒子，破碎读起来像道具自己消失，而不是被打碎。
	# 爆破罐另有一套更重的演出（见下面 spawn_blast 之后），这里只给普通破碎。
	var blast_spec: Variant = _def.get("blast", {})
	var is_blast := blast_spec is Dictionary and not (blast_spec as Dictionary).is_empty()
	if not is_blast:
		Juice.hit_stop(48, 0.10)
		Juice.shake(3.0, 120)
		Juice.flash(Color(1.0, 0.82, 0.56, 0.10), 70)
	var decal_kind := &"pit" if hit_material == &"metal" else (&"gash" if hit_material == &"wet" else &"chip")
	Fx.stamp_floor_decal(decal_kind, hit_material, center, _size.y + 40.0, 1.2)
	# 爆破罐：破碎即引爆（中性爆破源，可连锁；每帧连锁上限见 Destruction）。
	var blast: Variant = _def.get("blast", {})
	if blast is Dictionary and not (blast as Dictionary).is_empty():
		Destruction.spawn_blast(self, center, float((blast as Dictionary).get("radius", 40.0)),
				maxi(1, int((blast as Dictionary).get("damage", 1))), hit_material)
	var player := get_tree().get_first_node_in_group(&"player") as Node
	if TrialRun.active():
		queue_free()
		return
	var heal := int(_def.get("heal", 1))
	if player != null and heal > 0 and "health" in player:
		var player_health: Health = player.get(&"health") as Health
		if player_health != null:
			player_health.heal(heal)
	# M3 掉落：余烬经验（EmberProgress 是 autoload，award_xp 静态可调）。
	var drops: Variant = _def.get("drops", {})
	if drops is Dictionary:
		var ember := int((drops as Dictionary).get("ember", 0))
		if ember > 0:
			EmberProgress.award_xp(ember, &"destruction")
	var line := String(_def.get("announce", ""))
	if line != "":
		GameEvents.announcement.emit(line)
	if persist and player != null:
		SaveData.persist_progress(player)
	queue_free()


func is_destroyed() -> bool:
	return _destroyed


## 脚点（LevelSanity / 放置测试用）。
func feet_point() -> Vector2:
	return global_position


func get_persistent_state() -> Dictionary:
	return {"destroyed": _destroyed}


func apply_persistent_state(state: Dictionary) -> void:
	if bool(state.get("destroyed", false)) and not _destroyed:
		_destroyed = true
		queue_free()


class _PropCrackOverlay extends Node2D:
	var prop_rect := Rect2(-10, -18, 20, 18)
	var material_kind: StringName = &"stone"
	var severity := 0.65
	var ember_alpha := 0.0
	var seed_id := 1


	func _draw() -> void:
		Fx.draw_fracture_cracks(self, prop_rect, severity, material_kind, seed_id)
		if ember_alpha > 0.02:
			var center := prop_rect.position + prop_rect.size * Vector2(0.5, 0.56)
			draw_circle(center, minf(prop_rect.size.x, prop_rect.size.y) * 0.22,
					Color(1.0, 0.42, 0.08, ember_alpha * 0.45))
			draw_line(center + Vector2(-4.0, -3.0), center + Vector2(3.5, 2.5),
					Color(1.0, 0.72, 0.22, ember_alpha * 0.88), 1.1, true)
