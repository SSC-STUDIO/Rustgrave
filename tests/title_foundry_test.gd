extends TestCase

const WORLD := preload("res://scenes/ui/TitleWorld.tscn")
const Crucible := preload("res://scripts/ui/title_crucible.gd")


func _open_world() -> TitleWorld:
	var viewport := SubViewport.new()
	viewport.world_2d = World2D.new()
	viewport.size = PresentationMetrics.WORLD_SIZE
	viewport.disable_3d = true
	add_child(viewport)
	var world := WORLD.instantiate() as TitleWorld
	world.state = TitleWorld.build_state({"has_save": false})
	viewport.add_child(world)
	return world


## 从冷炉到旺炉，铁水和砧面保留局部热色。熄火后坩埚停止倾倒。
func test_cold_pours_slowly_and_a_snuffed_forge_does_not_pour() -> void:
	var world := _open_world()
	var crucible := world.crucible() as Crucible
	ok(crucible.glow_node() == null and world.hammer().glow_node() == null,
			"坩埚口和锤砧没有独立的加色光团")
	var walkway := crucible.get_parent().get_node("FarWalkway") as Sprite2D
	ok(crucible.get_index() < walkway.get_index(), "对岸栈桥在铁水前面，挡住实心桥面处的铁水")

	# 冷炉：允许低速倾倒（不是满速，但必须有铁水柱 / 落点）
	var cold_speed := crucible.speed()
	ok(cold_speed > 0.05, "无存档冷炉仍有低速倾倒 (%.3f)" % cold_speed)
	ok(crucible.is_pouring() or crucible.phase() == Crucible.Phase.POUR, "冷炉开场就在倒铁水")
	crucible.advance(4.0)
	ok(crucible.has_landed(), "冷炉的铁水落到熔池")
	var hit := crucible.impact_point()
	ok(hit.x > 284.0 and hit.x < 303.0, "倾倒点留在左火盆与骑士的剑尖之间")
	for offset in [Vector2(-9, 4.5), Vector2(9, -4.5)]:
		world._shift = offset
		world._apply_parallax(true)
		var contact := world._river.to_local(crucible.to_global(hit))
		almost(contact.x, hit.x + 32.0, 0.01, "落点和池水共用视差")
		ok(contact.y > 12.0 and contact.y < 30.0, "铁水落在熔池发亮的区域")
	ok(crucible.pour_count() > 0, "冷炉真的倒过一次 (%d)" % crucible.pour_count())
	ok(not crucible.stream_polyline().is_empty(), "冷炉也有可见的铁水柱")

	# 热炉比冷炉倒得快；切到留守结局（最旺的炉厅）来比较
	world.configure(TitleWorld.build_state({"has_save": true, "ending": "keep"}))
	var hot_speed := crucible.speed()
	ok(hot_speed > cold_speed, "热炉比冷炉倒得快 (%.2f > %.2f)" % [hot_speed, cold_speed])
	crucible.advance(1.0)
	ok(crucible.is_pouring(), "运转中的炉厅仍有开场倾倒")
	ok(crucible.has_landed(), "热炉保留熔池落点")

	# 熄火：停倒、清空上一个状态的铁水及落点
	world.configure(TitleWorld.build_state({"has_save": true, "ending": "snuff"}))
	eq(crucible.phase(), Crucible.Phase.LOAD)
	almost(crucible.speed(), 0.0, 0.0001, "熄火的炉不再倒铁水")
	ok(crucible.stream_polyline().is_empty() and not crucible.has_landed(), "停炉清空上一个状态的铁水及落点")


