extends Node
## One stereo ambience bed plus two reusable diegetic voices. Rebuilt from
## original synthesis in tools/art/painted_audio.py. No music or save changes.

const ROOMS := {
	"A1": [preload("res://assets/painted/audio/foundry.ogg"), preload("res://assets/painted/audio/hoist.ogg")],
	"A9": [preload("res://assets/painted/audio/drain.ogg"), preload("res://assets/painted/audio/bridge.ogg")],
	"A14": [preload("res://assets/painted/audio/nave.ogg"), preload("res://assets/painted/audio/chain.ogg")],
}
const CUES := {
	"redeem": preload("res://assets/painted/audio/redeem.ogg"),
	"awaken": preload("res://assets/painted/audio/awaken.ogg"),
	"trigger": preload("res://assets/painted/audio/trigger.ogg"),
	"brake": preload("res://assets/painted/audio/brake.ogg"),
	"splash": preload("res://assets/painted/audio/splash.ogg"),
	"collapse": preload("res://assets/painted/audio/collapse.ogg"),
	"pickup": preload("res://assets/painted/audio/pickup.ogg"),
}

var _bed: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _cursor := 0
var _room := ""


func setup(room_id: String) -> void:
	if _bed == null:
		_bed = _player("Ambience", 0.0)
		_voices.append(_player("CueA", -2.0))
		_voices.append(_player("CueB", -2.0))
	if _room == room_id and _bed.playing:
		return
	_stop()
	if not ROOMS.has(room_id) and not ResourceLoader.exists("res://assets/painted/audio/"+room_id.to_lower()+".ogg"):
		return
	_room = room_id
	var stream: AudioStreamOggVorbis = ROOMS[room_id][0] if room_id in ROOMS else load("res://assets/painted/audio/"+room_id.to_lower()+".ogg")
	stream.loop = true
	_bed.stream = stream
	if is_inside_tree():
		_bed.play()


func _player(label: String, db: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.name = label
	voice.bus = &"Ambience" if label=="Ambience" else &"Sfx"
	voice.volume_db = db
	add_child(voice)
	return voice


func _enter_tree() -> void:
	if _bed != null and _bed.stream != null:
		_bed.play.call_deferred()


func cue(key: String) -> void:
	if _room.is_empty() or not is_inside_tree():
		return
	if key=="use" and _room not in ROOMS:
		key = "brake" if _room=="B1" else "trigger"
	var clip: AudioStream = ROOMS[_room][1] if key == "use" else CUES.get(key)
	if clip == null:
		return
	var voice := _voices[_cursor]
	_cursor = (_cursor + 1) % _voices.size()
	voice.stop()
	voice.stream = clip
	voice.play()


func _stop() -> void:
	_room = ""
	_cursor = 0
	if _bed != null:
		_bed.stop()
		_bed.stream = null
	for player in _voices:
		player.stop()
		player.stream = null


func _exit_tree() -> void:
	_stop()
