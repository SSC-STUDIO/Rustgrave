extends "res://tests/fixtures/title_world_case.gd"
## 标题活景（TitleWorld）：每种变体都能无报错地在 headless 里搭起来、灯 / 节点预算、
## 存档 → 变体的映射（无存档 / 每一幕 / 每个结局，含 true_break）、骑士穿着当前外观、
## 齿轮循环无缝、炉口 16 帧动画与冷炉停帧、视差回位、
## USE_LIVE_SCENE 回退仍显示 keyart。

const TITLE_SCENE := "res://scenes/ui/TitleScreen.tscn"
const SAVE_PATH := "user://title_world_test.cfg"
const SwordChain := preload("res://scripts/ui/title_sword_chain.gd")


func teardown() -> void:
	super.teardown()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	SaveData.save_path = "user://rustgrave_save.cfg"


# --------------------------------------------------------------- the mapping ----

func test_acts_split_the_fourteen_chapters_as_1_3_4_7_8_11_12_14() -> void:
	var expected := [1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]
	for i in 14:
		eq(TitleWorld.act_of_index(i), int(expected[i]), "第 %d 章在第 %d 幕" % [i + 1, int(expected[i])])


func test_lit_lanterns_follow_cleared_chapters() -> void:
	var table := {0: 0, 1: 1, 2: 2, 3: 3, 5: 5, 6: 6, 8: 8, 9: 9, 11: 11, 12: 12, 14: 14}
	for cleared in table:
		eq(TitleWorld.lit_lantern_count(int(cleared)), int(table[cleared]), "通关 %d 章点亮几盏" % int(cleared))
	var previous := 0
	for cleared in 15:
		var n := TitleWorld.lit_lantern_count(cleared)
		ok(n >= previous and n <= TitleWorld.LANTERN_COUNT, "通关 %d 章：%d 盏，不倒退不超额" % [cleared, n])
		previous = n


func test_campaign_lamps_follow_exact_nests_even_after_skip() -> void:
	var peek := _peek("gauntlet", ["a6_boss_dead", "a11_boss_dead"])
	peek.lit_nests = ["gauntlet_A5:Props/Nest", "stage01_S1:Props/Nest", "gauntlet_A24:Props/Nest"]
	var s := TitleWorld.build_state(peek)
	eq(s.lit, 2)
	eq(s.act, 3)
	var world := _make_world(s)
	await flush(2)
	world.play_intro()
	world.skip_intro()
	for i in 14:
		eq(world.lanterns()[i].is_lit(), i in [1, 13])
	await _free_world(world)


func test_progress_lanterns_keep_local_light_pools_when_all_lit() -> void:
	var world := _make_world(_state("keep"))
	await flush(2)
	var lamps := world.lanterns()
	var pitch := lamps[1].position.x - lamps[0].position.x
	var light_count := 0
	for lamp in lamps:
		var halo := lamp.get_node("Halo") as Sprite2D
		ok(lamp.is_lit() and halo.visible, "满进度仍逐盏可见")
		ok(halo.get_rect().size.x * halo.scale.x < pitch * 1.6, "小光晕不会连成整条橙带")
		var light := lamp.light_node()
		if light != null:
			light_count += 1
			ok(light.texture.get_width() * light.texture_scale * 0.5 < pitch * 2.0,
					"实体点光只照亮附近的铁件")
	eq(light_count, TitleWorld.LIGHT_POOL_FIXTURES.size(), "不增加实体点光")
	var halo := lamps[0].get_node("Halo") as Sprite2D
	var idle_alpha := halo.modulate.a
	lamps[0].flare(1.0)
	lamps[0]._process(0.016)
	ok(halo.modulate.a > idle_alpha and halo.modulate.a <= 0.30, "灯芯保留短促反馈且不过曝")
	await _free_world(world)


func test_state_for_no_save_is_a_cold_forge() -> void:
	var s := TitleWorld.build_state(_peek("", [], "", false))
	eq(s["variant"], TitleWorld.VARIANT_COLD, "无存档 = 冷炉")
	eq(s["lit"], 0, "冷炉一盏灯都不亮")
	eq(s["cleared"], 0)
	eq(TitleWorld.grade_id(s), &"cold")


