class_name TitleForgeWipe
extends ColorRect
## 标题屏进关/退场用的「熔铁幕」：整屏盖一层炽热前缘推过去的焦黑。
## 只做视觉；真正的换场仍由 Director.fade_to 在黑幕下完成。headless 直接落位。

var _mat: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	name = "ForgeWipe"
	# 直接挂在 TitleScreen（CanvasLayer，带 UI 缩放）下，没有 Control 父级可参照，
	# 必须显式按设计空间 1280x720 给尺寸，否则 ColorRect 是 0x0。
	size = Vector2(PresentationMetrics.UI_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	visible = false
	var shader := load("res://assets/shaders/forge_wipe.gdshader") as Shader
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	material = _mat
	_mat.set_shader_parameter("progress", 0.0)


## 两种收光形状都以炉口为中心，降低动态时平滑淡黑。
func play(style: int, duration: float, on_done: Callable, hearth := Vector2(0.75, 0.66)) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	modulate.a = 1.0
	_mat.set_shader_parameter("hearth", hearth.clamp(Vector2.ZERO, Vector2.ONE))
	_mat.set_shader_parameter("motion", Settings.shake_scale)
	_mat.set_shader_parameter("edge_light", Settings.flash_scale)
	_mat.set_shader_parameter("style", float(style))
	_mat.set_shader_parameter("progress", 0.0)
	_tween = create_tween()
	_tween.tween_method(_set_progress, 0.0, 1.0, duration) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(on_done)


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", v)


## 测试/跳过：直接盖死，不留半透明中间帧。
func snap() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = true
	_mat.set_shader_parameter("progress", 1.0)


func reset() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	if _mat != null:
		_mat.set_shader_parameter("progress", 0.0)
