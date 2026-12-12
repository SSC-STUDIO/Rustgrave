extends Node2D
## Fx autoload: presentation-only particle effects — drifting embers, dust
## puffs, weapon-hit sparks, rust debris, and toxin bubbles. Pure visuals,
## never gameplay state. Headless runs and missing art degrade silently.
##
## Particles are lightweight self-managing Node2D/Polygon2D squares or
## Sprite2D sheet cuts (no GPUParticles2D). One-shot effects parent here in
## world space and free themselves; attach_ember parents to its target so
## scene reloads clean it up automatically.

## 高清特效表保留原逻辑帧尺寸，缺图时仍能使用程序化特效。
const VfxTextures := preload("res://scripts/visuals/vfx_textures.gd")

## One-shot particles live under this autoload, which sits early in the tree
## (autoloads come before the current scene), so z_index must lift them above
## scene content to stay visible.
const FX_Z := 100
const MOTE_CAP := 48
const RING_CAP := 4
const SHARD_CAP := 44
## 精灵火花 / 一次性帧动画的同屏上限（预算表见 CombatRules.BUDGET）。超出时火花
## 退化为池化小方块，尸体动画直接跳过；两者都只是表现，不影响逻辑。
const SPARK_CAP := 6
const ONESHOT_CAP := 8
const HEAT_LICK_NAME := "HeatLick"

const EMBER_FIELD_NAME := "FxEmberField"

## 环境打击（火球撞地 / 剑刃扫墙）走 ImpactCatalog 的表现表；痕迹放进每个世界
## 自己的 DecalField（环形复用，上限 24）。
const ImpactCatalog := preload("res://scripts/data/impact_catalog.gd")
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const DecalField := preload("res://scripts/world/decal_field.gd")

var _headless := false
var _weaponhit_sheet: Texture2D = null
var _brightfire_sheet: Texture2D = null
var _blast_frame_cache: Array[Texture2D] = []
var _debris_frame_cache: Array[Texture2D] = []
var _dust_frame_cache: Array[Texture2D] = []
var _pool_root: Node2D
var _motes: Array[PooledMote] = []
var _rings: Array[PooledRing] = []
var _shards: Array[ShatterShard] = []
var _mote_cursor := 0
var _ring_cursor := 0
var _shard_cursor := 0
var _live_sparks := 0
var _live_oneshots := 0
## 环境打击计数（headless 也记）：测试用它验证火球撞地只触发一次、
## 剑刃每刀对同一面只触发一次。
var _impact_count := 0
var _last_impact: Dictionary = {}
var _decal_field: Node = null
static var _additive: CanvasItemMaterial = null


static func next_slot(cursor: int, cap: int) -> int:
	if cap <= 0:
		return 0
	return posmod(cursor, cap)


## 预算判定：live 未满才允许再生成一个临时节点。
static func has_room(live: int, cap: int) -> bool:
	return live < cap


## 池是否需要重建：池已离树 / 还没建过 / 它挂的宿主不是当前世界的特效节点。
static func pool_needs_rebuild(pool_alive: bool, has_motes: bool, pool_parent: Object,
		host: Object) -> bool:
	return not pool_alive or not has_motes or pool_parent != host


## 同屏临时节点的实时数目（测试 / 诊断读）。headless 恒为 0。
func live_sparks() -> int:
	return _live_sparks


func live_oneshots() -> int:
	return _live_oneshots


func _on_spark_gone() -> void:
	_live_sparks = maxi(0, _live_sparks - 1)


func _on_oneshot_gone() -> void:
	_live_oneshots = maxi(0, _live_oneshots - 1)


## 爆破帧序列（AI 生成的黑底加法混合序列）。没有图集时返回空数组，
## explosion() 仍走原来的程序化粒子，不会因为缺图而报错。
func _blast_frames() -> Array[Texture2D]:
	return _sheet_frames("explosion", _blast_frame_cache)


## 把一张 256 格的水平序列图集切成 AtlasTexture 帧。
## 图集缺失时返回空数组，调用方退回程序化粒子，不会报错。
func _sheet_frames(set_name: String, cache: Array[Texture2D]) -> Array[Texture2D]:
	if cache.is_empty():
		var path := "res://assets/hd/vfx/%s_sheet.png" % set_name
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				var cell := 256
				var count := int(tex.get_width() / cell)
				for i in count:
					var at := AtlasTexture.new()
					at.atlas = tex
					at.region = Rect2(i * cell, 0, cell, cell)
					cache.append(at)
	return cache


## 把冲击传给所有存活碎片：爆破气浪掀飞附近的碎块。
##
## 爆破表现此前只生成新粒子，已经飞出去的碎片完全不受影响，所以连锁爆破时
## 满地碎片纹丝不动，气浪读不出来。
func push_shards(from: Vector2, power: float) -> void:
	if _headless:
		return
	for shard in _shards:
		if is_instance_valid(shard) and shard.alive:
			shard.impulse(from, power)


func burst_cap() -> int:
	return 0 if _headless else MOTE_CAP


func burst_live_count() -> int:
	if _headless:
		return 0
	var n := 0
	for mote in _motes:
		if is_instance_valid(mote) and mote.alive:
			n += 1
	return n


## Shared additive material so night CanvasModulate cannot crush 2px motes.
static func additive_mat() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		set_process(false)
		return
	# HD painterly VFX（缺文件返回 null，使用者走程序化回退）。
	_weaponhit_sheet = VfxTextures.weaponhit_sheet()
	_brightfire_sheet = VfxTextures.brightfire_sheet()


## One-shot particles must render inside the world viewport. The level runs in
## GamePresentation's 640×360 SubViewport with its own World2D and camera, so
## anything parented to this autoload would sit in root-window space and never
## line up with the knight. Fall back to self for standalone scenes (TestArena).
func _effects_host() -> Node:
	var scene_tree := get_tree()
	if scene_tree != null and scene_tree.get_first_node_in_group("game_world") != null:
		var host := GameContext.world_effects()
		if host != null and host.is_inside_tree():
			return host
	return self


## Persistent embers drifting around a living actor (the ember knight keeps
## its trail). Idempotent: repeated calls never stack. The emitter parents to
## the target so death / reload_scene clears it with the target itself.
func attach_ember(target: Node2D) -> void:
	if _headless or target == null or not is_instance_valid(target):
		return
	if target.get_node_or_null(EMBER_FIELD_NAME) != null:
		return
	var field := EmberField.new()
	field.name = EMBER_FIELD_NAME
	field.sheet = _brightfire_sheet
	target.add_child(field)


## Dust kicked up by landing or dashing. Routed through the capped pixel pool.
func dust_puff(pos: Vector2, dir: float = 0.0) -> void:
	burst(&"dust", pos, dir)


## Weapon-hit flash: sprite sheet when present, otherwise pooled sparks.
func hit_sparks(pos: Vector2) -> void:
	if _headless:
		return
	if _weaponhit_sheet == null or not has_room(_live_sparks, SPARK_CAP):
		burst(&"spark", pos)
		return
	var spark := HitSpark.new(_weaponhit_sheet)
	spark.position = pos
	spark.z_index = FX_Z
	_live_sparks += 1
	spark.tree_exited.connect(_on_spark_gone)
	_effects_host().add_child(spark)


## Rust debris bursting out of a destroyed enemy.
func rust_debris(pos: Vector2) -> void:
	burst(&"rust", pos)


