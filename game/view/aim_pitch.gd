## Her aim bent down to a body on the floor (D-265), with no clip of its own:
## laid over the gun clips, the spine leans a little forward, the arms swing
## down from the shoulders the rest of the way, and the head looks down with
## them. `pitch` (radians, down) is set by the actor view each frame.
extends SkeletonModifier3D

# bone, share of the pitch
const BONES := [["Spine", 0.1], ["Spine1", 0.1], ["Spine2", 0.1], ["RightArm", 0.7], ["LeftArm", 0.7], ["Neck", 0.15], ["Head", 0.15]]

var character: Node3D        # the node the game places and turns (it faces +z)
var pitch := 0.0
var _bones: Array = []       # [bone index, share]


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	for b in BONES:
		var i := sk.find_bone(prefix + b[0])
		if i >= 0:
			_bones.append([i, b[1]])


func _process_modification() -> void:
	if pitch <= 0.0005:
		return
	var sk := get_skeleton()
	# The body faces +z and stands along +y in the character's node: about its
	# own x, forward turns down.
	var body := character.global_transform.basis.orthonormalized() if character != null else Basis.IDENTITY
	var axis := (sk.global_transform.basis.orthonormalized().inverse() * body * Vector3(1, 0, 0)).normalized()
	for b in _bones:
		var g := sk.get_bone_global_pose(b[0]).basis.get_rotation_quaternion()
		var turn := Quaternion(axis, pitch * b[1])
		sk.set_bone_pose_rotation(b[0], sk.get_bone_pose_rotation(b[0]) * (g.inverse() * turn * g))