func test_knight_light_tracks_the_silhouette_without_lifting_the_contact_shadow() -> void:
	var world := _open_world()
	var knight := world.knight()
	var visual := knight.get_node("Visual") as Node2D
	var shadow := visual.get_node("FootShadow") as Sprite2D
	ok(world.find_child("KnightRim", true, false) == null, "不再用浮空椭圆模拟骑士边缘光")
	ok(world.knight_sprite().material is ShaderMaterial, "边缘光直接由骑士剪影绘制")
	var floor_y := knight.global_position.y + 0.5
	for step in [0.2, 0.85, 2.1]:
		world._update_knight_breath(step)
		almost(shadow.global_position.y, floor_y, 0.001, "呼吸不把接触影带离桥面")
	visual.position.x += 12.0
	almost(shadow.global_position.x, visual.global_position.x, 0.001, "接触影跟随横向脚步")


func test_idle_forge_lights_stay_steady_between_events() -> void:
	var world := _open_world()
	world.configure(TitleWorld.build_state({"has_save": true}))
	world._t = 0.0
	world._update_lights(0.0)
	var pit_base := world._pit_light.energy
	var forge_base := world._forge_light.energy
	ok(pit_base > 0.0 and forge_base > 0.0, "热炉仍照亮桥面")
	for frame in 36:
		world._t = float(frame) * 0.15
		world._update_lights(0.0)
		almost(world._pit_light.energy, pit_base, pit_base * 0.03, "熔池不做脉冲闪烁")
		almost(world._forge_light.energy, forge_base, forge_base * 0.03, "炉墙反光不跳变")
	eq(world._shaft_light.shadow_filter, PointLight2D.SHADOW_FILTER_PCF13)
	eq(world._forge_light.shadow_filter, PointLight2D.SHADOW_FILTER_PCF13)


func test_bridge_side_elevation_and_piers_are_aligned() -> void:
	var world := _open_world()
	var stage := world.get_node("Stage") as Node2D
	var bridge := stage.get_node("Bridge") as Sprite2D
	var bridge_ext := bridge.get_node("BridgeExt") as Sprite2D
	var rail := stage.get_node("BridgeFront") as Sprite2D
	var rail_ext := rail.get_node("BridgeFrontExt") as Sprite2D
	eq(bridge.position, TitleWorld.BRIDGE_POS, "主桥使用带透视桥面与后侧围栏的贴图")
	eq(bridge.region_rect, Rect2(0.0, 0.0, 288.0, 76.0), "主桥左段保留完整中央X桁架并停在铆接立柱 x=288")
	eq(bridge_ext.position, Vector2(288.0, 0.0), "主桥右段紧接 x=288 无缝衔接")
	eq(bridge_ext.region_rect, Rect2(64.0, 0.0, 148.0, 76.0), "主桥右段从对称铆接立柱 x=64 起切")
	eq(rail.texture, world._tex("bridge_front.png"), "近侧护栏使用手绘哥特铁栏贴图")
	eq(rail.region_rect, Rect2(0.0, 0.0, 288.0, 76.0), "近侧护栏左段与主桥同停在 x=288 栏柱")
	eq(rail_ext.position, Vector2(288.0, 0.0), "近侧护栏右段紧接 x=288 无缝衔接")
	eq(rail_ext.region_rect, Rect2(64.0, 0.0, 148.0, 76.0), "近侧护栏右段与主桥同切 x=64 栏柱避免重柱")
	ok(rail.z_index > world.braziers().z_index, "火盆位于近侧护栏里面（后方）")
	ok(rail.z_index > world.knight().z_index, "骑士位于近侧护栏里面（后方）")
	ok(bridge.material is ShaderMaterial, "主桥下桁架具备熔河反光着色器")

	ok(stage.get_node_or_null("BridgeSupports") == null, "已去掉桥下拱形桥墩贴图")

	# Remade hall_mid.png must keep its central lower chasm completely transparent (no overlapping phantom catwalk).
	var hall_mid_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/hd/title/hall_mid.png"))
	ok(hall_mid_img != null, "重做的 hall_mid.png 存在")
	if hall_mid_img != null:
		var max_center_alpha := 0.0
		for py in range(860, 1440, 20):
			for px in range(720, 1680, 40):
				max_center_alpha = maxf(max_center_alpha, hall_mid_img.get_pixel(px, py).a)
		almost(max_center_alpha, 0.0, 0.005, "重做的 hall_mid.png 中央下部深渊全透明，不再叠加像素栈桥或悬空断柱")
	var mass_left := world.find_child("MassLeft", true, false) as Sprite2D
	var flue_coupling := mass_left.get_node_or_null("BridgeAbutmentLeft") as Node2D if mass_left != null else null
	ok(flue_coupling != null, "左侧牛腿同时绘出斜烟道的铸铁连接法兰")
	if flue_coupling != null:
		eq(flue_coupling.get_parent(), mass_left, "法兰随前景烟道保持同一视差层")
		eq(flue_coupling.z_index, 1, "法兰盖过烟道后方的吊链")
	ok(world.light_count() <= TitleWorld.MAX_LIGHTS, "烟道法兰不增加点光源预算")
	var title := (preload("res://scenes/ui/TitleScreen.tscn") as PackedScene).instantiate() as TitleScreen
	add_child(title)
	ok(title._ep_shade is TitleScreen.FeatheredScrim, "墓志衬底使用四边羽化 FeatheredScrim，不在岩浆上切出矩形黑框")
	title.queue_free()
	await get_tree().process_frame