## 命中反馈矩阵的 Fx 出口：spark / debris 取自 CombatRules.HIT_FEEL 的种类名。
## 全部走预算池（sheet 火花走 SPARK_CAP），headless 什么也不建。
func hit_effect(spark: StringName, debris: StringName, ring: bool, pos: Vector2,
		dir: float = 0.0) -> void:
	if _headless:
		return
	match spark:
		&"sheet":
			hit_sparks(pos)
		&"metal", &"bone", &"ghost":
			burst(spark, pos, dir)
	match debris:
		&"rust":
			rust_debris(pos)
		&"bone", &"ghost":
			burst(debris, pos, dir + PI * 0.5)
	if ring:
		burst(&"ring", pos)


## 环境打击的累计次数与最后一次（材质/位置/分量），headless 下也可用。
func impact_count() -> int:
	return _impact_count


func last_impact() -> Dictionary:
	return _last_impact


func decal_field() -> Node:
	return _decal_field


func reset_impact_counters() -> void:
	_impact_count = 0
	_last_impact = {}


## 环境打击（火球撞地/墙、剑刃扫到地面/墙体）。只做表现，不造成伤害：
## 火花 + 碎屑 + 材质贴花 + 短辉光 + 音效 + 轻微震动，全部走现有预算池。
## headless 只记 impact_count/last_impact，不建任何节点。
## allow_decal=false 用于浮空碎裂源（避免砖块或道具破碎后贴花悬在半空）。
func impact(material: StringName, pos: Vector2, normal: Vector2 = Vector2.UP,
		weight: StringName = &"light", allow_decal: bool = true) -> void:
	var prof := ImpactCatalog.profile(material)
	var scale := ImpactCatalog.weight_scale(weight)
	_impact_count += 1
	_last_impact = {"material": material, "pos": pos, "weight": weight, "scale": scale}
	if _headless:
		return
	var dir := normal.angle()
	var spark := StringName(prof["spark"])
	var debris := StringName(prof["debris"])
	_impact_burst(spark, pos, dir, scale)
	if debris != &"none" and debris != spark:
		# 碎屑用 debris_* 变体：受重力、在地面真实弹跳后再停住淡出。
		_impact_burst(debris_burst_kind(debris), pos + normal * 2.0, dir, scale)
	if scale >= 1.4:
		burst(&"dust_heavy", pos + normal * 3.0, dir)
	if allow_decal:
		_spawn_decals(StringName(prof["decal"]), material, pos, normal, scale)
	# 余烬类材质再补两粒飘起来的火点：砸地之后不是一瞬就干净。
	if material == &"dirt" or material == &"stone" or material == &"metal":
		burst(&"ember", pos + normal * -3.0, dir)
	_spawn_impact_flash(pos, prof["light"] as Color, float(prof["energy"]) * scale)
	var sfx := StringName(prof["sfx"])
	if sfx != &"":
		Sfx.play_at(sfx, pos, 0.1, float(prof["volume_db"]))
	Juice.shake(float(prof["shake"]) * scale, 90)


## 冲击波环（替代早期圆点环，支持可调半径与色调）。
func shockwave(pos: Vector2, max_radius: float = 30.0,
		tint: Color = Color(1.0, 0.84, 0.56), life: float = 0.28) -> void:
	if _headless:
		return
	_ensure_pool()
	_fire_ring(pos, max_radius, tint, life)


## 强光冲击核心。
func explosion_flash(pos: Vector2, radius: float = 40.0,
		tint: Color = Color(1.0, 0.74, 0.34)) -> void:
	if _headless:
		return
	var host := _effects_host()
	if host == null or not is_instance_valid(host):
		return
	var scale_e := clampf(radius / 32.0, 0.75, 1.85)
	var flash := ImpactFlash.new(tint, scale_e, maxf(18.0, radius * 0.78), 0.16)
	flash.position = pos
	host.add_child(flash)


## 向下方实体地面射线投影，把灼痕 / 碎砾贴花落在实际地面而非半空。
func stamp_floor_decal(kind: StringName, material: StringName, origin: Vector2,
		max_drop: float = 84.0, scale: float = 1.0) -> void:
	if _headless or kind == &"none":
		return
	var host := _effects_host()
	if not (host is Node2D) or not host.is_inside_tree():
		return
	var world := (host as Node2D).get_world_2d()
	if world == null or world.direct_space_state == null:
		return
	var query := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0.0, max_drop), 1)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	_spawn_decals(kind, material, hit["position"] as Vector2, hit.get("normal", Vector2.UP) as Vector2, scale)


## 爆破多层演出：冲击波 + 火球核心闪光 + 翻滚黑烟 + 放射火星 + 余烬 + 地表焦坑。
func explosion(pos: Vector2, radius: float, material: StringName = &"metal") -> void:
	if _headless:
		return
	_ensure_pool()
	shockwave(pos, maxf(28.0, radius * 1.18), Color(1.0, 0.78, 0.42), 0.32)
	# 帧序列是爆破的主体表现：火球从白热核心长到烟尘散尽。
	# 之前只有 10 烟 + 8 火花 + 4 余烬，在 HD 画面上读起来像一小团灰。
	var frames := _blast_frames()
	if not frames.is_empty():
		var blast := BlastFrames.new(frames, 16.0, radius, 0.22)
		blast.position = pos
		blast.z_index = FX_Z
		_live_oneshots += 1
		blast.tree_exited.connect(_on_oneshot_gone)
		_effects_host().add_child(blast)
	# 碎片飞溅与烟尘帧：之前这两层只靠程序化粒子，HD 画面上读不出体积。
	var debris := _sheet_frames("debris_burst", _debris_frame_cache)
	if not debris.is_empty():
		var d := BlastFrames.new(debris, 14.0, radius * 1.15, 0.05)
		d.position = pos
		d.z_index = FX_Z
		_live_oneshots += 1
		d.tree_exited.connect(_on_oneshot_gone)
		_effects_host().add_child(d)
	var dust := _sheet_frames("dust_puff", _dust_frame_cache)
	if not dust.is_empty():
		var p := BlastFrames.new(dust, 9.0, radius * 1.5, 0.35)
		p.position = pos + Vector2(0.0, radius * 0.25)
		p.z_index = FX_Z - 1
		_live_oneshots += 1
		p.tree_exited.connect(_on_oneshot_gone)
		_effects_host().add_child(p)
	explosion_flash(pos, radius, Color(1.0, 0.72, 0.30))
	for i in 10:
		var ang := TAU * float(i) / 10.0 + randf_range(-0.22, 0.22)
		_fire_mote(&"blast_smoke", pos + Vector2(cos(ang), sin(ang)) * randf_range(2.0, 7.0), ang)
	for i in 8:
		var ang := TAU * float(i) / 8.0 + randf_range(-0.2, 0.2)
		_fire_mote(&"metal", pos, ang)
	for _i in 4:
		_fire_mote(&"ember", pos + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 4.0)), -PI * 0.5 + randf_range(-0.8, 0.8))
	stamp_floor_decal(&"scorch", material, pos, radius * 1.35 + 18.0, clampf(radius / 28.0, 1.0, 2.0))
	Juice.shake(clampf(radius * 0.14, 3.2, 7.5), 160)


