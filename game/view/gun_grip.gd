## Armored glove rig (D-370). Local X runs across the knuckles, +Z into the palm.
extends SkeletonModifier3D

# Rotation from the glove rest axes into the pistol frame. The gun and
# spare magazine use the inverse rotations for their bone attachments.
const ReloadReach = preload("res://game/view/reload_reach.gd")
const RIGHT := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)
const LEFT := Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT)


# Degrees added to the slight flex already in the glove mesh.
const CURL := {
	"RightHandPointer": [-6, -16, -9],
	"RightHandMiddle": [24, 43, 21],
	"RightHandRing": [26, 42, 18],
	"RightHandPinky": [21, 38, 17],
	"LeftHandPointer": [16, 36, 24],
	"LeftHandMiddle": [19, 34, 24],
	"LeftHandRing": [21, 33, 22],
	"LeftHandPinky": [25, 34, 28],
}

# The narrower spare needs more flex than the two-handed grip.
const MAG_CURL := {
	"LeftHandPointer": [29, 48, 28],
	"LeftHandMiddle": [31, 51, 30],
	"LeftHandRing": [32, 49, 31],
	"LeftHandPinky": [33, 48, 31],
}

const PUMP_CURL := {
	"LeftHandPointer": [14, 38, 17],
	"LeftHandMiddle": [30, 30, 16],
	"LeftHandRing": [37, 26, 16],
	"LeftHandPinky": [42, 24, 16],
}

var amount := 0.0
var frame := Basis.IDENTITY
var shotgun := false
var trigger := 0.0
var reload_at := 0.0
var _bones: Array = []
var _thumbs: Array = []
var _pointer := -1
var _right := -1
var _left := -1


static func right_wrist() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(-4)) * RIGHT


static func left_wrist() -> Basis:
	return Basis(Vector3.UP, deg_to_rad(-5)) * Basis(Vector3.RIGHT, deg_to_rad(6)) * LEFT


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	_right = sk.find_bone(prefix + "RightHand")
	_left = sk.find_bone(prefix + "LeftHand")
	_pointer = sk.find_bone(prefix + "RightHandPointer1")
	for side in ["Right", "Left"]:
		var thumb: String = prefix + side + "HandThumb"
		var base := sk.find_bone(thumb + "1")
		var tip := sk.find_bone(thumb + "4")
		if base >= 0 and tip >= 0:
			_thumbs.append([base, tip, Vector3(0.59, 0.32, 1) if side == "Right" else Vector3(0.06, 0.31, 1)])
	for digit in CURL:
		for j in 3:
			var i := sk.find_bone(prefix + digit + str(j + 1))
			if i >= 0:
				var pull := float([24, 34, 11][j]) if digit == "RightHandPointer" else 0.0
				var spare := float(MAG_CURL[digit][j]) if digit in MAG_CURL else 0.0
				var pump := float(PUMP_CURL[digit][j]) if digit in PUMP_CURL else 0.0
				_bones.append([i, deg_to_rad(CURL[digit][j]), deg_to_rad(pull), deg_to_rad(spare), deg_to_rad(pump)])


func _wrist(sk: Skeleton3D, i: int, target: Basis) -> void:
	var pose := sk.get_bone_global_pose(i)
	var turn := pose.basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), amount)
	pose.basis = Basis(turn).scaled(pose.basis.get_scale())
	sk.set_bone_global_pose(i, pose)


func _process_modification() -> void:
	if amount <= 0.001 or _pointer < 0:
		return
	var sk := get_skeleton()
	var local := sk.global_basis.orthonormalized().inverse() * frame
	_wrist(sk, _right, local * right_wrist())
	var support_basis := left_wrist()
	var pump := 0.0
	if shotgun:
		# Lay the knuckles along the pump and unwind on the way to the shell.
		pump = ReloadReach.pump_hold(reload_at)
		var wrap := Basis(Vector3.UP, deg_to_rad(-60)) * Basis(Vector3.BACK, deg_to_rad(-84))
		support_basis = Basis.IDENTITY.slerp(wrap, pump) * support_basis
	_wrist(sk, _left, local * support_basis)
	# Open to release the grip, close on the spare, release it after seating.
	var support := 1.0 - 0.78 * smoothstep(0.0, 0.14, reload_at) + 0.78 * smoothstep(0.90, 1.0, reload_at)
	var spare := smoothstep(0.35, 0.43, reload_at) * (1.0 - smoothstep(0.74, 0.82, reload_at))
	for thumb in _thumbs:
		var pose := sk.get_bone_global_pose(thumb[0])
		var dir := (sk.get_bone_global_pose(thumb[1]).origin - pose.origin).normalized()
		var target: Vector3 = local * thumb[2]
		var turn := Quaternion.IDENTITY.slerp(Quaternion(dir, target.normalized()), amount)
		pose.basis = Basis(turn) * pose.basis
		sk.set_bone_global_pose(thumb[0], pose)
	sk.set_bone_pose_rotation(_pointer, sk.get_bone_pose_rotation(_pointer) * Quaternion(Vector3.BACK, deg_to_rad(-16.0 + 9.0 * trigger) * amount))
	for b in _bones:
		var curl: float = b[1] + b[2] * trigger
		if b[3] > 0.0:
			curl = lerpf(lerpf(curl, b[4], pump) * support, b[3], spare)
		sk.set_bone_pose_rotation(b[0], sk.get_bone_pose_rotation(b[0]) * Quaternion(Vector3.RIGHT, curl * amount))
