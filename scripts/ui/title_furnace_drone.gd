extends Node
## 标题屏的「炉厅底噪」：一条无缝的低频轰隆，垫在 bed_title 下面。
## 声音由周期正弦合成（频率都是 1/DURATION 的整数倍），循环接缝处不会咔哒。
## 它只负责“这座铁厅还活着”的底压，不抢音乐。

const RATE := 22050
const DURATION := 6.0
const BASE_DB := -23.0

var _player: AudioStreamPlayer


func _ready() -> void:
	name = "FurnaceDrone"
	_player = AudioStreamPlayer.new()
	_player.name = "Rumble"
	_player.stream = _build_loop()
	_player.volume_db = BASE_DB
	_player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_player)
	_player.play()


func _exit_tree() -> void:
	if _player != null:
		_player.stop()
		_player.stream = null


## 周期 = 6s 的正弦叠加：33.3/50/66.7/83.3/100 Hz + 缓慢的 2 次呼吸。
func _build_loop() -> AudioStreamWAV:
	var frames := int(RATE * DURATION)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phases := [0.0, 1.7, 3.1, 4.6, 5.9]
	var freqs := [33.3333, 50.0, 66.6667, 83.3333, 100.0]
	var amps := [0.42, 0.22, 0.14, 0.09, 0.05]
	for i in frames:
		var t := float(i) / float(RATE)
		var s := 0.0
		for k in freqs.size():
			s += sin(TAU * float(freqs[k]) * t + float(phases[k])) * float(amps[k])
		# 两次起伏 / 6s，仍是整周期
		var breath := 0.75 + 0.25 * sin(TAU * (2.0 / DURATION) * t)
		var v := int(clampf(s * breath * 0.5, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav
