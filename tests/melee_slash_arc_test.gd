extends TestCase
## 验证高清帧、注入图集和程序绘制三条路径。

const VFX := preload("res://scripts/visuals/vfx_textures.gd")
const PlayerScene := preload("res://scenes/player/Player.tscn")


func setup() -> void:
	Director._set_lock(false)
	if get_tree().paused:
		get_tree().paused = false


# ---------------------------------------------------------------------------
# 来源解析（纯静态，不建节点）
# ---------------------------------------------------------------------------
func test_hd_frames_take_priority_and_have_the_legacy_logical_canvas() -> void:
	eq(SlashArc.texture_source(), &"hd",
			"M4 已交付 HD 斩击帧，来源必须是 hd（实际 %s）" % SlashArc.texture_source())
	ok(SlashArc.frames_available())
	ok(SlashArc.sheet_available(), "旧 API 语义保留：有可播帧")
	var frames := VFX.slash_frames()
	eq(frames.size(), 8, "HD slash 是 8 帧")
	for tex in frames:
		eq(tex.get_size(), Vector2(64, 47),
				"HD 帧用 size_override 压回 64x47 逻辑画布（摆放不变）")
	var resolved := SlashArc.resolve_frames(frames, null)
	eq(resolved.size(), 8)
	ok(SlashArc.play_seconds() > 0.0)
	almost(SlashArc.play_seconds(), 0.12, 0.001, "manifest 的 play_seconds")


func test_resolver_accepts_an_injected_atlas_or_empty_input() -> void:
	# 没有 HD 帧但注入了图集：按 64x47 切 3x3 = 9 帧 AtlasTexture。
	var sheet := ImageTexture.create_from_image(Image.create(64 * 3, 47 * 3, false, Image.FORMAT_RGBA8))
	var atlas_frames := SlashArc.resolve_frames([], sheet)
	eq(atlas_frames.size(), 9, "注入图集切成 9 帧")
	ok(atlas_frames[0] is AtlasTexture)
	eq((atlas_frames[0] as AtlasTexture).region, Rect2(0, 0, 64, 47))
	eq((atlas_frames[4] as AtlasTexture).region, Rect2(64, 47, 64, 47),
			"第 5 帧落在第二行第二列")
	# 两边都没有：空数组 → 调用方走程序化回退。
	eq(SlashArc.resolve_frames([], null).size(), 0)


func test_procedural_fallback_geometry_is_real() -> void:
	var points := SlashArc.procedural_arc_points(0.5)
	ok(points.size() >= 8, "程序化弧线有足够采样点")
	var first := points[0]
	var last := points[points.size() - 1]
	ok(first.distance_to(last) > 4.0, "起止角度不同，是一段弧而不是一个点")
	almost(first.length(), SlashArc.PROC_RADIUS, 0.5)
	# 进度越高扫得越远。
	var full := SlashArc.procedural_arc_points(1.0)
	var early := SlashArc.procedural_arc_points(0.25)
	ok(full[full.size() - 1].angle() > early[early.size() - 1].angle())


# ---------------------------------------------------------------------------
# 实例行为
# ---------------------------------------------------------------------------
func test_hd_arc_plays_eight_frames_and_parry_flare_extends_it() -> void:
	ok(SlashArc.texture_source() == &"hd")
	var arc := SlashArc.new()
	add_child(arc)
	eq(arc.source(), &"hd")
	eq(arc.frame_count(), 8)
	eq(arc.play_seconds_used(), SlashArc.play_seconds())
	var glow := arc.get_node_or_null("SlashGlow") as WorldLight
	ok(glow != null, "弧光自带光源")
	# 生命周期内推进：帧号单调递增到末帧。
	arc.set_process(false)
	eq(arc.current_frame_index(), 0)
	for i in 6:
		arc._process(0.01)
	ok(arc.current_frame_index() >= 1, "帧在推进（当前 %d）" % arc.current_frame_index())
	# 弹反：近白、1.4 倍、存活延长、光源提亮。
	arc._on_parried(null, null)
	eq(arc.modulate, SlashArc.PARRY_MODULATE)
	eq(arc.scale, SlashArc.PARRY_SCALE)
	ok(glow != null and glow._base_energy >= 2.4, "弹反把弧光光源调到 2.4 能量")
	# 弹反后约 0.2s 才退场（不是立刻）。
	arc._process(0.1)
	ok(is_instance_valid(arc), "弹反炸亮延长到 0.2s")
	arc._process(0.11)
	ok(arc.is_queued_for_deletion(), "生命周期结束自毁")


func test_missing_textures_use_procedural_fallback_and_still_expire() -> void:
	var arc := SlashArc.new()
	arc.source_override = {"hd_frames": [], "sheet": null}
	add_child(arc)
	eq(arc.source(), &"procedural")
	ok(arc.is_procedural())
	eq(arc.frame_count(), 0)
	eq(arc.texture, null)
	ok(arc.get_node_or_null("SlashGlow") != null, "程序化弧光也有光源")
	arc.set_process(false)
	arc._process(0.05)
	arc._process(0.10)
	ok(arc.is_queued_for_deletion(), "程序化弧光同样按时退场，不常驻")


func test_real_player_swing_spawns_a_slash_arc() -> void:
	var arena := Node2D.new()
	add_child(arena)
	build_floor(arena)
	var player := await spawn_player(arena, Vector2(320, -24))
	# 直接驱动挥砍状态机到 ACTIVE 上升沿，再跑一帧 Player 的弧光轮询。
	ok(player.melee.start_swing())
	for i in 30:
		player.melee.tick(1.0 / 60.0)
		if player.melee.phase_name() == "active":
			break
	eq(player.melee.phase_name(), "active")
	player._poll_slash_arc(float(player.controller.facing))
	var arcs: Array[SlashArc] = []
	for child in player.get_children():
		if child is SlashArc:
			arcs.append(child as SlashArc)
	eq(arcs.size(), 1, "挥砍 ACTIVE 上升沿生成一条弧光")
	if not arcs.is_empty():
		eq(arcs[0].source(), SlashArc.texture_source(), "玩家弧光用当前最高优先级来源")
	player.free()
