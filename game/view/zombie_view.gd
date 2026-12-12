## A zombie on screen (D-037): the director's rigged, animated zombie from
## HeroAR, standing (idle) or shambling (walk) as the room rules say.
extends Node3D

const SCENE := "res://assets/models/characters/zombie/zombie.glb"
const EXTRA := "res://assets/models/characters/zombie/zombie_extra.glb"   # stand (zombie_clips.py, D-040)
const Zombie = preload("res://game/rooms/zombie.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and casts shadows, like the player
const BLEND := 0.35

var _player: AnimationPlayer
var _anim := ""
var _hits := 0


func _ready() -> void:
	var body: Node3D = load(SCENE).instantiate()
	body.scale = Vector3.ONE * Zombie.SCALE
	add_child(body)
	_player = body.find_child("AnimationPlayer", true, false)
	_player.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
	# Its idle doesn't loop cleanly: forwards then backwards, as in HeroAR (DEC-0101 there).
	_player.get_animation("idle").loop_mode = Animation.LOOP_PINGPONG
	# Clips added since HeroAR, retargeted to its rig: into its own library.
	var extra: Node = load(EXTRA).instantiate()
	var xp: AnimationPlayer = extra.find_child("AnimationPlayer", true, false)
	var lib := AnimationLibrary.new()
	for n in xp.get_animation_list():
		var a: Animation = xp.get_animation(n).duplicate()
		a.loop_mode = Animation.LOOP_NONE
		lib.add_animation(n, a)
	extra.free()
	_player.add_animation_library("extra", lib)
	for m in body.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_play("idle", 0.0)


func show_enemy(e) -> void:
	position = Vector3(e.x, 0.0, e.z)
	rotation.y = atan2(e.fx, e.fz)
	if e.rising():   # gets up where the body lies (D-040)
		if _anim != "extra/stand":
			_play("extra/stand", 0.5, Zombie.STAND_SPEED)
			_player.seek(Zombie.STAND_FROM, true)
		return
	if e.lying():   # falls back (and, the last time, stays down: D-038)
		if _anim != "death":
			_play("death", 0.08)
		return
	if e.hits != _hits:   # a fresh hit: the reaction from the top
		_hits = e.hits
		_play("hit", 0.05, Zombie.HIT_SPEED)
		_player.seek(0.0, true)
		return
	if e.stun > 0:
		return
	var want := "walk" if e.moving else "idle"
	if want != _anim:
		_play(want, BLEND)


func _play(n: String, blend: float, speed: float = 1.0) -> void:
	_player.play(n, blend, speed)
	_anim = n