## 物理实体碎裂：将精灵/岩块原贴图沿非规则多边形切缝炸裂成带旋转与重力弹跳的真碎片。
func shatter_texture(tex: Texture2D, src_rect: Rect2, world_center: Vector2,
		impulse_origin: Vector2, material: StringName, sprite_scale: Vector2 = Vector2.ONE,
		tint: Color = Color.WHITE, grid_cols: int = 3, grid_rows: int = 3,
		delay_base: float = 0.0, power: float = 1.0) -> void:
	if _headless or tex == null:
		return
	_ensure_pool()
	if _shards.is_empty():
		return
	var rect := src_rect
	if not rect.has_area():
		rect = Rect2(Vector2.ZERO, tex.get_size())
	var cols := clampi(grid_cols, 1, 4)
	var rows := clampi(grid_rows, 1, 4)
	var world_size := Vector2(rect.size.x * absf(sprite_scale.x), rect.size.y * absf(sprite_scale.y))
	if world_size.x < 2.0 or world_size.y < 2.0:
		return
	var flip_x := sprite_scale.x < 0.0
	var flip_y := sprite_scale.y < 0.0
	# 生成 (cols+1) x (rows+1) 的轻微扰动归一化顶点网格，切出自然不规则的多边形碎块。
	var grid: Array = []
	for gy in rows + 1:
		var row_pts: Array[Vector2] = []
		var base_y := float(gy) / float(rows)
		for gx in cols + 1:
			var base_x := float(gx) / float(cols)
			var jx := 0.0 if (gx == 0 or gx == cols) else randf_range(-0.24, 0.24) / float(cols)
			var jy := 0.0 if (gy == 0 or gy == rows) else randf_range(-0.24, 0.24) / float(rows)
			row_pts.append(Vector2(clampf(base_x + jx, 0.0, 1.0), clampf(base_y + jy, 0.0, 1.0)))
		grid.append(row_pts)
	for cy in rows:
		for cx in cols:
			var n00: Vector2 = grid[cy][cx]
			var n10: Vector2 = grid[cy][cx + 1]
			var n11: Vector2 = grid[cy + 1][cx + 1]
			var n01: Vector2 = grid[cy + 1][cx]
			var norms: Array[Vector2] = [n00, n10, n11, n01]
			var center_n := (n00 + n10 + n11 + n01) * 0.25
			var poly := PackedVector2Array()
			var uvs := PackedVector2Array()
			for n in norms:
				var lp := Vector2((n.x - center_n.x) * world_size.x, (n.y - center_n.y) * world_size.y)
				var uv_x := rect.position.x + ((1.0 - n.x) if flip_x else n.x) * rect.size.x
				var uv_y := rect.position.y + ((1.0 - n.y) if flip_y else n.y) * rect.size.y
				poly.append(lp)
				uvs.append(Vector2(uv_x, uv_y))
			var launch_pos := world_center + Vector2((center_n.x - 0.5) * world_size.x, (center_n.y - 0.5) * world_size.y)
			var out := launch_pos - impulse_origin
			if out.length_squared() < 4.0:
				out = Vector2((center_n.x - 0.5) * 2.0, center_n.y - 0.85)
			var dir := out.normalized()
			var vel := Vector2(
				dir.x * randf_range(55.0, 125.0) + (center_n.x - 0.5) * 65.0 + randf_range(-20.0, 20.0),
				dir.y * randf_range(35.0, 85.0) - randf_range(40.0, 115.0) * (0.25 if delay_base > 0.01 else 1.0)
			) * power
			if delay_base > 0.01:
				# 塌落方块：先微崩再受重力下坠，不要朝上炸飞。
				vel.x *= 0.38
				vel.y = randf_range(-18.0, 28.0)
			var shard: ShatterShard = _shards[_shard_cursor]
			_shard_cursor = next_slot(_shard_cursor + 1, _shards.size())
			if is_instance_valid(shard):
				shard.launch(tex, poly, uvs, tint, launch_pos, vel, material,
						delay_base + float(rows - 1 - cy) * 0.014)


## 通用材质裂纹绘制器：道具与裂石板共用的分支断裂 + 高光棱角 + 剥落缺口。
static func draw_fracture_cracks(canvas: CanvasItem, rect: Rect2, ratio: float,
		material: StringName, seed_id: int) -> void:
	var sev := clampf(ratio, 0.15, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id
	var dark := Color(0.05, 0.04, 0.05, 0.90)
	var rim := Color(0.76, 0.74, 0.70, 0.45)
	if material == &"metal":
		dark = Color(0.06, 0.05, 0.07, 0.92)
		rim = Color(0.84, 0.89, 0.94, 0.52)
	elif material == &"wet":
		dark = Color(0.05, 0.10, 0.08, 0.88)
		rim = Color(0.42, 0.72, 0.62, 0.42)
	var count := 2 + int(round(sev * 4.0))
	for i in count:
		var start := Vector2(
			lerpf(rect.position.x + rect.size.x * 0.14, rect.end.x - rect.size.x * 0.14, rng.randf()),
			lerpf(rect.position.y + rect.size.y * 0.12, rect.end.y - rect.size.y * 0.14, rng.randf()))
		var base_ang := rng.randf_range(-0.9, 0.9) + (PI * 0.5 if i % 2 == 0 else 0.0)
		var seg_len := lerpf(rect.size.length() * 0.14, rect.size.length() * 0.28, sev)
		var p1 := start + Vector2(cos(base_ang), sin(base_ang)) * (seg_len * 0.55)
		var ang2 := base_ang + rng.randf_range(-0.65, 0.65)
		var p2 := p1 + Vector2(cos(ang2), sin(ang2)) * (seg_len * 0.6)
		p1.x = clampf(p1.x, rect.position.x + 1.0, rect.end.x - 1.0)
		p1.y = clampf(p1.y, rect.position.y + 1.0, rect.end.y - 1.0)
		p2.x = clampf(p2.x, rect.position.x + 1.0, rect.end.x - 1.0)
		p2.y = clampf(p2.y, rect.position.y + 1.0, rect.end.y - 1.0)
		var w := 1.05 + sev * 0.75
		canvas.draw_line(start, p1, dark, w, true)
		canvas.draw_line(p1, p2, Color(dark.r, dark.g, dark.b, dark.a * 0.8), maxf(0.75, w * 0.68), true)
		canvas.draw_line(start + Vector2(0.7, 0.7), p1 + Vector2(0.7, 0.7), rim, 0.75, true)
		if sev > 0.45:
			var fork := p1 + Vector2(cos(base_ang - 0.85), sin(base_ang - 0.85)) * (seg_len * 0.42)
			fork.x = clampf(fork.x, rect.position.x + 1.0, rect.end.x - 1.0)
			fork.y = clampf(fork.y, rect.position.y + 1.0, rect.end.y - 1.0)
			canvas.draw_line(p1, fork, dark, maxf(0.7, w * 0.55), true)
			if i < 2:
				var chip := PackedVector2Array([
					p1, p1 + Vector2(2.2, 0.6), p1 + Vector2(0.8, 2.3),
				])
				canvas.draw_colored_polygon(chip, Color(0.04, 0.03, 0.04, 0.82))


## 火花/碎屑的口径：碎屑用 debris_* 变体（会落地），火花保持短促。
static func debris_burst_kind(kind: StringName) -> StringName:
	match kind:
		&"dirt":
			return &"debris_dirt"
		&"stone":
			return &"debris_stone"
		&"metal", &"rust":
			return &"debris_metal"
		&"wood":
			return &"debris_wood"
		&"wet", &"wetsplash":
			return &"debris_wet"
	return kind


func _impact_burst(kind: StringName, pos: Vector2, dir: float, scale: float) -> void:
	var times := 1 if scale < 1.4 else 2
	for _i in times:
		burst(kind, pos + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)), dir)


func _spawn_decals(kind: StringName, material: StringName, pos: Vector2, normal: Vector2,
		scale: float) -> void:
	if kind == &"none":
		return
	var host := _effects_host()
	if host == null or not is_instance_valid(host):
		return
	if _decal_field == null or not is_instance_valid(_decal_field) \
			or _decal_field.get_parent() != host:
		if is_instance_valid(_decal_field):
			_decal_field.queue_free()
		_decal_field = DecalField.new()
		host.add_child(_decal_field)
	_decal_field.call(&"add", kind, material, pos, normal, scale)