func test_state_for_a_journey_grades_by_act_and_counts_lanterns() -> void:
	var fresh := TitleWorld.build_state(_peek("gauntlet"))
	eq(fresh["variant"], TitleWorld.VARIANT_JOURNEY)
	eq(fresh["act"], 1)
	eq(fresh["lit"], 0)
	eq(TitleWorld.grade_id(fresh), &"act1")
	var completed := TitleWorld.build_state(_peek("gauntlet", [StoryFlow.done_flag("gauntlet")]))
	eq(completed["cleared"], 1)
	eq(completed["lit"], 1)
	eq(completed["done"], [true])


func test_state_for_each_ending() -> void:
	for ending in ["give", "keep", "snuff", "true_break"]:
		var s := _state(ending)
		eq(s["variant"], StringName(ending), "%s 变体" % ending)
		eq(s["act"], 1, "Gauntlet has one campaign entry")
		eq(s["cleared"], GameContext.LEVEL_ORDER.size(), "the campaign entry is complete")
		eq(TitleWorld.grade_id(s), StringName(ending), "%s 有自己的调色" % ending)
	eq(TitleWorld.build_state(_peek("stage07", [], "give"))["lit"], 14, "送剑：灯全亮")
	eq(TitleWorld.build_state(_peek("stage07", [], "keep"))["lit"], 14, "守火：灯全亮")
	eq(TitleWorld.build_state(_peek("stage07", [], "snuff"))["lit"], 0, "熄灭：灯全暗")
	eq(TitleWorld.build_state(_peek("stage08_true", [], "true_break"))["lit"], 14, "真结局：灯全亮")
	# 没见过的结局 id（旧测试里写过 "purified"）按已完成处理，不崩
	eq(TitleWorld.build_state(_peek("stage07", [], "purified"))["variant"], TitleWorld.VARIANT_GIVE)


## 真结局「破约」：变体 / 灯全亮 / 独立调色 / prop_plan 里的空链、升魂、零亡魂和半亮火盆。
func test_true_break_has_its_own_state_grade_and_prop_plan() -> void:
	var s := _state("true_break")
	eq(s["variant"], TitleWorld.VARIANT_TRUE_BREAK, "结局 id 直接成为变体")
	eq(s["ending"], "true_break", "状态里记着结局")
	eq(s["cleared"], GameContext.LEVEL_ORDER.size(), "the campaign entry is complete")
	eq(s["lit"], 14, "真结局：十四盏灯全亮")
	eq(s["act"], 1, "Gauntlet has one campaign entry")
	ok(TitleWorld.VARIANTS.has(TitleWorld.VARIANT_TRUE_BREAK), "VARIANTS 收录 true_break")
	eq(TitleWorld.grade_id(s), TitleWorld.VARIANT_TRUE_BREAK, "grade_id 指向自己的调色")
	ok(TitleWorld.GRADES.has(TitleWorld.VARIANT_TRUE_BREAK), "GRADES 里有 true_break")
	var grade: Dictionary = TitleWorld.GRADES[TitleWorld.VARIANT_TRUE_BREAK]
	for key in ["ambient", "furnace", "furnace_color", "forge", "shaft", "shaft_color", "embers",
			"ash", "steam", "gears", "lantern", "flicker"]:
		ok(grade.has(key), "true_break 调色有 %s" % String(key))
	eq(grade["furnace_color"], Color(0.45, 0.82, 0.96), "真结局的炉火是冷蓝色")
	ok(float(grade["forge"]) < float(TitleWorld.GRADES[&"keep"]["forge"]), "真结局比留守冷")
	var plan := TitleWorld.prop_plan(s)
	eq(plan["chain_mode"], SwordChain.MODE_EMPTY, "真结局：送剑链停空")
	eq(plan["ghosts"], 0, "真结局：亡魂都被放走了")
	eq(plan["souls_escape"], true, "真结局：真名升出屋顶")
	almost(float(plan["souls_rate"]), 1.0, 0.0001, "真结局：魂光满额")
	eq(plan["braziers"], [0.6, 0.6], "真结局：火盆半亮")
	eq(plan["knight_turns"], false, "真结局：桥上没有骑士")


