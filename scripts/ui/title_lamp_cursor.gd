class_name TitleLampCursor
extends Control
## 标题屏的光标是一盏真的吊灯，不是贴在字上的铁条。
##
## 链子是一根竖直铁链：上端在画面顶边，下端接到灯笼顶。整列同一个整数 x，
## 不斜、不另加一截、顶上不留空。灯笼停在字的左侧，光沿着菜单漫开：
## 离灯越近的字越暖，选中的那一行被灯芯照亮。灯随选中项用弹簧落下。
##
## 画在菜单后面（TitleScreen 调整了子节点顺序）：字盖在光上，灯笼落在
## 字列左侧的空处，所以灯是看得见的，字仍然清楚。

const LANTERN := "res://assets/title/lantern.png"
const CHAIN_TEX_PATH := "res://assets/title/title_chain.png"
const GLOW := "res://assets/title/glow.png"
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
const FRAME := Vector2(12.0, 17.0)
const SCALE := 3.0
## 世界里一节链是 6px；标题 UI 把 640 的活景放大到 1280，链节也放大一倍。
const LINK_H := 12.0
const STIFFNESS := 72.0
const DAMPING := 16.5
const DAMPING_X := 11.2
## 超过这个距离，吊灯就照不到菜单字列。
const FALLOFF := 136.0
const CORE_DROP := 30.0

## 链子的上端（设计像素）。y = 0 是画面顶边，链从这里直着垂到灯笼。
var anchor := Vector2(90.0, 0.0)

## 选中项在世界里（机务台）时，TitleScreen 每帧写进来的设计层坐标。
## 非 INF 时灯笼不再只沿字列上下走，而是横摆到那个卡座上方。
var target_override := Vector2.INF
## 灯到机务台上方时把 UI 光晕压暗，照明交给世界里的工作灯。
var halo_scale := 1.0
## 横摆经过 TitleSignboard 下方时由 TitleScreen 写入的招牌矩形（设计像素），遮挡穿过的链段。
var occluder_rect := Rect2()

var _menu: MenuList
var _target_y := 280.0
var _target_x := 90.0
var _x := 90.0
var _vx := 0.0
var _y := 176.0
var _vy := 0.0
var _swing := 0.0
var _t := 0.0
var _flick := 1.0
var _flare := 0.0
var _lit := 1.0
var _lit_target := 1.0
var _step := -1
var _body: TextureRect
var _halo: TextureRect
var _atlas: AtlasTexture
var _chain_tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_y = anchor.y + CORE_DROP
	_target_y = _y
	_x = anchor.x
	_target_x = anchor.x
	_chain_tex = TitleSignboard.load_cached_tex(CHAIN_TEX_PATH)
	var sheet := DensityTextures.load_texture(LANTERN)
	_atlas = AtlasTexture.new()
	_atlas.atlas = sheet
	_atlas.region = Rect2(FRAME.x, 0.0, FRAME.x, FRAME.y)
	_halo = TextureRect.new()
	_halo.name = "Halo"
	_halo.set_meta(&"allow_viewport_bleed", true)
	_halo.texture = DensityTextures.load_texture(GLOW)
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_halo.stretch_mode = TextureRect.STRETCH_SCALE
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = blend
	add_child(_halo)
	_body = TextureRect.new()
	_body.name = "Lantern"
	_body.texture = _atlas
	_body.texture_filter = DensityTextures.preferred_canvas_filter()
	_body.stretch_mode = TextureRect.STRETCH_SCALE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.custom_minimum_size = FRAME * SCALE
	_body.size = FRAME * SCALE
	add_child(_body)
	_place()


## 每帧由 TitleScreen 推进。菜单还没排好版（行高为 0）时灯停在上端。
func advance(delta: float, menu: MenuList) -> void:
	_menu = menu
	var step_left := maxf(delta, 0.0)
	while step_left > 0.0:
		var dt := minf(step_left, 0.05)
		step_left -= dt
		_t += dt
		_integrate(dt)
	_flicker()
	_place()
	_light_rows()
	queue_redraw()


