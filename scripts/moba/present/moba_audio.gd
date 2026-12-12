class_name MobaAudio
extends RefCounted
## 3D 余烬竞技场（MobaRun / RenderSpike）音频桥（PROJECT.md 接口契约 #3）。
##
## 2D 战役的 Music / Sfx 是 autoload；3D 竞技场自己管对局、HUD 和结算，不能直接改
## 那两条 autoload 的场景状态机。这里做一层薄桥：把竞技场事件翻译成既有音乐主题、
## 战斗音效与 stingers，用 root 查找 + has_method 容错，绝不因为音频缺失/时序早于
## autoload 而报错。所有入口都可以安全地反复调用：
##
##   MobaAudio.play_theme()           对局开始（slag 主题 + danger 层）
##   MobaAudio.on_attack()            英雄/小兵挥砍
##   MobaAudio.on_hit()               命中（默认金属；materials 见下）
##   MobaAudio.on_kill()              单位死亡
##   MobaAudio.on_tower_fall()        塔/水晶倒塌（重型 + 音乐 duck）
##   MobaAudio.on_match_end(won)      结算：胜 = boss_down + calm；负 = death + calm
##   MobaAudio.on_ui_click()          结算页/重赛按钮
##   MobaAudio.on_match_start()       同 play_theme，便于 M5 语义化接线
##   MobaAudio.on_exit()              离开竞技场回标题/菜单（复位音乐状态）
##
## M5 可以任选调用方式（三种都实测可用）：
##   MobaAudio.play_theme()
##   load("res://scripts/moba/present/moba_audio.gd").play_theme()
##   var audio := MobaAudio.new(); audio.play_theme()   # 静态方法可经实例调用
##
## 注意：本文件只是表现层，不持有对局状态；同一事件带节流，避免多单位同帧齐响。

## 竞技场默认主题：slag（余烬炉渣）——与 3D 竞技场的熔渣/余烬材质一致。
const THEME_DEFAULT: StringName = &"slag"
## 对局进行时叠一层 danger（鼓点/脉冲），结算再回 calm。
const STATE_PLAY: StringName = &"danger"
const STATE_CALM: StringName = &"calm"
const STATE_BOSS: StringName = &"boss"

## 命中材质 → Sfx key。M5 传 on_hit() 不传参数时用 metal；未知值回退。
const HIT_KEYS := {
	&"metal": &"hit_metal",
	&"bone": &"hit_bone",
	&"flesh": &"hit_flesh",
	&"rust": &"hit_heavy",
	&"structure": &"hit_metal",
	&"ghost": &"hit_bone",
}

## 事件节流（秒）：竞技场 30Hz 模拟，同帧多单位命中不能糊成一片。
const GAP_ATTACK := 0.055
const GAP_HIT := 0.045
const GAP_KILL := 0.080
const GAP_TOWER := 0.400

static var _last_event: Dictionary = {}
## 主题是否已由本桥接管（避免重复 set_theme / 反复 stinger）。
static var _theme_playing := false
static var _match_ended := false


# --------------------------------------------------------------------------- #
# autoload 容错访问
# --------------------------------------------------------------------------- #
static func _autoload(node_name: String) -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null(NodePath(node_name))


## 现在是否有一个可用的 Music autoload（headless 也有，只是静音播放）。
static func has_music() -> bool:
	var music := _autoload("Music")
	return music != null and music.has_method("set_theme") and music.has_method("stinger")


static func has_sfx() -> bool:
	var sfx := _autoload("Sfx")
	return sfx != null and sfx.has_method("play")


static func is_available() -> bool:
	return has_music() or has_sfx()


# --------------------------------------------------------------------------- #
# 内部出口
# --------------------------------------------------------------------------- #
static func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


static func _once(key: StringName, gap: float) -> bool:
	var now := _now()
	if now - float(_last_event.get(key, -1000.0)) < gap:
		return false
	_last_event[key] = now
	return true


static func _sfx(key: StringName, jitter: float = 0.10, volume_db: float = -8.0) -> void:
	var sfx := _autoload("Sfx")
	if sfx == null or not sfx.has_method("play"):
		return
	sfx.call("play", key, jitter, volume_db)


