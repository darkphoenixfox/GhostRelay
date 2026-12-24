## A restless layer over an idle clip that barely moves (D-049): slow sways of
## the spine, a lolling head with the odd twitch and loosely swinging arms,
## each a few sine waves out of step so it never visibly loops. Applied after
## the animation each frame; `target` (0..1) fades it in and out.
extends SkeletonModifier3D

const FADE := 4.0            # per second
# bone, axis (its own frame), [amplitude degrees, frequency Hz, phase] waves
const MOVES := [
	["Spine", Vector3(0, 0, 1), [[5.0, 0.23, 0.0], [2.0, 0.61, 1.3]]],
	["Spine", Vector3(1, 0, 0), [[4.0, 0.31, 0.7], [1.5, 0.83, 2.1]]],
	["Spine2", Vector3(0, 0, 1), [[-3.0, 0.23, 0.4]]],
	["Neck", Vector3(1, 0, 0), [[5.0, 0.17, 1.9]]],
	["Head", Vector3(0, 0, 1), [[9.0, 0.37, 0.2], [3.0, 1.13, 0.9]]],
	["Head", Vector3(0, 1, 0), [[7.0, 0.13, 2.5]]],
	["LeftArm", Vector3(1, 0, 0), [[6.0, 0.29, 0.0], [2.0, 0.71, 1.0]]],
	["RightArm", Vector3(1, 0, 0), [[6.0, 0.29, 3.1], [2.0, 0.67, 2.2]]],
	["LeftForeArm", Vector3(1, 0, 0), [[5.0, 0.29, 0.5]]],
	["RightForeArm", Vector3(1, 0, 0), [[5.0, 0.29, 3.6]]],
]
const TWITCH := 14.0         # degrees: the head's sudden jerk
const TWITCH_HZ := 0.11

var target := 1.0
var hold := false
var _w := 0.0
var _t := 0.0
var _bones: Array = []       # [bone index, axis, waves]
var _head := -1


func setup(prefix: String, seed_phase: float) -> void:
	var sk := get_skeleton()
	for m in MOVES:
		var b := sk.find_bone(prefix + m[0])
		if b >= 0:
			_bones.append([b, m[1], m[2]])
	_head = sk.find_bone(prefix + "Head")
	_t = seed_phase * 37.0


func _process_modification() -> void:
	var dt := 0.0 if hold else get_process_delta_time()
	_t += dt
	_w = move_toward(_w, target, FADE * dt)
	if _w <= 0.0:
		return
	var sk := get_skeleton()
	for e in _bones:
		var ang := 0.0
		for w in e[2]:
			ang += w[0] * sin(TAU * w[1] * _t + w[2])
		if e[0] == _head and e[1].z > 0.0:
			# A jerk: a sharp peak of a slow wave, now and then.
			ang += TWITCH * pow(maxf(0.0, sin(TAU * TWITCH_HZ * _t)), 24.0)
		var q := sk.get_bone_pose_rotation(e[0]) * Quaternion(e[1], deg_to_rad(ang * _w))
		sk.set_bone_pose_rotation(e[0], q)
