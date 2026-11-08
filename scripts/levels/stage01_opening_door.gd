extends Node2D
## 起点房西墙上的巨大工业门：本地绘制（tools/gen_local_structs.py 的
## gate_industrial，assets/env/local/gate_industrial.png），不依赖任何外部素材包。
## 玩家出生在门前，门里透出暖光——参考 ICEY 开场"从大门里走出来"的构图。

const GATE_TEX := "res://assets/env/local/gate_industrial.png"
const GATE_POS := Vector2(16.0, 162.0)
const LAMP := Color(0.95, 0.28, 0.12, 0.9)
const WARM := Color(0.95, 0.45, 0.12, 0.10)

var _gate: Sprite2D


func _ready() -> void:
	name = "OpeningDoor"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gate = Sprite2D.new()
	_gate.name = "Gate"
	_gate.centered = false
	_gate.texture = DensityTextures.load_texture(GATE_TEX)
	_gate.position = GATE_POS
	_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_gate)


func _draw() -> void:
	# 门里炉火的暖光：门缝下方的地面光池 + 门洞口的柔光
	draw_circle(Vector2(96.0, 306.0), 44.0, WARM)
	draw_rect(Rect2(56.0, 316.0, 80.0, 4.0), Color(0.95, 0.45, 0.12, 0.12))
	draw_circle(Vector2(96.0, 270.0), 22.0, Color(0.95, 0.48, 0.16, 0.05))
	# 门顶两侧的工作灯
	draw_rect(Rect2(20.0, 166.0, 3.0, 3.0), LAMP)
	draw_rect(Rect2(170.0, 166.0, 3.0, 3.0), LAMP)
