## Audio autoload: a small pool of players for sound effects made by Synth,
## and music tracks that fade or jump from one to the next (D-107, D-108).
extends Node

const VOICES := 14
const SFX_BUS := "Sfx"       # the two volumes of the settings menu (D-154)
const MUSIC_BUS := "Music"
const MUSIC_DB := -11.9      # a track at full level, under the sound effects
const MUSIC_OUT := 1.5       # seconds to fade out
const MUSIC_IN := 4.0        # seconds to fade in
## Voices (D-294): a sound played on one of these buses can change its pitch
## and its speed apart, so the same growl or laugh needn't sound the same
## twice. Each bus has a pitch shift and leads into the sound effects' bus.
const VOICE_BUSES := 4
const VOICE_BUS := "Voice%d"

var _streams := {}
var _pools := {}             # pool name -> its sounds (D-117)
var _pool_last := {}         # pool name -> the one played last, so it isn't played twice running
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _tracks := {}            # path -> {player, level (0 silent to 1 full), db}
var _music_path := ""        # the track wanted
var _voice_player: Array = []   # voice bus -> the player using it (null if free)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # the settings menu pauses the game, not the sound
	for b in [SFX_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for v in VOICE_BUSES:
		var bus_name := VOICE_BUS % v
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var b := AudioServer.bus_count - 1
			AudioServer.set_bus_name(b, bus_name)
			AudioServer.set_bus_send(b, SFX_BUS)
			AudioServer.add_bus_effect(b, AudioEffectPitchShift.new())
		_voice_player.append(null)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_players.append(p)


## A bus's volume, 0 silent to 1 as mixed.
func set_volume(bus: String, level: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, level <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(level, 0.001)))


func register_sfx(sfx: String, stream: AudioStream) -> void:
	_streams[sfx] = stream


func play(sfx: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	_start(sfx, volume_db, pitch, -1)


## Plays a sound at `speed` (1 as recorded) with its pitch at `pitch` (1 as
## recorded) apart from the speed (D-294). With no voice bus free, the pitch
## follows the speed, as play() does.
func play_voice(sfx: String, volume_db: float, speed: float, pitch: float) -> void:
	var voice := -1
	for v in _voice_player.size():
		var q: AudioStreamPlayer = _voice_player[v]
		if q == null or not q.playing:
			voice = v
			var fx := AudioServer.get_bus_effect(AudioServer.get_bus_index(VOICE_BUS % v), 0) as AudioEffectPitchShift
			fx.pitch_scale = clampf(pitch / speed, 0.5, 2.0)
			break
	_start(sfx, volume_db, speed, voice)


## play_voice with one of the pool's sounds, picked as play_pool picks.
func play_pool_voice(pool: String, volume_db: float, speed: float, pitch: float) -> void:
	var i := _pick(pool)
	if i >= 0:
		play_voice("%s#%d" % [pool, i], volume_db, speed, pitch)


## Starts a sound on a free player (or the oldest), on voice bus `voice`
## (-1: the sound effects' bus).
func _start(sfx: String, volume_db: float, pitch: float, voice: int) -> AudioStreamPlayer:
	if not _streams.has(sfx) or _players.is_empty():   # no players before _ready (the headless tests)
		return null
	var p: AudioStreamPlayer = null
	for q in _players:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _players[_next]
		_next = (_next + 1) % _players.size()
	for v in _voice_player.size():   # off the voice bus it last had
		if _voice_player[v] == p:
			_voice_player[v] = null
	p.bus = SFX_BUS if voice < 0 else VOICE_BUS % voice
	if voice >= 0:
		_voice_player[voice] = p
	p.stream = _streams[sfx]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
	return p


## Cuts a sound short if it is playing.
func stop(sfx: String) -> void:
	for q in _players:
		if q.playing and q.stream == _streams.get(sfx):
			q.stop()


## A pool of takes of one sound (footsteps, D-117): play_pool picks one each time.
func register_pool(pool: String, streams: Array) -> void:
	_pools[pool] = streams
	for i in streams.size():
		_streams["%s#%d" % [pool, i]] = streams[i]


## Plays one of the pool's sounds at random, never the same one twice running.
## Returns which (its index), or -1 if the pool is empty.
func play_pool(pool: String, volume_db: float = 0.0, pitch: float = 1.0) -> int:
	var i := _pick(pool)
	if i >= 0:
		play("%s#%d" % [pool, i], volume_db, pitch)
	return i


## A positional player uses the same no-repeat selection as the main mix.
func pool_stream(pool: String) -> AudioStream:
	var i := _pick(pool)
	return _pools[pool][i] if i >= 0 else null


func _pick(pool: String) -> int:
	var n: int = _pools.get(pool, []).size()
	if n == 0:
		return -1
	var i := randi() % n
	if n > 1 and i == int(_pool_last.get(pool, -1)):
		i = (i + 1 + randi() % (n - 1)) % n
	_pool_last[pool] = i
	return i


## Makes the looping track at `path` the one playing; the track before it
## fades out. With `jump` the change is at once: the old track stops and this
## one starts at full level, resuming a suspended track if requested. Without it this one fades in,
## carrying on from where it last stopped.
## Without `loop` the track plays once: `music_ended` says when it has (D-277).
func music(path: String, jump: bool = false, db: float = MUSIC_DB, loop: bool = true, resume: bool = false) -> void:
	if path == _music_path:
		return
	_music_path = path
	if not _tracks.has(path):
		var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if stream is AudioStreamOggVorbis:
			stream.loop = loop
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = MUSIC_BUS
		add_child(p)
		_tracks[path] = {"player": p, "level": 0.0, "db": db}
	if jump:
		for k in _tracks:
			var t: Dictionary = _tracks[k]
			t.level = 1.0 if k == path else 0.0
			_apply(t, k == path and not resume)


## Whether the track at `path`, playing at full level without a loop, has
## come to its end (D-277).
func music_ended(path: String) -> bool:
	if not _tracks.has(path):
		return false
	var t: Dictionary = _tracks[path]
	var p: AudioStreamPlayer = t.player
	return p.stream != null and t.level >= 1.0 and not p.playing and not p.stream_paused


## How loud the track at `path` is, 0 silent to 1 full.
func music_level(path: String) -> float:
	return _tracks[path].level if _tracks.has(path) else 0.0


func _process(delta: float) -> void:
	for k in _tracks:
		var t: Dictionary = _tracks[k]
		var to := 1.0 if k == _music_path else 0.0
		if t.level != to:
			t.level = move_toward(t.level, to, delta / (MUSIC_IN if to > 0.0 else MUSIC_OUT))
			_apply(t, false)


## Sets a track's player to its level: silent it pauses, so it can carry on.
func _apply(t: Dictionary, restart: bool) -> void:
	var p: AudioStreamPlayer = t.player
	if p.stream == null:
		return
	p.volume_db = t.db + linear_to_db(maxf(t.level, 0.001))
	if restart:
		p.stream_paused = false
		p.play()
	elif t.level <= 0.0:
		p.stream_paused = true
	elif p.stream_paused:
		p.stream_paused = false
	elif not p.playing:
		p.play()