func _spawn_impact_flash(pos: Vector2, tint: Color, energy: float) -> void:
	if energy <= 0.02:
		return
	var flash := ImpactFlash.new(tint, clampf(energy, 0.15, 1.4))
	flash.position = pos
	_effects_host().add_child(flash)


## Budgeted smooth particle burst. Headless creates nothing. Exhausted slots recycle.
func burst(kind: StringName, pos: Vector2, dir: float = 0.0) -> void:
	if _headless:
		return
	_ensure_pool()
	if kind == &"ring":
		_fire_ring(pos)
		return
	var count := 5
	if kind == &"rust":
		count = 6
	elif kind == &"spark" or kind == &"ghost":
		count = 4
	elif kind == &"trail":
		count = 4
	elif kind == &"dirt" or kind == &"stone" or kind == &"wetsplash":
		count = 8
	elif kind == &"wood":
		count = 6
	elif kind == &"ember":
		count = 3
	elif kind == &"dust_heavy" or kind == &"blast_smoke":
		count = 6
	elif kind == &"debris_dirt" or kind == &"debris_stone" or kind == &"debris_metal" \
			or kind == &"debris_wood" or kind == &"debris_wet":
		count = 5
	for i in count:
		var at := pos
		var aim := dir
		if kind == &"trail":
			at = pos + Vector2(cos(dir), sin(dir)) * (5.0 * float(i))
		else:
			aim = dir + randf_range(-0.75, 0.75)
		_fire_mote(kind, at, aim)


func attach_heat_lick(target: Node2D) -> void:
	if _headless or target == null or not is_instance_valid(target):
		return
	if target.get_node_or_null(HEAT_LICK_NAME) != null:
		return
	var lick := HeatLick.new()
	lick.name = HEAT_LICK_NAME
	lick.position = Vector2(18.0, -24.0)
	target.add_child(lick)


func detach_heat_lick(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var lick := target.get_node_or_null(HEAT_LICK_NAME)
	if lick != null:
		lick.queue_free()


func _ensure_pool() -> void:
	if _headless:
		return
	var host := _effects_host()
	# 池必须挂在「当前世界」的特效节点下：标题界面 / 两个世界之间的空档里第一次
	# burst 会把池挂到自动加载（根窗口坐标系），之后再用就画在错的视口里。
	# 所以宿主变了（或旧池已离树）就整池重建。
	var alive := is_instance_valid(_pool_root) and _pool_root.is_inside_tree()
	var parent: Object = _pool_root.get_parent() if alive else null
	if not pool_needs_rebuild(alive, not _motes.is_empty(), parent, host):
		return
	if is_instance_valid(_pool_root):
		_pool_root.queue_free()
	_motes.clear()
	_rings.clear()
	_shards.clear()
	_mote_cursor = 0
	_ring_cursor = 0
	_shard_cursor = 0
	_pool_root = Node2D.new()
	_pool_root.name = "FxPool"
	_pool_root.z_index = FX_Z
	host.add_child(_pool_root)
	for i in MOTE_CAP:
		var mote := PooledMote.new()
		mote.name = "Mote%d" % i
		_pool_root.add_child(mote)
		_motes.append(mote)
	for i in RING_CAP:
		var ring := PooledRing.new()
		ring.name = "Ring%d" % i
		_pool_root.add_child(ring)
		_rings.append(ring)
	for i in SHARD_CAP:
		var shard := ShatterShard.new()
		shard.name = "Shard%d" % i
		_pool_root.add_child(shard)
		_shards.append(shard)


func _fire_mote(kind: StringName, pos: Vector2, dir: float) -> void:
	if _motes.is_empty():
		return
	var mote: PooledMote = _motes[_mote_cursor]
	_mote_cursor = next_slot(_mote_cursor + 1, _motes.size())
	if is_instance_valid(mote):
		mote.launch(kind, pos, dir)


func _fire_ring(pos: Vector2, max_radius: float = 28.0,
		tint: Color = Color(1.0, 0.85, 0.58), life: float = 0.28) -> void:
	if _rings.is_empty():
		return
	var ring: PooledRing = _rings[_ring_cursor]
	_ring_cursor = next_slot(_ring_cursor + 1, _rings.size())
	if is_instance_valid(ring):
		ring.launch(pos, max_radius, tint, life)


## 世界坐标一次性帧动画（敌人死亡尸体动画/烟雾等）。播完自毁；headless 或
## 空帧列表时静默退化——调用方逻辑（queue_free 等）不受影响。
## `pos` 为脚底世界坐标；`baseline` 为帧画布内容的基线偏移
## （centered Sprite：-(画布高/2 - 底部透明边距)）。
func play_frames_once(frames: Array[Texture2D], pos: Vector2, fps: float,
		flip: bool = false, baseline: float = 0.0) -> void:
	if _headless or frames.is_empty() or not has_room(_live_oneshots, ONESHOT_CAP):
		return
	var player := OneShotFrames.new(frames, fps)
	player.position = pos + Vector2(0.0, baseline)
	player.flip_h = flip
	player.z_index = FX_Z
	_live_oneshots += 1
	player.tree_exited.connect(_on_oneshot_gone)
	_effects_host().add_child(player)


## 通用敌人死亡烟雾（Gothicvania cemetery 5 帧，44x52，底部留白 2px）。
func enemy_death_smoke(pos: Vector2) -> void:
	play_frames_once(CharFrames.anim("fx_enemy_death", "death"), pos, 12.0, false, -24.0)


## 毒池气泡：从池面上升的 1–2px 酸液泡，整数像素、竖直上升（带 1px 内摆动）。
## 以前这里用 Kenney 的 `20_magicbubbles` 彩色粒子喷溅表，再缩到 0.06–0.1 倍：
## 缩小后是一团乱码白点，玩家会误读成"明明没下雨却有雨滴打在水面"（用户报告）。
## 现在改用程序化像素泡；`tint` 跟池子的液面/毒雾一致（第 4 章橙色冷却液也成立）。
const BUBBLE_CAP := 16


func toxin_bubbles(parent: Node2D, rect: Rect2, tint: Color = Color(0.55, 0.95, 0.62)) -> void:
	if _headless:
		return
	if parent == null or not is_instance_valid(parent):
		return
	var alive := 0
	for child in parent.get_children():
		if child is ToxinBubble:
			alive += 1
	if alive >= BUBBLE_CAP:
		return
	var bubble := ToxinBubble.new(tint)
	bubble.position = rect.position + Vector2(randf() * rect.size.x, randf() * rect.size.y)
	parent.add_child(bubble)


## 爆破帧序列播放器：加法混合 + 按世界半径缩放 + 播完自毁。
##
## 帧来自 assets/hd/vfx/explosion_sheet.png（AI 生成、黑底、逐帧亮度递减
## 254→238→221→191→151，即白热核心到消散烟尘）。黑底 + 加法混合 = 不需要
## alpha 通道，也就没有抠图毛边。
class BlastFrames extends Sprite2D:
	var _frames: Array[Texture2D] = []
	var _fps := 14.0
	var _age := 0.0
	var _hold := 0.0

	func _init(frames: Array[Texture2D], fps: float, world_radius: float, hold: float) -> void:
		_frames = frames
		_fps = maxf(fps, 0.001)
		_hold = hold
		texture = _frames[0]
		centered = true
		material = Fx.additive_mat()
		texture_filter = DensityTextures.preferred_canvas_filter()
		# 帧里的爆破大约占画布 40%，所以按 2.2 倍把可见半径撑到 world_radius。
		var cell := float(_frames[0].get_width())
		scale = Vector2.ONE * maxf(0.05, world_radius * 2.2 / maxf(cell, 1.0))

	func _process(delta: float) -> void:
		_age += delta
		var idx := int(_age * _fps)
		if idx >= _frames.size():
			# 末帧再停留一会再消失：烟尘散尽需要时间，
			# 硬切会让爆破看起来是被关掉而不是燃尽。
			if _age * _fps >= _frames.size() + _hold * _fps:
				queue_free()
			return
			idx = _frames.size() - 1
		if texture != _frames[idx]:
			texture = _frames[idx]


## 一次性帧序列播放器：固定 fps 播完即自由，随当前显示设置选用柔和过滤。
class OneShotFrames extends Sprite2D:
	var _frames: Array[Texture2D] = []
	var _fps := 12.0
	var _age := 0.0


	func _init(frames: Array[Texture2D], fps: float) -> void:
		_frames = frames
		_fps = maxf(fps, 0.001)
		texture = _frames[0]
		centered = true
		texture_filter = DensityTextures.preferred_canvas_filter()


	func _process(delta: float) -> void:
		_age += delta
		var idx := int(_age * _fps)
		if idx >= _frames.size():
			queue_free()
			return
		if texture != _frames[idx]:
			texture = _frames[idx]


## Spawns and owns up to six drifting embers around the target's body.
## Actor origins sit near the feet, so embers spread upward and sideways.
class EmberField extends Node2D:
	const MAX_EMBERS := 3
	const SPAWN_INTERVAL := 0.7

	## brightfire 帧动画表（可为 null → EmberBit 回退为色块方形）。
	var sheet: Texture2D = null

	var _accum := 0.25


	func _process(delta: float) -> void:
		_accum += delta
		if _accum >= SPAWN_INTERVAL and get_child_count() < MAX_EMBERS:
			_accum = 0.0
			var bit := EmberBit.new(sheet)
			bit.position = Vector2(randf_range(-8.0, 8.0), randf_range(-40.0, -12.0))
			add_child(bit)


## One rising, swaying, fading ember. With the brightfire sheet available it
## plays a tiny flame-lick animation; otherwise an orange square (2-3 px).
class EmberBit extends Node2D:
	## brightfire: 8x8 grid of 100px frames, 61 frames populated.
	const SHEET_HFRAMES := 8
	const SHEET_VFRAMES := 8
	const SHEET_FRAME_COUNT := 61
	const FRAME_STEP := 0.09

	var _age := 0.0
	var _lifetime := 2.0
	var _rise := 8.0
	var _sway_amp := 6.0
	var _sway_freq := 2.0
	var _phase := 0.0
	var _sheet: Texture2D = null
	var _sprite: Sprite2D = null
	var _frame_start := 0


	func _init(sheet: Texture2D = null) -> void:
		_sheet = sheet
		_lifetime = randf_range(1.5, 3.0)
		_rise = randf_range(5.0, 12.0)
		_sway_amp = randf_range(4.0, 10.0)
		_sway_freq = randf_range(1.5, 3.5)
		_phase = randf() * TAU


	func _ready() -> void:
		if _sheet != null:
			_sprite = Sprite2D.new()
			_sprite.texture = _sheet
			_sprite.hframes = SHEET_HFRAMES
			_sprite.vframes = SHEET_VFRAMES
			_frame_start = randi_range(0, SHEET_FRAME_COUNT - 1)
			_sprite.frame = _frame_start
			# 100px 帧里的火苗 ~20px 高；缩到 ~5px 的余烬尺度。
			var s := randf_range(0.035, 0.055)
			_sprite.scale = Vector2(s, s)
			_sprite.modulate = Color(1.0, 0.62, 0.38, 0.55)
			add_child(_sprite)
			return
		var half := randf_range(1.0, 1.5)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(-half, -half), Vector2(half, -half),
			Vector2(half, half), Vector2(-half, half),
		])
		poly.color = Palette.EMBER.lerp(Palette.TOXIC, randf() * 0.7)
		add_child(poly)


	func _process(delta: float) -> void:
		_age += delta
		if _age >= _lifetime:
			queue_free()
			return
		position.y -= _rise * delta
		position.x += sin(_age * _sway_freq + _phase) * _sway_amp * delta
		if _sprite != null:
			_sprite.frame = (_frame_start + int(_age / FRAME_STEP)) % SHEET_FRAME_COUNT
		var k := _age / _lifetime
		modulate.a = minf(k * 8.0, 1.0) * (1.0 - k)


