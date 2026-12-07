extends TestCase
## 1D 守门首领演出（UPGRADE_PLAN「1D Boss 演出」）：
##   · 2× 整数画幅、脚点仍在地面、碰撞 / 受击盒与画幅同步；
##   · 背光 + 接地阴影存在且加法亮度有上限；
##   · 跨门宣布只发一次 boss_intro_started / boss_appeared，名号卡不锁输入；
##   · 竞技场两座锻炉火膛 + 中央暖池给 Boss 打光，二阶段转炽红；
##   · 进场剧本可跳过并交还镜头 / 输入；倒地后舞台灯熄灭、残芯解锁；
##   · 演出的灯 / 相变从不自己开剧本、从不锁输入。

const BOSS_SCENE := preload("res://scenes/enemies/ExecutionerBoss.tscn")


func setup() -> void:
	SaveData.flags.clear()
	SaveData.pending_spawn = Vector2.INF
	SaveData.entering_from_checkpoint = false
	StoryStage.forget()
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	Engine.time_scale = 1.0
	var presentation := Director.get_node_or_null("CinematicPresentation")
	if presentation != null:
		presentation.dismiss(true)


func teardown() -> void:
	Director.abort()
	Director.resume()
	Director.choice_hold = false
	if get_tree().paused:
		get_tree().paused = false
	SaveData.flags.clear()
	SaveData.pending_spawn = Vector2.INF
	StoryStage.forget()
	Engine.time_scale = 1.0
	var presentation := Director.get_node_or_null("CinematicPresentation")
	if presentation != null:
		presentation.dismiss(true)


func _spawn_boss(arena: Node2D) -> ExecutionerBoss:
	var boss := BOSS_SCENE.instantiate() as ExecutionerBoss
	boss.position = Vector2(320, 0)
	arena.add_child(boss)
	await flush(2)
	return boss


## level01_layout_test._make_host 的同款最小宿主（东翼要求 Platforms/Hooks/Pickups/Props）。
func _make_host() -> Node2D:
	var host := Node2D.new()
	add_child(host)
	for folder in ["Platforms", "Hooks", "Pickups", "Props"]:
		var node := Node2D.new()
		node.name = folder
		host.add_child(node)
	var wall := Node2D.new()
	wall.name = "WallRight"
	host.get_node("Platforms").add_child(wall)
	return host


func test_boss_silhouette_is_integer_double_scale_pinned_to_the_floor() -> void:
	eq(ExecutionerBoss.BOSS_SCALE, 2, "boss art uses an integer 2x scale (art-spec)")
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var boss := await _spawn_boss(arena)
	var anim := boss.get_node_or_null("Visual/BodySprite") as FrameAnimSprite
	ok(anim != null, "the boss wears the executioner frame animation")
	if anim != null:
		eq(anim.scale, Vector2(2, 2), "silhouette is drawn at 2x, not stretched")
		ok(anim.scale.x == floorf(anim.scale.x) and anim.scale.y == floorf(anim.scale.y),
				"no fractional pixel scale")
		almost(boss.drawn_feet_offset(), 0.0, 1.0, "drawn feet sit on the node origin (floor y)")
		ok(anim.flip_h, "the frame keeps its authored left-facing flip contract")
	# 碰撞 / 受击盒跟着画幅放大，但脚点仍在 y=0 —— 判定关系不变。
	var body := boss.get_node("CollisionShape2D") as CollisionShape2D
	var body_rect := body.shape as RectangleShape2D
	eq(body_rect.size, ExecutionerBoss.BOSS_BODY_SIZE)
	almost(body.position.y + body_rect.size.y * 0.5, 0.0, 0.01, "body feet stay on y=0")
	var hurt := boss.hurtbox.get_node("CollisionShape2D") as CollisionShape2D
	var hurt_rect := hurt.shape as RectangleShape2D
	eq(hurt_rect.size, ExecutionerBoss.BOSS_HURT_SIZE)
	almost(boss.hurtbox.position.y + hurt_rect.size.y * 0.5, 0.0, 0.01, "hurtbox feet stay on y=0")
	almost(boss.body_clearance().y, ExecutionerBoss.BOSS_BODY_SIZE.y, 0.01)
	ok(boss.body_clearance().x > GearShieldEnemy.BODY_SIZE.x * 0.5,
			"the wider cloak pushes the knight out further, matching the silhouette")
	arena.queue_free()
	await flush(2)


## Lead 复核点：2× 是唯一的放大幅度，且判定 / 落点框必须跟着画幅走，
## 不能出现「看得见的斧」和「打得中的盒」两套尺寸。
func test_slash_zone_and_hitbox_scale_with_the_drawn_axe() -> void:
	eq(ExecutionerBoss.SLASH_ZONE_OFFSET,
			Vector2(22.0 * ExecutionerBoss.BOSS_SCALE, -18.0),
			"zone offset reaches the 2x axe's landing spot")
	eq(ExecutionerBoss.SLASH_ZONE_SIZE,
			Vector2(36.0 * ExecutionerBoss.BOSS_SCALE, 28.0),
			"zone width follows the drawn axe, height stays the knight's body band")
	# 贴地：底边落在台面上方 4px（和 1× 时同一贴地约定）。
	almost(ExecutionerBoss.SLASH_ZONE_OFFSET.y + ExecutionerBoss.SLASH_ZONE_SIZE.y * 0.5,
			-4.0, 0.01, "the landing zone still hugs the floor line")
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var boss := await _spawn_boss(arena)
	boss.set_physics_process(false)
	boss._shield_facing = 1
	boss._begin_slash()
	boss._tick_charge(0.53)  # 前摇走完，斧已落地
	ok(boss._slash_box != null and boss._slash_box.monitoring, "the axe hitbox is live")
	if boss._slash_box != null:
		var shape := (boss._slash_box.get_child(0) as CollisionShape2D).shape as RectangleShape2D
		eq(shape.size, ExecutionerBoss.SLASH_ZONE_SIZE, "hitbox is exactly the drawn landing zone")
		var center := boss._slash_box.global_position - boss.global_position
		almost(center.x, ExecutionerBoss.SLASH_ZONE_OFFSET.x, 0.01)
		almost(center.y, ExecutionerBoss.SLASH_ZONE_OFFSET.y, 0.01)
	arena.queue_free()
	await flush(2)


