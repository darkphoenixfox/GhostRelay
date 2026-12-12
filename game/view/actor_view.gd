## A character in the fixed-camera rooms (D-021): a part-built body (D-013)
## playing the shared moves (D-015 to D-020), turned to face any way on the floor.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const StrikeTrail = preload("res://game/view/strike_trail.gd")
## Crossfade seconds by what is changing (D-029). The strikes start and end
## in a boxing guard that neither idle uses, so blends out of them are longer.
const LOOP_BLEND := 0.25      # idle0 / walk / run into each other
const INTO_STRIKE := 0.1      # from a loop into a punch or kick
const CHAIN_BLEND := 0.1      # one strike into the next
const OUT_OF_STRIKE := 0.3    # a strike back into idle0, walk or run
const RELAX_BLEND := 0.8      # idle0 settling into idle
const FIGHTER_LAYER := 2

var body: Node3D
var _player: AnimationPlayer
var _anim := ""
var _action_n := 0
var _strike := false          # the clip playing is a strike
var _trail: MeshInstance3D    # motion blur on punches and kicks (D-048)


func setup(who: String) -> void:
	body = Body.new()
	add_child(body)
	body.build({}, who)
	_player = AnimationPlayer.new()
	body.get_child(0).add_child(_player)
	_player.root_node = NodePath("..")
	_player.add_animation_library("", FighterView._moves())
	for m: MeshInstance3D in body.parts.values():
		m.layers = 1 | FIGHTER_LAYER
	add_child(_shadow())
	_trail = StrikeTrail.new()
	add_child(_trail)
	_trail.setup(body.skeleton, Body.BONE_PREFIX)
	_play("idle", 0.0)


## Places and poses the body from the room rules: position, facing, and the
## move under way (an attack, else run, walk or an idle: idle0 after any
## move, idle once she has stood still IDLE_RELAX ticks with room round her:
## it sways, and near scenery it would clip, D-051).
func show_sim(sim) -> void:
	position = Vector3(sim.x, 0.0, sim.z)
	rotation.y = atan2(sim.fx, sim.fz)   # the body faces +z at rest
	_trail.active = sim.action != ""
	_player.speed_scale = 0.0 if sim.freeze > 0 else 1.0   # hit-stop (D-056)
	if sim.action != "":
		if sim.action_n != _action_n:
			_action_n = sim.action_n
			_play(sim.action, CHAIN_BLEND if _strike else INTO_STRIKE)
			_player.seek(0.0, true)
			_strike = true
		return
	var want: String
	if sim.moving:
		want = "run" if sim.running else "walk"
	else:
		want = "idle" if sim.relaxed else "idle0"
	if want != _anim:
		var blend := LOOP_BLEND
		if _strike:
			blend = OUT_OF_STRIKE
		elif want == "idle" and _anim == "idle0":
			blend = RELAX_BLEND
		_play(want, blend)
		_strike = false


func _play(n: String, blend: float) -> void:
	_player.play(n, blend if _anim != "" else 0.0)
	_anim = n


func _shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	mi.mesh = q
	mi.rotation_degrees.x = -90
	mi.position.y = 0.01
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.35))   # a contact shadow under the cast one (D-033)
	grad.set_color(1, Color(0, 0, 0, 0))
	g.gradient = grad
	sm.albedo_texture = g
	mi.material_override = sm
	return mi
