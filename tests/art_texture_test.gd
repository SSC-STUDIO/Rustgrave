extends TestCase

## 直接按路径预载：新增的 class_name 只有在编辑器/--import 扫过项目后才进全局类表，
## 并行测试期间不能跑导入，所以这里不依赖全局标识符。
const VFX := preload("res://scripts/visuals/vfx_textures.gd")


func test_unavailable_detail_falls_back_and_cache_does_not_own_texture() -> void:
	var path := "res://assets/characters/original_capstan_warden/idle/idle_0.png"
	var texture := DensityTextures.load_texture(path)
	var reference: WeakRef = weakref(texture)
	texture = null
	ok(reference.get_ref() == null, "weak lookup releases unused QHD image")
	var fallback := "res://assets/title/glow.png"
	# This file deliberately keeps the original texture until a detailed sibling exists.
	var loaded := DensityTextures.load_texture(fallback)
	ok(loaded != null)
	eq(loaded.get_size(), (load(fallback) as Texture2D).get_size())


func test_animation_cache_has_a_bounded_memory_budget() -> void:
	for action in ["idle", "pendulum", "chain_pull", "bell_drop", "toll_wave", "stagger"]:
		ok(not CharFrames.anim("original_hollow_bell", action).is_empty())
	ok(CharFrames._cache_bytes <= CharFrames.MAX_CACHE_BYTES)
	var held := CharFrames.anim("original_executioner", "idle")
	for action in ["hot_pendulum", "hot_chain_pull", "hot_bell_drop", "hot_toll_wave"]:
		CharFrames.anim("original_hollow_bell", action)
	ok(held[0] != null, "eviction preserves resources referenced by live animations")
	ok(CharFrames._cache_bytes <= CharFrames.MAX_CACHE_BYTES)


func test_hd_vfx_keeps_the_retired_logical_canvases() -> void:
	ok(VFX.is_available(), "HD VFX sheets/frames are generated")
	if not VFX.is_available():
		return
	var weapon := VFX.weaponhit_sheet()
	ok(weapon != null, "weaponhit sheet loads")
	eq(weapon.get_size(), Vector2(600, 600), "6x6 impact sheet keeps the logical 600px canvas")
	eq(weapon.get_image().get_size(), Vector2i(1200, 1200), "impact sheet is 2x physical (HD)")
	var fire := VFX.brightfire_sheet()
	ok(fire != null, "brightfire sheet loads")
	eq(fire.get_size(), Vector2(800, 800), "8x8 ember sheet keeps the logical 800px canvas")
	eq(fire.get_image().get_size(), Vector2i(1600, 1600), "ember sheet is 2x physical (HD)")
	var frames := VFX.slash_frames()
	eq(frames.size(), 8, "slash ships 8 painted frames")
	var poses := {}
	for tex in frames:
		eq(tex.get_size(), Vector2(64, 47), "slash frame keeps the logical 64x47 canvas")
		eq(tex.get_image().get_size(), Vector2i(256, 188), "slash frame is 4x physical (HD)")
		var image := tex.get_image()
		almost(image.get_pixel(0, 0).a, 0.0, 0.001, "slash canvas corner is transparent (additive VFX)")
		ok(image.get_used_rect().has_area(), "slash frame has painted pixels")
		poses[hash(image.get_data())] = true
	ok(poses.size() >= 6, "slash frames carry a real sweep animation (>=6 distinct poses)")
	var logical_frame: Array = VFX.manifest("slash").get("logical_frame", [])
	eq(Vector2i(int(logical_frame[0]), int(logical_frame[1])), Vector2i(64, 47),
			"manifest documents the logical frame")
