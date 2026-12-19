## Her hands close on the handgun while she aims (D-144): the gun clips leave
## her palms down and her fingers straight, so this turns her hands and curls
## her fingers, after the animation, by `amount` (0 = as the clip has them,
## 1 = closed on the grip).
extends SkeletonModifier3D

## Each finger bone's curl at amount 1: [bone (short name), axis in the bone's own space, degrees].
const CURL := [
	["RightHandIndex1", Vector3(0, 0, 1), 55.0], ["RightHandIndex2", Vector3(0, 0, 1), 75.0], ["RightHandIndex3", Vector3(0, 0, 1), 50.0],
	["LeftHandIndex1", Vector3(0, 0, -1), 82.0], ["LeftHandIndex2", Vector3(0, 0, -1), 88.0], ["LeftHandIndex3", Vector3(0, 0, -1), 55.0],
	# The thumbs laid forward along the gun (D-145): rolled, they stood straight up through the slide.
	["RightHandThumb1", Vector3(0.494, 0, 0.869), 42.0], ["LeftHandThumb1", Vector3(0.112, 0, -0.994), 40.0],
]

## Each hand's roll about its own length at amount 1: [bone, degrees]. The
## clips hold her palms down; rolled, they face each other across the grip.
const ROLL := [["RightHand", 78.0], ["LeftHand", -78.0]]

var amount := 0.0
var _rolls: Array = []   # [bone index, radians]
var _bones: Array = []   # [bone index, axis, radians]


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	for c in CURL:
		var i := sk.find_bone(prefix + c[0])
		if i >= 0:
			_bones.append([i, c[1], deg_to_rad(c[2])])
	for r in ROLL:
		_rolls.append([sk.find_bone(prefix + r[0]), deg_to_rad(r[1])])


func _process_modification() -> void:
	if amount <= 0.001:
		return
	var sk := get_skeleton()
	for r in _rolls:
		sk.set_bone_pose_rotation(r[0], sk.get_bone_pose_rotation(r[0]) * Quaternion(Vector3.UP, r[1] * amount))
	for b in _bones:
		sk.set_bone_pose_rotation(b[0], sk.get_bone_pose_rotation(b[0]) * Quaternion(b[1], b[2] * amount))