static func _music_set_theme(theme: StringName) -> void:
	var music := _autoload("Music")
	if music == null or not music.has_method("set_theme"):
		return
	music.call("set_theme", theme)


static func _music_set_state(state: StringName) -> void:
	var music := _autoload("Music")
	if music == null or not music.has_method("set_state"):
		return
	music.call("set_state", state)


static func _music_stinger(id: StringName) -> void:
	var music := _autoload("Music")
	if music == null or not music.has_method("stinger"):
		return
	music.call("stinger", id)


## 音乐 duck（压低 BGM 让重型音效/结算听清）；Music.duck(amount_db, seconds)。
static func _music_duck(amount_db: float, seconds: float) -> void:
	var music := _autoload("Music")
	if music == null or not music.has_method("duck"):
		return
	music.call("duck", amount_db, seconds)


# --------------------------------------------------------------------------- #
# 公开接口（契约 #3）
# --------------------------------------------------------------------------- #
## 对局开始：竞技场主题 + 战斗状态层。可传主题覆盖（默认 slag）。
static func play_theme(theme_id: StringName = THEME_DEFAULT) -> void:
	_match_ended = false
	_theme_playing = true
	_last_event.clear()
	_music_set_theme(theme_id if theme_id != &"" else THEME_DEFAULT)
	_music_set_state(STATE_PLAY)


static func on_match_start() -> void:
	play_theme()
	if _once(&"match_start", 1.0):
		_music_stinger(&"boss_intro")


## 英雄/单位挥砍。heavy=true 时用重击挥砍（英雄蓄力招）。
static func on_attack(heavy: bool = false) -> void:
	if not _once(&"attack", GAP_ATTACK):
		return
	_sfx(&"swing_heavy" if heavy else &"swing", 0.12, -9.0)


## 命中反馈。material 取 metal / bone / flesh / rust / structure / ghost（未知回退 metal）。
static func on_hit(material: StringName = &"metal") -> void:
	if not _once(&"hit", GAP_HIT):
		return
	var key: StringName = HIT_KEYS.get(material, HIT_KEYS[&"metal"])
	_sfx(key, 0.12, -7.0)


## 单位死亡：刀下亡魂 + 一点金属倒地的重量感。
static func on_kill() -> void:
	if not _once(&"kill", GAP_KILL):
		return
	_sfx(&"enemy_die", 0.10, -6.0)
	_sfx(&"hit_heavy", 0.10, -11.0)


## 塔/水晶倒塌：重型塌陷 + 金属断裂 + 音乐瞬间下压。
static func on_tower_fall() -> void:
	if not _once(&"tower", GAP_TOWER):
		return
	_sfx(&"hazard_collapse", 0.04, -4.0)
	_sfx(&"shield_break", 0.06, -6.0)
	_music_duck(-7.0, 2.4)


## 结算：won=true 胜利（boss_down + 回 calm），false 失败（death + 回 calm）。
static func on_match_end(won: bool) -> void:
	if _match_ended:
		return
	_match_ended = true
	_theme_playing = false
	_music_set_state(STATE_CALM)
	if won:
		_music_stinger(&"boss_down")
		_sfx(&"core_get", 0.05, -6.0)
	else:
		_music_stinger(&"death")


## UI 点击（结算页按钮 / 重赛 / 返回）。
static func on_ui_click() -> void:
	_sfx(&"ui_select", 0.04, -8.0)


## 离开竞技场（回标题 / 菜单）：复位音乐状态，避免 3D 对局状态漏到 2D 战役。
static func on_exit() -> void:
	_match_ended = false
	_theme_playing = false
	_last_event.clear()
	_music_set_state(STATE_CALM)
	_music_set_theme(&"title")


## 暂停时压低音乐 / 恢复（M5 若接管 PauseMenu 可直接用；无音乐时静默）。
static func on_pause(paused: bool) -> void:
	_music_duck(-7.0 if paused else 0.0, 0.4)


## 诊断 / 测试用：本桥是否已接管主题。
static func theme_playing() -> bool:
	return _theme_playing


## 测试用：清空节流与状态（不改 Music/Sfx 本身）。
static func reset_state() -> void:
	_last_event.clear()
	_theme_playing = false
	_match_ended = false
