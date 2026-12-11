## A body assembled from parts (D-013): the torso's file brings the skeleton,
## and every other part's skinned mesh moves onto that skeleton. Parts made by
## scripts/tools/split_parts.py share one bone list, so any character's part
## fits any body of the same frame. The model faces +z (glTF); turn the node
## to face along the street.
extends Node3D

const PARTS := ["torso", "head", "arm_l", "arm_r", "leg_l", "leg_r"]
const PATH := "res://assets/models/characters/%s/%s.gltf"
const BONE_PREFIX := "mixamorig_"

var skeleton: Skeleton3D
var parts := {}             # part -> MeshInstance3D


## `from`: part -> character folder, e.g. {"torso": "kunoichi", "arm_r": "brute"}.
## Missing parts come from `default`.
func build(from: Dictionary, default: String = "kunoichi") -> void:
	var base: Node = load(PATH % [from.get("torso", default), "torso"]).instantiate()
	add_child(base)
	skeleton = _skeleton_in(base)
	parts["torso"] = _meshes_in(skeleton)[0]
	for p in PARTS:
		if p != "torso":
			swap(p, from.get(p, default))


## Puts character `who`'s version of `part` on this body.
func swap(part: String, who: String) -> void:
	if parts.has(part):
		parts[part].queue_free()
		parts.erase(part)
	var scene: Node = load(PATH % [who, part]).instantiate()
	var mesh: MeshInstance3D = _meshes_in(_skeleton_in(scene))[0]
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	parts[part] = mesh
	scene.free()


func bone(short_name: String) -> int:
	return skeleton.find_bone(BONE_PREFIX + short_name)


## Turns a bone from its rest by `degrees` about `axis` (in the bone's own space).
func turn(short_name: String, axis: Vector3, degrees: float) -> void:
	var i := bone(short_name)
	if i < 0:
		return
	var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, rest * Quaternion(axis.normalized(), deg_to_rad(degrees)))


func _skeleton_in(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _skeleton_in(c)
		if s != null:
			return s
	return null


func _meshes_in(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
	return out