## 选中项在世界的机务台上（设计层坐标）；TitleScreen 每帧调用。
func set_target_override(point: Vector2) -> void:
	target_override = point


func clear_target_override() -> void:
	target_override = Vector2.INF


func set_halo_scale(value: float) -> void:
	halo_scale = clampf(value, 0.0, 1.0)


func set_occluder_rect(rect: Rect2) -> void:
	occluder_rect = rect


func clear_occluder_rect() -> void:
	occluder_rect = Rect2()


## 测试用：立刻落到当前选中行，不走弹簧。
func snap() -> void:
	_pick_target()
	_y = _target_y
	_vy = 0.0
	_x = _target_x
	_vx = 0.0
	_swing = 0.0
	_place()
	_light_rows()
	queue_redraw()


func flare(amount: float = 1.0) -> void:
	_flare = maxf(_flare, amount * Settings.flash_scale)


## 退场：火焰灭掉（灯笼换成冷的那一帧）。位置交给外面的淡出。
func douse() -> void:
	_lit_target = 0.0


func lantern_center() -> Vector2:
	return Vector2(_lantern_x(), _y)


func lantern_y() -> float:
	return _y


func _integrate(dt: float) -> void:
	_pick_target()
	if not is_equal_approx(_lit, _lit_target):
		_lit = move_toward(_lit, _lit_target, dt * 2.4)
	if _flare > 0.0:
		_flare = maxf(0.0, _flare - dt * 1.8)
	var acc := (_target_y - _y) * STIFFNESS - _vy * DAMPING
	_vy += acc * dt
	_y += _vy * dt
	var acc_x := (_target_x - _x) * STIFFNESS * 0.7 - _vx * DAMPING_X
	_vx += acc_x * dt
	_x += _vx * dt
	var pend := clampf(-_vy * 0.04 - _vx * 0.025, -16.0, 16.0)
	_swing = lerpf(_swing, pend, 1.0 - exp(-7.0 * dt))


func _pick_target() -> void:
	if _menu == null:
		return
	_target_x = anchor.x
	if target_override != Vector2.INF:
		var local := get_global_transform().affine_inverse() * target_override
		_target_x = local.x
		_target_y = local.y
		return
	var id := _menu.selected_id()
	for item in _menu.items():
		var row := item as MenuItem
		if row == null or row.id != id or row.size.y < 1.0:
			continue
		var to_local := get_global_transform().affine_inverse() * row.get_global_transform()
		_target_y = (to_local * (row.size * 0.5)).y
		return


func _flicker() -> void:
	var step := int(_t * 12.0)
	if step == _step:
		return
	_step = step
	var n := sin(float(step) * 1.7) * 0.6 + sin(float(step) * 4.3) * 0.4
	_flick = 1.0 + 0.09 * n


func _lantern_x() -> float:
	var idle := (sin(_t * TAU / 4.0) * 4.0 + sin(_t * TAU / 2.6 + 0.7) * 0.8) * _lit
	return _x + _swing + idle


func _place() -> void:
	if _body == null:
		return
	var core := lantern_center()
	var body_size := FRAME * SCALE
	# 灯芯在帧内 (6, 10)，放大三倍后在灯笼贴图的 (18, 30)。
	_body.position = core - Vector2(body_size.x * 0.5, CORE_DROP)
	_body.size = body_size
	var energy := _lit * (_flick + _flare * 0.85)
	var lit_frame := energy > 0.08
	_atlas.region = Rect2(FRAME.x if lit_frame else 0.0, 0.0, FRAME.x, FRAME.y)
	var pool := 232.0 + 38.0 * _flare
	_halo.visible = energy > 0.02
	_halo.size = Vector2(pool, pool * 0.72)
	_halo.position = core + Vector2(0.0, 6.0) - _halo.size * 0.5
	var a := clampf(0.26 * energy, 0.0, 0.48) * halo_scale
	_halo.modulate = Color(1.0, 0.69, 0.39, a)