func test_state_picks_the_saved_skin_or_the_origin_default() -> void:
	eq(TitleWorld.build_state(_peek("stage01", [], "", true, "skin_gothic_hero"))["skin"], &"skin_gothic_hero")
	eq(TitleWorld.build_state(_peek("stage01", [], "", true, "not_a_skin"))["skin"], SkinCatalog.DEFAULT_SKIN,
			"未知外观退回默认")
	eq(TitleWorld.build_state(_peek("stage01", [], "", true, "", "rust_automaton"))["skin"],
			&"skin_cemetery_hero", "没选外观时跟随起源的默认外观")
	eq(TitleWorld.build_state(_peek("", [], "", false))["skin"], SkinCatalog.DEFAULT_SKIN, "无存档默认骑士")


## 真的存档文件 -> state_from_save()（标题启动时还没 load_game，必须自己读盘）。
func test_state_from_save_peeks_the_file_on_disk() -> void:
	var saved_flags := SaveData.flags.duplicate()
	var saved_skin := SaveData.skin_id
	SaveData.save_path = SAVE_PATH
	SaveData.delete_save()
	SaveData.ending = ""
	SaveData.flags = PackedStringArray()
	SaveData.skin_id = ""
	var empty := TitleWorld.state_from_save()
	eq(empty["variant"], TitleWorld.VARIANT_COLD, "没有存档文件 -> 冷炉")

	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 3)
	cfg.set_value("meta", "scene", String(GameContext.LEVELS["stage04"]))
	cfg.set_value("player", "origin", "scrap_scavenger")
	cfg.set_value("story", "flags", [StoryFlow.done_flag("gauntlet")])
	cfg.set_value("profile", "ember_rank", 5)
	cfg.set_value("profile", "attribute_points", 2)
	cfg.set_value("profile", "skin_id", "skin_ash_runner")
	cfg.save(SAVE_PATH)
	var s := TitleWorld.state_from_save()
	eq(s["variant"], TitleWorld.VARIANT_JOURNEY, "读盘：旅程中")
	eq(s["chapter_id"], "stage04", "读盘：存档章节")
	eq(s["cleared"], 1, "读盘：旗标里的通关数")
	eq(s["skin"], &"skin_ash_runner", "读盘：外观")
	eq(s["rank"], 5, "读盘：阶位")
	eq(s["points"], 2, "读盘：属性点")

	cfg.set_value("meta", "ending", "keep")
	cfg.save(SAVE_PATH)
	var ended := TitleWorld.state_from_save()
	eq(ended["variant"], TitleWorld.VARIANT_KEEP, "读盘：守火结局")

	# 强制状态（工具 / 测试用）压过存档
	TitleWorld.forced_state = TitleWorld.build_state(_peek("", [], "", false))
	eq(TitleWorld.state_from_save()["variant"], TitleWorld.VARIANT_COLD, "forced_state 优先")
	SaveData.flags = saved_flags
	SaveData.skin_id = saved_skin


# ------------------------------------------------------------------- building ----

func test_every_variant_builds_within_the_light_and_node_budget() -> void:
	for label in _all_variants():
		var state := _state(label)
		var world := _make_world(state)
		await flush(6)
		ok(world.light_count() <= TitleWorld.MAX_LIGHTS, "%s: 灯 %d <= %d" % [label, world.light_count(), TitleWorld.MAX_LIGHTS])
		ok(world.node_count() <= 250, "%s: 节点 %d <= 250" % [label, world.node_count()])
		eq(world.lantern_count(), 14, "%s: 十四盏可见吊灯" % label)
		eq(world.lit_lanterns(), int(state["lit"]), "%s: 亮着的灯数 = 状态里的 lit" % label)
		ok(world.camera() != null, "%s: 活景自带 Camera2D" % label)
		var enabled := 0
		for lantern in world.lanterns():
			var light := lantern.light_node()
			if light == null:
				continue
			if light.enabled:
				enabled += 1
			ok(light.enabled == lantern.is_lit(), "%s: 灯亮 <=> 点光源开着" % label)
		ok(enabled <= 5, "%s: 十四盏灯共享不超过五个点光池" % label)
		ok(world.find_children("*", "LightOccluder2D", true, false).size() >= 2)
		ok((world.get_node("ShaftLight") as PointLight2D).shadow_enabled)
		ok((world.get_node("ForgeLight") as PointLight2D).shadow_enabled)
		await _free_world(world)


