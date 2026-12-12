class_name TitleLantern
extends TitleChain
## A swaying lantern on a chain for the title hall: cold iron cage when unlit, a
## flickering point light plus a local additive halo when lit.

const ART := "res://assets/title/lantern.png"
const GLOW := "res://assets/title/glow.png"
const FLAME_SHADER := preload("res://assets/shaders/title_lantern_flame.gdshader")
## 单帧画布：逻辑 12x17（与老两帧图集 24x17 的单帧一致），HD 源图 768x1088。
const BODY_SIZE := Vector2(12, 17)
## Where the glass core sits below the chain end.
const CORE := Vector2(0.0, 10.0)

var base_energy := 0.42
var light_radius := 54.0
var tint := Color(1.0, 0.68, 0.34)
## 0 = steady flame (the 'give' ending), 1 = normal flicker.
var flicker := 1.0
## Fourteen visible fixtures share five physical light pools.
var emits_light := true
var casts_shadows := false

var _body: Sprite2D
var _body_mat: ShaderMaterial
var _halo: Sprite2D
var _light: PointLight2D
var _lit_amount := 0.0
var _lit_target := 0.0
var _flare := 0.0
var _flick := 1.0
var _seed := 0.0
var _last_energy := -1.0


static func flame_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FLAME_SHADER
	return mat


func _ready() -> void:
	super._ready()
	weight = false
	_seed = swing_phase * 3.7
	_body = Sprite2D.new()
	_body.name = "Body"
	_body.texture = DensityTextures.load_texture(ART)
	_body_mat = flame_material()
	_body.material = _body_mat
	_body.centered = false
	_body.offset = Vector2(-BODY_SIZE.x * 0.5, -1.6)
	_body.texture_filter = DensityTextures.preferred_canvas_filter()
	add_child(_body)
	_halo = Sprite2D.new()
	_halo.name = "Halo"
	_halo.texture = DensityTextures.load_texture(GLOW)
	_halo.material = Fx.additive_mat()
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# 灯芯光晕收敛：只给玻璃芯一点暖边，不要在黑顶上糊一个大亮球。
	_halo.scale = Vector2.ONE * (light_radius * 0.32 / 64.0)
	_halo.visible = false
	add_child(_halo)
	if emits_light:
		_light = PointLight2D.new()
		_light.name = "Light"
		_light.texture = DensityTextures.load_texture(GLOW)
		_light.texture_scale = light_radius * 2.0 / 128.0
		_light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_light.shadow_enabled = casts_shadows
		if casts_shadows:
			_light.shadow_filter = PointLight2D.SHADOW_FILTER_PCF13
			_light.shadow_filter_smooth = 5.0
		_light.energy = 0.0
		_light.enabled = false
		add_child(_light)
	_on_sway()
	_refresh(true)


func light_node() -> PointLight2D:
	return _light


func is_lit() -> bool:
	return _lit_target > 0.5


func lit_amount() -> float:
	return _lit_amount


func set_lit(on: bool, instant: bool = false) -> void:
	_lit_target = 1.0 if on else 0.0
	if instant:
		_lit_amount = _lit_target
	_refresh(true)


## A brief brightening (menu focus, intro pop). Decays on its own.
func flare(strength: float) -> void:
	if is_lit():
		_flare = maxf(_flare, strength)


func _on_sway() -> void:
	if _body == null:
		return
	var b := bottom_point()
	_body.position = b
	var core := b + CORE
	_halo.position = core
	if _light != null:
		_light.position = core


func _process(delta: float) -> void:
	super._process(delta)
	if _body == null:
		return
	if not is_equal_approx(_lit_amount, _lit_target):
		_lit_amount = move_toward(_lit_amount, _lit_target, delta * 5.0)
		_refresh(true)
	if _flare > 0.0:
		_flare = maxf(0.0, _flare - delta * 1.6)
	var ph := _t * 3.8 + _seed * 1.7
	var n := sin(ph * 1.7) * 0.55 + sin(ph * 4.3 + _seed) * 0.30 + sin(ph * 7.9 + _seed * 2.0) * 0.15
	_flick = 1.0 + flicker * 0.16 * n
	_refresh(false)


func _refresh(force: bool) -> void:
	if _body == null:
		return
	var amount := _lit_amount
	var energy := base_energy * amount * (_flick + _flare * 0.9)
	if not force and is_equal_approx(energy, _last_energy):
		return
	_last_energy = energy
	_body_mat.set_shader_parameter("lit_amount", amount)
	# 没点亮的铁笼是厅里的暗铁件：压下去，别让它比周围环境亮一截（老版本里它们几乎只剩剪影）。
	_body.modulate = Color(0.56, 0.53, 0.55).lerp(Color(0.92, 0.80, 0.68), clampf(amount, 0.0, 1.0))
	var on := amount > 0.01
	if _light != null:
		_light.enabled = on
		_light.energy = energy
		_light.color = tint
	_halo.visible = on
	if on:
		_halo.modulate = Color(tint.r, tint.g, tint.b, clampf(0.13 * energy, 0.0, 0.18))