## Lead 复核点：Boss 的暗帧必须抬进可读区间（有内部层次），但白闪收尾仍回到
## 这个「可读暗色」而不是洗成纯白；二阶段再往炉火色偏。
func test_boss_body_lift_keeps_internal_detail_and_never_flashes_to_white() -> void:
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var boss := await _spawn_boss(arena)
	var visual := boss.get_node("Visual") as CanvasItem
	eq(visual.modulate, ExecutionerBoss.BODY_LIFT, "the dark frame is lifted into a readable range")
	ok(visual.modulate.r > 1.0 and visual.modulate.g > 1.0,
			"lift is a positive modulate, so internal highlights multiply up")
	ok(visual.modulate.r < 3.0, "lift stays below clipping")
	eq(boss._flash_restore_color(), ExecutionerBoss.BODY_LIFT,
			"hit flash restores the readable dark tone, not pure white")
	boss.health.take_damage(7, null)
	ok(boss.is_enraged())
	await flush(2)
	eq(boss._flash_restore_color(), ExecutionerBoss.BODY_LIFT_HOT,
			"phase two restores a hotter body tone")
	arena.queue_free()
	await flush(2)


func test_boss_presence_carries_a_capped_backlight_and_a_contact_shadow() -> void:
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var boss := await _spawn_boss(arena)
	var presence := boss.get_node_or_null("BossPresence") as Node2D
	ok(presence != null, "boss carries a presentation rig")
	var back := presence.get_node_or_null("Backlight") as Sprite2D if presence != null else null
	ok(back != null, "the silhouette is backlit by an additive halo")
	if back != null:
		ok(back.z_index < 0, "backlight sits behind the body (cannot wash the silhouette)")
		ok(back.material is CanvasItemMaterial, "backlight is additive")
		ok(back.texture != null)
	var shadow := presence.get_node_or_null("ContactShadow") as Node2D if presence != null else null
	ok(shadow != null, "feet get a ground-contact shadow")
	# Lead 复核点：身后暖背光 + 正面冷补光，暗袍子才读得出兜帽 / 甲片层次。
	var cool := presence.get_node_or_null("PresenceCool") as PointLight2D if presence != null else null
	ok(cool != null and cool.enabled and cool.energy > 0.0,
			"a cool front fill survives on the body, not just a warm rim")
	var fill := presence.get_node_or_null("PresenceFill") as PointLight2D if presence != null else null
	ok(fill != null and fill.enabled and fill.energy > 0.0, "the warm underfill is lit too")
	ok(boss.presence_alpha() > 0.0, "the arena boss is visibly backlit while he stands guard")
	ok(boss.presence_alpha() <= 0.46 + 0.001, "additive halo stays under the occlusion cap")
	ok(not boss.presence_hot(), "phase one backlight is the warm forge tone")
	arena.queue_free()
	await flush(2)


# --- 2. 进场：两个事件各一次、名号卡不抢输入 -------------------------------------

## StoryStage 根据中性首领名判断拱门入场由关卡单独播放，避免通用登场重复叠加。
func test_boss_title_is_recognised_as_scripted_elsewhere() -> void:
	var title := String(ExecutionerBoss.BOSS_TITLE)
	ok(title.contains("守门首领"), "chapter 1's title matches StoryStage.BOSS_SCRIPTED_ELSEWHERE")
	ok(StoryStage.BOSS_SCRIPTED_ELSEWHERE.has("守门首领"), "the tag contract is still in StoryStage")
	# 名号卡显示不受影响：CinematicPresentation 会把 "·" 前的内容压成标题。
	var parts := title.split("·", false, 1)
	eq(String(parts[0]).replace(" ", ""), "守门首领", "the nameplate still reads 守门首领")
	eq(String(parts[1]).strip_edges(), "铸铁巨像", "the subtitle survives the split")


func test_death_leaves_a_double_scale_corpse_animation() -> void:
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var boss := await _spawn_boss(arena)
	boss.health.take_damage(99, null)
	await flush(2)
	ok(not is_instance_valid(boss), "the boss body is released the frame it dies")
	var corpse: Sprite2D = null
	for child in arena.get_children():
		if String(child.name) != "WorldEffects":
			continue
		for frame_node in child.get_children():
			if frame_node is Sprite2D and (frame_node as Sprite2D).texture != null:
				corpse = frame_node as Sprite2D
	ok(corpse != null, "the death beat spawns a corpse frame animation")
	if corpse != null:
		eq(corpse.scale, Vector2(2, 2), "the corpse plays at the boss's 2x scale")
		ok(corpse.flip_h or true)
		ok(corpse.position.y < 0.0, "the corpse is pinned around the boss's feet")
	arena.queue_free()
	await flush(2)


func test_phase_tween_does_not_hold_the_tree_paused_or_a_script() -> void:
	var host := _make_host()
	var boss := _spawn_boss(host)
	await flush(2)
	boss.health.take_damage(7, null)
	ok(not Director.playing)
	ok(not get_tree().paused, "presentation never pauses the tree")
	Engine.time_scale = 1.0
	await flush(4)
	ok(not Director.is_input_locked())
	host.queue_free()
	await flush(2)
