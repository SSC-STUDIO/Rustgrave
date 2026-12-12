extends TestCase

## HD 基线（P4 像素退役后）：assets/hd/characters 的角色帧以 4× 逻辑画布重绘，
## DensityTextures 用 size_override 保持逻辑尺寸不变、物理像素是高清细节。
## S3TC 压缩的帧必须先解压副本再 get_pixel/get_used_rect：Godot 对压缩图这两个
## 接口会报 engine error 并返回默认 Color()（alpha=1），把「压缩」误读成「不透明」。
const HD_SCALE := 4


static func _pixels(tex: Texture2D) -> Image:
	var image := tex.get_image()
	if image != null and image.is_compressed():
		image = image.duplicate()
		image.decompress()
	return image

## Original art integration: assets, actual attack-step pinning, and weakpoint alignment.

const BOSS := preload("res://scenes/enemies/HollowBell.tscn")


func test_complete_original_transparent_frame_sets() -> void:
	for prefix in ["", "hot_"]:
		for action in ["idle", "pendulum", "chain_pull", "bell_drop", "toll_wave", "stagger", "hammer"]:
			var key: String = prefix + action
			var frames := CharFrames.anim("original_hollow_bell", key)
			eq(frames.size(), 4 if action in ["idle", "stagger", "hammer"] else 6, key + " frame count")
			if not frames.is_empty():
				var image := _pixels(frames[0])
				var logical := Vector2i(40, 64) if action == "hammer" else Vector2i(160, 336)
				eq(Vector2i(frames[0].get_size()), logical, key + " logical canvas")
				eq(image.get_size(), logical * HD_SCALE, key + " HD 4x physical canvas")
				ok(bool(frames[0].get_meta("hd_active", false)), key + " HD companion is the live texel source")
				almost(image.get_pixel(0, 0).a, 0.0, 0.001, key + " transparent corner")
				ok(image.get_used_rect().has_area(), key + " visible pixels")


func test_actual_attack_states_select_original_poses() -> void:
	var boss := BOSS.instantiate() as Node2D
	add_child(boss)
	boss.set_physics_process(false)
	var director := boss.call("boss_director") as BossDirector
	director.set_physics_process(false)
	var frames := boss.get_node("Visual/BellShell/OriginalBellFrames") as FrameAnimSprite
	for action in ["pendulum", "chain_pull", "bell_drop", "toll_wave"]:
		boss.call("_begin_attack", StringName(action))
		for step in range(3):
			boss.set("_step", step)
			boss.call("_update_visuals", 0.1)
			eq(frames.current(), action, action + " connected to real state")
			var path := frames.texture.resource_path
			ok(path.ends_with("_%d.png" % (step * 2)) or path.ends_with("_%d.png" % (step * 2 + 1)), action + " pins actual step")
		boss.call("_interrupt_attack")
	boss.set("_enraged", true)
	boss.call("_update_visuals", 0.1)
	eq(frames.current(), "hot_idle", "actual phase two selects fractured-hot art")
	boss.set("_state", 2)
	boss.call("_update_visuals", 0.1)
	eq(frames.current(), "hot_stagger", "actual weakpoint stagger selects stagger art")
	boss.queue_free()
	await flush(2)


func test_clapper_remains_separate_and_aligned_with_real_weakpoint() -> void:
	var boss := BOSS.instantiate() as Node2D
	add_child(boss)
	boss.set_physics_process(false)
	var weak := boss.get_node("WeakHurtbox") as Hurtbox
	var before := weak.position
	boss.call("_update_visuals", 0.1)
	var hammer := boss.get_node("Visual/Hammer") as Node2D
	ok(hammer.has_method("animate"), "independent clapper retains animation call")
	var frames := hammer.get_node("OriginalClapperFrames") as FrameAnimSprite
	ok(frames.texture != null, "clapper loads original pixels")
	ok(absf(hammer.position.y - weak.position.y) <= 6.0, "clapper root remains at actual weakpoint")
	eq(weak.position, before, "visual update never moves weak collision")
	eq((weak.get_node("CollisionShape2D").shape as RectangleShape2D).size, Vector2(40, 26), "weak collision size preserved")
	boss.queue_free()
	await flush(2)