func _light_rows() -> void:
	if _menu == null:
		return
	var origin := get_global_transform().affine_inverse()
	var horizontal_offset := _lantern_x() - anchor.x
	for item in _menu.items():
		var row := item as MenuItem
		if row == null or not row.lamp or row.machine_kind >= 0 \
				or not row.is_visible_in_tree() or row.size.y < 1.0:
			continue
		var to_local := origin * row.get_global_transform()
		var center_y := (to_local * (row.size * 0.5)).y
		var dist := Vector2(horizontal_offset, center_y - _y).length()
		var light := clampf(1.0 - dist / FALLOFF, 0.0, 1.0)
		light *= light
		row.set_lamp_light(light * _lit)


func _draw() -> void:
	var core := lantern_center()
	var end := core - Vector2(0.0, CORE_DROP)
	var top := anchor.y
	# 链端深入哥特吊灯顶部铁环内（+5px），彻底消除链条与挂环间的断缝。
	var bottom := end.y + 5.0
	var x := end.x
	if bottom > top:
		var occ_active := occluder_rect.size.x > 0.0 and occluder_rect.size.y > 0.0 \
				and x >= occluder_rect.position.x and x <= occluder_rect.end.x \
				and top < occluder_rect.end.y and bottom > occluder_rect.position.y
		if occ_active:
			_draw_chain_span(x, top, minf(bottom, occluder_rect.position.y))
			_draw_chain_span(x, maxf(top, occluder_rect.end.y), bottom)
		else:
			_draw_chain_span(x, top, bottom)
	# 点亮状态下在哥特灯笼周围逸散几粒温暖微光火星，强化实体火光感。
	if _lit > 0.1 and halo_scale > 0.2:
		var energy := _lit * (_flick + _flare * 0.6) * halo_scale
		for k in 4:
			var ph := fposmod(_t * 0.48 + float(k) * 0.25, 1.0)
			var sx := core.x + sin(_t * 2.4 + float(k) * 1.9) * (10.0 + ph * 8.0)
			var sy := core.y + 4.0 - ph * 34.0
			var a := sin(ph * PI) * 0.65 * clampf(energy, 0.0, 1.2)
			FxParticles.draw_glow(self, Vector2(sx, sy), 7.0 - ph * 3.0, Color(1.0, 0.76, 0.30, a))


func _draw_chain_span(x: float, y_from: float, y_to: float) -> void:
	if y_to <= y_from:
		return
	if _chain_tex != null:
		var cw := 7.5
		var seg_h := 30.0
		var y_tex := y_from
		var sz := _chain_tex.get_size()
		var tint := Color(0.88, 0.78, 0.70, 0.96)
		while y_tex < y_to:
			var draw_h := minf(seg_h, y_to - y_tex)
			var src_h := sz.y * (draw_h / seg_h)
			draw_texture_rect_region(_chain_tex,
					Rect2(x - cw * 0.5, y_tex, cw, draw_h),
					Rect2(0.0, 0.0, sz.x, src_h), tint)
			y_tex += draw_h
		return
	var y := int(round(y_from))
	var bot_i := int(round(y_to))
	var xi := int(round(x))
	var i := 0
	var link := int(LINK_H)
	while y < bot_i:
		var h := mini(link, bot_i - y)
		draw_rect(Rect2(xi - 2, y, 6, h), Color("#4A3E44"))
		draw_rect(Rect2(xi - 2, y, 2, h), Color("#7A6258"))
		draw_rect(Rect2(xi + 2, y, 2, h), Color("#241C22"))
		if i % 2 == 0:
			draw_rect(Rect2(xi - 2, y, 6, 1), Color("#7A6258"))
			if h > 1:
				draw_rect(Rect2(xi - 2, y + h - 1, 6, 1), Color("#241C22"))
		y += h
		i += 1
