extends Node2D
const FxParticles := preload("res://scripts/fx/fx_particles.gd")
## 第二座桥后面的远景：只画"结构线"，不铺大面积暗色块。
## 之前这里铺了一块 430×44 的暗墙板 + 一根横贯旧管道，在炉厅中间读成一条黑糊糊的拖痕
## （用户："这黑黑一拖是什么"）。现在改成细线墙缝/壁龛/细柱/细链，压暗但不结块。

const DARK := Color(0.045, 0.036, 0.036, 0.55)
const DARK_SOFT := Color(0.06, 0.048, 0.045, 0.28)
const IRON := Color(0.12, 0.10, 0.095, 0.55)
const RUST := Color(0.26, 0.12, 0.05, 0.35)
const RUST_L := Color(0.40, 0.20, 0.09, 0.22)
const WARM := Color(0.90, 0.42, 0.16, 0.035)


func _ready() -> void:
	name = "FarBackdrop"


func _draw() -> void:
	# 远处炉门的暖光（平滑高斯光晕，与高精度远景 hall_far.png 融为一体；
	# 不再叠加旧像素砖缝/壁龛/方柱以免在桥后与锻锤处切出浮空矩形线）。
	FxParticles.draw_glow(self, Vector2(255.0, 238.0), 130.0, Color(WARM.r, WARM.g, WARM.b, WARM.a * 1.8))