## 真结局也在 headless 里搭得起来：灯 / 节点不出预算，活景用的就是 prop_plan。
func test_true_break_builds_headless_within_the_light_and_node_budget() -> void:
	var state := _state("true_break")
	var world := _make_world(state)
	await flush(6)
	eq(world.variant(), TitleWorld.VARIANT_TRUE_BREAK, "活景按真结局搭起来")
	eq(world.grade(), TitleWorld.GRADES[TitleWorld.VARIANT_TRUE_BREAK], "场景用的是 true_break 调色")
	ok(world.light_count() <= TitleWorld.MAX_LIGHTS,
			"灯 %d <= %d" % [world.light_count(), TitleWorld.MAX_LIGHTS])
	ok(world.node_count() <= 250, "节点 %d <= 250" % world.node_count())
	eq(world.lantern_count(), 14, "十四盏可见吊灯")
	eq(world.lit_lanterns(), 14, "真结局：灯全亮")
	var plan := TitleWorld.prop_plan(state)
	eq(world.plan(), plan, "活景用的就是 prop_plan")
	eq(world.sword_chain().mode(), SwordChain.MODE_EMPTY, "送剑链停空")
	eq(world.ghosts().count(), 0, "没有亡魂")
	eq(world.braziers().levels(), [0.6, 0.6], "火盆半亮")
	ok(world.souls().is_escaping(), "魂光升出屋顶")
	await _free_world(world)


## 骑士穿着当前外观（帧、染色、巨剑）；每套皮肤都试一遍。
func test_the_knight_wears_the_current_skin() -> void:
	for skin in SkinCatalog.ids():
		var world := _make_world(TitleWorld.build_state(_peek("gauntlet", [], "", true, String(skin))))
		await flush(3)
		var sprite := world.knight_sprite()
		ok(sprite != null, "%s: 骑士精灵存在" % String(skin))
		if sprite == null:
			await _free_world(world)
			continue
		var source := DensityTextures.source_path(sprite.texture)
		ok(source.contains("ember_doll_knight/idle/"), "%s: 标题骑士使用人偶待机帧" % String(skin))
		eq(sprite.modulate, SkinCatalog.tint_of(skin), "%s: 染色一致" % String(skin))
		almost(sprite.position.y, -40.0, 0.01, "%s: 脚底仍落在桥面" % String(skin))
		var sword := world.knight().get_node_or_null("Visual/Greatsword") as Greatsword
		ok(sword != null and not sword.is_showing(), "%s: 标题用帧画里的剑" % String(skin))
		await _free_world(world)


func test_each_variant_puts_the_right_actors_on_the_bridge() -> void:
	var cold := _make_world(TitleWorld.build_state(_peek("", [], "", false)))
	await flush(3)
	ok(cold.knight() != null and cold.planted_sword() == null and cold.nest() == null, "冷炉：只有骑士")
	await _free_world(cold)

	var give := _make_world(TitleWorld.build_state(_peek("stage07", [], "give")))
	await flush(3)
	ok(give.knight() == null, "送剑：骑士不在了")
	ok(give.planted_sword() != null, "送剑：桥上只剩插着的巨剑")
	eq(give.sparks().active_count(TitleSparks.Kind.SPECK), TitleSparks.CAPS[TitleSparks.Kind.SPECK],
			"送剑：飘着一些锈屑")
	await _free_world(give)

	var keep := _make_world(TitleWorld.build_state(_peek("stage07", [], "keep")))
	await flush(3)
	ok(keep.knight() != null, "守火：骑士在")
	ok(keep.knight().position.x > TitleWorld.KNIGHT_X + 40.0, "守火：骑士位于炉口那一端")
	ok(keep.knight().position.x < TitleWorld.MASS_RIGHT_POS.x - TitleWorld.PARALLAX.x,
			"守火：视差移动到边缘也不把坐姿藏到右炉墙后")
	eq(keep.knight_sprite().current(), "seated", "守火：专用坐姿，不再复用站立idle")
	ok(keep.knight_sprite().texture.resource_path.contains("seated_"))
	ok(keep.nest() != null, "守火：余烬巢点着")
	await _free_world(keep)

	var snuff := _make_world(TitleWorld.build_state(_peek("stage07", [], "snuff")))
	await flush(3)
	ok(snuff.knight() == null and snuff.planted_sword() == null, "熄灭：桥上空了")
	eq(snuff.lit_lanterns(), 0, "熄灭：灯全暗")
	ok(snuff.get_node("ForgeLight").color.r > snuff.get_node("ForgeLight").color.g * 2.0, "熄灭：只剩一点将熄的红光")
	await _free_world(snuff)


