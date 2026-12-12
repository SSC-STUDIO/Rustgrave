class_name GamePresentation
extends Control
## Native world rasterization up to 2560x1440, with a 640x360 logical view.
## UI is drawn on the root canvas. The legacy reconstruction shader is bypassed
## at native density so it cannot erase the extra samples in detailed artwork.

const SMOOTH_SHADER := preload("res://assets/shaders/pixel_smooth.gdshader")
const AMBIENCE_SCRIPT := preload("res://scripts/ui/world_ambience.gd")
const WorldStylePost := preload("res://scripts/visuals/world_style_post.gd")

static var pixel_smoothing := true

var world_viewport: SubViewport
var world_image: TextureRect
var world_style_post: ColorRect
var _smooth_material: ShaderMaterial


func _enter_tree() -> void:
	add_to_group("game_presentation")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 换关（出口门 / 重燃）途中被暂停打断时，新关不能带着 paused 与挂起的导演醒来。
	if not Director.choice_hold:
		get_tree().paused = false
		Director.resume()
	pixel_smoothing = bool(Settings.value(&"pixel_smoothing", pixel_smoothing))
	DisplayFit.apply()
	var background := ColorRect.new()
	background.name = "LetterboxBackground"
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var ui := Node.new()
	ui.name = "UiHost"
	add_child(ui)
	ui.child_entered_tree.connect(func(node: Node) -> void:
		if node is CanvasLayer:
			PresentationMetrics.bind_layer(node))
	world_viewport = SubViewport.new()
	world_viewport.name = "WorldViewport"
	PresentationMetrics.configure_world(world_viewport, PresentationMetrics.for_window(get_tree().root))
	DensityTextures.set_world_density(mini(PresentationMetrics.MAX_WORLD_DENSITY, int(PresentationMetrics.for_window(get_tree().root)["scale"])))
	world_viewport.world_2d = World2D.new()
	world_viewport.disable_3d = true
	world_viewport.snap_2d_transforms_to_pixel = not DensityTextures.hd_enabled
	world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world_viewport.handle_input_locally = true
	world_viewport.canvas_item_default_texture_filter = DensityTextures.preferred_viewport_filter()
	add_child(world_viewport)
	world_image = TextureRect.new()
	world_image.name = "WorldImage"
	world_image.texture = world_viewport.get_texture()
	world_image.texture_filter = DensityTextures.preferred_canvas_filter()
	world_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	world_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smooth_material = ShaderMaterial.new()
	_smooth_material.shader = SMOOTH_SHADER
	_smooth_material.set_shader_parameter("smoothing", pixel_smoothing)
	world_image.material = null if DensityTextures.hd_enabled else _smooth_material
	add_child(world_image)
	# 炉厅底噪：合成的低频循环 + 稀疏锤声，垫在章节 bed 音乐下面。
	if GameContext.pending_world_path != GameContext.WORLD_PATH and get_node_or_null("WorldAmbience") == null:
		add_child(AMBIENCE_SCRIPT.new())
	# 夜色暖调：默认开（+8% 暖加色，压掉墓园的紫味）；RUSTGRAVE_WARM_NIGHT=0 可关。
	# 只影响画面，不碰光照/材质/HUD，出问题一行即可关掉。
	if GameContext.pending_world_path != GameContext.WORLD_PATH and OS.get_environment("RUSTGRAVE_WARM_NIGHT") != "0":
		var warm := ColorRect.new()
		warm.name = "WarmNightGrade"
		warm.set_anchors_preset(Control.PRESET_FULL_RECT)
		warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warm.color = Color(1.0, 0.82, 0.64, 0.08)
		var warm_mat := CanvasItemMaterial.new()
		warm_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		warm.material = warm_mat
		add_child(warm)
	world_style_post = WorldStylePost.build_overlay()
	world_style_post.visible = GameContext.pending_world_path != GameContext.WORLD_PATH
	world_style_post.set_anchors_preset(Control.PRESET_TOP_LEFT)
	add_child(world_style_post)
	var packed := load(GameContext.pending_world_path) as PackedScene
	if packed == null:
		packed = load(GameContext.WORLD_PATH) as PackedScene
	var world := packed.instantiate()
	DensityTextures.apply_to_scene(world)
	world_viewport.add_child(world)
	get_tree().root.size_changed.connect(_layout)
	_layout()
	GameContext.suppress_gameplay_input()


func _layout() -> void:
	var metrics := PresentationMetrics.for_window(get_tree().root)
	PresentationMetrics.configure_world(world_viewport, metrics)
	DensityTextures.set_world_density(mini(PresentationMetrics.MAX_WORLD_DENSITY, int(metrics["scale"])))
	world_viewport.snap_2d_transforms_to_pixel = not DensityTextures.hd_enabled
	world_viewport.canvas_item_default_texture_filter = DensityTextures.preferred_viewport_filter()
	world_image.texture_filter = DensityTextures.preferred_canvas_filter()
	world_image.material = null if DensityTextures.hd_enabled else _smooth_material
	var rect: Rect2 = metrics["canvas_rect"]
	world_image.position = rect.position
	world_image.size = rect.size
	if world_style_post != null:
		world_style_post.position = rect.position
		world_style_post.size = rect.size
	if _smooth_material != null:
		_smooth_material.set_shader_parameter("scale_hint", 1)


## Session toggle (pause menu). Applies to every live presentation at once.
static func set_pixel_smoothing(on: bool) -> void:
	pixel_smoothing = on
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for node in tree.get_nodes_in_group("game_presentation"):
		var presentation := node as GamePresentation
		if presentation != null and presentation._smooth_material != null:
			presentation._smooth_material.set_shader_parameter("smoothing", on)


static func pixel_smoothing_label() -> String:
	return "像 素 平 滑: 开" if pixel_smoothing else "像 素 平 滑: 关"


func _unhandled_input(event: InputEvent) -> void:
	if world_viewport == null or not GameContext.gameplay_input_enabled():
		return
	var forwarded := event
	if event is InputEventMouse:
		var mouse := event as InputEventMouse
		var rect := Rect2(world_image.position, world_image.size)
		if not rect.has_point(mouse.position):
			GameContext.suppress_gameplay_input()
			return
		var metrics := PresentationMetrics.for_window(get_tree().root)
		var transform := PresentationMetrics.world_input_transform(metrics["world_size"], rect)
		forwarded = event.xformed_by(transform)
	world_viewport.push_input(forwarded, true)
	if world_viewport.is_input_handled():
		get_viewport().set_input_as_handled()
