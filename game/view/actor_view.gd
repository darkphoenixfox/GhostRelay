## A character in the fixed-camera rooms (D-021): a part-built body (D-013)
## playing the shared moves (D-015 to D-020), turned to face any way on the floor.
extends Node3D

const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const LOOP_BLEND := 0.25
const FIGHTER_LAYER := 2

var body: Node3D
var _player: AnimationPlayer
var _anim := ""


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


## Places and poses the body: at (x, z) on the floor, facing (fx, fz).
func show_actor(x: float, z: float, fx: float, fz: float, moving: bool, running: bool = false) -> void:
	position = Vector3(x, 0.0, z)
	rotation.y = atan2(fx, fz)   # the body faces +z at rest
	var want := ("run" if running else "walk") if moving else "idle"
	if want != _anim:
		_play(want)


func _play(n: String) -> void:
	_player.play(n, LOOP_BLEND if _anim != "" else 0.0)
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