## configure() 在搭好之后也能切换变体：旧演员被收走、新演员上场。
func test_configure_swaps_the_actors() -> void:
	var world := _make_world(TitleWorld.build_state(_peek("", [], "", false)))
	await flush(3)
	ok(world.knight() != null, "起初骑士在")
	world.configure(TitleWorld.build_state(_peek("stage07", [], "give")))
	await flush(3)
	ok(world.knight() == null, "切到送剑后骑士被收走")
	ok(world.planted_sword() != null, "巨剑插上了")
	world.configure(_journey(4))
	await flush(3)
	ok(world.knight() != null and world.planted_sword() == null, "回到旅程：骑士回来，巨剑收走")
	eq(world.lit_lanterns(), 4, "亮灯数跟着状态走")
	await _free_world(world)


# ----------------------------------------------------------------- the motion ----

## 齿轮的帧覆盖整整一个辐条周期：转满一个周期正好回到起始帧（循环无缝），且不越界。
func test_gears_loop_seamlessly_over_one_spoke_period() -> void:
	var world := _make_world(_journey(4))
	await flush(2)
	ok(world.gears().size() >= 3, "至少三个齿轮")
	for gear in world.gears():
		var start := gear.frame
		var seconds := gear.period_degrees / (gear.speed * gear.speed_mult) if gear.speed_mult > 0.0 else 0.0
		ok(seconds > 0.0, "%s 在转" % String(gear.name))
		var seen := {}
		var t := 0.0
		var angle0 := gear.angle()
		while t < seconds - 0.001:
			gear._process(0.05)
			t += 0.05
			seen[gear.frame] = true
			ok(gear.frame >= 0 and gear.frame < gear.frame_count(), "%s 帧不越界" % String(gear.name))
		gear._process(seconds - t)
		# compare modulo the period: landing a hair either side of the wrap is still a closed loop
		var diff := fposmod(gear.angle() - angle0 + gear.period_degrees * 0.5, gear.period_degrees) \
				- gear.period_degrees * 0.5
		almost(diff, 0.0, 0.05, "%s 转满一周期回到原角度" % String(gear.name))
		var dframe := posmod(gear.frame - start, gear.frame_count())
		ok(dframe == 0 or dframe == 1 or dframe == gear.frame_count() - 1,
				"%s 转满一周期回到起始帧（差 %d）" % [String(gear.name), dframe])
		ok(seen.size() >= gear.frame_count() - 2, "%s 走遍了各帧 (%d/%d)" % [String(gear.name), seen.size(), gear.frame_count()])
		ok(gear.hframes * gear.vframes >= gear.frame_count(), "%s 的网格装得下全部帧" % String(gear.name))
		ok(gear.texture.get_width() <= 2048 and gear.texture.get_height() <= 2048, "%s 贴图尺寸友好" % String(gear.name))
	await _free_world(world)


func test_cold_forge_gears_barely_turn_and_a_snuffed_one_stops() -> void:
	var cold := _make_world(TitleWorld.build_state(_peek("", [], "", false)))
	var snuff := _make_world(TitleWorld.build_state(_peek("stage07", [], "snuff")))
	var act3 := _make_world(_journey(8))
	await flush(2)
	ok(cold.gears()[0].speed_mult < act3.gears()[0].speed_mult * 0.5, "冷炉的齿轮比第三幕慢得多")
	almost(snuff.gears()[0].speed_mult, 0.0, 0.0001, "熄灭的炉：齿轮不转")
	await _free_world(cold)
	await _free_world(snuff)
	await _free_world(act3)


