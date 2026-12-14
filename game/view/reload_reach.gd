## The reload (D-166): with the gun still up in her right hand, her left hand
## leaves it, goes down to her waist for a fresh magazine and comes back up to
## the gun. Worked out after the animation each frame: the hand's place is
## moved along that path and her arm is bent to reach it (shoulder, elbow).
## `at` is how far through the reload she is, 0 to 1 (0 = not reloading).
extends SkeletonModifier3D

const RoomSim = preload("res://game/rooms/room_sim.gd")

const DOWN := 0.34        # by this part of the reload her hand is at her waist
const HOLD := 0.48        # it stays there until here (the magazine comes out of its pouch)
const BACK := float(RoomSim.RELOAD_SEAT) / RoomSim.RELOAD_TICKS   # and by here it is back under the gun (the sim sounds the reload then); the rest seats the magazine
const SEAT := 0.06        # that push up into the grip, in upper-arm lengths
## Where at her waist, from her left hip joint, in upper-arm lengths: [to her left, up, forward].
const WAIST := Vector3(0.38, 0.30, 0.42)
const SWING := 0.08       # the hand's path bows this far out to her left on the way, in upper-arm lengths
const ELBOW := Vector3(0.12, -0.45, -0.9)   # the way her elbow points as the arm bends: back and down, hardly out (director, D-168)

var at := 0.0
var _arm := -1
var _fore := -1
var _hand := -1
var _hips := -1
var _spine := -1
var _l_leg := -1
var _r_leg := -1


func setup(prefix: String) -> void:
	var sk := get_skeleton()
	_arm = sk.find_bone(prefix + "LeftArm")
	_fore = sk.find_bone(prefix + "LeftForeArm")
	_hand = sk.find_bone(prefix + "LeftHand")
	_hips = sk.find_bone(prefix + "Hips")
	_spine = sk.find_bone(prefix + "Spine")
	_l_leg = sk.find_bone(prefix + "LeftUpLeg")
	_r_leg = sk.find_bone(prefix + "RightUpLeg")


## How far to the waist the hand is (0 on the gun, 1 at the waist) `t` of the way through a reload.
static func reach(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	if t < DOWN:
		return smoothstep(0.0, 1.0, t / DOWN)
	if t < HOLD:
		return 1.0
	if t < BACK:
		return 1.0 - smoothstep(0.0, 1.0, (t - HOLD) / (BACK - HOLD))
	return 0.0


func _process_modification() -> void:
	if at <= 0.0 or at >= 1.0 or _arm < 0 or _fore < 0 or _hand < 0:
		return
	var sk := get_skeleton()
	var arm := sk.get_bone_global_pose(_arm)
	var fore := sk.get_bone_global_pose(_fore)
	var hand := sk.get_bone_global_pose(_hand)
	var l1 := (fore.origin - arm.origin).length()
	var l2 := (hand.origin - fore.origin).length()
	# Her own left, up and forward, from her hips as they are posed.
	var left := (sk.get_bone_global_pose(_l_leg).origin - sk.get_bone_global_pose(_r_leg).origin).normalized()
	var up := (sk.get_bone_global_pose(_spine).origin - sk.get_bone_global_pose(_hips).origin).normalized()
	var fwd := left.cross(up).normalized()
	var waist := sk.get_bone_global_pose(_l_leg).origin + (left * WAIST.x + up * WAIST.y + fwd * WAIST.z) * l1
	var k := reach(at)
	var to := hand.origin.lerp(waist, k) + left * (SWING * l1 * sin(PI * k))
	if at >= BACK:   # the magazine is pushed home: a short dip and up
		to -= up * (SEAT * l1 * sin(PI * (at - BACK) / (1.0 - BACK)))
	# The arm bent to put the hand there (two bones: the elbow goes where the triangle puts it).
	var reach_v := to - arm.origin
	var d := clampf(reach_v.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := reach_v.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var off := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var want := (left * ELBOW.x + up * ELBOW.y + fwd * ELBOW.z).normalized()
	var was := (fore.origin - arm.origin).normalized()
	var pole := was.lerp(want, k)   # (on the gun the elbow is where the clip has it)
	pole = pole - dir * pole.dot(dir)
	if pole.length() < 0.001:
		pole = up
	var elbow := arm.origin + dir * along + pole.normalized() * off
	var q1 := Quaternion(was, (elbow - arm.origin).normalized())
	sk.set_bone_global_pose(_arm, Transform3D(Basis(q1) * arm.basis, arm.origin))
	var fore_dir := (q1 * (hand.origin - fore.origin)).normalized()
	var q2 := Quaternion(fore_dir, (arm.origin + dir * d - elbow).normalized())
	sk.set_bone_global_pose(_fore, Transform3D(Basis(q2) * Basis(q1) * fore.basis, elbow))