func test_bridge_stays_seated_between_both_abutments_as_the_camera_moves() -> void:
	var world := _open_world()
	var bridge := world.get_node("Stage/Bridge") as Sprite2D
	var left := world.get_node("MassLeft") as Sprite2D
	var right := world.get_node("MassRight") as Sprite2D
	var station := world.station() as Node2D
	var left_seat := left.to_local(bridge.global_position)
	var right_seat := right.to_local(bridge.global_position)
	var station_mount := bridge.to_local(station.global_position)
	for pointer: Vector2 in [Vector2(-1, 1), Vector2(1, -1)]:
		world.set_pointer(pointer)
		world._process(1.0)
		world._dolly = TitleWorld.DOLLY_FROM
		world._push = 5.0
		world._apply_parallax(true)
		ok(left.to_local(bridge.global_position).is_equal_approx(left_seat), "左支座贴合底梁")
		ok(right.to_local(bridge.global_position).is_equal_approx(right_seat), "右支座贴合底梁")
		ok(bridge.to_local(station.global_position).is_equal_approx(station_mount), "机务台随主梁移动")


func test_station_controls_clear_the_deck_and_follow_their_plaques() -> void:
	var world := _open_world()
	var board := world.station() as TitleMachineStation
	var bridge := world.get_node("Stage/Bridge") as Sprite2D
	var deck_y := bridge.to_global(Vector2(0, TitleWorld.DECK_Y - TitleWorld.BRIDGE_POS.y)).y
	almost(board.to_global(Vector2(0, board.BASE_Y)).y, deck_y, 0.1, "机务台脚座落在桥面")
	var previous := Rect2()
	for row: Dictionary in board.hit_rects():
		var part: Rect2 = row.part
		var label: Rect2 = row.name
		ok(part.end.y < deck_y and label.end.y < deck_y, "机件和铭牌都在桥上方")
		ok(not previous.intersects(part) and not part.intersects(label), "留出操作间隙")
		ok(part.has_point(board.anchor(row.kind)) and label.has_point(board.name_anchor(row.kind)),
				"机件和铭牌中心均落在相应命中范围")
		previous = part


func test_overhead_hangers_stay_embedded_in_the_roof() -> void:
	var world := _open_world()
	eq(world.get_node_or_null("Roof"), null, "已移除废除的 roof.png 屋架贴图")
	var chain = world.sword_chain()
	var sockets: Array[Vector2] = []
	for hx: float in chain.HANGER_XS:
		sockets.append(Vector2(hx, chain.ANCHOR_Y))
	for pointer: Vector2 in [Vector2.ZERO, Vector2(-1, 1), Vector2(1, -1)]:
		world.set_pointer(pointer)
		world._process(1.0)
		world._dolly = TitleWorld.DOLLY_FROM
		world._push = 8.0
		world._apply_parallax(true)
		var points := PackedVector2Array()
		for socket in sockets:
			points.append(chain.to_global(socket))
		for banner in world.banners():
			points.append(banner.to_global(Vector2(0.0, -banner.SLING_HEIGHT)))
		for point in points:
			ok(point.y <= 24.0, "吊点 %s 仍锚定在顶部天花梁内 (%s)" % [point, pointer])


