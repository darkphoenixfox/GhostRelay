## A zombie on screen (D-037): the director's cyber zombie (D-046, built by
## scripts/tools/build_enemy.py), standing (idle) or shambling (walk) as the
## room rules say.
extends Node3D

const SCENE := "res://assets/models/characters/cyberzombie/cyberzombie.glb"
const Zombie = preload("res://game/rooms/zombie.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and casts shadows, like the player
const BLEND := 0.35
const METAL := 0.35           # scales its metal map (see _ready)

var _player: AnimationPlayer
var _anim := ""
var _hits := 0


func _ready() -> void:
	var body: Node3D = load(SCENE).instantiate()
	body.scale = Vector3.ONE * Zombie.SCALE
	add_child(body)
	_player = body.find_child("AnimationPlayer", true, false)
	for n in ["idle", "walk", "run", "crawl", "running_crawl"]:
		_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for m in body.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = 1 | FIGHTER_LAYER
		# Its generated metal map marks skin as metal too: under the room lights
		# it read as chrome. Damped, it reads as flesh with metal parts (D-046).
		var mat := (m as MeshInstance3D).get_active_material(0)
		if mat is BaseMaterial3D:
			mat = mat.duplicate()
			mat.metallic = METAL
			(m as MeshInstance3D).material_override = mat
	_play("idle", 0.0)


func show_enemy(e) -> void:
	position = Vector3(e.x, 0.0, e.z)
	rotation.y = atan2(e.fx, e.fz)
	if e.rising():   # gets up where the body lies (D-040)
		if _anim != "stand":
			_play("stand", 0.5, Zombie.STAND_SPEED)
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
