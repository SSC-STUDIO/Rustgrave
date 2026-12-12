extends Node
## 游戏内炉厅底噪：一条合成低频循环 + 稀疏的远处一记闷锤。
## 与标题屏的 FurnaceDrone/Anvil 同一套思路（周期正弦，循环无接缝），
## 但更轻更远：-27dB 的底压，锤声 -22dB、随机 7–13 秒一记，垫在 bed_* 音乐下面。

const RATE := 22050
const DRONE_SECONDS := 8.0
const DRONE_DB := -27.0
const HAMMER_DB := -22.0

var _drone: AudioStreamPlayer
var _hammer: AudioStreamPlayer
var _timer := 4.0
var _region := 0
const Route := preload("res://scripts/data/campaign_route.gd")
const PITCH := [1.0, 0.78, 1.2, 0.88, 0.67]
const PERIOD := [8.0, 12.0, 17.0, 6.0, 10.0]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "WorldAmbience"
	_rng.seed = 0x574F524C  # "WORL"
	_drone = AudioStreamPlayer.new()
	_drone.name = "ForgeDrone"
	_drone.stream = _build_drone()
	_drone.volume_db = DRONE_DB
	_drone.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_drone)
	_drone.play()
	GameEvents.room_entered.connect(_room)
	GameEvents.battle_room_cleared.connect(_cleared)
	_hammer = AudioStreamPlayer.new()
	_hammer.name = "FarHammer"
	_hammer.stream = _build_hammer()
	_hammer.volume_db = HAMMER_DB
	_hammer.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_hammer)


func _room(stage: String, id: String) -> void:
	if stage != "gauntlet" or Route.number(id) == 0:
		return
	_region = Route.section_index(Route.number(id))
	_drone.pitch_scale = PITCH[_region]
	_timer = minf(_timer, PERIOD[_region])
	_cleared(id)


func _cleared(_room_id: String) -> void:
	var restored := not TrialRun.active() and SaveData.has_flag("a%d_boss_dead" % Route.SECTIONS[_region].to)
	_drone.volume_db = DRONE_DB - (6.0 if restored else 0.0)


func _exit_tree() -> void:
	for voice in [_drone, _hammer]:
		if is_instance_valid(voice):
			voice.stop()
			voice.stream = null


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _hammer == null:
		return
	_hammer.pitch_scale = PITCH[_region] * _rng.randf_range(0.96, 1.04)
	_hammer.volume_db = HAMMER_DB + _rng.randf_range(-3.0, 1.0)
	_hammer.play()
	_timer = PERIOD[_region] * _rng.randf_range(0.94, 1.06)


func hits() -> int:
	return 0 if _hammer == null else int(_hammer.is_playing())


## 8 秒周期低频：41.7/62.5/83.3/125Hz（1/8s 的整数倍）+ 一秒两次的轻微起伏。
func _build_drone() -> AudioStreamWAV:
	var frames := int(RATE * DRONE_SECONDS)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var freqs := [41.625, 62.5, 83.25, 125.0]
	var amps := [0.50, 0.24, 0.12, 0.05]
	var phases := [0.0, 2.1, 4.3, 1.2]
	for i in frames:
		var t := float(i) / float(RATE)
		var s := 0.0
		for k in freqs.size():
			s += sin(TAU * float(freqs[k]) * t + float(phases[k])) * float(amps[k])
		var breathe := 0.78 + 0.22 * sin(TAU * 2.0 * t)
		data.encode_s16(i * 2, int(clampf(s * breathe * 0.45, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav


func _build_hammer() -> AudioStreamWAV:
	var frames := int(RATE * 0.5)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 0x48414D52
	for i in frames:
		var t := float(i) / float(RATE)
		var env := exp(-t * 8.0)
		var body := sin(TAU * 157.0 * t) * 0.55 + sin(TAU * 349.0 * t) * 0.2
		var click := noise.randf_range(-1.0, 1.0) * 0.1 * exp(-t * 60.0)
		data.encode_s16(i * 2, int(clampf((body * env + click) * 0.6, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