## 炉口是一条 16 帧的预渲染贴图，只有一个写入点：烧着时整帧走遍 0..15（8..15 也得看得到），
## 冷炉 / 熄火停止切帧（冷炉从头搭起就停在冷帧 0），不在冷厅里继续动画。
func test_furnace_mouth_plays_all_sixteen_frames_and_a_cold_forge_holds_a_cold_frame() -> void:
	var world := _make_world(TitleWorld.build_state(_peek("stage07", [], "keep")))
	await flush(2)
	var mouth := world.get_node_or_null("MassRight/ForgeMouth") as Sprite2D
	ok(mouth != null, "MassRight 下挂着自发光炉口")
	if mouth == null:
		await _free_world(world)
		return
	eq(mouth.hframes, 16, "炉口贴图条有 16 帧")
	eq(TitleWorld.MOUTH_FRAMES, 16, "16 帧常量与资产一致")
	eq(mouth.vframes, 1, "帧条只有一行")
	ok(mouth.texture != null and mouth.texture.get_width() % mouth.hframes == 0,
			"贴图宽度能被帧数整除")
	eq(mouth.get_rect().size, Vector2(60.0, 66.0), "单帧仍是 60x66 的炉口锚点")
	world.set_process(false)
	# 烧着：从同一时刻起按 60Hz 推进 1.5s（12fps 一轮再加两帧），收集看得到的帧。
	world._t = 0.0
	var dt := 1.0 / 60.0
	var seen := {}
	var previous := -1
	for _i in 90:
		world._process(dt)
		var frame := mouth.frame
		ok(frame >= 0 and frame < TitleWorld.MOUTH_FRAMES, "炉口帧不越界 (%d)" % frame)
		if previous >= 0:
			ok(frame == previous or frame == (previous + 1) % TitleWorld.MOUTH_FRAMES,
					"整帧步进，不跳帧（%d -> %d）" % [previous, frame])
		previous = frame
		seen[frame] = true
	for frame in range(8, TitleWorld.MOUTH_FRAMES):
		ok(seen.has(frame), "烧着时第 %d 帧真的显示过" % frame)
	eq(seen.size(), TitleWorld.MOUTH_FRAMES, "烧着时走遍 16 帧 (%d/16)" % seen.size())
	# 热炉切到冷炉：时间继续走，炉口停在切换那一刻的帧上，不再切帧。
	world.configure(TitleWorld.build_state(_peek("", [], "", false)))
	world._t = 41.0
	var stopped := mouth.frame
	for _i in 30:
		world._process(dt)
	eq(mouth.frame, stopped, "切到冷炉：30 帧里炉口一帧都不切")
	# 熄火同理：冷厅里没有任何切帧。
	world.configure(TitleWorld.build_state(_peek("stage07", [], "snuff")))
	var stopped_snuff := mouth.frame
	for _i in 10:
		world._process(dt)
	eq(mouth.frame, stopped_snuff, "切到熄火：炉口也停住")
	await _free_world(world)

	# 冷炉从头搭起来：炉口停在贴图条第 0 帧（冷帧），从不播放。
	var cold := _make_world(TitleWorld.build_state(_peek("", [], "", false)))
	await flush(2)
	cold.set_process(false)
	var cold_mouth := cold.get_node_or_null("MassRight/ForgeMouth") as Sprite2D
	ok(cold_mouth != null, "冷炉也有炉口")
	if cold_mouth != null:
		eq(cold_mouth.frame, 0, "冷炉：炉口停在冷帧 0")
		cold._t = 23.0
		var cold_frames := {}
		for _i in 30:
			cold._process(dt)
			cold_frames[cold_mouth.frame] = true
		eq(cold_frames.size(), 1, "冷炉：炉口一帧都不动")
		eq(cold_mouth.frame, 0, "冷炉：始终停在冷帧 0")
	await _free_world(cold)


## 视差平滑移动：指针推到边上，每一层的位置和摄像机偏移有限且不超出振幅。
func test_parallax_returns_to_origin_and_preserves_depth() -> void:
	var world := _make_world(_journey(4))
	await flush(2)
	for pointer in [Vector2(1, 1), Vector2(-1, 0.4), Vector2(0.37, -0.81)]:
		world.set_pointer(pointer)
		for i in 90:
			world._process(1.0 / 60.0)
		world.nudge(1.0)
		world._process(1.0 / 60.0)
		_assert_finite_layers(world, str(pointer))
		var cam := world.camera_offset()
		ok(cam.is_finite(), "camera offset remains finite")
		ok(absf(cam.y) <= 1.01, "摄像机呼吸不超过 1px")
	# 指针居中、没有推力 -> 回到基准位置（呼吸除外）
	world.set_pointer(Vector2.ZERO)
	world._push_kick = 0.0
	for i in 400:
		world._process(1.0 / 60.0)
	var hall_mid := world.get_node("HallMid") as Node2D
	ok(hall_mid.position.is_equal_approx(Vector2(-32.0, -4.0)), "指针归中后中厅回到基准位 %s" % hall_mid.position)
	# 近景（山体）比远景（厅尾）动得多
	world.set_pointer(Vector2(1, 0))
	for i in 240:
		world._process(1.0 / 60.0)
	var near_shift: float = absf((world.get_node("MassLeft") as Node2D).position.x - TitleWorld.MASS_LEFT_POS.x)
	var far_shift: float = absf((world.get_node("HallFar") as Node2D).position.x - (-32.0))
	ok(near_shift > far_shift * 1.5, "近景位移 %.0f 大于远景 %.0f" % [near_shift, far_shift])
	await _free_world(world)