## 一次性短辉光：平滑高光核心 + 材质暖光晕，快速烧灭。
class ImpactFlash extends Node2D:
	var _life := 0.11
	var _radius := 16.0
	var _age := 0.0
	var _tint := Color.WHITE
	var _energy := 0.6


	func _init(tint: Color, energy: float, radius: float = 16.0, life: float = 0.11) -> void:
		_tint = tint
		_energy = energy
		_radius = maxf(8.0, radius)
		_life = maxf(0.04, life)
		z_index = FX_Z - 1


	func _ready() -> void:
		material = Fx.additive_mat()


	func _process(delta: float) -> void:
		_age += delta
		if _age >= _life:
			queue_free()
			return
		var k := _age / _life
		modulate.a = pow(1.0 - k, 1.6)
		queue_redraw()


	func _draw() -> void:
		var k := clampf(_age / _life, 0.0, 1.0)
		var strength := clampf(_energy, 0.15, 1.85)
		var d := _radius * lerpf(1.3, 2.5, k)
		var outer := Color(_tint.r, _tint.g, _tint.b, 0.42 * minf(strength, 1.3))
		var core := Color(minf(_tint.r + 0.35, 1.0), minf(_tint.g + 0.3, 1.0), minf(_tint.b + 0.25, 1.0), 0.72 * minf(strength, 1.25))
		FxParticles.draw_glow(self, Vector2.ZERO, d, outer)
		if k < 0.65:
			FxParticles.draw_glow(self, Vector2.ZERO, d * 0.48, core)