func test_mesh_keeps_axle_spacing_and_tooth_phase() -> void:
	var world := _open_world()
	var driver := world.get_node("Gears/GearBig") as TitleGear
	var driven := world.get_node("Gears/GearSmall") as TitleGear
	var axis := driven.global_position - driver.global_position
	var pitch := TAU / 28.0
	eq(driver.texture, driven.texture, "两轮使用相同齿形")
	eq(driver.scale, driven.scale, "相邻轮齿的节距相等")
	var spacing := axis.length() / driver.scale.x
	ok(spacing > 66.0 + 59.0 and spacing < 2.0 * 66.0, "齿顶进入齿槽，并与槽底留有间隙")
	for heat in [0.0, 0.12, 1.3]:
		driver.speed_mult = heat
		driven.speed_mult = heat
		var before := driver.rotation
		driver._process(4.0)
		driven._process(4.0)
		almost(angle_difference(before, driver.rotation), deg_to_rad(4.0 * 4.5 * heat), 0.0001)
		var phase := fposmod(driver.rotation + driven.rotation - 2.0 * axis.angle(), pitch)
		almost(phase, pitch * 0.5, 0.0001, "反向同步，齿顶对齿槽")
	world._push = 12.0
	world._apply_parallax(true)
	ok((driven.global_position - driver.global_position).is_equal_approx(axis), "两根轴随同一机架移动")


func test_river_current_loops_and_stops_in_the_snuffed_hall() -> void:
	var world := _open_world()
	var pool := world._river.material as ShaderMaterial
	ok(pool != null and pool.get_shader_parameter("slag") is Texture2D, "河床保留绘制的冷渣和炽流")
	var cold := world._river_flow
	ok(cold > 0.0, "冷炉有细流")
	world.configure(TitleWorld.build_state({"has_save": true, "ending": "keep"}))
	ok(world._river_flow > cold, "炉旺时流速加快")
	world._river_scroll = 703.5
	world._animate_props(0.25)
	ok(world._river_scroll < 4.0, "贴图绕回河道起点")
	world.configure(TitleWorld.build_state({"has_save": true, "ending": "snuff"}))
	var stopped := world._river_scroll
	var stopped_time: float = pool.get_shader_parameter("flow_time")
	ok(stopped_time > 0.0, "有流速时熔面波纹推进")
	almost(pool.get_shader_parameter("heat"), 0.0, 0.0001, "熄火时暗壳退去热色")
	world._animate_props(1.0)
	eq(pool.get_shader_parameter("flow_time"), stopped_time, "熄火后波纹也停下")
	eq(world._river_scroll, stopped, "熄火后熔面停止流动")
	eq(world._river_current.self_modulate.a, 0.0, "暗壳上没有流动高光")


func test_control_room_uses_the_knight_present_on_the_bridge() -> void:
	var world := _open_world()
	var room := world.control_room_stage()
	var actor := room.get_node("RoomKnight") as Node2D
	world.enter_control_room(true)
	ok(not world._knight_visual.visible and actor.visible, "在室内接续桥上的骑士")
	eq(actor.modulate, world._knight_anim.modulate, "进控制室保留同一套盔甲染色")
	world.enter_control_room(false)
	for ending in ["keep", "give", "snuff"]:
		world.configure(TitleWorld.build_state({"has_save": true, "ending": ending}))
		world.enter_control_room(true)
		ok(not actor.visible, "控制室不复制桥上的静态或缺席角色 " + ending)
		world.enter_control_room(false)
