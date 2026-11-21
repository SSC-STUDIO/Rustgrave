extends Node2D
## 主桥下面的哥特铸铁与火山玄武岩承重桥墩（对齐主桥真实钢柱中心线）：
## 左侧火山岩岸基 + 岸坡铁墩（x=75 / 117）、左/右主熔岩沉箱桥墩（x=200 / 365，
## 中央留出宽阔拱洞供上方坩埚倾泻铁水直入熔河）、右侧炉房承重牛腿（无缝楔入 MassRight）。
## 搭配 title_bridge_pier.gdshader 呈现熔河向上反光、墩脚炽热弯月光环与顶梁接触阴影。

const PIERS_TEX_PATH := "res://assets/hd/title/bridge_piers.png"
const PIER_SHADER_PATH := "res://assets/shaders/title_bridge_pier.gdshader"

const LOGICAL_POS := Vector2(24.0, 304.0)
const LOGICAL_SIZE := Vector2(435.0, 68.0)

var _sprite: Sprite2D
var _mat: ShaderMaterial


func _ready() -> void:
	name = "BridgeSupports"
	if ResourceLoader.exists(PIERS_TEX_PATH):
		var tex := load(PIERS_TEX_PATH) as Texture2D
		if tex != null:
			_sprite = Sprite2D.new()
			_sprite.name = "PiersSprite"
			_sprite.texture = tex
			_sprite.centered = false
			_sprite.position = LOGICAL_POS
			var ts := tex.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				_sprite.scale = Vector2(LOGICAL_SIZE.x / ts.x, LOGICAL_SIZE.y / ts.y)
			_sprite.texture_filter = DensityTextures.preferred_canvas_filter()
			if ResourceLoader.exists(PIER_SHADER_PATH):
				_mat = ShaderMaterial.new()
				_mat.shader = load(PIER_SHADER_PATH) as Shader
				_sprite.material = _mat
			add_child(_sprite)


func set_magma_look(flow_time: float, heat_level: float, ember_tint: Color) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("flow_time", flow_time)
	_mat.set_shader_parameter("heat_level", clampf(heat_level, 0.0, 1.45))
	_mat.set_shader_parameter("ember_tint", Vector3(ember_tint.r, ember_tint.g, ember_tint.b))
