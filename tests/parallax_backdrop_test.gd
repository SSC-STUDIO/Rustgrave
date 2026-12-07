extends TestCase
## The backdrop is the authored Gothicvania plates on Parallax2D with enough
## repeat copies that a zoomed / shaken 640px view never sees a seam. The sky and
## far-mountain plates are the derived rust pair for the graveyard identity; the
## original magenta plates stay on disk as the fallback (see level01_backdrop_test).

const LEVEL := GameContext.WORLD_PATH
## HD 基线：authored 场景（Level01_Static.tscn）三块板已统一按 2x 铺满——
## repeat_size 同步成 704/384/768，正好等于贴图宽度 x2，像素吸附时副本重叠 1px。
## 旧的 1.9/1.7/1.85 是 HD 化之前的场景残留，level01_backdrop_test 已按 2x 校准，
## 本文件同步到同一 authored 基线；scroll/tile/覆盖份数断言强度不变。
const PLATES := {
	"Far": ["res://assets/env/parallax_sky.png", Vector2(0.08, 0.04), 2.0],
	"Mid": ["res://assets/env/parallax_mountains.png", Vector2(0.22, 0.06), 2.0],
	"Hills": ["res://assets/env/parallax_graveyard.png", Vector2(0.48, 0.1), 2.0],
}


func setup() -> void:
	WorldClock.reset()
	WorldClock.menu_hold = false


func teardown() -> void:
	for child in get_children():
		child.queue_free()
	ThemeBackdrop.clear_cache()
	WorldClock.reset()


func test_cover_layer_keeps_one_sprite_and_floors_the_step() -> void:
	var layer := Parallax2D.new()
	add_child(layer)
	var img := Image.create(192, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.3, 0.2, 0.4, 1))
	var tex := ImageTexture.create_from_image(img)
	for i in 3:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.scale = Vector2(1.7, 1.7)
		spr.position = Vector2(i * 326.4, 0)
		layer.add_child(spr)
	Level01Parallax.cover_layer(layer, 640.0)
	var sprites := 0
	for child in layer.get_children():
		if child is Sprite2D:
			sprites += 1
	eq(sprites, 1, "hand-tiled duplicates collapse to one sprite; Parallax2D repeats it")
	almost(layer.repeat_size.x, 326.0, 0.01, "326.4 floors to 326 so snapped copies overlap instead of gapping")
	eq(layer.repeat_times, 4)
	ok(not layer.follow_viewport)


func test_every_theme_has_a_phase3_look_on_the_backdrop() -> void:
	var seen := {}
	for theme_id in ThemeBackdrop.THEMES:
		var look: Dictionary = (ThemeBackdrop.THEMES[theme_id] as Dictionary).get("look", {})
		ok(not look.is_empty(), "%s registers a ChapterLook" % theme_id)
		WorldClock.set_zone(WorldClock.Zone.INDOORS if ThemeBackdrop.is_indoor_theme(theme_id) \
				else WorldClock.Zone.OUTDOORS)
		var host := Node2D.new()
		add_child(host)
		var director := ThemeBackdrop.new()
		host.add_child(director)
		director.build(host, theme_id)
		var backdrop := host.get_node_or_null("ParallaxBackdrop") as CanvasLayer
		ok(backdrop != null and backdrop.layer < 0, "%s builds a backdrop behind the play canvas" % theme_id)
		if backdrop != null:
			var glow := backdrop.get_node_or_null("HorizonGlow") as Sprite2D
			ok(glow != null, "%s has its chapter haze glow" % theme_id)
			if glow != null:
				ok(glow.modulate.a <= 0.45, "%s glow is air, not a screen wash" % theme_id)
				var mat := glow.material as CanvasItemMaterial
				ok(mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
						"%s glow is additive light" % theme_id)
		var key := str(look.get("glow", Color.BLACK)) + str(look.get("top_light", Color.BLACK))
		ok(not seen.has(key), "%s keeps a distinct look" % theme_id)
		seen[key] = true
		host.free()
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)
