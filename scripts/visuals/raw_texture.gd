extends RefCounted
## 直接读 PNG 的兜底加载器（不经过 Godot 的 .import/.ctex 流水线）。
##
## 2026-11-07 这台机器的编辑器导入会扫完资源但不落盘（.ctex 不生成），改过的贴图
## 在游戏里永远是旧缓存。对少数「只改了像素、没改尺寸/导入设置」的贴图（标题光柱、
## 设置账簿/旧纸），直接 Image.load_from_file + ImageTexture 顶上；游戏运行时读自己的
## 资源目录是合法的。尺寸与导入设置不变，所以 9-slice / 显示大小都不受影响。

static var _cache := {}


static func load_png(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var abs_path := ProjectSettings.globalize_path(path)
	var img := Image.load_from_file(abs_path)
	if img == null:
		return null
	var tex := ImageTexture.create_from_image(img)
	_cache[path] = tex
	return tex


static func has_png(path: String) -> bool:
	return FileAccess.file_exists(ProjectSettings.globalize_path(path))


## 源 PNG 是否比它的 .import 缓存（.ctex）新。只有「改过像素但导入没落盘」的贴图
## 才走直读；没动过的贴图继续 load()，保留 resource_path / 类型 / 资源身份。
## 这台机器的编辑器导入不落盘，所以 mtime 比较是唯一可靠信号。
static var _prefer_raw := {}


static func should_use_raw(path: String) -> bool:
	if OS.has_feature("standalone"):
		return false
	if _prefer_raw.has(path):
		return _prefer_raw[path]
	var png_abs := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(png_abs):
		_prefer_raw[path] = false
		return false
	var use := true
	var import_abs := ProjectSettings.globalize_path(path + ".import")
	if FileAccess.file_exists(import_abs):
		var f := FileAccess.open(import_abs, FileAccess.READ)
		if f != null:
			var text := f.get_as_text()
			var at := text.find("dest_files=")
			var res := text.find("res://", at) if at >= 0 else -1
			if res >= 0:
				var ctex_end := text.find(".ctex", res)
				if ctex_end >= 0:
					var ctex_path := text.substr(res, ctex_end - res + 5)
					var ctex_abs := ProjectSettings.globalize_path(ctex_path)
					if FileAccess.file_exists(ctex_abs):
						use = FileAccess.get_modified_time(png_abs) > FileAccess.get_modified_time(ctex_abs)
	_prefer_raw[path] = use
	return use