## Recycled spark / smoke / rubble mote. Hidden until launch; never queue_free.
class PooledMote extends Node2D:
	const MODE_STREAK := 0
	const MODE_GLOW_ASH := 1
	const MODE_SMOKE := 2
	const MODE_DEBRIS := 3
	const MODE_WISP := 4

	var alive := false
	var _mode := MODE_STREAK
	var _settle := false
	var _settled := false
	var _bounces := 0
	var _restitution := 0.32
	var _drag := 1.2
	var _vel := Vector2.ZERO
	var _drift := Vector2.ZERO
	var _ang_vel := 0.0
	var _age := 0.0
	var _life := 0.45
	var _grav := 90.0
	var _size := 4.0
	var _variant := 0
	var _color := Color.WHITE
	var _hi_color := Color.WHITE
	var _pts := PackedVector2Array()


	func _ready() -> void:
		visible = false
		set_process(false)


	func launch(kind: StringName, pos: Vector2, dir: float) -> void:
		alive = true
		visible = true
		set_process(true)
		_age = 0.0
		_settle = false
		_settled = false
		_bounces = 0
		_restitution = 0.32
		_drag = 1.1
		_ang_vel = 0.0
		rotation = randf() * TAU
		_drift = pos
		position = pos
		modulate.a = 1.0
		_variant = randi() % 8
		match kind:
			&"rust":
				_setup_debris(randf_range(0.55, 0.9), 420.0, randf_range(44.0, 96.0),
						randf_range(26.0, 62.0), Palette.RUST_LIGHT.lerp(Palette.RUST_DARK, 0.35 + randf() * 0.35),
						0.44, randf() * TAU, false)
			&"spark":
				_mode = MODE_STREAK
				material = Fx.additive_mat()
				_life = randf_range(0.22, 0.38)
				_grav = 40.0
				_drag = 2.6
				_size = randf_range(5.5, 9.0)
				_vel = Vector2(cos(dir), sin(dir)) * randf_range(38.0, 92.0)
				_vel.y -= randf_range(16.0, 42.0)
				_color = Palette.EMBER
			&"trail":
				_mode = MODE_STREAK
				material = Fx.additive_mat()
				_life = randf_range(0.12, 0.20)
				_grav = 0.0
				_drag = 3.5
				_size = 5.5
				_vel = Vector2(cos(dir), sin(dir)) * 18.0
				_color = Color(1.0, 0.92, 0.78)
			&"metal":
				_mode = MODE_STREAK
				material = Fx.additive_mat()
				_life = randf_range(0.16, 0.30)
				_grav = 110.0
				_drag = 1.8
				_size = randf_range(7.0, 12.5)
				_vel = Vector2(cos(dir), sin(dir)) * randf_range(72.0, 145.0)
				_vel.y -= randf_range(12.0, 44.0)
				_color = Color(1.0, 0.94, 0.66)
			&"bone":
				_setup_debris(randf_range(0.5, 0.8), 460.0, randf_range(34.0, 78.0),
						randf_range(28.0, 56.0), Color(0.84, 0.79, 0.68), 0.36, dir, true)
			&"ghost":
				_mode = MODE_WISP
				material = Fx.additive_mat()
				_life = randf_range(0.4, 0.7)
				_grav = -30.0
				_drag = 2.0
				_size = randf_range(4.5, 7.5)
				_vel = Vector2(cos(dir), sin(dir)) * randf_range(10.0, 26.0)
				_vel.y -= randf_range(8.0, 22.0)
				_color = Color(0.55, 0.95, 1.0)
			&"dirt":
				_setup_debris(randf_range(0.55, 0.85), 480.0, randf_range(32.0, 74.0),
						randf_range(22.0, 52.0), Palette.RUST_SHADOW.lerp(Palette.CONCRETE, randf() * 0.45),
						0.18, dir, false)
			&"stone":
				_setup_debris(randf_range(0.55, 0.85), 540.0, randf_range(40.0, 92.0),
						randf_range(20.0, 48.0), Palette.IRON.lerp(Palette.SHADOW, 0.25 + randf() * 0.35),
						0.34, dir, false)
			&"wood":
				_setup_debris(randf_range(0.5, 0.8), 430.0, randf_range(30.0, 70.0),
						randf_range(24.0, 52.0), Palette.RUST_DARK.lerp(Palette.EMBER_ASH, 0.28 + randf() * 0.15),
						0.28, dir, true)
			&"wetsplash":
				_setup_debris(randf_range(0.26, 0.44), 480.0, randf_range(44.0, 94.0),
						randf_range(22.0, 52.0), Palette.TEAL.lerp(Palette.FOG, randf() * 0.5),
						0.10, dir, false)
			&"ember":
				_mode = MODE_GLOW_ASH
				material = Fx.additive_mat()
				_life = randf_range(0.38, 0.68)
				_grav = -28.0
				_drag = 2.4
				_size = randf_range(3.2, 5.2)
				_ang_vel = randf_range(-5.0, 5.0)
				_vel = Vector2(cos(dir), sin(dir)) * randf_range(12.0, 32.0)
				_vel.y -= randf_range(10.0, 26.0)
				_color = Palette.EMBER.lerp(Palette.TOXIC, randf() * 0.5)
			&"dust":
				_setup_smoke(randf_range(0.35, 0.55), -14.0, randf_range(16.0, 36.0),
						Color(0.58, 0.54, 0.48, 0.36), randf_range(7.0, 12.0), dir)
			&"dust_heavy":
				_setup_smoke(randf_range(0.55, 0.85), -20.0, randf_range(24.0, 52.0),
						Color(0.42, 0.39, 0.36, 0.48), randf_range(11.0, 18.0), dir)
			&"blast_smoke":
				_setup_smoke(randf_range(0.65, 1.05), -26.0, randf_range(42.0, 88.0),
						Color(0.14, 0.12, 0.12, 0.72), randf_range(14.0, 22.0), dir)
			&"debris_dirt":
				_setup_debris(randf_range(1.15, 1.65), 540.0, randf_range(24.0, 58.0),
						randf_range(14.0, 32.0), Palette.RUST_SHADOW.lerp(Palette.RUST_DARK, randf() * 0.55),
						0.18, dir, false)
			&"debris_stone":
				_setup_debris(randf_range(1.1, 1.6), 580.0, randf_range(28.0, 66.0),
						randf_range(14.0, 34.0), Palette.IRON.lerp(Palette.SHADOW, 0.35 + randf() * 0.3),
						0.36, dir, false)
			&"debris_metal":
				_setup_debris(randf_range(1.0, 1.45), 540.0, randf_range(32.0, 74.0),
						randf_range(14.0, 34.0), Palette.RUST_LIGHT.lerp(Palette.RUST_DARK, 0.5 + randf() * 0.25),
						0.48, dir, true)
			&"debris_wood":
				_setup_debris(randf_range(1.05, 1.55), 510.0, randf_range(24.0, 58.0),
						randf_range(12.0, 28.0), Palette.RUST_DARK.lerp(Palette.EMBER_ASH, 0.25),
						0.28, dir, true)
			&"debris_wet":
				_setup_debris(randf_range(0.85, 1.25), 560.0, randf_range(26.0, 62.0),
						randf_range(12.0, 28.0), Palette.TEAL.lerp(Palette.SHADOW, 0.45),
						0.10, dir, false)
			_:
				_mode = MODE_STREAK
				material = Fx.additive_mat()
				_life = randf_range(0.28, 0.48)
				_grav = 90.0
				_drag = 2.0
				_size = 5.0
				_vel = Vector2(cos(dir), sin(dir)) * randf_range(24.0, 58.0)
				_vel.y -= randf_range(16.0, 38.0)
				_color = Palette.IRON.lerp(Palette.CONCRETE, randf()) * 1.2
		queue_redraw()


	func _setup_debris(life: float, grav: float, spd: float, lift: float, color: Color,
			restitution: float, dir: float, splinter: bool) -> void:
		_mode = MODE_DEBRIS
		material = null
		_settle = true
		_life = life
		_grav = grav
		_drag = 0.65
		_restitution = restitution
		_ang_vel = randf_range(-14.0, 14.0)
		_vel = Vector2(cos(dir), sin(dir)) * spd
		_vel.y -= lift
		_color = color
		_hi_color = color.lightened(0.28)
		var r := randf_range(1.5, 2.7)
		var stretch_x := randf_range(1.4, 2.1) if splinter else randf_range(1.0, 1.35)
		var stretch_y := randf_range(0.45, 0.7) if splinter else randf_range(0.65, 1.0)
		_pts = PackedVector2Array()
		var sides := 5
		for i in sides:
			var a := TAU * float(i) / float(sides) + randf_range(-0.22, 0.22)
			var jr := r * randf_range(0.72, 1.22)
			_pts.append(Vector2(cos(a) * jr * stretch_x, sin(a) * jr * stretch_y))


	func _setup_smoke(life: float, grav: float, spd: float, color: Color,
			base_size: float, dir: float) -> void:
		_mode = MODE_SMOKE
		material = null
		_life = life
		_grav = grav
		_drag = 4.6
		_size = base_size
		_ang_vel = randf_range(-1.8, 1.8)
		_vel = Vector2(cos(dir), sin(dir)) * spd + Vector2(randf_range(-8.0, 8.0), randf_range(-12.0, 4.0))
		_color = color


	func _process(delta: float) -> void:
		if not alive:
			return
		_age += delta
		if _age >= _life:
			alive = false
			visible = false
			set_process(false)
			return
		if not _settled:
			var damp := maxf(0.0, 1.0 - _drag * delta)
			_vel.x *= damp
			_vel.y += _grav * delta
			_drift += _vel * delta
			position = _drift
			rotation += _ang_vel * delta
			if _settle:
				_try_settle(delta)
		var k := _age / _life
		if _mode == MODE_SMOKE:
			modulate.a = minf(k * 7.0, 1.0) * pow(1.0 - k, 1.35)
		elif _settled:
			modulate.a = clampf((_life - _age) / 0.45, 0.0, 1.0)
		else:
			modulate.a = minf(k * 10.0, 1.0) * (1.0 - k * 0.75)
		queue_redraw()


	func _draw() -> void:
		var k := clampf(_age / maxf(_life, 0.001), 0.0, 1.0)
		match _mode:
			MODE_STREAK:
				draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
				var d := _vel if _vel.length_squared() > 4.0 else Vector2(cos(rotation), sin(rotation)) * 12.0
				var len_px := clampf(d.length() * 0.085, 3.5, _size)
				FxParticles.draw_spark(self, Vector2.ZERO, d, len_px, 2.2, _color)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			MODE_GLOW_ASH:
				FxParticles.draw_glow(self, Vector2.ZERO, _size * 1.9, Color(_color.r, _color.g, _color.b, 0.36))
				FxParticles.draw_ash(self, Vector2.ZERO, 0.0, Vector2.ONE * (_size * 0.85), _variant, _color)
			MODE_WISP:
				FxParticles.draw_wisp(self, Vector2.ZERO, 0.0, Vector2(_size * 0.8, _size * 1.3), _color)
			MODE_SMOKE:
				var diam := _size * lerpf(0.75, 2.05, sqrt(k))
				var c := _color
				if k < 0.22 and _color.r < 0.25:
					c = _color.lerp(Color(0.85, 0.34, 0.12, _color.a), (0.22 - k) * 2.2)
				FxParticles.draw_glow(self, Vector2.ZERO, diam, c)
			MODE_DEBRIS:
				if _pts.size() >= 3:
					draw_colored_polygon(_pts, _color)
					draw_line(_pts[0], _pts[1], _hi_color, 0.8, true)


	## 碎屑物理碰撞：先检墙面横向反弹，落地后按材质弹性弹跳 1~2 次并摩擦滑行，再静止淡出。
	func _try_settle(delta: float) -> void:
		var world := get_world_2d()
		if world == null or world.direct_space_state == null:
			return
		var space := world.direct_space_state
		if absf(_vel.x) > 25.0:
			var step_x := signf(_vel.x) * maxf(3.0, absf(_vel.x) * delta + 2.5)
			var wq := PhysicsRayQueryParameters2D.create(position, position + Vector2(step_x, 0.0), 1)
			wq.collide_with_bodies = true
			wq.collide_with_areas = false
			var whit := space.intersect_ray(wq)
			if not whit.is_empty():
				_vel.x = -_vel.x * 0.45
				_ang_vel = -_ang_vel * 0.6
		if _vel.y < 0.0:
			return
		var drop := maxf(4.5, _vel.y * delta + 3.5)
		var query := PhysicsRayQueryParameters2D.create(position, position + Vector2(0.0, drop), 1)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return
		var hit_y := (hit.get("position") as Vector2).y - 1.2
		if _bounces < 2 and _vel.y > 46.0:
			_bounces += 1
			_vel.y = -_vel.y * _restitution
			_vel.x *= 0.64
			_ang_vel = -_ang_vel * 0.55 + _vel.x * 0.08
			position = Vector2(position.x, hit_y)
			_drift = position
			return
		_settled = true
		_settle = false
		_vel = Vector2.ZERO
		_grav = 0.0
		_ang_vel = 0.0
		position = Vector2(position.x, hit_y)
		_drift = position
		_life = minf(_life, _age + 0.65)


