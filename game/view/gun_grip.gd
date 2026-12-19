## Her hands on the handgun while she aims (D-144, D-368). The gun clips leave
## her palms down, her fingers straight and her left hand wherever the mocap
## had it, so after the animation this sets both hands against the gun itself,
## by `amount` (0 = as the clip has them, 1 = on the gun):
## - her right hand turned to the grip: palm on its right side, fingers round its front;
## - her left hand brought to the grip's left side (her arm bent to reach it,
##   shoulder and elbow) and wrapped over the right hand's fingers;
## - her fingers curled and her thumbs laid forward along the frame.
## `aim` is the gun's frame in the world (x to her left, y up, z along the
## barrel), set by the actor view each frame, so the hold is the same in every
## clip and at every pitch.
extends SkeletonModifier3D

## Each hand's turn from "flat beside the gun, fingers along the barrel":
## degrees [inward about up, fingers down, roll about the barrel].
const RIGHT_TURN := Vector3(16.0, 14.0, 0.0)
const LEFT_TURN := Vector3(-24.0, 38.0, 0.0)
## Her left wrist from her right wrist, in the gun's frame, m: [to her left, up, forward].
const LEFT_AT := Vector3(0.062, -0.012, 0.018)
const ELBOW := Vector3(0.5, -1.0, -0.3)   # the way her left elbow points, in the gun's frame: down and out

## Each finger bone's curl at amount 1: [bone (short name), axis in the bone's own space, degrees].
const CURL := [
	["RightHandIndex1", Vector3(0, 0, 1), 62.0], ["RightHandIndex2", Vector3(0, 0, 1), 92.0], ["RightHandIndex3", Vector3(0, 0, 1), 80.0],
	["LeftHandIndex1", Vector3(0, 0, -1), 70.0], ["LeftHandIndex2", Vector3(0, 0, -1), 85.0], ["LeftHandIndex3", Vector3(0, 0, -1), 55.0],
	# The thumbs laid forward along the gun (D-145): rolled, they stood straight up through the slide.
	["RightHandThumb1", Vector3(0.494, 0, 0.869), 62.0], ["LeftHandThumb1", Vector3(0.112, 0, -0.994), 0.0],
]

var amount := 0.0
var aim := Basis.IDENTITY
var _bones: Array = []   # [bone index, axis, radians]
var _rh := -1
var _lh := -1
var _la := -1
var _lf := -1


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	for c in CURL:
		var i := sk.find_bone(prefix + c[0])
		if i >= 0:
			_bones.append([i, c[1], deg_to_rad(c[2])])
	_rh = sk.find_bone(prefix + "RightHand")
	_lh = sk.find_bone(prefix + "LeftHand")
	_la = sk.find_bone(prefix + "LeftArm")
	_lf = sk.find_bone(prefix + "LeftForeArm")


## A hand's bones in the gun's frame: its length (y) along the barrel, its
## flexing axis (z) up, its palm (-x for the right hand, +x for the left)
## toward the grip; then turned by `turn`.
static func _hand(turn: Vector3) -> Basis:
	var flat := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	return Basis(Vector3.UP, deg_to_rad(turn.x)) * Basis(Vector3.RIGHT, deg_to_rad(turn.y)) * Basis(Vector3.BACK, deg_to_rad(turn.z)) * flat


func _turn_to(sk: Skeleton3D, bone: int, to: Quaternion, by: float) -> void:
	var now := sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	var up := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, up.inverse() * now.slerp(to, by))


## Turns `bone` by `turn` (in the skeleton's space) about its own joint.
func _turn(sk: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var g := sk.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone) * (g.inverse() * turn * g))


func _process_modification() -> void:
	if amount <= 0.001:
		return
	var sk := get_skeleton()
	var world := sk.global_transform.basis
	var size := maxf(world.get_scale().x, 0.001)
	var g := world.orthonormalized().inverse() * aim.orthonormalized()   # the gun's frame, in the skeleton's space
	if _rh >= 0:
		_turn_to(sk, _rh, (g * _hand(RIGHT_TURN)).get_rotation_quaternion(), amount)
	if _rh >= 0 and _lh >= 0 and _la >= 0 and _lf >= 0:
		var hand := sk.get_bone_global_pose(_lh).origin
		_reach(sk, hand.lerp(sk.get_bone_global_pose(_rh).origin + g * LEFT_AT / size, amount), g * ELBOW)
		_turn_to(sk, _lh, (g * _hand(LEFT_TURN)).get_rotation_quaternion(), amount)
	for b in _bones:
		sk.set_bone_pose_rotation(b[0], sk.get_bone_pose_rotation(b[0]) * Quaternion(b[1], b[2] * amount))


## Bends her left arm so her wrist is at `to` (the skeleton's space), her elbow toward `pole`.
func _reach(sk: Skeleton3D, to: Vector3, pole: Vector3) -> void:
	var a := sk.get_bone_global_pose(_la).origin
	var b := sk.get_bone_global_pose(_lf).origin
	var c := sk.get_bone_global_pose(_lh).origin
	var l1 := (b - a).length()
	var l2 := (c - b).length()
	var d := clampf((to - a).length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := (to - a).normalized()
	# Where the elbow goes: on the circle about the shoulder-wrist line, on the pole's side.
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var out := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var side := pole - dir * pole.dot(dir)
	side = side.normalized() if side.length() > 0.001 else dir.cross(Vector3.UP).normalized()
	var elbow := a + dir * along + side * out
	_turn(sk, _la, Quaternion((b - a).normalized(), (elbow - a).normalized()))
	b = sk.get_bone_global_pose(_lf).origin
	c = sk.get_bone_global_pose(_lh).origin
	_turn(sk, _lf, Quaternion((c - b).normalized(), (a + dir * d - b).normalized()))
