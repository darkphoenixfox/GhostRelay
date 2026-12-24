## One afterimage of her in focus (D-243): her body's meshes frozen in the pose
## of the moment, left where she was, fading out over LIFE seconds of game time.
extends Node3D

const SHADER := preload("res://game/view/shaders/afterimage.gdshader")
const LIFE := 0.45     # s of game time (in focus that is longer in real time)
const START := 0.6     # how strong the newest is

static var _mats := {}   # tint -> its material (D-327: red for her focus, blue for AlterEgo's shadow step)
const RED := Color(1.0, 0.08, 0.12)
const BLUE := Color(0.05, 0.55, 1.0)

var _age := 0.0
var _meshes: Array = []


## A copy of every visible skinned mesh under `body`, in place, added to `parent`.
static func of(body: Node3D, parent: Node, tint: Color = RED) -> Node3D:
	if not _mats.has(tint):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("tint", tint)
		_mats[tint] = mat
	var _mat: ShaderMaterial = _mats[tint]
	var ghost := new()
	parent.add_child(ghost)
	var poses := {}
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if not m.is_visible_in_tree() or m.skin == null:
			continue
		var source := m.get_node_or_null(m.skeleton) as Skeleton3D
		if source == null or m.mesh == null:
			continue
		if not poses.has(source):
			poses[source] = _freeze_pose(source, ghost)
		var pose: Skeleton3D = poses[source]
		var copy := MeshInstance3D.new()
		copy.mesh = m.mesh
		copy.skin = m.skin
		copy.skeleton = NodePath("..")
		copy.material_override = _mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.layers = 1
		pose.add_child(copy)
		copy.global_transform = m.global_transform
		copy.set_instance_shader_parameter("fade", START)
		ghost._meshes.append(copy)
	return ghost


# Keep the original bind indices and names. Each bone is a root because
# its sampled transform already includes every parent in skeleton space.
static func _freeze_pose(source: Skeleton3D, ghost: Node3D) -> Skeleton3D:
	var pose := Skeleton3D.new()
	for i in source.get_bone_count():
		pose.add_bone(source.get_bone_name(i))
		pose.set_bone_pose(i, source.get_bone_global_pose(i))
	ghost.add_child(pose)
	pose.global_transform = source.global_transform
	return pose


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	var f := START * (1.0 - _age / LIFE)
	for m in _meshes:
		m.set_instance_shader_parameter("fade", f)