## 开屏：黑起 -> 灯逐盏亮；跳过 = 直接落到终态；退场 = 灯逐盏灭。
func test_intro_lights_come_on_one_by_one_and_skip_lands_the_final_state() -> void:
	var state := _journey(8)
	var world := _make_world(state)
	await flush(2)
	var want: int = state["lit"]
	ok(want >= 3, "测试用例有足够多的亮灯")
	eq(world.lit_lanterns(), want, "搭好即终态")
	var duration := world.play_intro(0.2)
	ok(duration > 0.8, "开屏有时长 (%.2f)" % duration)
	eq(world.lit_lanterns(), 0, "开屏一开始灯全是暗的")
	# one by one: frame by frame we must see an in-between count (not 0 -> all at once)
	var seen := {}
	var intro_wait := get_tree().create_timer(duration + 0.4)
	while intro_wait.time_left > 0.0:
		await get_tree().process_frame
		seen[world.lit_lanterns()] = true
	var intermediate := false
	for n in seen:
		if int(n) >= 1 and int(n) < want:
			intermediate = true
	ok(intermediate, "开屏是逐盏点亮的，看到过的亮灯数：%s" % str(seen.keys()))
	eq(world.lit_lanterns(), want, "开屏结束时灯数 = 状态里的 lit")
	world.skip_intro()
	eq(world.lit_lanterns(), want, "跳过开屏直接落到终态")
	ok(world._intro_level >= 1.0, "环境光回到满")
	var out := world.quit_out(0.1)
	ok(out > 0.5, "退场有时长")
	var seen_out := {}
	var outro_wait := get_tree().create_timer(out + 0.4)
	while outro_wait.time_left > 0.0:
		await get_tree().process_frame
		seen_out[world.lit_lanterns()] = true
	var intermediate_out := false
	for n in seen_out:
		if int(n) >= 1 and int(n) < want:
			intermediate_out = true
	ok(intermediate_out, "退场是逐盏熄灭的，看到过的亮灯数：%s" % str(seen_out.keys()))
	eq(world.lit_lanterns(), 0, "退场后灯全灭")
	await _free_world(world)


func test_particles_stay_inside_their_pools() -> void:
	var world := _make_world(_journey(13))
	await flush(30)
	var nodes_before := world.node_count()
	for _i in 300:
		world._process(1.0 / 60.0)
	eq(world.node_count(), nodes_before, "连续跑 300 帧节点数不增长")
	var sparks := world.sparks()
	var total := 0
	for cap in TitleSparks.CAPS:
		total += int(cap)
	ok(sparks.live_count() <= total, "活着的粒子 %d <= 池容量 %d" % [sparks.live_count(), total])
	ok(sparks.active_count(TitleSparks.Kind.EMBER) > 0, "第四幕有余烬")
	sparks.burst(Vector2(320, 200), 500)
	ok(sparks.live_count() <= total, "一次大迸发也不超出池 (%d)" % sparks.live_count())
	ok(sparks.puff_count() <= TitleSparks.MAX_PUFFS, "蒸汽不超出池")
	await _free_world(world)


# --------------------------------------------------------------- the screen -----

func _open_title(live: bool = true) -> TitleScreen:
	var packed := load(TITLE_SCENE) as PackedScene
	var title := packed.instantiate() as TitleScreen
	title.live_scene_enabled = live
	add_child(title)
	await get_tree().process_frame
	await get_tree().process_frame
	return title


