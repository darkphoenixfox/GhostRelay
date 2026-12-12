## A zombie on screen (D-037): the director's rigged, animated zombie from
## HeroAR, standing (idle) or shambling (walk) as the room rules say.
extends Node3D

const SCENE := "res://assets/models/characters/zombie/zombie.glb"
const Zombie = preload("res://game/rooms/zombie.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and casts shadows, like the player
const BLEND := 0.35

var _player: AnimationPlayer
var _anim := ""


func _ready() -> void:
	var body: Node3D = load(SCENE).instantiate()
	body.scale = Vector3.ONE * Zombie.SCALE
	add_child(body)
	_player = body.find_child("AnimationPlayer", true, false)
	_player.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
	# Its idle doesn't loop cleanly: forwards then backwards, as in HeroAR (DEC-0101 there).
	_player.get_animation("idle").loop_mode = Animation.LOOP_PINGPONG
	for m in body.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	_play("idle", 0.0)


func show_enemy(e) -> void:
	position = Vector3(e.x, 0.0, e.z)
	rotation.y = atan2(e.fx, e.fz)
	var want := "walk" if e.moving else "idle"
	if want != _anim:
		_play(want, BLEND)


func _play(n: String, blend: float) -> void:
	_player.play(n, blend)
	_anim = n
