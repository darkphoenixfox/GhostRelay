## A zombie on screen (D-037): the director's cyber zombie (D-046, built by
## scripts/tools/build_enemy.py), standing (idle) or shambling (walk) as the
## room rules say.
extends Node3D

const SCENE := "res://assets/models/characters/cyberzombie/cyberzombie.glb"
const Zombie = preload("res://game/rooms/zombie.gd")
const IdleSway = preload("res://game/view/idle_sway.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and casts shadows, like the player
const BLEND := 0.35
const METAL := 0.35           # scales its metal map (see _ready)
const SHAKE := 0.025          # m it jolts to and fro during hit-stop (D-056)

var _player: AnimationPlayer
var _anim := ""
var _hits := 0
var _sway: SkeletonModifier3D   # life on top of its near-still idle (D-049)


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
	var sk: Skeleton3D = body.find_child("Skeleton3D", true, false)
	_sway = IdleSway.new()
	sk.add_child(_sway)
	_sway.setup("mixamorig_", randf())
	_play("idle", 0.0)


func show_enemy(e) -> void:
	_sway.target = 0.0
	position = Vector3(e.x, 0.0, e.z)
	rotation.y = atan2(e.fx, e.fz)
	_player.speed_scale = 0.0 if e.freeze > 0 else 1.0
	if e.freeze > 0:   # holds its pose and shudders along the blow
		position -= Vector3(e.fx, 0.0, e.fz) * SHAKE * (1.0 if e.freeze % 2 == 0 else -1.0)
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
	if e.roar > 0:   # its first scream on spotting her (D-049)
		if _anim != "scream":
			_play("scream", 0.25, Zombie.ROAR_SPEED)
			_player.seek(0.0, true)
		return
	if e.moving:
		if _anim != "walk":
			_play("walk", BLEND, Zombie.WALK_PLAY)
	elif _anim != "idle":
		_play("idle", BLEND)
	_sway.target = 1.0 if _anim == "idle" else 0.0


func _play(n: String, blend: float, speed: float = 1.0) -> void:
	_player.play(n, blend, speed)
	_anim = n