## Keyart 节点（名字、类、拉伸模式是测试和工具依赖的）显示的是活景的视口贴图，
## 视口保持 640×360 的逻辑尺寸并使用当前纹理过滤。
func test_the_keyart_node_shows_the_live_viewport() -> void:
	var title: TitleScreen = await _open_title(true)
	var keyart := title.get_node_or_null("Keyart") as TextureRect
	ok(keyart != null, "Keyart 还在")
	eq(int(keyart.stretch_mode), int(TextureRect.STRETCH_KEEP_ASPECT_COVERED), "任何比例都铺满")
	ok(keyart.texture is ViewportTexture, "Keyart 显示的是视口贴图")
	eq(keyart.expand_mode, TextureRect.EXPAND_IGNORE_SIZE, "native texture cannot enlarge the title layout")
	ok(keyart.size.is_equal_approx(title.size), "QHD texture fills the same UI rectangle")
	var vp := title.get_node_or_null("WorldViewport") as SubViewport
	ok(vp != null, "世界视口存在")
	if vp == null:
		title.queue_free()
		return
	var density := mini(PresentationMetrics.MAX_WORLD_DENSITY, int(PresentationMetrics.for_window(get_tree().root)["scale"]))
	eq(vp.size, PresentationMetrics.WORLD_SIZE * density, "native physical raster")
	eq(vp.size_2d_override, PresentationMetrics.WORLD_SIZE, "logical view stays 640x360")
	eq(vp.snap_2d_transforms_to_pixel, not DensityTextures.hd_enabled, "pixel snap follows the selected art pipeline")
	eq(vp.canvas_item_default_texture_filter, DensityTextures.preferred_viewport_filter())
	eq(vp.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	ok(vp.world_2d != get_viewport().world_2d, "title lighting uses its own viewport")
	eq(keyart.texture_filter, DensityTextures.preferred_canvas_filter())
	if DensityTextures.hd_enabled:
		eq(keyart.material, null, "headless HD title uses a filtered copy")
	else:
		ok(keyart.material is ShaderMaterial, "pixel title uses a compositing shader")
	ok(title.world() != null, "标题持有活景")
	# 看不见时不再渲染
	title.visible = false
	await get_tree().process_frame
	eq(int(vp.render_target_update_mode), int(SubViewport.UPDATE_DISABLED), "隐藏后停止渲染")
	title.visible = true
	await get_tree().process_frame
	eq(int(vp.render_target_update_mode), int(SubViewport.UPDATE_ALWAYS), "再显示就恢复")
	title.queue_free()
	await get_tree().process_frame


## USE_LIVE_SCENE=false：回到旧的静态 keyart，同一个 Keyart 节点，不建视口。
func test_without_the_live_scene_the_old_keyart_is_shown() -> void:
	ok(TitleScreen.USE_LIVE_SCENE, "默认开着活景")
	var title: TitleScreen = await _open_title(false)
	var keyart := title.get_node_or_null("Keyart") as TextureRect
	ok(keyart != null, "回退模式也有 Keyart")
	ok(keyart.texture != null and not (keyart.texture is ViewportTexture), "显示的是静态贴图")
	eq(keyart.texture.resource_path, TitleScreen.KEYART_PATH, "就是旧 keyart")
	eq(int(keyart.stretch_mode), int(TextureRect.STRETCH_KEEP_ASPECT_COVERED), "拉伸模式不变")
	ok(title.get_node_or_null("WorldViewport") == null, "回退模式不建世界视口")
	ok(title.world() == null, "回退模式没有活景")
	ok(title.get_node("Menu") is MenuList and title.find_child("Masthead", true, false) != null, "版式照常")
	# 回退模式下开屏 / 跳过 / 离开都照走
	title.quit_on_finish = false
	title._skip_intro()
	ok(not title.intro_playing(), "回退模式可跳过开屏")
	title._on_chosen(&"quit")
	title._finish_quit()
	ok(title.quit_finished(), "回退模式可退出")
	title.queue_free()
	await get_tree().process_frame


func test_the_title_hands_its_look_to_the_world() -> void:
	TitleWorld.forced_state = TitleWorld.build_state(_peek("stage07", [], "snuff"))
	var title: TitleScreen = await _open_title(true)
	eq(title.world().variant(), TitleWorld.VARIANT_SNUFF, "活景按存档状态搭起来")
	eq(title.look()["variant"], TitleWorld.VARIANT_SNUFF, "标题也持有同一份状态")
	title.queue_free()
	await get_tree().process_frame
