class_name PresentationMetrics
extends RefCounted
## Physical integer world pixels; UI remains vector/font drawing in the root canvas.

const WORLD_SIZE := Vector2i(640, 360)
const UI_SIZE := Vector2i(1280, 720)
## Physical samples per world unit. 4 = QHD (2560x1440), 6 = 4K (3840x2160).
## size_2d_override preserves camera framing, input and every gameplay coordinate.
const MAX_WORLD_DENSITY := 6


static func configure_world(viewport: SubViewport, metrics: Dictionary) -> void:
	var density := mini(MAX_WORLD_DENSITY, int(metrics["scale"]))
	var logical_size: Vector2i = metrics["world_size"]
	var target := logical_size * density
	if DensityTextures.hd_enabled and DisplayFit.get_fit_mode() != DisplayFit.FitMode.INTEGER:
		var max_target := WORLD_SIZE * MAX_WORLD_DENSITY
		var phys_size: Vector2 = metrics.get("physical_rect", Rect2(Vector2.ZERO, Vector2(target))).size
		var cand := Vector2i(maxi(1, roundi(phys_size.x)), maxi(1, roundi(phys_size.y)))
		if cand.x > max_target.x or cand.y > max_target.y:
			var shrink := minf(float(max_target.x) / float(cand.x), float(max_target.y) / float(cand.y))
			cand = Vector2i(maxi(1, roundi(float(cand.x) * shrink)), maxi(1, roundi(float(cand.y) * shrink)))
		target = cand
	viewport.size_2d_override = logical_size
	viewport.size_2d_override_stretch = true
	if viewport.size != target:
		viewport.size = target

static func world_input_transform(logical_size: Vector2i, image_rect: Rect2) -> Transform2D:
	var scale := Vector2(logical_size) / image_rect.size
	var transform := Transform2D.IDENTITY.scaled(scale)
	transform.origin = -image_rect.position * scale
	return transform




static func calculate(window_size: Vector2i, mode: int = DisplayFit.FitMode.ADAPTIVE) -> Dictionary:
	var physical := Vector2(maxi(window_size.x, 640), maxi(window_size.y, 360))
	var fit_scale := minf(physical.x / 640.0, physical.y / 360.0)
	var integer_scale := maxi(1, int(floor(fit_scale)))
	var pixel_scale := float(integer_scale) if mode == DisplayFit.FitMode.INTEGER else fit_scale
	var ui_size := Vector2(WORLD_SIZE) * pixel_scale
	var ui_origin := ((physical - ui_size) * 0.5).floor()
	var expanded := mode == DisplayFit.FitMode.EXPAND
	var content_size := physical if expanded else ui_size
	var origin := Vector2.ZERO if expanded else ui_origin
	var root_scale := physical / Vector2(UI_SIZE)
	var canvas_origin := ui_origin / root_scale
	return {
		"scale": integer_scale,
		"world_size": Vector2i((physical / pixel_scale).ceil()) if expanded else WORLD_SIZE,
		"physical_rect": Rect2(origin, content_size),
		"canvas_rect": Rect2(origin / root_scale, content_size / root_scale),
		"ui_canvas_rect": Rect2(canvas_origin, ui_size / root_scale),
		"ui_transform": Transform2D(0.0, Vector2.ONE * pixel_scale * 0.5 / root_scale, 0.0, canvas_origin),
	}


static func for_window(win: Window) -> Dictionary:
	return calculate(win.size if win != null else UI_SIZE, DisplayFit.get_fit_mode())


