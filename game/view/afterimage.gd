## One afterimage of her in focus (D-243): her body's meshes baked in the pose
## of the moment, left where she was, fading out over LIFE seconds of game time.
extends Node3D

const SHADER := preload("res://game/view/shaders/afterimage.gdshader")
const LIFE := 0.45     # s of game time (in focus that is longer in real time)
const START := 0.6     # how strong the newest is

static var _mat: ShaderMaterial

var _age := 0.0
var _meshes: Array = []


## A copy of every visible skinned mesh under `body`, in place, added to `parent`.
static func of(body: Node3D, parent: Node) -> Node3D:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	var ghost := new()
	parent.add_child(ghost)
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.is_visible_in_tree() or m.skin == null:
			continue
		var baked := m.bake_mesh_from_current_skeleton_pose()
		if baked == null:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = baked
		copy.material_override = _mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.layers = 1
		ghost.add_child(copy)
		copy.global_transform = m.global_transform
		copy.set_instance_shader_parameter("fade", START)
		ghost._meshes.append(copy)
	return ghost


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var f := START * (1.0 - _age / LIFE)
	for m in _meshes:
		m.set_instance_shader_parameter("fade", f)