## A few ember licks parented to the sword visual while heat forge is socketed.
class HeatLick extends Node2D:
	const MAX_BITS := 3
	var _accum := 0.0


	func _process(delta: float) -> void:
		_accum += delta
		if _accum < 0.22 or get_child_count() >= MAX_BITS:
			return
		_accum = 0.0
		var bit := EmberBit.new(null)
		bit.position = Vector2(randf_range(6.0, 26.0), randf_range(-4.0, 6.0))
		add_child(bit)


## Sprite-sheet hit flash: 6 frames across, ~0.25 s, scale ~0.5.
class HitSpark extends Sprite2D:
	const DURATION := 0.25
	const FRAME_COUNT := 6

	var _age := 0.0


	func _init(sheet: Texture2D) -> void:
		texture = sheet
		hframes = 6
		vframes = 6
		scale = Vector2(0.5, 0.5)


	func _process(delta: float) -> void:
		_age += delta
		if _age >= DURATION:
			queue_free()
			return
		frame = mini(int(_age / DURATION * FRAME_COUNT), FRAME_COUNT - 1)


## 平滑扩张的冲击波光环，取代旧版虚线点阵圆圈。
class PooledRing extends Node2D:
	var alive := false
	var _age := 0.0
	var _life := 0.28
	var _max_radius := 28.0
	var _tint := Color(1.0, 0.85, 0.58)


	func _ready() -> void:
		material = Fx.additive_mat()
		visible = false
		set_process(false)


	func launch(pos: Vector2, max_radius: float = 28.0,
			tint: Color = Color(1.0, 0.85, 0.58), life: float = 0.28) -> void:
		alive = true
		visible = true
		set_process(true)
		_age = 0.0
		_life = maxf(0.10, life)
		_max_radius = maxf(12.0, max_radius)
		_tint = tint
		position = pos
		modulate.a = 1.0
		queue_redraw()


	func _process(delta: float) -> void:
		if not alive:
			return
		_age += delta
		if _age >= _life:
			alive = false
			visible = false
			set_process(false)
			return
		var k := _age / _life
		modulate.a = pow(1.0 - k, 1.35)
		queue_redraw()


	func _draw() -> void:
		var k := clampf(_age / _life, 0.0, 1.0)
		var ease_k := 1.0 - pow(1.0 - k, 3.0)
		var radius := lerpf(4.0, _max_radius, ease_k)
		var ring_w := lerpf(3.2, 0.9, ease_k)
		var outer := Color(_tint.r, _tint.g, _tint.b, 0.65)
		var core := Color(minf(_tint.r + 0.25, 1.0), minf(_tint.g + 0.2, 1.0), minf(_tint.b + 0.2, 1.0), 0.92)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, outer, ring_w, true)
		draw_arc(Vector2.ZERO, radius * 0.95, 0.0, TAU, 32, core, maxf(0.8, ring_w * 0.42), true)
		if k < 0.45:
			FxParticles.draw_glow(self, Vector2.ZERO, radius * 1.3, Color(_tint.r, _tint.g, _tint.b, 0.22 * (1.0 - k / 0.45)))