## Safe-area insets measured on the root canvas (left, top, right, bottom in 1280x720
## units, as TouchInput.safe_insets_ui reports them) -> insets inside a layer bound
## by `bind_layer`. Layer space is the centred integer content rectangle, so a notch
## that lies in the black margin costs nothing and a window with no margin keeps the
## full inset. Pure function: unit-testable without a display.
static func layer_insets(root_insets: Vector4, window_size: Vector2i) -> Vector4:
	if root_insets == Vector4.ZERO:
		return Vector4.ZERO
	var metrics := calculate(window_size, DisplayFit.get_fit_mode())
	var canvas: Rect2 = metrics["ui_canvas_rect"]
	var ui := Vector2(UI_SIZE)
	# The content rect spans [canvas.position, canvas.end] on the root canvas and
	# is exactly UI_SIZE wide/high in layer units, so one layer unit is this many
	# root-canvas units:
	var per_unit := Vector2(canvas.size.x / ui.x, canvas.size.y / ui.y)
	var left := maxf(0.0, (root_insets.x - canvas.position.x) / per_unit.x)
	var top := maxf(0.0, (root_insets.y - canvas.position.y) / per_unit.y)
	var right := maxf(0.0, (root_insets.z - (ui.x - canvas.end.x)) / per_unit.x)
	var bottom := maxf(0.0, (root_insets.w - (ui.y - canvas.end.y)) / per_unit.y)
	return Vector4(left, top, right, bottom)


## Insets for the live window (zero headless / on desktop).
static func safe_layer_insets(win: Window) -> Vector4:
	var size := win.size if win != null else UI_SIZE
	return layer_insets(TouchInput.safe_insets_ui(win), size)


static func apply_layer(layer: CanvasLayer) -> void:
	if not is_instance_valid(layer) or not layer.is_inside_tree():
		return
	layer.transform = _ui_transform(layer.get_viewport())


static func bind_layer(layer: CanvasLayer) -> void:
	if layer == null or not layer.is_inside_tree() or layer.has_meta("presentation_bound"):
		return
	layer.set_meta("presentation_bound", true)
	layer.add_child(LayerBinding.new())
	apply_layer(layer)


## Root-window Control UI (the title screen is a plain scene Control, not a
## CanvasLayer) sits inside the same centred integer content rectangle as the
## world image and every bound CanvasLayer. Without this it would stretch over
## the letterbox at non-16:9 windows while the in-game UI stayed inset.
static func apply_control(control: Control, win: Window = null) -> void:
	if not is_instance_valid(control):
		return
	var viewport := win if is_instance_valid(win) else control.get_viewport()
	var transform := _ui_transform(viewport)
	# Control 没有 CanvasItem.transform：把内容矩形的位移 / 缩放拆到
	# position / scale / rotation（当前变换只有位移与统一缩放）。
	control.position = transform.origin
	control.scale = transform.get_scale()
	control.rotation = transform.get_rotation()


static func bind_control(control: Control) -> void:
	if control == null or not control.is_inside_tree() or control.has_meta("presentation_control_bound"):
		return
	control.set_meta("presentation_control_bound", true)
	control.add_child(ControlBinding.new())
	apply_control(control)


static func _ui_transform(viewport: Viewport) -> Transform2D:
	if viewport is SubViewport:
		var metrics := calculate(viewport.size, DisplayFit.get_fit_mode())
		var transform: Transform2D = metrics["ui_transform"]
		var logical := Vector2(viewport.size_2d_override if viewport.size_2d_override_stretch else viewport.size)
		var ratio := logical / Vector2(UI_SIZE)
		transform.origin *= ratio
		transform.x *= ratio
		transform.y *= ratio
		return transform
	return for_window(viewport as Window)["ui_transform"]


class LayerBinding extends Node:
	func _ready() -> void:
		var viewport := get_viewport()
		viewport.size_changed.connect(_refresh)
		if viewport != get_tree().root:
			get_tree().root.size_changed.connect(_refresh)


	func _refresh() -> void:
		PresentationMetrics.apply_layer(get_parent() as CanvasLayer)


class ControlBinding extends Node:
	func _ready() -> void:
		var viewport := get_viewport()
		viewport.size_changed.connect(_refresh)
		if viewport != get_tree().root:
			get_tree().root.size_changed.connect(_refresh)


	func _refresh() -> void:
		PresentationMetrics.apply_control(get_parent() as Control)
