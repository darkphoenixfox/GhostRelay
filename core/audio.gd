## Audio autoload: a small pool of players for sound effects made by Synth.
extends Node

const VOICES := 14

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func register_sfx(sfx: String, stream: AudioStream) -> void:
	_streams[sfx] = stream


func play(sfx: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _streams.has(sfx):
		return
	var p: AudioStreamPlayer = null
	for q in _players:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _players[_next]
		_next = (_next + 1) % _players.size()
	p.stream = _streams[sfx]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