## 带原贴图 UV 的真实多边形碎裂块：旋转、空气阻力、碰墙反弹、落地弹跳后停稳淡出。
class ShatterShard extends Node2D:
	const GRAVITY := 580.0
	const FADE_TAIL := 0.55

	var alive := false
	var _poly: Polygon2D
	var _delay := 0.0
	var _age := 0.0
	var _life := 2.2
	var _vel := Vector2.ZERO
	var _ang_vel := 0.0
	var _restitution := 0.34
	var _half_r := 3.0
	var _bounces := 0
	var _settled := false


	func _ready() -> void:
		_poly = Polygon2D.new()
		_poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_poly.texture_filter = DensityTextures.preferred_canvas_filter()
		add_child(_poly)
		visible = false
		set_process(false)


	func launch(tex: Texture2D, poly: PackedVector2Array, uvs: PackedVector2Array,
			tint: Color, pos: Vector2, vel: Vector2, material: StringName,
			delay: float = 0.0) -> void:
		if _poly == null:
			return
		alive = true
		_delay = maxf(0.0, delay)
		visible = _delay <= 0.001
		set_process(true)
		_age = 0.0
		_life = randf_range(1.65, 2.55)
		_vel = vel
		_ang_vel = randf_range(-10.5, 10.5)
		_bounces = 0
		_settled = false
		position = pos
		rotation = randf_range(-0.12, 0.12)
		modulate.a = 1.0
		match material:
			&"metal":
				_restitution = 0.44
			&"wet":
				_restitution = 0.14
			&"wood", &"dirt":
				_restitution = 0.26
			_:
				_restitution = 0.34
		var shade := randf_range(0.84, 1.04)
		_poly.texture = tex
		_poly.polygon = poly
		_poly.uv = uvs
		_poly.color = Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a)
		_poly.visible = true
		var r_acc := 0.0
		for p in poly:
			r_acc = maxf(r_acc, absf(p.y))
		_half_r = clampf(r_acc * 0.65, 2.0, 9.0)
		queue_redraw()


	## 外部冲击：把一块已经飞出或落地的碎片重新掀起来。
	##
	## 爆破罐连锁时，旁边的碎片应该被气浪推开，而不是躺在地上不受影响。
	## 落地的碎片（_settled）也要能被掀起来，所以这里把 settled 状态清掉
	## 并重新打开处理；速度按距离衰减，靠近爆心的碎片飞得更高。
	func impulse(from: Vector2, power: float) -> void:
		if not alive or _delay > 0.0:
			return
		var out := position - from
		var dist := out.length()
		if dist > power * 2.4:
			return
		var dir := out / dist if dist > 1.0 else Vector2.UP
		var falloff := clampf(1.0 - dist / (power * 2.4), 0.0, 1.0)
		var kick := dir * randf_range(90.0, 210.0) * falloff
		# 气浪带一点向上的托举：碎片是被掀起的，不是被推平。
		kick.y -= randf_range(60.0, 150.0) * falloff
		_vel += kick
		_ang_vel += randf_range(-14.0, 14.0) * falloff
		if _settled:
			_settled = false
			_bounces = 0
			_life = maxf(_life, _age + randf_range(0.9, 1.5))
			queue_redraw()

	func _process(delta: float) -> void:
		if not alive:
			return
		if _delay > 0.0:
			_delay -= delta
			if _delay <= 0.0:
				visible = true
				Fx.burst(&"dust", position, PI * 0.5)
			return
		_age += delta
		if _age >= _life:
			alive = false
			visible = false
			set_process(false)
			return
		if not _settled:
			_vel.x *= maxf(0.0, 1.0 - 0.55 * delta)
			_vel.y += GRAVITY * delta
			position += _vel * delta
			rotation += _ang_vel * delta
			_step_collision(delta)
		if _age > _life - FADE_TAIL:
			modulate.a = clampf((_life - _age) / FADE_TAIL, 0.0, 1.0)


	func _draw() -> void:
		if not _settled:
			return
		# 落地停稳后画一丝贴地接触阴影，消除漂浮感。
		var w := _half_r * 1.4
		draw_colored_polygon(PackedVector2Array([
			Vector2(-w, _half_r * 0.4), Vector2(w, _half_r * 0.4),
			Vector2(w * 0.7, _half_r * 0.85), Vector2(-w * 0.7, _half_r * 0.85),
		]), Color(0.03, 0.02, 0.03, 0.45))


	func _step_collision(delta: float) -> void:
		var world := get_world_2d()
		if world == null or world.direct_space_state == null:
			return
		var space := world.direct_space_state
		if absf(_vel.x) > 28.0:
			var step_x := signf(_vel.x) * maxf(_half_r, absf(_vel.x) * delta + 2.0)
			var wq := PhysicsRayQueryParameters2D.create(position, position + Vector2(step_x, 0.0), 1)
			wq.collide_with_bodies = true
			wq.collide_with_areas = false
			if not space.intersect_ray(wq).is_empty():
				_vel.x = -_vel.x * 0.45
				_ang_vel = -_ang_vel * 0.55
		if _vel.y < 0.0:
			return
		var drop := maxf(_half_r + 2.0, _vel.y * delta + _half_r)
		var fq := PhysicsRayQueryParameters2D.create(position, position + Vector2(0.0, drop), 1)
		fq.collide_with_bodies = true
		fq.collide_with_areas = false
		var hit := space.intersect_ray(fq)
		if hit.is_empty():
			return
		var ground_y := (hit.get("position") as Vector2).y - _half_r * 0.58
		if _bounces == 0 and _vel.y > 115.0:
			Fx.burst(&"dust", Vector2(position.x, (hit.get("position") as Vector2).y - 1.0), -PI * 0.5)
		if _bounces < 2 and _vel.y > 54.0:
			_bounces += 1
			_vel.y = -_vel.y * _restitution
			_vel.x *= 0.58
			_ang_vel = -_ang_vel * 0.45 + _vel.x * 0.06
			position = Vector2(position.x, ground_y)
			return
		_settled = true
		_vel = Vector2.ZERO
		_ang_vel = 0.0
		rotation = clampf(wrapf(rotation, -PI, PI), -0.45, 0.45) * 0.55
		position = Vector2(position.x, ground_y)
		_life = minf(_life, _age + randf_range(1.1, 1.75))
		queue_redraw()


## One small sludge bubble: smooth spherical glint, upward drift, fade-out pop.
class ToxinBubble extends Node2D:
	var _age := 0.0
	var _lifetime := 1.2
	var _rise := 10.0
	var _phase := 0.0
	var _radius := 1
	var _tint := Color(0.55, 0.95, 0.62)
	var _pos := Vector2.ZERO
	var _started := false

	func _init(tint: Color) -> void:
		_tint = tint
		_lifetime = randf_range(0.8, 1.6)
		_rise = randf_range(8.0, 15.0)
		_phase = randf() * TAU
		_radius = randi_range(1, 2)
		z_index = 3
		set_process(true)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _lifetime:
			queue_free()
			return
		if not _started:
			_pos = position
			_started = true
		_pos.y -= _rise * delta
		_pos.x += sin(_age * 2.2 + _phase) * 4.0 * delta
		position = _pos
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_age / _lifetime, 0.0, 1.0)
		var a := minf(k * 6.0, 1.0) * clampf((1.0 - k) * 2.4, 0.0, 1.0) * 0.90
		if a <= 0.01:
			return
		var glint := Color(
				_tint.r + (1.0 - _tint.r) * 0.42,
				_tint.g + (1.0 - _tint.g) * 0.34,
				_tint.b + (1.0 - _tint.b) * 0.42, a)
		var body := Color(_tint.r * 0.80, _tint.g * 0.88, _tint.b * 0.80, a * 0.72)
		var rim := Color(_tint.r * 0.52, _tint.g * 0.66, _tint.b * 0.52, a * 0.88)
		var r := 1.4 if _radius <= 1 else 2.2
		FxParticles.draw_glow(self, Vector2.ZERO, r * 4.0, rim)
		FxParticles.draw_glow(self, Vector2.ZERO, r * 2.2, body)
		FxParticles.draw_glow(self, Vector2(-r * 0.28, -r * 0.28), r * 0.95, glint)


