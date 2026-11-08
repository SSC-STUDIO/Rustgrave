extends Node
## 标题屏背景里的「远处锻打」：每隔 5–9 秒一记闷锤，压在 bed_title 下面。
## 声音是运行时合成的（锈铁砧的衰减泛音 + 一点噪声锤头），不用新素材、不依赖导入。
## 音量很低、音高小幅随机，听起来是炉厅深处有人在打铁，而不是一段循环音效。

const RATE := 22050
const DURATION := 0.55
const BASE_DB := -17.0

var _player: AudioStreamPlayer
var _timer := 0.0
var _rng := RandomNumberGenerator.new()
var _hits := 0


func _ready() -> void:
	name = "Anvil"
	_rng.seed = 0x52555354  # "RUST"
	_player = AudioStreamPlayer.new()
	_player.name = "Hit"
	_player.stream = _build_ping()
	_player.volume_db = BASE_DB
	_player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(_player)
	_timer = _rng.randf_range(2.5, 5.0)


func _process(delta: float) -> void:
	if _player == null:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_play_hit()


func _play_hit() -> void:
	_hits += 1
	_player.pitch_scale = _rng.randf_range(0.84, 1.06)
	_player.volume_db = BASE_DB + _rng.randf_range(-2.0, 1.5)
	_player.play()
	_timer = _rng.randf_range(5.0, 9.0)


func hit_count() -> int:
	return _hits


## 一记铁砧泛音：基频 196Hz + 两个不成整数比的泛音，指数衰减；开头一点噪声是锤头。
func _build_ping() -> AudioStreamWAV:
	var frames := int(RATE * DURATION)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 0x4E56494C
	for i in frames:
		var t := float(i) / float(RATE)
		var env := exp(-t * 6.5)
		var body := sin(TAU * 196.0 * t) * 0.55 \
				+ sin(TAU * 431.0 * t) * 0.22 \
				+ sin(TAU * 673.0 * t) * 0.10
		var click := noise.randf_range(-1.0, 1.0) * 0.10 * exp(-t * 55.0)
		var v := int(clampf((body * env + click) * 0.7, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
