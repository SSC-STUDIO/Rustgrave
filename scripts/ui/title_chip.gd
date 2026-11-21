class_name TitleChip
extends Control
## A small stat chip on the title screen's journey column: a dark tag with a one-glyph
## name and a short value (rank, skin, trials, arena). `lit` chips have a record to show.

const CHIP_SIZE := Vector2(98.0, 26.0)
const FILL := Color(0.078, 0.062, 0.052, 0.86)
const EDGE := Color("#4E311B")
const EDGE_LIT := Color("#9C622B")
const STRIPE := Color("#6B5647")
const STRIPE_LIT := Color("#FFC14A")

var tag_text := ""
var value_text := ""
var lit := false

var _tag: Label
var _value: Label


func _init() -> void:
	custom_minimum_size = CHIP_SIZE
	size = CHIP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_tag = UiKit.label(tag_text, &"TinyLabel")
	_tag.name = "Tag"
	_tag.position = Vector2(9.0, 0.0)
	_tag.size = Vector2(22.0, CHIP_SIZE.y)
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_tag)
	_value = UiKit.label(value_text, &"TinyStrongLabel", HORIZONTAL_ALIGNMENT_RIGHT)
	_value.name = "Value"
	_value.position = Vector2(34.0, 0.0)
	_value.size = Vector2(CHIP_SIZE.x - 42.0, CHIP_SIZE.y)
	_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value.clip_text = true
	_value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_value)
	_apply()


func set_chip(tag: String, value: String, is_lit: bool) -> void:
	tag_text = tag
	value_text = value
	lit = is_lit
	_apply()


func _apply() -> void:
	if _tag == null:
		return
	_tag.text = tag_text
	_value.text = value_text
	_tag.modulate = Color(UiKit.EMBER_ASH.r, UiKit.EMBER_ASH.g, UiKit.EMBER_ASH.b, 0.75 if lit else 0.45)
	_value.modulate = Color(1.0, 1.0, 1.0, 1.0 if lit else 0.55)
	queue_redraw()


func _draw() -> void:
	var h := size.y
	# 刻在炉壁上的一行小字：没有底板。有记录时左端一点余烬。
	var mark := STRIPE_LIT if lit else STRIPE
	draw_rect(Rect2(0.0, h * 0.5 - 1.0, 6.0, 2.0), mark)
	if lit:
		draw_rect(Rect2(1.0, h * 0.5 - 2.0, 2.0, 4.0), Color(1.0, 0.85, 0.5, 0.85))
	draw_rect(Rect2(0.0, h - 1.0, size.x, 1.0), Color(EDGE.r, EDGE.g, EDGE.b, 0.35 if lit else 0.16))
