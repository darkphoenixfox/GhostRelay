## An item lying in a room (D-057): its model, drawn live over the backdrop
## (depth-tested against the painted room), with a soft pulsing glint so it
## catches the eye, as pickups do in the classic survival horror games.
extends Node3D

const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and the studio rig
const GLINT_SIZE := 0.15
const PULSE := 1.6            # glint pulses a second

var index := -1
var _glint: StandardMaterial3D
var _t := 0.0


func setup(it: Dictionary) -> void:
	index = it.index
	position = Vector3(it.pos[0], it.pos[1], it.pos[2])
	rotation.y = deg_to_rad(float(it.get("yaw", 0)))
	var path := ItemKinds.model(it.kind)
	if path != "":
		var m: Node3D = load(path).instantiate()
		add_child(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 1 | FIGHTER_LAYER
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * GLINT_SIZE
	q.mesh = qm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint = StandardMaterial3D.new()
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glint.no_depth_test = false
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.9, 0.85, 1.0))
	grad.set_color(1, Color(1.0, 0.5, 0.5, 0.0))
	g.gradient = grad
	_glint.albedo_texture = g
	q.material_override = _glint
	q.position = Vector3(0, 0.02, 0)
	add_child(q)


func _process(dt: float) -> void:
	_t += dt
	var p := 0.5 + 0.5 * sin(_t * TAU * PULSE / 2.0)
	_glint.albedo_color = Color(1, 1, 1, lerpf(0.15, 0.7, p * p))
