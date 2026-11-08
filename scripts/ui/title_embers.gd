extends Node
## 标题屏火盆的噼啪声：短促的碎裂噪声，随机 0.5–2.0 秒一记，压得很低。
## 声音是运行时合成的（不用新素材），和画面里左右两座火盆的火焰同拍。

const RATE := 22050
const BASE_DB := -24.0

var _player: AudioStreamPlayer
var _timer := 0.4
var _rng := RandomNumberGenerator.new()
var _pops := 0


func _ready() -> void:
	name = "Embers"
	_rng.seed = 0x454D4252  # "EMBR"
	_player = AudioStreamPlayer.new()
	_player.name = "Pop"
	_player.stream = _build_crackle()
	_player.volume_db = BASE_DB
	_player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_player)
	_timer = _rng.randf_range(0.3, 1.2)


func _process(delta: float) -> void:
	if _player == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_pops += 1
	_player.pitch_scale = _rng.randf_range(0.8, 1.4)
	_player.volume_db = BASE_DB + _rng.randf_range(-6.0, 2.0)
	_player.play()
	_timer = _rng.randf_range(0.5, 2.0)


func pop_count() -> int:
	return _pops


## 80ms 的碎裂声：白噪声 × 极快衰减 + 两次小反弹。
func _build_crackle() -> AudioStreamWAV:
	var frames := int(RATE * 0.08)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 0x43524143
	for i in frames:
		var t := float(i) / float(RATE)
		var env := exp(-t * 55.0)
		var bounce := 0.0
		if i == int(RATE * 0.012):
			bounce = 0.6
		elif i == int(RATE * 0.03):
			bounce = 0.35
		var v := noise.randf_range(-1.0, 1.0) * (env + bounce)
		data.encode_s16(i * 2, int(clampf(v * 0.5, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
