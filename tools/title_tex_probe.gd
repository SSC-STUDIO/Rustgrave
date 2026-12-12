extends Node

## Report the texture size the title screen actually receives at runtime.
##
## The title set has no base PNG in assets/title/ (only glow.png), so
## DensityTextures.load_texture() has no original to take a logical size from and
## falls back to the HD image's own pixel size. If that is what happens, the
## title layers are drawn at 4.4x their intended world size.
##
## Usage: godot --headless --path . res://scenes/tools/TitleTexProbe.tscn

const FILES := [
	"hall_mid.png", "mass_right.png", "mass_left.png",
	"pit_river.png", "bridge_piers.png", "title_signboard.png", "hall_far.png",
	"roof.png", "gear_big.png", "sword_blade.png", "title_chain.png",
]

func _ready() -> void:
	print("hd_enabled = ", DensityTextures.hd_enabled)
	print("")
	print("%-24s %-20s %-14s %-10s %s" % ["file", "hd path", "runtime size", "tex class", "ratio to 640"])
	for f: String in FILES:
		var path: String = "res://assets/title/" + f
		var hd: String = DensityTextures.hd_path(path)
		var tex: Texture2D = DensityTextures.load_texture(path)
		if tex == null:
			print("%-24s %-14s LOAD FAILED" % [f, hd])
			continue
		var sz := tex.get_size()
		var ratio := "%.2f" % (sz.x / 640.0)
		print("%-24s %-20s %-14s %-10s %s" % [
			f, hd.get_file(), str(sz), tex.get_class(), ratio])
	get_tree().quit(0)
