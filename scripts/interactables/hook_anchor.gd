class_name HookAnchor
extends Area2D
## Draw the hook ring at gameplay scale regardless of the texture's resolution.

const RING_ART := "res://assets/env/authored/hook_anchor_ring_hd.png"
const ART_DIAMETER := 26.0

var _art: Sprite2D
var _art_scale := 1.0
var _ring: Node2D


func _ready() -> void:
	add_to_group("hook_anchor")
	monitoring = false
	_ring = get_node_or_null("Ring")
	var texture := DensityTextures.load_texture(RING_ART)
	if texture == null:
		return
	var size := texture.get_size()
	_art_scale = ART_DIAMETER / maxf(size.x, size.y)
	if _ring != null:
		_ring.hide()
	var core := get_node_or_null("Core") as CanvasItem
	if core != null:
		core.hide()
	_art = Sprite2D.new()
	_art.name = "Sprite"
	_art.texture = texture
	_art.texture_filter = DensityTextures.preferred_canvas_filter()
	_art.scale = Vector2.ONE * _art_scale
	add_child(_art)


func _process(_delta: float) -> void:
	var pulse := sin(Time.get_ticks_msec() * 0.0022)
	if _art != null:
		_art.scale = Vector2.ONE * _art_scale * (1.0 + 0.04 * pulse)
	elif _ring != null:
		_ring.scale = Vector2.ONE * (1.0 + 0.12 * pulse)
