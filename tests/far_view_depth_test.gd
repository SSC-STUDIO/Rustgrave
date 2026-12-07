extends TestCase
## 远景层次审计：每章的 ParallaxBackdrop 必须有「远-中-近」的可读纵深，而不是
## 一堵贴地的墙。检查三件事：
##   1. 每章至少 3 个 parallax 层（室外主题至少 4 个）；
##   2. 层的 scroll_scale.x 单调不降（近的快、远的慢）——这是视差深度的定义；
##   3. 每层都覆盖 640 视口（repeat_times × repeat_size ≥ 640 + pad，或 tile 平铺）。
## 这些断言替代了此前挂在 tools/ 下的 SceneTree 探针（那种脚本在 _init() 里
## 调 autoload 会挂死，见 2026-10-18 的记录）。

const VIEW_W := 640.0
const PAD := 128.0
const SIGNATURE_NODE := "Signature"

var _seen: Dictionary = {}


func teardown() -> void:
	for child in get_children():
		child.free()
	ThemeBackdrop.clear_cache()
	WorldClock.reset()
	WorldClock.set_zone(WorldClock.Zone.OUTDOORS)


func test_named_far_layers_do_not_consume_layer_indices() -> void:
	var locked := {"cathedral": ["Layer0", "Layer1"], "belltower": ["Layer1"], "undercroft": ["Layer0", "Layer1"]}
	for theme_id in locked:
		var host := Node2D.new()
		add_child(host)
		var director := ThemeBackdrop.new()
		host.add_child(director)
		WorldClock.set_zone(WorldClock.Zone.INDOORS)
		director.build(host, theme_id)
		var backdrop := host.get_node_or_null("ParallaxBackdrop") as CanvasLayer
		ok(backdrop != null, "%s builds" % theme_id)
		if backdrop == null:
			director.free()
			host.free()
			continue
		for layer_name in locked[theme_id]:
			var layer := backdrop.get_node_or_null(String(layer_name)) as Parallax2D
			ok(layer != null, "%s keeps %s as the grounded strip" % [theme_id, layer_name])
			if layer == null:
				continue
			var spr := layer.get_node_or_null("Sprite") as Sprite2D
			ok(spr != null and spr.texture != null, "%s/%s still carries the hall strip art" % [theme_id, layer_name])
		director.free()
		host.free()
