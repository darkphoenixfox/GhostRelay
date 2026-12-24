## Room-local stereo voices. The listener follows Noor. The current camera
## supplies screen right, so a cut never moves the source in world space.
extends Node

const DIR := "res://assets/sfx/surfaces/"
const CONTACTS := ["concrete", "steel", "rubber", "tile", "wood", "plastic", "cardboard", "weight"]
const LOOPS := ["server", "motor", "fluid", "vent"]
const Library = preload("res://game/rooms/library.gd")
const FOLEY := "res://assets/sfx/contacts/"
const FLOORS := ["steel", "tile", "rubber", "concrete"]
const IMPACTS := ["office_chair", "plastic_chair", "range_target", "flesh"]
var _last_flesh := -1
var _last_step := -1
var surface := ""
var source := Vector2.ZERO
var level := -20.0
var bed: AudioStreamPlayer2D
var voices: Array[AudioStreamPlayer2D] = []
var samples := {}
var _next := 0
var _ear := Vector2.ZERO
var _right := Vector2.RIGHT
var _pan := 0.0


func _ready() -> void:
	for key in CONTACTS + LOOPS:
		samples[key] = load(DIR + key + ".wav")
	for key in FLOORS:
		for i in 4:
			var id := "%s_%d" % [key, i]
			samples[id] = load(FOLEY + id + ".wav")
	for key in IMPACTS:
		for suffix in (["", "_fall", "_1", "_2"] if key == "flesh" else ["", "_fall"]):
			samples[key + suffix] = load(FOLEY + key + suffix + ".wav")
	bed = _player()
	for i in 16:
		voices.append(_player())


func _player() -> AudioStreamPlayer2D:
	var p := AudioStreamPlayer2D.new()
	p.bus = Audio.SFX_BUS
	# Attenuation is measured in room metres, independent of screen size.
	p.max_distance = 1000000.0
	add_child(p)
	return p


func clear() -> void:
	bed.stop()
	bed.stream = null
	for p in voices:
		p.stop()
	surface = ""


func enter(spec: Dictionary) -> void:
	clear()
	surface = spec.get("foot_surface", "")
	var a: Dictionary = spec.get("ambience", {})
	if a.get("sound", "") in LOOPS:
		source = Vector2(a.pos[0], a.pos[1])
		level = float(a.db)
		bed.stream = samples[a.sound]
		bed.volume_db = -65.0
		_pan = 0.0
		bed.position = _screen(0)
		bed.play()


func _screen(pan: float) -> Vector2:
	var rect := get_viewport().get_visible_rect()
	return rect.get_center() + Vector2(rect.size.x * 0.42 * pan, 0)


func _balance(at: Vector2) -> float:
	var offset := at - _ear
	return offset.dot(_right) / maxf(offset.length(), 2.5)


func listen(ear: Vector2, right: Vector2, muted: bool, delta: float) -> void:
	_ear = ear
	_right = right.normalized()
	if bed.stream == null:
		return
	var blend := 1.0 - exp(-8.0 * delta)
	_pan = lerpf(_pan, _balance(source), blend)
	bed.position = _screen(_pan)
	var db := level - linear_to_db(maxf(1.0, ear.distance_to(source) / 2.0))
	bed.volume_db = lerpf(bed.volume_db, -65.0 if muted else db, blend)


func _play(stream: AudioStream, at: Vector2, db: float, pitch: float) -> void:
	if not stream:
		return
	var p := voices[_next]
	_next = (_next + 1) % voices.size()
	p.stream = stream
	p.position = _screen(_balance(at))
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func step(at: Vector2, db: float, pitch: float, mechanical := false) -> void:
	if mechanical:
		Audio.play("ninja_step", db, pitch)
	if surface in FLOORS:
		_last_step = (_last_step + randi_range(1, 3)) % 4 if _last_step >= 0 else randi_range(0, 3)
		var level_db := db - (3.0 if surface == "rubber" else 0.0)
		_play(samples["%s_%d" % [surface, _last_step]], at, level_db - (12.0 if mechanical else 0.0), 1.0 if mechanical else pitch)
	elif not mechanical:
		_play(Audio.pool_stream("step"), at, db, pitch)


func impact(ev: Dictionary) -> void:
	var at := Vector2(ev.x, ev.z)
	var material: String = ev.get("material", "")
	if material == "metal":
		material = "steel"
	if material not in CONTACTS:
		material = "concrete"
	var mass := maxf(float(ev.weight), 0.1)
	var speed := float(ev.get("speed", 4.0 if ev.get("heavy", false) else 2.6))
	var energy := clampf(log(1.0 + 0.5 * mass * speed * speed) / log(201.0), 0.0, 1.0)
	var db := lerpf(-18.0, -3.0, energy) - linear_to_db(maxf(1.0, _ear.distance_to(at) / 3.0))
	var preset: String = Library.mesh(ev.get("mesh_kind", "")).get("impact_sound", "")
	if ev.get("impact_sound", "") != "":
		preset = ev.impact_sound
	if preset == "flesh":
		if ev.type == "mesh_hit":
			_last_flesh = (_last_flesh + randi_range(1, 2)) % 3
			_play(samples[["flesh", "flesh_1", "flesh_2"][_last_flesh]], at, db, randf_range(0.94, 1.04))
		else:
			_play(samples.flesh_fall, at, db - 4.0, randf_range(0.93, 1.02))
		return
	if preset in IMPACTS:
		var fall: bool = ev.type == "mesh_knock" and speed >= 1.2
		_play(samples[preset + ("_fall" if fall else "")], at, db, randf_range(0.985, 1.015))
		return
	var pitch := randf_range(0.98, 1.02) * lerpf(1.15, 0.74, clampf(mass / 45.0, 0.0, 1.0))
	_play(samples[material], at, db, pitch)
	_play(Audio.pool_stream("floor" if ev.type == "mesh_knock" else "hit_light"), at, db - 3.0, pitch)
	if energy > 0.48:
		_play(samples.weight, at, db - 4.0, pitch)
