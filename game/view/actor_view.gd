## A character in the fixed-camera rooms (D-021): a part-built body (D-013)
## playing the shared moves (D-015 to D-020), turned to face any way on the floor.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const LOOP_BLEND := 0.25
const STRIKE_BLEND := 0.06    # into and between attacks: quick, so the timing holds
const FIGHTER_LAYER := 2

var body: Node3D
var _player: AnimationPlayer
var _anim := ""
var _action_n := 0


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
	_play("idle")


## Places and poses the body from the room rules: position, facing, and the
## move under way (an attack, else run, walk or idle).
func show_sim(sim) -> void:
	position = Vector3(sim.x, 0.0, sim.z)
	rotation.y = atan2(sim.fx, sim.fz)   # the body faces +z at rest
	if sim.action != "":
		if sim.action_n != _action_n:
			_action_n = sim.action_n
			_play(sim.action, STRIKE_BLEND)
			_player.seek(0.0, true)
		return
	var want: String = ("run" if sim.running else "walk") if sim.moving else "idle"
	if want != _anim:
		_play(want, STRIKE_BLEND if _anim.begins_with("punch") or _anim.begins_with("kick") else LOOP_BLEND)


func _play(n: String, blend: float = LOOP_BLEND) -> void:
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
	grad.set_color(0, Color(0, 0, 0, 0.55))
	grad.set_color(1, Color(0, 0, 0, 0))
	g.gradient = grad
	sm.albedo_texture = g
	mi.material_override = sm
	return mi
