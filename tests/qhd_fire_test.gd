extends TestCase


## HD 基线（regen/redo/shrine_flame_2048x384）：逻辑画布仍是 EmberNest 的
## 8x(16x24) 火舌，但物理像素从旧 8x（1024x192）升到 16x（2048x384）。
## regen 原图底部有 69px 透明留白，集成到 assets/hd/fx/shrine_flame.png 时已把
## 实心燃料根对齐到纹理最后一行 —— 火盆的底边锚点因此不会被垫高。
const FLAME_PHYSICAL := Vector2i(2048, 384)
const FLAME_ROWS := 8


func test_shrine_fire_has_physical_detail_and_a_fixed_fuel_root() -> void:
	var tex := DensityTextures.load_texture(EmberNest.FLAME_PATH)
	eq(tex.get_size(), Vector2(128, 24), "logical flame canvas unchanged")
	eq(DensityTextures.source_path(tex), EmberNest.FLAME_PATH)
	ok(bool(tex.get_meta("hd_active", false)), "HD regen strip is the live texel source")
	var image := tex.get_image()
	eq(image.get_size(), FLAME_PHYSICAL, "16x physical regen detail")
	var cell_size := Vector2i(FLAME_PHYSICAL.x / FLAME_ROWS, FLAME_PHYSICAL.y)
	var poses := {}
	for frame in FLAME_ROWS:
		var cell := image.get_region(Rect2i(frame * cell_size.x, 0, cell_size.x, cell_size.y))
		poses[hash(cell.get_data())] = true
		ok(cell.get_pixel(cell_size.x / 2, cell_size.y - 1).a > 0.9,
				"flame grows from fixed bottom fuel root")
		almost(cell.get_pixel(0, 0).a, 0.0)
		almost(cell.get_pixel(cell_size.x - 1, 0).a, 0.0)
		var rect := cell.get_used_rect()
		ok(rect.end.y == cell_size.y and rect.position.y > 0,
				"root never floats; tip has transparent headroom")
	eq(poses.size(), 8, "eight distinct regen flame poses")


func test_live_title_forge_selects_and_advances_the_native_mouth_strip() -> void:
	var world := TitleWorld.new()
	world.state = TitleWorld.build_state({"has_save": true, "ending": "keep", "flags": PackedStringArray()})
	add_child(world)
	world.set_process(false)
	var mouth := world.get_node("MassRight/ForgeMouth") as Sprite2D
	eq(mouth.hframes, 16)
	eq(mouth.texture.resource_path, "res://hd-runtime/title/forge_mouth.png")
	eq(mouth.get_rect().size, Vector2(60, 66), "same aperture placement")
	eq(mouth.texture.get_image().get_size(), Vector2i(3840, 264))
	world.set("_t", 0.0)
	world.call("_animate_actors", 0.0)
	var before := mouth.frame
	world.set("_t", 0.12)
	world.call("_animate_actors", 0.0)
	ok(mouth.frame != before, "actual title animates the furnace")
	world.queue_free()
	await flush(2)
