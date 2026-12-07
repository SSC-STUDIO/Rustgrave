extends TestCase


func test_physical_detail_keeps_logical_frames_and_original_resource_paths() -> void:
	var path := "res://assets/characters/original_executioner/idle/idle_0.png"
	var previous_hd := DensityTextures.hd_enabled
	DensityTextures.set_hd_enabled(true)
	DensityTextures._cache.clear()

	var hd_texture := DensityTextures.load_texture(path)
	eq(hd_texture.get_size(), Vector2(100, 100))
	eq(hd_texture.get_image().get_size(), Vector2i(1200, 1200))
	eq(DensityTextures.source_path(hd_texture), path)
	DensityTextures.set_hd_enabled(previous_hd)
	DensityTextures._cache.clear()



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
